import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/state/app_state.dart';

class AdminPlayerRecord {
  const AdminPlayerRecord({
    required this.uid,
    required this.fullName,
    required this.nickname,
    required this.email,
    required this.provider,
    required this.accountStatus,
    required this.chapterIndex,
    required this.saveSlotCount,
    required this.updatedAtMs,
    this.statusReason = '',
    this.suspendedUntilMs,
  });

  final String uid;
  final String fullName;
  final String nickname;
  final String email;
  final String provider;
  final String accountStatus; // 'active' | 'suspended' | 'banned'
  final int chapterIndex;
  final int saveSlotCount;
  final int updatedAtMs;
  final String statusReason;
  final int? suspendedUntilMs;

  bool get isBanned => accountStatus == 'banned';
  bool get isSuspensionExpired =>
      accountStatus == 'suspended' &&
      suspendedUntilMs != null &&
      suspendedUntilMs! <= DateTime.now().millisecondsSinceEpoch;
  bool get isSuspended => accountStatus == 'suspended' && !isSuspensionExpired;
  bool get isActive => !isBanned && !isSuspended;

  Duration? get remainingSuspension {
    if (!isSuspended || suspendedUntilMs == null) return null;
    final diff = suspendedUntilMs! - DateTime.now().millisecondsSinceEpoch;
    return diff > 0 ? Duration(milliseconds: diff) : Duration.zero;
  }

  factory AdminPlayerRecord.fromDoc(String uid, Map<String, dynamic> data) {
    int maxChapter = (data['highestChapter'] as num?)?.toInt() ?? 0;
    int slotCount = (data['saveSlotCount'] as num?)?.toInt() ?? 0;
    final rawSlots = data['saveSlots'] ?? data['saveSlotsSummary'];
    if (rawSlots is Map && (maxChapter == 0 && slotCount == 0)) {
      for (final value in rawSlots.values) {
        if (value is Map && value['deleted'] != true) {
          slotCount++;
          final ch = (value['chapterIndex'] as num?)?.toInt() ?? 0;
          if (ch > maxChapter) maxChapter = ch;
        }
      }
    }
    return AdminPlayerRecord(
      uid: uid,
      fullName: (data['fullName'] as String? ?? '').trim(),
      nickname: (data['nickname'] as String? ?? 'PLAYER').trim(),
      email: (data['email'] as String? ?? '').trim(),
      provider: (data['provider'] as String? ?? 'account').trim(),
      accountStatus: (data['accountStatus'] as String? ?? 'active').trim(),
      statusReason: (data['statusReason'] as String? ?? '').trim(),
      suspendedUntilMs: (data['suspendedUntilMs'] as num?)?.toInt(),
      chapterIndex: maxChapter,
      saveSlotCount: slotCount,
      updatedAtMs: (data['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class PlayerReportRecord {
  const PlayerReportRecord({
    required this.id,
    required this.reporterUid,
    required this.category,
    required this.details,
    required this.status,
    required this.createdAtMs,
    this.reportedPlayer = '',
  });

  final String id;
  final String reporterUid;
  final String category;
  final String details;
  final String status; // 'open' | 'reviewed' | 'resolved'
  final int createdAtMs;
  final String reportedPlayer;

  factory PlayerReportRecord.fromDoc(String id, Map<String, dynamic> data) {
    int ts = 0;
    final rawCreated = data['createdAt'];
    if (rawCreated is Timestamp) {
      ts = rawCreated.millisecondsSinceEpoch;
    } else if (rawCreated is num) {
      ts = rawCreated.toInt();
    }
    return PlayerReportRecord(
      id: id,
      reporterUid: (data['reporterUid'] as String? ?? '').trim(),
      category: (data['category'] as String? ?? 'other').trim(),
      details: (data['details'] as String? ?? '').trim(),
      reportedPlayer: (data['reportedPlayer'] as String? ?? '').trim(),
      status: (data['status'] as String? ?? 'open').trim(),
      createdAtMs: ts,
    );
  }
}

class AdminActivityLogRecord {
  const AdminActivityLogRecord({
    required this.id,
    required this.uid,
    required this.action,
    required this.actor,
    required this.target,
    required this.details,
    required this.timestampMs,
  });

  final String id;
  final String uid;
  final String action;
  final String actor;
  final String target;
  final String details;
  final int timestampMs;

  factory AdminActivityLogRecord.fromDoc(String id, Map<String, dynamic> data) {
    int ts = 0;
    final rawTs = data['timestampMs'];
    if (rawTs is num) {
      ts = rawTs.toInt();
    } else if (data['createdAt'] is Timestamp) {
      ts = (data['createdAt'] as Timestamp).millisecondsSinceEpoch;
    }
    return AdminActivityLogRecord(
      id: id,
      uid: (data['uid'] as String? ?? '').trim(),
      action: (data['action'] as String? ?? 'event').trim(),
      actor: (data['actor'] as String? ?? '').trim(),
      target: (data['target'] as String? ?? '').trim(),
      details: (data['details'] as String? ?? '').trim(),
      timestampMs: ts,
    );
  }
}

class AdminModerationLogRecord {
  const AdminModerationLogRecord({
    required this.id,
    required this.action,
    required this.targetUid,
    required this.moderatorUid,
    required this.reason,
    required this.timestampMs,
    this.suspendedUntilMs,
  });

  final String id;
  final String action; // 'suspend' | 'ban' | 'restore' | 'auto_unsuspend' | 'delete_account'
  final String targetUid;
  final String moderatorUid;
  final String reason;
  final int timestampMs;
  final int? suspendedUntilMs;

  factory AdminModerationLogRecord.fromDoc(
    String id,
    Map<String, dynamic> data,
  ) {
    int ts = 0;
    final rawTs = data['timestampMs'];
    if (rawTs is num) {
      ts = rawTs.toInt();
    } else if (data['createdAt'] is Timestamp) {
      ts = (data['createdAt'] as Timestamp).millisecondsSinceEpoch;
    }
    return AdminModerationLogRecord(
      id: id,
      action: (data['action'] as String? ?? 'moderate').trim(),
      targetUid: (data['targetUid'] as String? ?? '').trim(),
      moderatorUid: (data['moderatorUid'] as String? ?? '').trim(),
      reason: (data['reason'] as String? ?? '').trim(),
      timestampMs: ts,
      suspendedUntilMs: (data['suspendedUntilMs'] as num?)?.toInt(),
    );
  }
}

class AdminDashboardSnapshot {
  const AdminDashboardSnapshot({
    required this.players,
    required this.totalInstructors,
    required this.totalClassrooms,
    required this.totalInstructorTasks,
    required this.reports,
    required this.updates,
    this.activityLogs = const <AdminActivityLogRecord>[],
    this.moderationLogs = const <AdminModerationLogRecord>[],
  });

  final List<AdminPlayerRecord> players;
  final int totalInstructors;
  final int totalClassrooms;
  final int totalInstructorTasks;
  final List<PlayerReportRecord> reports;
  final List<GameUpdateEntry> updates;
  final List<AdminActivityLogRecord> activityLogs;
  final List<AdminModerationLogRecord> moderationLogs;

  int get totalPlayers => players.length;
  int get activePlayers => players.where((p) => p.isActive).length;
  int get suspendedPlayers => players.where((p) => p.isSuspended).length;
  int get bannedPlayers => players.where((p) => p.isBanned).length;
  int get openReports => reports.where((r) => r.status == 'open').length;

  /// Counts players grouped by highest chapter bucket: Ch1-3, Ch4-6, Ch7-9, Ch10-12.
  List<int> get chapterBuckets {
    final buckets = [0, 0, 0, 0];
    for (final p in players) {
      final idx = (p.chapterIndex ~/ 3).clamp(0, 3);
      buckets[idx]++;
    }
    return buckets;
  }
}

abstract class AdminStore {
  Future<bool> isAdmin(String uid, String? email);
  Future<AdminDashboardSnapshot> fetchSnapshot();
  Future<List<AdminActivityLogRecord>> fetchUserActivityLogs(
    String uid, {
    int limit = 250,
  });
  Future<void> setAccountStatus({
    required String uid,
    required String status,
    required String reason,
    required String moderatorUid,
    int? suspendedUntilMs,
  });
  Future<void> deleteAccount(String uid);
  Future<void> publishGameUpdate(GameUpdateEntry entry);
  Future<void> deleteGameUpdate(String id);
  Future<void> updateReportStatus(String reportId, String status);
}

class FirestoreAdminStore implements AdminStore {
  @override
  Future<bool> isAdmin(String uid, String? email) async {
    if (Firebase.apps.isEmpty) return false;
    final admins = FirebaseFirestore.instance.collection('admins');
    try {
      final byUid = await admins.doc(uid).get();
      if (byUid.exists && byUid.data()?['active'] != false) {
        return true;
      }
      final normalizedEmail = email?.trim().toLowerCase() ?? '';
      if (normalizedEmail.isNotEmpty) {
        final byEmail = await admins.doc(normalizedEmail).get();
        if (byEmail.exists && byEmail.data()?['active'] != false) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<AdminDashboardSnapshot> fetchSnapshot() async {
    final db = FirebaseFirestore.instance;

    final usersSnap = await db.collection('users').limit(200).get();
    final Map<String, Map<String, dynamic>> moderationByUid = {};
    try {
      final modSnap = await db.collection('userModeration').limit(200).get();
      for (final doc in modSnap.docs) {
        moderationByUid[doc.id] = doc.data();
      }
    } catch (_) {
      // Fallback to users/{uid} fields if userModeration collection is empty/unavailable.
    }

    final players = usersSnap.docs.map((doc) {
      final merged = <String, dynamic>{
        ...doc.data(),
        ...?moderationByUid[doc.id],
      };
      return AdminPlayerRecord.fromDoc(doc.id, merged);
    }).toList()
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));

    final classroomsSnap = await db.collection('classrooms').limit(200).get();
    final instructorIds = <String>{};
    for (final doc in classroomsSnap.docs) {
      final owner = (doc.data()['ownerId'] as String? ?? '').trim();
      if (owner.isNotEmpty) instructorIds.add(owner);
    }

    int totalTasks = 0;
    try {
      final taskCountSnap = await db.collectionGroup('tasks').count().get();
      totalTasks = taskCountSnap.count ?? 0;
    } catch (_) {
      // Fallback if aggregate count query is unavailable: count per classroom.
      for (final room in classroomsSnap.docs) {
        final roomTasks = await room.reference.collection('tasks').count().get();
        totalTasks += roomTasks.count ?? 0;
      }
    }

    final reportsSnap = await db.collection('securityReports').limit(100).get();
    final reports = reportsSnap.docs
        .map((doc) => PlayerReportRecord.fromDoc(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

    final updatesSnap = await db
        .collection('gameUpdates')
        .orderBy('publishedAtMs', descending: true)
        .limit(40)
        .get();
    final updates = updatesSnap.docs
        .map((doc) => GameUpdateEntry.fromJson(doc.id, doc.data()))
        .toList();

    List<AdminActivityLogRecord> activityLogs = const [];
    try {
      final logsSnap = await db
          .collection('userActivityLogs')
          .orderBy('timestampMs', descending: true)
          .limit(250)
          .get();
      activityLogs = logsSnap.docs
          .map((doc) => AdminActivityLogRecord.fromDoc(doc.id, doc.data()))
          .toList();
    } catch (_) {
      activityLogs = const [];
    }

    List<AdminModerationLogRecord> moderationLogs = const [];
    try {
      final modLogsSnap = await db
          .collection('adminModerationLogs')
          .orderBy('timestampMs', descending: true)
          .limit(100)
          .get();
      moderationLogs = modLogsSnap.docs
          .map((doc) => AdminModerationLogRecord.fromDoc(doc.id, doc.data()))
          .toList();
    } catch (_) {
      moderationLogs = const [];
    }

    return AdminDashboardSnapshot(
      players: players,
      totalInstructors: instructorIds.length,
      totalClassrooms: classroomsSnap.docs.length,
      totalInstructorTasks: totalTasks,
      reports: reports,
      updates: updates,
      activityLogs: activityLogs,
      moderationLogs: moderationLogs,
    );
  }

  @override
  Future<List<AdminActivityLogRecord>> fetchUserActivityLogs(
    String uid, {
    int limit = 250,
  }) async {
    if (Firebase.apps.isEmpty || uid.trim().isEmpty) return const [];
    final snap = await FirebaseFirestore.instance
        .collection('userActivityLogs')
        .where('uid', isEqualTo: uid.trim())
        .limit(limit)
        .get();
    final logs = snap.docs
        .map((doc) => AdminActivityLogRecord.fromDoc(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    return logs;
  }

  @override
  Future<void> setAccountStatus({
    required String uid,
    required String status,
    required String reason,
    required String moderatorUid,
    int? suspendedUntilMs,
  }) async {
    final db = FirebaseFirestore.instance;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final cleanReason = reason.trim();
    final modPayload = <String, dynamic>{
      'accountStatus': status,
      'statusReason': cleanReason,
      'suspendedUntilMs': status == 'suspended' ? suspendedUntilMs : null,
      'moderatedBy': moderatorUid,
      'moderatedAtMs': nowMs,
    };
    await db
        .collection('userModeration')
        .doc(uid)
        .set(modPayload, SetOptions(merge: true));
    // Strip legacy moderation keys from users/{uid} so userModeration/{uid} stays authoritative.
    try {
      await db.collection('users').doc(uid).update({
        'accountStatus': FieldValue.delete(),
        'statusReason': FieldValue.delete(),
        'suspendedUntilMs': FieldValue.delete(),
        'moderatedBy': FieldValue.delete(),
        'moderatedAtMs': FieldValue.delete(),
      });
    } catch (_) {}

    final action = status == 'banned'
        ? 'ban'
        : status == 'suspended'
        ? 'suspend'
        : moderatorUid == 'system_auto_unsuspend'
        ? 'auto_unsuspend'
        : 'restore';
    try {
      await db.collection('adminModerationLogs').add({
        'action': action,
        'targetUid': uid,
        'moderatorUid': moderatorUid,
        'reason': cleanReason,
        'suspendedUntilMs': status == 'suspended' ? suspendedUntilMs : null,
        'timestampMs': nowMs,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      debugPrint('Failed to write adminModerationLogs: $error');
    }
  }

  @override
  Future<void> deleteAccount(String uid) async {
    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(uid);
    for (final subcollection in const ['saves', 'sandboxPresets']) {
      try {
        final docs = await userRef.collection(subcollection).get();
        for (final doc in docs.docs) {
          await doc.reference.delete();
        }
      } catch (_) {}
    }
    await userRef.delete();
    for (final future in [
      db.collection('userModeration').doc(uid).delete(),
      db.collection('leaderboards').doc(uid).delete(),
      db.collection('classroomAccounts').doc(uid).collection('settings').doc('owned').delete(),
      db.collection('classroomAccounts').doc(uid).collection('settings').doc('joined').delete(),
    ]) {
      try {
        await future;
      } catch (_) {}
    }
    try {
      final moderatorUid = FirebaseAuth.instance.currentUser?.uid ?? 'admin';
      await db.collection('adminModerationLogs').add({
        'action': 'delete_account',
        'targetUid': uid,
        'moderatorUid': moderatorUid,
        'reason': 'Account deleted by administrator',
        'suspendedUntilMs': null,
        'timestampMs': DateTime.now().millisecondsSinceEpoch,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      debugPrint('Failed to log account deletion: $error');
    }
  }

  @override
  Future<void> publishGameUpdate(GameUpdateEntry entry) async {
    await FirebaseFirestore.instance
        .collection('gameUpdates')
        .doc(entry.id)
        .set(entry.toJson());
  }

  @override
  Future<void> deleteGameUpdate(String id) async {
    await FirebaseFirestore.instance.collection('gameUpdates').doc(id).delete();
  }

  @override
  Future<void> updateReportStatus(String reportId, String status) async {
    await FirebaseFirestore.instance
        .collection('securityReports')
        .doc(reportId)
        .set({'status': status}, SetOptions(merge: true));
  }
}

class AdminService extends ChangeNotifier {
  AdminService._();

  static final AdminService instance = AdminService._();

  AdminStore _store = FirestoreAdminStore();
  String? Function() _uidReader = _currentUid;
  String? Function() _emailReader = _currentEmail;

  static String? _currentUid() {
    if (Firebase.apps.isEmpty || NetTraceAppState.instance.isGuest) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  static String? _currentEmail() {
    if (Firebase.apps.isEmpty || NetTraceAppState.instance.isGuest) return null;
    return FirebaseAuth.instance.currentUser?.email;
  }

  @visibleForTesting
  void configureForTesting({
    AdminStore? store,
    String? Function()? uidReader,
    String? Function()? emailReader,
  }) {
    if (store != null) _store = store;
    if (uidReader != null) _uidReader = uidReader;
    if (emailReader != null) _emailReader = emailReader;
  }

  @visibleForTesting
  void resetForTesting() {
    _store = FirestoreAdminStore();
    _uidReader = _currentUid;
    _emailReader = _currentEmail;
  }

  Future<bool> isCurrentUserAdmin() async {
    final uid = _uidReader();
    if (uid == null || uid.isEmpty) return false;
    return _store.isAdmin(uid, _emailReader());
  }

  Future<AdminDashboardSnapshot> fetchDashboard() async {
    final snap = await _store.fetchSnapshot();
    final expired = snap.players.where((p) => p.isSuspensionExpired).toList();
    if (expired.isEmpty) return snap;

    for (final p in expired) {
      try {
        await _store.setAccountStatus(
          uid: p.uid,
          status: 'active',
          reason: '',
          moderatorUid: 'system_auto_unsuspend',
        );
      } catch (error) {
        debugPrint('Auto-unsuspend write failed for ${p.uid}: $error');
      }
    }

    final expiredIds = expired.map((p) => p.uid).toSet();
    final updatedPlayers = snap.players
        .map(
          (p) => expiredIds.contains(p.uid)
              ? AdminPlayerRecord(
                  uid: p.uid,
                  fullName: p.fullName,
                  nickname: p.nickname,
                  email: p.email,
                  provider: p.provider,
                  accountStatus: 'active',
                  statusReason: '',
                  suspendedUntilMs: null,
                  chapterIndex: p.chapterIndex,
                  saveSlotCount: p.saveSlotCount,
                  updatedAtMs: p.updatedAtMs,
                )
              : p,
        )
        .toList();

    return AdminDashboardSnapshot(
      players: updatedPlayers,
      totalInstructors: snap.totalInstructors,
      totalClassrooms: snap.totalClassrooms,
      totalInstructorTasks: snap.totalInstructorTasks,
      reports: snap.reports,
      updates: snap.updates,
      activityLogs: snap.activityLogs,
      moderationLogs: snap.moderationLogs,
    );
  }

  Future<List<AdminActivityLogRecord>> fetchUserActivityLogs(
    String uid, {
    int limit = 250,
  }) async {
    return _store.fetchUserActivityLogs(uid, limit: limit);
  }

  Future<void> suspendPlayer({
    required String uid,
    required String reason,
    int durationDays = 7,
    Duration? duration,
  }) async {
    final moderatorUid = _uidReader() ?? 'admin';
    final effectiveDuration = duration ?? Duration(days: durationDays);
    final until = DateTime.now()
        .add(effectiveDuration)
        .millisecondsSinceEpoch;
    await _store.setAccountStatus(
      uid: uid,
      status: 'suspended',
      reason: reason,
      moderatorUid: moderatorUid,
      suspendedUntilMs: until,
    );
    notifyListeners();
  }

  Future<void> banPlayer({
    required String uid,
    required String reason,
  }) async {
    final moderatorUid = _uidReader() ?? 'admin';
    await _store.setAccountStatus(
      uid: uid,
      status: 'banned',
      reason: reason,
      moderatorUid: moderatorUid,
    );
    notifyListeners();
  }

  Future<void> restorePlayer(String uid) async {
    final moderatorUid = _uidReader() ?? 'admin';
    await _store.setAccountStatus(
      uid: uid,
      status: 'active',
      reason: '',
      moderatorUid: moderatorUid,
    );
    notifyListeners();
  }

  Future<void> deletePlayerAccount(String uid) async {
    await _store.deleteAccount(uid);
    notifyListeners();
  }

  Future<GameUpdateEntry> publishUpdate({
    required String version,
    required String title,
    required String summary,
    required String kind,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cleanVersion = version.trim().isEmpty
        ? AppReleaseInfo.displayVersion
        : version.trim();
    final entry = GameUpdateEntry(
      id: 'upd_$now',
      version: cleanVersion,
      title: title.trim(),
      summary: summary.trim(),
      kind: kind,
      publishedAtMs: now,
      authorUid: _uidReader() ?? 'admin',
    );
    await _store.publishGameUpdate(entry);
    await GameUpdatesService.instance.loadAndMergeNotifications();
    notifyListeners();
    return entry;
  }

  Future<void> deleteUpdate(String id) async {
    await _store.deleteGameUpdate(id);
    notifyListeners();
  }

  Future<int> seedGitReleaseUpdates() async {
    for (final entry in GameUpdatesService.bundledGitReleaseUpdates) {
      await _store.publishGameUpdate(entry);
    }
    await GameUpdatesService.instance.loadAndMergeNotifications();
    notifyListeners();
    return GameUpdatesService.bundledGitReleaseUpdates.length;
  }

  Future<void> updateReportStatus(String reportId, String status) async {
    await _store.updateReportStatus(reportId, status);
    notifyListeners();
  }
}
