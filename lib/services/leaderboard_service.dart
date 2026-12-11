import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nettrace_development/services/admin_service.dart';
import 'package:nettrace_development/state/app_state.dart';

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.nickname,
    required this.highestChapter,
    required this.badgeCount,
    required this.fieldLabsCompleted,
    required this.updatedAtMs,
    this.accountRole = NetTraceAppState.roleStudent,
    this.isAdmin = false,
  });

  final String uid;
  final String nickname;
  final int highestChapter;
  final int badgeCount;
  final int fieldLabsCompleted;
  final int updatedAtMs;
  final String accountRole;
  final bool isAdmin;

  int get score =>
      (highestChapter * 100) + (badgeCount * 30) + (fieldLabsCompleted * 20);

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'nickname': nickname,
    'highestChapter': highestChapter,
    'badgeCount': badgeCount,
    'fieldLabsCompleted': fieldLabsCompleted,
    'score': score,
    'accountRole': NetTraceAppState.normalizeAccountRole(accountRole),
    'updatedAtMs': updatedAtMs,
  };

  factory LeaderboardEntry.fromDoc(String uid, Map<String, dynamic> data) {
    return LeaderboardEntry(
      uid: (data['uid'] as String?)?.trim().isNotEmpty == true
          ? (data['uid'] as String).trim()
          : uid,
      nickname: (data['nickname'] as String? ?? 'PLAYER').trim(),
      highestChapter: (data['highestChapter'] as num?)?.toInt() ?? 0,
      badgeCount: (data['badgeCount'] as num?)?.toInt() ?? 0,
      fieldLabsCompleted: (data['fieldLabsCompleted'] as num?)?.toInt() ?? 0,
      updatedAtMs: (data['updatedAtMs'] as num?)?.toInt() ?? 0,
      accountRole: NetTraceAppState.normalizeAccountRole(
        data['accountRole'] as String?,
      ),
      isAdmin: data['isAdmin'] == true,
    );
  }
}

abstract class LeaderboardStore {
  Future<List<LeaderboardEntry>> listTop({int limit = 25});
  Future<void> upsertEntry(LeaderboardEntry entry);
  Future<void> deleteEntry(String uid);
}

class FirestoreLeaderboardStore implements LeaderboardStore {
  static const _collection = 'leaderboards';

  @override
  Future<List<LeaderboardEntry>> listTop({int limit = 25}) async {
    if (Firebase.apps.isEmpty) return const [];
    final snap = await FirebaseFirestore.instance
        .collection(_collection)
        .orderBy('score', descending: true)
        .limit(limit)
        .get();
    return snap.docs
        .map((doc) => LeaderboardEntry.fromDoc(doc.id, doc.data()))
        .toList(growable: false);
  }

  @override
  Future<void> upsertEntry(LeaderboardEntry entry) async {
    if (Firebase.apps.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != entry.uid) return;
    await FirebaseFirestore.instance
        .collection(_collection)
        .doc(entry.uid)
        .set(entry.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteEntry(String uid) async {
    if (Firebase.apps.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    await FirebaseFirestore.instance.collection(_collection).doc(uid).delete();
  }
}

class LeaderboardService {
  LeaderboardService._();

  static final LeaderboardService instance = LeaderboardService._();

  LeaderboardStore _store = FirestoreLeaderboardStore();

  @visibleForTesting
  void configureForTesting({LeaderboardStore? store}) {
    if (store != null) _store = store;
  }

  @visibleForTesting
  void resetForTesting() {
    _store = FirestoreLeaderboardStore();
  }

  Future<List<LeaderboardEntry>> fetchTop({int limit = 25}) async {
    final entries = await _store.listTop(limit: limit);
    final sorted = entries.where((e) => !e.isAdmin).toList()
      ..sort((a, b) {
        final scoreCmp = b.score.compareTo(a.score);
        if (scoreCmp != 0) return scoreCmp;
        return b.updatedAtMs.compareTo(a.updatedAtMs);
      });
    return sorted;
  }

  Future<void> syncFromAppState(String uid) async {
    final app = NetTraceAppState.instance;
    if (uid.trim().isEmpty || app.isGuest) return;
    final cleanNick = app.nickname.trim();
    if (cleanNick.isEmpty || cleanNick.toUpperCase() == 'GUEST') return;

    try {
      if (await AdminService.instance.isCurrentUserAdmin()) {
        await _store.deleteEntry(uid);
        return;
      }
    } catch (_) {}

    int maxBadges = 0;
    int maxFieldLabs = 0;
    for (final slot in app.saveSlots.values) {
      if (slot.earnedBadges.length > maxBadges) {
        maxBadges = slot.earnedBadges.length;
      }
      if (slot.completedFieldLabs.length > maxFieldLabs) {
        maxFieldLabs = slot.completedFieldLabs.length;
      }
    }

    final entry = LeaderboardEntry(
      uid: uid,
      nickname: cleanNick.length > 32 ? cleanNick.substring(0, 32) : cleanNick,
      highestChapter: app.highestCompletedChapters.clamp(0, 12),
      badgeCount: maxBadges,
      fieldLabsCompleted: maxFieldLabs,
      accountRole: app.accountRole,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    try {
      await _store.upsertEntry(entry);
    } catch (error) {
      debugPrint('Leaderboard sync skipped: $error');
    }
  }
}
