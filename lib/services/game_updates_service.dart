import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nettrace_development/services/activity_log_service.dart';

class AppReleaseInfo {
  static const String currentVersion = '1.3.1+10';
  static const String displayVersion = 'v1.3.1+10';
}

class GameUpdateEntry {
  const GameUpdateEntry({
    required this.id,
    required this.version,
    required this.title,
    required this.summary,
    required this.kind,
    required this.publishedAtMs,
    this.authorUid = 'system',
  });

  final String id;
  final String version;
  final String title;
  final String summary;
  final String kind; // 'release' | 'upcoming' | 'maintenance'
  final int publishedAtMs;
  final String authorUid;

  Map<String, dynamic> toJson() => {
    'id': id,
    'version': version,
    'title': title,
    'summary': summary,
    'kind': kind,
    'publishedAtMs': publishedAtMs,
    'authorUid': authorUid,
  };

  factory GameUpdateEntry.fromJson(String docId, Map<String, dynamic> json) {
    final rawTime = json['publishedAtMs'];
    int ts = 0;
    if (rawTime is num) {
      ts = rawTime.toInt();
    } else if (rawTime is Timestamp) {
      ts = rawTime.millisecondsSinceEpoch;
    }
    return GameUpdateEntry(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : docId,
      version: (json['version'] as String? ?? 'v1.3.0').trim(),
      title: (json['title'] as String? ?? 'Game Update').trim(),
      summary: (json['summary'] as String? ?? '').trim(),
      kind: (json['kind'] as String? ?? 'release').trim(),
      publishedAtMs: ts,
      authorUid: (json['authorUid'] as String? ?? 'system').trim(),
    );
  }
}

abstract class GameUpdatesStore {
  Future<List<GameUpdateEntry>> listUpdates();
  Future<void> publishUpdate(GameUpdateEntry entry);
  Future<void> deleteUpdate(String id);
}

class FirestoreGameUpdatesStore implements GameUpdatesStore {
  @override
  Future<List<GameUpdateEntry>> listUpdates() async {
    if (Firebase.apps.isEmpty) return const [];
    final snap = await FirebaseFirestore.instance
        .collection('gameUpdates')
        .orderBy('publishedAtMs', descending: true)
        .limit(40)
        .get();
    return snap.docs
        .map((doc) => GameUpdateEntry.fromJson(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<void> publishUpdate(GameUpdateEntry entry) async {
    if (Firebase.apps.isEmpty) return;
    await FirebaseFirestore.instance
        .collection('gameUpdates')
        .doc(entry.id)
        .set(entry.toJson());
  }

  @override
  Future<void> deleteUpdate(String id) async {
    if (Firebase.apps.isEmpty) return;
    await FirebaseFirestore.instance.collection('gameUpdates').doc(id).delete();
  }
}

class GameUpdatesService extends ChangeNotifier {
  GameUpdatesService._();

  static final GameUpdatesService instance = GameUpdatesService._();

  /// Release history derived from the repository git commit graph.
  static const List<GameUpdateEntry> bundledGitReleaseUpdates = [
    GameUpdateEntry(
      id: 'rel_1_3_0_9',
      version: 'v1.3.0+9',
      title: 'Full-Screen Leaderboard, Profile Redesign, Presets & Classroom Upgrades',
      summary:
          'Added full-screen Campus Leaderboard with player search and Global/Chapters/Badges & Labs rankings, redesigned Player Profile, cloud Sandbox topology presets, Classroom deadlines, grading, Cisco lab proof & announcements, dynamic CCNA Study Notes, subcollection cloud saves, server-protected moderation logs, and remote app config.',
      kind: 'release',
      publishedAtMs: 1796738000000,
    ),
    GameUpdateEntry(
      id: 'rel_1_2_0_8',
      version: 'v1.2.0+8',
      title: 'HUD Overhaul, Study Notes, Exact Saves & Admin Tools',
      summary:
          'Unified mobile HUD and Study Notes modal, collapsible top-right dock, joystick-only movement, full networking study notes, exact mid-chapter Firebase saves, step-by-step CLI hints, Android keyboard overflow fix, and Admin Dashboard.',
      kind: 'release',
      publishedAtMs: 1796654400000,
    ),
    GameUpdateEntry(
      id: 'rel_1_1_0',
      version: 'v1.1.0',
      title: 'Oroquieta Open-World Campus & Classroom System',
      summary:
          'Added Oroquieta Flame overworld and interior rooms, 12-chapter campaign controller, Cisco-style rack workbench, classroom quizzes and missions, unplug SFX, and Firestore audit rules.',
      kind: 'release',
      publishedAtMs: 1796568000000,
    ),
    GameUpdateEntry(
      id: 'rel_0_1_0',
      version: 'v0.1.0',
      title: 'Firebase Integration, Onboarding & Campus Tour',
      summary:
          'Initialized Flutter and Firebase cloud sync, guided campus tour, onboarding flow, and interactive network sandbox features.',
      kind: 'release',
      publishedAtMs: 1796481600000,
    ),
    GameUpdateEntry(
      id: 'rel_0_0_5',
      version: 'v0.0.5',
      title: 'Instructor Mode & In-Game Bulletin Board',
      summary:
          'Added Instructor Mode, in-game bulletin board, polished UI animations, and merged the redesigned interface.',
      kind: 'release',
      publishedAtMs: 1796395200000,
    ),
    GameUpdateEntry(
      id: 'rel_0_0_4',
      version: 'v0.0.4',
      title: 'Account Setup, Campaign & Sandbox Screens',
      summary:
          'Implemented account setup, login, campaign, and sandbox screens alongside stability fixes.',
      kind: 'release',
      publishedAtMs: 1796308800000,
    ),
    GameUpdateEntry(
      id: 'rel_0_0_3',
      version: 'v0.0.3',
      title: 'Google & Facebook Sign-In & Door Animation Fix',
      summary:
          'Added Google and Facebook authentication flows and fixed campus door transition animations.',
      kind: 'release',
      publishedAtMs: 1796222400000,
    ),
    GameUpdateEntry(
      id: 'rel_0_0_2',
      version: 'v0.0.2',
      title: 'Dialogue Box Fixes & Social Login',
      summary:
          'Fixed in-game dialogue box layout and introduced Google and Facebook login support.',
      kind: 'release',
      publishedAtMs: 1796136000000,
    ),
    GameUpdateEntry(
      id: 'rel_0_0_1',
      version: 'v0.0.1',
      title: 'NetTrace Initial Build',
      summary:
          'First NetTrace playable prototype with core sprite assets and campus layout.',
      kind: 'release',
      publishedAtMs: 1796049600000,
    ),
  ];

  GameUpdatesStore _store = FirestoreGameUpdatesStore();
  List<GameUpdateEntry> _updates = List<GameUpdateEntry>.from(
    bundledGitReleaseUpdates,
  );

  List<GameUpdateEntry> get updates => List.unmodifiable(_updates);

  @visibleForTesting
  void configureForTesting({GameUpdatesStore? store}) {
    if (store != null) _store = store;
  }

  @visibleForTesting
  void resetForTesting() {
    _store = FirestoreGameUpdatesStore();
    _updates = List<GameUpdateEntry>.from(bundledGitReleaseUpdates);
  }

  /// Loads game update notifications from Firestore (falling back to the
  /// bundled git release catalog) and merges them into ActivityLogService.
  Future<List<GameUpdateEntry>> loadAndMergeNotifications() async {
    List<GameUpdateEntry> remote = const [];
    try {
      remote = await _store.listUpdates();
    } catch (error, stackTrace) {
      debugPrint('Game updates fetch failed: $error\n$stackTrace');
    }

    final byId = <String, GameUpdateEntry>{
      for (final item in bundledGitReleaseUpdates) item.id: item,
    };
    for (final item in remote) {
      byId[item.id] = item;
    }

    final merged = byId.values.toList()
      ..sort((a, b) => b.publishedAtMs.compareTo(a.publishedAtMs));
    _updates = merged;

    final notes = merged
        .map(
          (entry) => AppNotification(
            id: 'update_${entry.id}',
            title: entry.kind == 'upcoming'
                ? 'UPCOMING ${entry.version}: ${entry.title}'
                : '${entry.version}: ${entry.title}',
            body: entry.summary,
            category: entry.kind == 'upcoming' ? 'upcoming' : 'update',
            read: false,
            timestampMs: entry.publishedAtMs,
          ),
        )
        .toList();

    ActivityLogService.instance.mergeSystemNotifications(notes);
    notifyListeners();
    return _updates;
  }
}
