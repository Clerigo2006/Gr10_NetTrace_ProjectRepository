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
  bool get isSuspended => accountStatus == 'suspended';
  bool get isActive => !isBanned && !isSuspended;

  factory AdminPlayerRecord.fromDoc(String uid, Map<String, dynamic> data) {
    int maxChapter = 0;
    int slotCount = 0;
    final rawSlots = data['saveSlots'];
    if (rawSlots is Map) {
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

class AdminDashboardSnapshot {
  const AdminDashboardSnapshot({
    required this.players,
    required this.totalInstructors,
    required this.totalClassrooms,
    required this.totalInstructorTasks,
    required this.reports,
    required this.updates,
    this.activityLogs = const <AdminActivityLogRecord>[],
  });

  final List<AdminPlayerRecord> players;
  final int totalInstructors;
  final int totalClassrooms;
  final int totalInstructorTasks;
  final List<PlayerReportRecord> reports;
  final List<GameUpdateEntry> updates;
  final List<AdminActivityLogRecord> activityLogs;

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

    final usersSnap = await db.collection('users').get();
    final players = usersSnap.docs
        .map((doc) => AdminPlayerRecord.fromDoc(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));

    final classroomsSnap = await db.collection('classrooms').get();
    final instructorIds = <String>{};
    for (final doc in classroomsSnap.docs) {
      final owner = (doc.data()['ownerId'] as String? ?? '').trim();
      if (owner.isNotEmpty) instructorIds.add(owner);
    }

    int totalTasks = 0;
    try {
      final tasksSnap = await db.collectionGroup('tasks').get();
      totalTasks = tasksSnap.docs.length;
    } catch (_) {
      // Fallback if collectionGroup query is unavailable: count per classroom.
      for (final room in classroomsSnap.docs) {
        final roomTasks = await room.reference.collection('tasks').get();
        totalTasks += roomTasks.docs.length;
      }
    }

    final reportsSnap = await db.collection('securityReports').get();
    final reports = reportsSnap.docs
        .map((doc) => PlayerReportRecord.fromDoc(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

    final updatesSnap = await db
        .collection('gameUpdates')
        .orderBy('publishedAtMs', descending: true)
        .get();
    final updates = updatesSnap.docs
        .map((doc) => GameUpdateEntry.fromJson(doc.id, doc.data()))
        .toList();

    List<AdminActivityLogRecord> activityLogs = const [];
    try {
      final logsSnap = await db
          .collection('userActivityLogs')
          .orderBy('timestampMs', descending: true)
          .limit(100)
          .get();
      activityLogs = logsSnap.docs
          .map((doc) => AdminActivityLogRecord.fromDoc(doc.id, doc.data()))
          .toList();
    } catch (_) {
      activityLogs = const [];
    }

    return AdminDashboardSnapshot(
      players: players,
      totalInstructors: instructorIds.length,
      totalClassrooms: classroomsSnap.docs.length,
      totalInstructorTasks: totalTasks,
      reports: reports,
      updates: updates,
      activityLogs: activityLogs,
    );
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
    await db.collection('users').doc(uid).set({
      'accountStatus': status,
      'statusReason': reason.trim(),
      'suspendedUntilMs': status == 'suspended' ? suspendedUntilMs : null,
      'moderatedBy': moderatorUid,
      'moderatedAtMs': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));
  }

  @override
  Future<void> deleteAccount(String uid) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).delete();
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

  Future<AdminDashboardSnapshot> fetchDashboard() => _store.fetchSnapshot();

  Future<void> suspendPlayer({
    required String uid,
    required String reason,
    int durationDays = 7,
  }) async {
    final moderatorUid = _uidReader() ?? 'admin';
    final until = DateTime.now()
        .add(Duration(days: durationDays))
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
