import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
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
  @override
  Future<Map<String, dynamic>?> readUserDoc(String uid) async {
    if (Firebase.apps.isEmpty) return null;
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    return snap.data();
  }

  @override
  Stream<Map<String, dynamic>?> watchUserDoc(String uid) {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) => snap.data());
  }

  @override
  Future<void> writeUserDoc(String uid, Map<String, dynamic> data) async {
    if (Firebase.apps.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    final firestore = FirebaseFirestore.instance;
    final ref = firestore.collection('users').doc(uid);
    await firestore.runTransaction((transaction) async {
      final current = (await transaction.get(ref)).data();
      final snapshot = {
        ...data,
        if (_snapshotTime(current) > _snapshotTime(data)) ...?current,
        'saveSlots': _latestSlotRecords(
          current?['saveSlots'],
          data['saveSlots'],
        ),
      };
      transaction.set(
        ref,
        snapshot,
        SetOptions(mergeFields: snapshot.keys.toList()),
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

    // If local had newer offline slots or cloud doc didn't exist yet, sync up.
    if (cloudData == null || localData != null) {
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
