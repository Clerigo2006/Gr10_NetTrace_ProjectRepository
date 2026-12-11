import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/services/leaderboard_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PlayerSyncStatus { idle, syncing, cloudSynced, localOnly, error }

class ProfileRestoreException implements Exception {
  const ProfileRestoreException();
}

class AccountRestrictedException implements Exception {
  const AccountRestrictedException({
    required this.status,
    required this.reason,
    this.suspendedUntilMs,
  });

  final String status; // 'banned' | 'suspended'
  final String reason;
  final int? suspendedUntilMs;

  bool get isBanned => status == 'banned';
  bool get isSuspended => status == 'suspended';
}

abstract class CloudUserStore {
  Future<Map<String, dynamic>?> readUserDoc(String uid);
  Future<void> writeUserDoc(String uid, Map<String, dynamic> data);
  Future<void> clearUserSaves(String uid);
  Future<void> deleteUserData(String uid);
  Stream<Map<String, dynamic>?> watchUserDoc(String uid) =>
      const Stream.empty();
}

Map<String, dynamic> _latestSlotRecords(
  Object? cloudSlots,
  Object? localSlots,
) {
  final merged = <String, dynamic>{};
  for (final slots in [cloudSlots, localSlots]) {
    if (slots is! Map) continue;
    for (final entry in slots.entries) {
      if (entry.value is! Map) continue;
      final key = entry.key.toString();
      final candidate = Map<String, dynamic>.from(entry.value as Map);
      final previous = merged[key] as Map<String, dynamic>?;
      final timestamp = (candidate['updatedAtMs'] as num?)?.toInt() ?? 0;
      final previousTime = (previous?['updatedAtMs'] as num?)?.toInt() ?? 0;
      if (previous == null ||
          timestamp > previousTime ||
          (timestamp == previousTime && previous['deleted'] != true)) {
        merged[key] = candidate;
      }
    }
  }
  return merged;
}

int _snapshotTime(Map<String, dynamic>? data) =>
    (data?['updatedAtMs'] as num?)?.toInt() ?? 0;

class FirestoreCloudUserStore implements CloudUserStore {
  static const _moderationKeys = {
    'accountStatus',
    'statusReason',
    'suspendedUntilMs',
    'moderatedBy',
    'moderatedAtMs',
  };

  @override
  Future<Map<String, dynamic>?> readUserDoc(String uid) async {
    if (Firebase.apps.isEmpty) return null;
    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(uid);

    final userSnap = await userRef.get();
    final baseData = userSnap.data() == null
        ? null
        : Map<String, dynamic>.from(userSnap.data()!);

    // Read heavy save slots & sandbox topology from users/{uid}/saves subcollection.
    Map<String, dynamic> subcollectionSlots = {};
    Map<String, dynamic>? subcollectionSandbox;
    try {
      final savesSnap = await userRef.collection('saves').get();
      for (final doc in savesSnap.docs) {
        final docData = doc.data();
        if (doc.id == 'sandbox') {
          final topo = docData['topology'];
          if (topo is Map) {
            subcollectionSandbox = Map<String, dynamic>.from(topo);
          }
        } else {
          subcollectionSlots[doc.id] = Map<String, dynamic>.from(docData);
        }
      }
    } catch (error) {
      debugPrint('Saves subcollection read failed for $uid: $error');
    }

    // Read server-protected moderation state from userModeration/{uid}.
    Map<String, dynamic>? moderationData;
    try {
      final modSnap = await db.collection('userModeration').doc(uid).get();
      if (modSnap.exists && modSnap.data() != null) {
        moderationData = Map<String, dynamic>.from(modSnap.data()!);
      }
    } catch (error) {
      debugPrint('Moderation doc read failed for $uid: $error');
    }

    if (baseData == null &&
        subcollectionSlots.isEmpty &&
        subcollectionSandbox == null &&
        moderationData == null) {
      return null;
    }

    final merged = <String, dynamic>{...?baseData};
    if (subcollectionSlots.isNotEmpty) {
      merged['saveSlots'] = _latestSlotRecords(
        merged['saveSlots'],
        subcollectionSlots,
      );
    }
    if (subcollectionSandbox != null) {
      merged['sandboxTopology'] = subcollectionSandbox;
    }
    if (moderationData != null) {
      for (final key in _moderationKeys) {
        if (moderationData.containsKey(key)) {
          merged[key] = moderationData[key];
        }
      }
    }
    return merged;
  }

  @override
  Stream<Map<String, dynamic>?> watchUserDoc(String uid) {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    final db = FirebaseFirestore.instance;
    final controller = StreamController<Map<String, dynamic>?>();
    Map<String, dynamic>? latestUser;
    Map<String, dynamic>? latestMod;

    void emitMerged() {
      if (controller.isClosed) return;
      if (latestUser == null && latestMod == null) {
        controller.add(null);
        return;
      }
      final combined = <String, dynamic>{...?latestUser};
      if (latestMod != null) {
        for (final key in _moderationKeys) {
          if (latestMod!.containsKey(key)) {
            combined[key] = latestMod![key];
          }
        }
      }
      controller.add(combined);
    }

    final userSub = db.collection('users').doc(uid).snapshots().listen(
      (snap) {
        latestUser = snap.data();
        emitMerged();
      },
      onError: (Object err) {
        debugPrint('users/$uid watch error: $err');
      },
    );

    final modSub = db.collection('userModeration').doc(uid).snapshots().listen(
      (snap) {
        latestMod = snap.data();
        emitMerged();
      },
      onError: (Object err) {
        debugPrint('userModeration/$uid watch error: $err');
      },
    );

    controller.onCancel = () async {
      await userSub.cancel();
      await modSub.cancel();
    };
    return controller.stream;
  }

  @override
  Future<void> clearUserSaves(String uid) async {
    if (Firebase.apps.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(uid);
    try {
      final savesSnap = await userRef.collection('saves').get();
      for (final doc in savesSnap.docs) {
        await doc.reference.delete();
      }
    } catch (error) {
      debugPrint('Failed clearing saves for $uid: $error');
    }
    try {
      await db.collection('leaderboards').doc(uid).delete();
    } catch (_) {}
  }

  @override
  Future<void> deleteUserData(String uid) async {
    if (Firebase.apps.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(uid);

    for (final subcollection in const ['saves', 'sandboxPresets']) {
      try {
        final docs = await userRef.collection(subcollection).get();
        for (final doc in docs.docs) {
          await doc.reference.delete();
        }
      } catch (error) {
        debugPrint('Failed deleting $subcollection for $uid: $error');
      }
    }

    final settingsRef = db
        .collection('classroomAccounts')
        .doc(uid)
        .collection('settings');
    try {
      final joinedSnap = await settingsRef.doc('joined').get();
      final joinedCode = joinedSnap.data()?['code'] as String?;
      if (joinedCode != null && joinedCode.isNotEmpty) {
        try {
          await db
              .collection('classrooms')
              .doc(joinedCode)
              .collection('members')
              .doc(uid)
              .delete();
        } catch (_) {}
      }
      if (joinedSnap.exists) {
        await joinedSnap.reference.delete();
      }
    } catch (_) {}

    try {
      final ownedSnap = await settingsRef.doc('owned').get();
      final ownedCode = ownedSnap.data()?['code'] as String?;
      if (ownedSnap.exists) {
        await ownedSnap.reference.delete();
      }
      if (ownedCode != null && ownedCode.isNotEmpty) {
        try {
          await db.collection('classrooms').doc(ownedCode).delete();
        } catch (_) {}
      }
    } catch (_) {}

    try {
      await db.collection('leaderboards').doc(uid).delete();
    } catch (_) {}
    await userRef.delete();
  }

  @override
  Future<void> writeUserDoc(String uid, Map<String, dynamic> data) async {
    if (Firebase.apps.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    final firestore = FirebaseFirestore.instance;
    final ref = firestore.collection('users').doc(uid);

    // 1. Write heavy save slots and sandbox topology into users/{uid}/saves/*
    final rawSlots = data['saveSlots'];
    final Map<String, dynamic> slotSummary = {};
    int highestChapter = 0;
    int activeSlotCount = 0;

    if (rawSlots is Map) {
      for (final entry in rawSlots.entries) {
        if (entry.value is! Map) continue;
        final slotKey = entry.key.toString();
        final slotData = Map<String, dynamic>.from(entry.value as Map);
        final slotRef = ref.collection('saves').doc(slotKey);
        final incomingTs = (slotData['updatedAtMs'] as num?)?.toInt() ?? 0;

        await firestore.runTransaction((tx) async {
          final existing = (await tx.get(slotRef)).data();
          final existingTs = (existing?['updatedAtMs'] as num?)?.toInt() ?? 0;
          if (existing == null || incomingTs >= existingTs) {
            tx.set(slotRef, slotData);
          }
        });

        final deleted = slotData['deleted'] == true;
        if (!deleted) {
          activeSlotCount++;
          final ch = (slotData['chapterIndex'] as num?)?.toInt() ?? 0;
          if (ch > highestChapter) highestChapter = ch;
        }
        slotSummary[slotKey] = {
          'deleted': deleted,
          'updatedAtMs': incomingTs,
          if (!deleted) ...{
            'slotId': slotData['slotId'],
            'chapterIndex': slotData['chapterIndex'] ?? 0,
            'chapterTitle': slotData['chapterTitle'] ?? '',
            'buildingName': slotData['buildingName'] ?? '',
          },
        };
      }
    }

    final rawSandbox = data['sandboxTopology'];
    if (rawSandbox is Map) {
      await ref.collection('saves').doc('sandbox').set({
        'topology': Map<String, dynamic>.from(rawSandbox),
        'updatedAtMs': _snapshotTime(data),
      });
    }

    // 2. Write lean profile/settings/summary payload to users/{uid}
    final leanPayload = Map<String, dynamic>.from(data)
      ..remove('saveSlots')
      ..remove('sandboxTopology')
      ..remove('auditLogs')
      ..remove('notifications')
      ..['highestChapter'] = highestChapter
      ..['saveSlotCount'] = activeSlotCount
      ..['saveSlotsSummary'] = slotSummary;

    // Never overwrite moderation fields from normal player syncs unless
    // explicitly clearing an expired suspension.
    final isClearingExpiredSuspension =
        leanPayload['accountStatus'] == 'active' &&
        leanPayload.containsKey('suspendedUntilMs') &&
        leanPayload['suspendedUntilMs'] == null;
    if (!isClearingExpiredSuspension) {
      for (final key in _moderationKeys) {
        leanPayload.remove(key);
      }
    } else {
      try {
        await firestore.collection('userModeration').doc(uid).set({
          'accountStatus': 'active',
          'statusReason': '',
          'suspendedUntilMs': null,
          'moderatedBy': 'system_auto_unsuspend',
          'moderatedAtMs': DateTime.now().millisecondsSinceEpoch,
        }, SetOptions(merge: true));
      } catch (error) {
        debugPrint('Could not clear userModeration/$uid on expiry: $error');
      }
    }

    await firestore.runTransaction((transaction) async {
      final current = (await transaction.get(ref)).data();
      final snapshot = <String, dynamic>{
        ...leanPayload,
        if (_snapshotTime(current) > _snapshotTime(leanPayload)) ...?current,
        'highestChapter': highestChapter,
        'saveSlotCount': activeSlotCount,
        'saveSlotsSummary': slotSummary,
      };
      snapshot.remove('saveSlots');
      snapshot.remove('sandboxTopology');
      snapshot.remove('auditLogs');
      snapshot.remove('notifications');
      if (!isClearingExpiredSuspension) {
        for (final key in _moderationKeys) {
          snapshot.remove(key);
        }
      }

      final keysToMerge = snapshot.keys.toList();
      for (final legacyField in const [
        'saveSlots',
        'sandboxTopology',
        'auditLogs',
        'notifications',
      ]) {
        if (current != null && current.containsKey(legacyField)) {
          snapshot[legacyField] = FieldValue.delete();
          keysToMerge.add(legacyField);
        }
      }

      transaction.set(
        ref,
        snapshot,
        SetOptions(mergeFields: keysToMerge),
      );
    });
  }
}

class PlayerDatabaseService {
  PlayerDatabaseService._();

  static final PlayerDatabaseService instance = PlayerDatabaseService._();

  static const String _guestCacheKey = 'nettrace_guest_state_v1';
  static String _userCacheKey(String uid) => 'nettrace_user_cache_$uid';

  CloudUserStore _cloudStore = FirestoreCloudUserStore();
  bool _initialized = false;
  bool _suppressPersist = false;
  int _lastSnapshotTime = 0;
  String? _activeUid;
  String? _activeEmail;
  String? _activeProvider;
  StreamSubscription<Map<String, dynamic>?>? _userDocSubscription;
  void Function(AccountRestrictedException restriction)? onAccountRestricted;
  final ValueNotifier<PlayerSyncStatus> syncStatus = ValueNotifier(
    PlayerSyncStatus.idle,
  );

  String? get activeUid => _activeUid;
  String? get activeProvider => _activeProvider;

  @visibleForTesting
  void configureForTesting({CloudUserStore? cloudStore}) {
    if (cloudStore != null) {
      _cloudStore = cloudStore;
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _cloudStore = FirestoreCloudUserStore();
    _initialized = false;
    _suppressPersist = false;
    _lastSnapshotTime = 0;
    _activeUid = null;
    _activeEmail = null;
    _activeProvider = null;
    unawaited(_userDocSubscription?.cancel());
    _userDocSubscription = null;
    onAccountRestricted = null;
    syncStatus.value = PlayerSyncStatus.idle;
    NetTraceAppState.instance.onPersistRequested = null;
    ActivityLogService.instance.onSyncRequested = null;
  }

  Future<void> init() async {
    if (!_initialized) {
      _initialized = true;
      NetTraceAppState.instance.onPersistRequested = () {
        if (!_suppressPersist) {
          unawaited(syncCurrentState());
        }
      };
      ActivityLogService.instance.onSyncRequested = () {
        if (!_suppressPersist &&
            _activeUid != null &&
            !NetTraceAppState.instance.isGuest) {
          unawaited(syncCurrentState());
        }
      };
    }
  }

  Future<void> loadGuestState() async {
    await init();
    _activeUid = null;
    _activeEmail = null;
    _activeProvider = 'guest';
    final local = await _readLocalCache(_guestCacheKey);
    if (local != null) {
      _suppressPersist = true;
      NetTraceAppState.instance.applyAccountSnapshotJson(local);
      _suppressPersist = false;
    }
    unawaited(GameUpdatesService.instance.loadAndMergeNotifications());
  }

  /// Loads cloud and local progress for [uid], merges newer save slots by
  /// `updatedAtMs`, hydrates [NetTraceAppState.instance], and returns `true` if
  /// an existing non-guest profile is already present.
  Future<bool> loadForSignedInUser({
    required String uid,
    String? email,
    String? provider,
    String? displayName,
  }) async {
    await init();
    _activeUid = uid;
    _activeEmail = email;
    _activeProvider = provider;

    Map<String, dynamic>? cloudData;
    Object? cloudReadFailure;
    try {
      cloudData = await _cloudStore.readUserDoc(uid);
    } catch (error, stackTrace) {
      debugPrint('Cloud profile read failed: $error\n$stackTrace');
      cloudReadFailure = error;
    }

    final localData = await _readLocalCache(_userCacheKey(uid));
    if (cloudReadFailure != null && localData == null) {
      syncStatus.value = PlayerSyncStatus.error;
      throw const ProfileRestoreException();
    }

    final Map<String, dynamic> merged = _mergeSnapshots(
      cloudData: cloudData,
      localData: localData,
      displayName: displayName,
    );
    final restriction = _extractActiveRestriction(cloudData ?? merged);
    if (restriction != null) {
      onAccountRestricted?.call(restriction);
      throw restriction;
    }

    // If a previous suspension has expired, automatically restore accountStatus
    // to 'active' in both memory and Firestore so the account can be used again.
    final bool hadExpiredSuspension =
        (cloudData?['accountStatus'] as String? ?? '').trim() == 'suspended';
    if (hadExpiredSuspension) {
      merged['accountStatus'] = 'active';
      merged['statusReason'] = '';
      merged['suspendedUntilMs'] = null;
    }
    if (_snapshotTime(merged) > _lastSnapshotTime) {
      _lastSnapshotTime = _snapshotTime(merged);
    }

    _suppressPersist = true;
    NetTraceAppState.instance.applyAccountSnapshotJson(merged);
    await ActivityLogService.instance.loadForAccount(uid);
    ActivityLogService.instance.mergeFromCloud(cloudData);
    unawaited(GameUpdatesService.instance.loadAndMergeNotifications());
    ActivityLogService.instance.recordAudit(
      action: 'sign_in',
      actor: uid,
      target: provider ?? 'account',
      details: 'Signed in via ${provider ?? 'provider'}.',
    );
    _suppressPersist = false;

    await _writeLocalCache(_userCacheKey(uid), {
      ...NetTraceAppState.instance.toAccountSnapshotJson(),
      'updatedAtMs': _snapshotTime(merged),
    });

    // If local had newer offline slots, cloud doc didn't exist yet, or an
    // expired suspension needs to be cleared in Firestore, sync up.
    if (hadExpiredSuspension) {
      try {
        await _cloudStore.writeUserDoc(uid, {
          ...NetTraceAppState.instance.toAccountSnapshotJson(),
          'accountStatus': 'active',
          'statusReason': '',
          'suspendedUntilMs': null,
          'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
        });
        syncStatus.value = PlayerSyncStatus.cloudSynced;
      } catch (error, stackTrace) {
        debugPrint('Expired suspension clear failed: $error\n$stackTrace');
      }
    } else if (cloudData == null || localData != null) {
      await syncCurrentState();
    } else {
      syncStatus.value = PlayerSyncStatus.cloudSynced;
    }

    _startUserModerationWatch(uid);

    final app = NetTraceAppState.instance;
    return !app.isGuest &&
        app.nickname.trim().isNotEmpty &&
        app.nickname.trim().toUpperCase() != 'GUEST';
  }

  static AccountRestrictedException? _extractActiveRestriction(
    Map<String, dynamic>? data,
  ) {
    if (data == null) return null;
    final status = (data['accountStatus'] as String? ?? 'active').trim();
    if (status != 'banned' && status != 'suspended') return null;
    final untilMs = (data['suspendedUntilMs'] as num?)?.toInt();
    if (status == 'suspended' &&
        untilMs != null &&
        untilMs <= DateTime.now().millisecondsSinceEpoch) {
      return null;
    }
    final reason = (data['statusReason'] as String? ?? '').trim();
    return AccountRestrictedException(
      status: status,
      reason: reason.isNotEmpty
          ? reason
          : (status == 'banned'
                ? 'Your account was permanently banned by an administrator.'
                : 'Your account was temporarily suspended by an administrator.'),
      suspendedUntilMs: untilMs,
    );
  }

  void _startUserModerationWatch(String uid) {
    unawaited(_userDocSubscription?.cancel());
    _userDocSubscription = _cloudStore.watchUserDoc(uid).listen(
      (data) {
        if (_activeUid != uid) return;
        final restriction = _extractActiveRestriction(data);
        if (restriction != null) {
          unawaited(_userDocSubscription?.cancel());
          _userDocSubscription = null;
          onAccountRestricted?.call(restriction);
        }
      },
      onError: (Object error) {
        debugPrint('User moderation stream error: $error');
      },
    );
  }

  Future<void> syncCurrentState() async {
    syncStatus.value = PlayerSyncStatus.syncing;
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastSnapshotTime = now > _lastSnapshotTime ? now : _lastSnapshotTime + 1;
    final snapshot = {
      ...NetTraceAppState.instance.toAccountSnapshotJson(),
      'updatedAtMs': _lastSnapshotTime,
    };
    final uid = _activeUid;
    final email = _activeEmail;
    final provider = _activeProvider;
    if (uid == null || NetTraceAppState.instance.isGuest) {
      final saved = await _writeLocalCache(_guestCacheKey, snapshot);
      syncStatus.value = saved
          ? PlayerSyncStatus.localOnly
          : PlayerSyncStatus.error;
      return;
    }

    final localSaved = await _writeLocalCache(_userCacheKey(uid), snapshot);

    final payload = <String, dynamic>{
      ...snapshot,
      ...ActivityLogService.instance.toSyncJson(),
      'uid': uid,
      if (email != null && email.isNotEmpty) 'email': email,
      if (provider != null && provider.isNotEmpty) 'provider': provider,
    };

    try {
      await _cloudStore.writeUserDoc(uid, payload);
      syncStatus.value = PlayerSyncStatus.cloudSynced;
      unawaited(LeaderboardService.instance.syncFromAppState(uid));
    } catch (error, stackTrace) {
      debugPrint('Cloud profile write failed: $error\n$stackTrace');
      syncStatus.value = localSaved
          ? PlayerSyncStatus.localOnly
          : PlayerSyncStatus.error;
    }
  }

  void clearActiveSession() {
    unawaited(_userDocSubscription?.cancel());
    _userDocSubscription = null;
    if (_activeUid != null) {
      _suppressPersist = true;
      ActivityLogService.instance.recordAudit(
        action: 'sign_out',
        actor: _activeUid!,
        target: _activeProvider ?? 'account',
        details: 'Signed out of NetTrace session.',
      );
      _suppressPersist = false;
    }
    _activeUid = null;
    _activeEmail = null;
    _activeProvider = null;
    syncStatus.value = PlayerSyncStatus.idle;
    ActivityLogService.instance.clearInMemory();
  }

  /// Clears saved campaign progress, unlocked lessons, scratchpad notes,
  /// and sandbox topology while preserving account identity and role.
  Future<void> resetAccountProgress() async {
    await init();
    final uid = _activeUid;
    final isSignedIn = uid != null && !NetTraceAppState.instance.isGuest;
    _suppressPersist = true;
    try {
      NetTraceAppState.instance.resetGameProgress();
      if (isSignedIn) {
        ActivityLogService.instance.recordAudit(
          action: 'account_reset',
          actor: uid,
          target: 'game_progress',
          details: 'Player reset campaign progress, lessons, and sandbox.',
        );
      }
    } finally {
      _suppressPersist = false;
    }

    if (isSignedIn) {
      await _cloudStore.clearUserSaves(uid);
      await syncCurrentState();
    } else {
      await _writeLocalCache(_guestCacheKey, {
        ...NetTraceAppState.instance.toAccountSnapshotJson(),
        'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      });
      syncStatus.value = PlayerSyncStatus.localOnly;
    }
  }

  /// Deletes the current user's cloud and local account data and clears
  /// the active session when [clearSession] is true.
  Future<void> deleteCurrentAccountData({bool clearSession = true}) async {
    await init();
    final uid = _activeUid;
    final isSignedIn = uid != null && !NetTraceAppState.instance.isGuest;
    if (isSignedIn) {
      await _cloudStore.deleteUserData(uid);
      await _removeLocalCache(_userCacheKey(uid));
      if (clearSession) {
        clearActiveSession();
      }
    } else {
      await _removeLocalCache(_guestCacheKey);
      syncStatus.value = PlayerSyncStatus.idle;
    }
    if (clearSession) {
      NetTraceAppState.instance.signOut();
    }
  }

  Future<void> _removeLocalCache(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
  }

  String exportBackupJson() {
    final snapshot = NetTraceAppState.instance.toAccountSnapshotJson();
    final payload = <String, dynamic>{
      'nettraceBackup': 1,
      'exportedAtMs': DateTime.now().millisecondsSinceEpoch,
      'snapshot': snapshot,
    };
    ActivityLogService.instance.recordAudit(
      action: 'backup_export',
      actor: _activeUid ?? 'guest',
      target: 'account_backup',
      details: 'Exported JSON progress backup',
    );
    return jsonEncode(payload);
  }

  /// Validates and restores a JSON backup created by [exportBackupJson].
  /// Returns `null` on success, or a user-facing validation error message.
  Future<String?> restoreBackupJson(String rawJson) async {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return 'Paste a backup JSON payload first.';
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) {
        return 'Backup format is invalid.';
      }
      if (decoded['nettraceBackup'] != 1 || decoded['snapshot'] is! Map) {
        return 'Backup header is missing or unsupported.';
      }
      final snapshot = Map<String, dynamic>.from(decoded['snapshot'] as Map);
      snapshot['isGuest'] = NetTraceAppState.instance.isGuest;
      NetTraceAppState.instance.applyAccountSnapshotJson(snapshot);
      await syncCurrentState();
      ActivityLogService.instance.recordAudit(
        action: 'backup_restore',
        actor: _activeUid ?? 'guest',
        target: 'account_backup',
        details: 'Restored progress from JSON backup',
      );
      ActivityLogService.instance.pushNotification(
        title: 'Backup restored',
        body: 'Saved progress and settings were restored from backup.',
        category: 'sync',
      );
      return null;
    } catch (_) {
      return 'Could not read backup JSON. Check the text and retry.';
    }
  }

  Map<String, dynamic> _mergeSnapshots({
    required Map<String, dynamic>? cloudData,
    required Map<String, dynamic>? localData,
    required String? displayName,
  }) {
    final Map<String, dynamic> base = <String, dynamic>{
      ...?localData,
      ...?cloudData,
      if (_snapshotTime(localData) > _snapshotTime(cloudData)) ...?localData,
    };

    base['saveSlots'] = _latestSlotRecords(
      cloudData?['saveSlots'],
      localData?['saveSlots'],
    );

    final cleanDisplay = (displayName ?? '').trim();
    if (cleanDisplay.isNotEmpty && (base['fullName'] as String? ?? '').trim().isEmpty) {
      base['fullName'] = cleanDisplay;
    }
    base['isGuest'] = false;

    return base;
  }

  Future<Map<String, dynamic>?> _readLocalCache(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> _writeLocalCache(String key, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(data));
      return true;
    } catch (error, stackTrace) {
      debugPrint('Local profile write failed: $error\n$stackTrace');
      return false;
    }
  }
}
