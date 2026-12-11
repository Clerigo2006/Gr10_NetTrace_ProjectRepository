import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/admin/admin_dashboard_screen.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/admin_service.dart';
import 'package:nettrace_development/services/app_config_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/account_restriction_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryGameUpdatesStore implements GameUpdatesStore {
  final List<GameUpdateEntry> items = [];

  @override
  Future<List<GameUpdateEntry>> listUpdates() async => List.from(items);

  @override
  Future<void> publishUpdate(GameUpdateEntry entry) async {
    items.removeWhere((e) => e.id == entry.id);
    items.insert(0, entry);
  }

  @override
  Future<void> deleteUpdate(String id) async {
    items.removeWhere((e) => e.id == id);
  }
}

class _InMemoryAdminStore implements AdminStore {
  final List<AdminPlayerRecord> players = [
    const AdminPlayerRecord(
      uid: 'p1',
      fullName: 'Juan Dela Cruz',
      nickname: 'JUAN',
      email: 'juan@oroquieta.edu.ph',
      provider: 'google',
      accountStatus: 'active',
      chapterIndex: 4,
      saveSlotCount: 2,
      updatedAtMs: 1796654000000,
    ),
    const AdminPlayerRecord(
      uid: 'p2',
      fullName: 'Maria Santos',
      nickname: 'MARIA',
      email: 'maria@oroquieta.edu.ph',
      provider: 'google',
      accountStatus: 'suspended',
      statusReason: 'Repeated spam',
      chapterIndex: 8,
      saveSlotCount: 1,
      updatedAtMs: 1796653000000,
    ),
  ];

  final List<PlayerReportRecord> reports = [
    const PlayerReportRecord(
      id: 'rep1',
      reporterUid: 'p1',
      category: 'player_behavior',
      details: 'Player was spamming the classroom board during lab.',
      reportedPlayer: 'MARIA',
      status: 'open',
      createdAtMs: 1796654100000,
    ),
  ];

  final List<GameUpdateEntry> updates = List.from(
    GameUpdatesService.bundledGitReleaseUpdates,
  );

  @override
  Future<bool> isAdmin(String uid, String? email) async => uid == 'admin-1';

  @override
  Future<AdminDashboardSnapshot> fetchSnapshot() async {
    return AdminDashboardSnapshot(
      players: List.from(players),
      totalInstructors: 3,
      totalClassrooms: 4,
      totalInstructorTasks: 12,
      reports: List.from(reports),
      updates: List.from(updates),
      activityLogs: const [
        AdminActivityLogRecord(
          id: 'log_1',
          uid: 'p1',
          action: 'sign_in',
          actor: 'p1',
          target: 'google',
          details: 'Signed in via google.',
          timestampMs: 1796654200000,
        ),
        AdminActivityLogRecord(
          id: 'log_2',
          uid: 'p1',
          action: 'npc_interaction',
          actor: 'JUAN',
          target: 'Engr. Marco Dela Cruz',
          details: 'Talked to Engr. Marco Dela Cruz in campus (Chapter 1).',
          timestampMs: 1796654300000,
        ),
        AdminActivityLogRecord(
          id: 'log_3',
          uid: 'p1',
          action: 'story_quest_complete',
          actor: 'JUAN',
          target: 'Ch.1: First Light at BSIT',
          details: 'Completed Chapter 1 (First Light at BSIT) given by Engr. Marco Dela Cruz.',
          timestampMs: 1796654400000,
        ),
      ],
    );
  }

  @override
  Future<List<AdminActivityLogRecord>> fetchUserActivityLogs(
    String uid, {
    int limit = 250,
  }) async {
    final snap = await fetchSnapshot();
    return snap.activityLogs.where((l) => l.uid == uid).toList();
  }

  @override
  Future<void> setAccountStatus({
    required String uid,
    required String status,
    required String reason,
    required String moderatorUid,
    int? suspendedUntilMs,
  }) async {
    final idx = players.indexWhere((p) => p.uid == uid);
    if (idx < 0) return;
    final p = players[idx];
    players[idx] = AdminPlayerRecord(
      uid: p.uid,
      fullName: p.fullName,
      nickname: p.nickname,
      email: p.email,
      provider: p.provider,
      accountStatus: status,
      statusReason: reason,
      suspendedUntilMs: suspendedUntilMs,
      chapterIndex: p.chapterIndex,
      saveSlotCount: p.saveSlotCount,
      updatedAtMs: p.updatedAtMs,
    );
  }

  @override
  Future<void> deleteAccount(String uid) async {
    players.removeWhere((p) => p.uid == uid);
  }

  @override
  Future<void> publishGameUpdate(GameUpdateEntry entry) async {
    updates.insert(0, entry);
  }

  @override
  Future<void> deleteGameUpdate(String id) async {
    updates.removeWhere((u) => u.id == id);
  }

  @override
  Future<void> updateReportStatus(String reportId, String status) async {
    final idx = reports.indexWhere((r) => r.id == reportId);
    if (idx < 0) return;
    final r = reports[idx];
    reports[idx] = PlayerReportRecord(
      id: r.id,
      reporterUid: r.reporterUid,
      category: r.category,
      details: r.details,
      reportedPlayer: r.reportedPlayer,
      status: status,
      createdAtMs: r.createdAtMs,
    );
  }
}

void main() {
  test('GameUpdatesService merges git release updates into notifications', () async {
    SharedPreferences.setMockInitialValues({});
    ActivityLogService.instance.clearInMemory();
    final store = _InMemoryGameUpdatesStore();
    GameUpdatesService.instance
      ..resetForTesting()
      ..configureForTesting(store: store);
    addTearDown(GameUpdatesService.instance.resetForTesting);

    await GameUpdatesService.instance.loadAndMergeNotifications();
    expect(
      ActivityLogService.instance.notifications
          .any((n) => n.title.contains('v1.3.0+9')),
      isTrue,
    );
    expect(
      ActivityLogService.instance.notifications
          .any((n) => n.title.contains('v1.2.0+8')),
      isTrue,
    );
  });

  testWidgets('AdminDashboardScreen shows summary charts, players, updates, and reports', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _InMemoryAdminStore();
    AdminService.instance
      ..resetForTesting()
      ..configureForTesting(
        store: store,
        uidReader: () => 'admin-1',
        emailReader: () => 'admin@oroquieta.edu.ph',
      );
    addTearDown(AdminService.instance.resetForTesting);

    await tester.pumpWidget(
      const MaterialApp(home: AdminDashboardScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('NETTRACE ADMIN DASHBOARD'), findsOneWidget);
    expect(find.text('PLATFORM ACTIVITY SUMMARY'), findsOneWidget);
    expect(find.text('PLAYER CHAPTER PROGRESS'), findsOneWidget);
    expect(find.text('12'), findsWidgets); // 12 posted tasks

    // Switch to Players tab and restore suspended player
    await tester.tap(find.byKey(const Key('admin_tab_1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('JUAN'), findsOneWidget);
    expect(find.textContaining('MARIA'), findsOneWidget);
    await tester.tap(find.text('RESTORE'));
    await tester.pumpAndSettle();
    expect(store.players.firstWhere((p) => p.uid == 'p2').accountStatus, 'active');

    // Switch to Updates tab and verify bundled updates show
    await tester.tap(find.byKey(const Key('admin_tab_2')));
    await tester.pumpAndSettle();
    expect(find.text('PUBLISH UPDATE NOTIFICATION'), findsOneWidget);
    expect(find.textContaining('HUD Overhaul'), findsOneWidget);

    // Switch to Reports tab and resolve report
    await tester.tap(find.byKey(const Key('admin_tab_3')));
    await tester.pumpAndSettle();
    expect(find.textContaining('spamming the classroom board'), findsOneWidget);
    await tester.tap(find.text('RESOLVE'));
    await tester.pumpAndSettle();
    expect(store.reports.first.status, 'resolved');

    // Switch to Logs tab, click user row, and verify log history + timestamps
    await tester.tap(find.byKey(const Key('admin_tab_4')));
    await tester.pumpAndSettle();
    expect(find.text('JUAN (Juan Dela Cruz)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin_log_user_p1')));
    await tester.pumpAndSettle();
    expect(find.text('SIGN_IN'), findsOneWidget);
    expect(find.text('Signed in via google.'), findsOneWidget);
    expect(find.text('NPC_INTERACTION'), findsOneWidget);
    expect(find.text('Engr. Marco Dela Cruz'), findsOneWidget);
    expect(find.text('STORY_QUEST_COMPLETE'), findsOneWidget);
    expect(find.text('2026'), findsNothing);
    expect(find.textContaining('2026'), findsWidgets);

    // Filter to NPC category only
    await tester.tap(find.text('NPC'));
    await tester.pumpAndSettle();
    expect(find.text('NPC_INTERACTION'), findsOneWidget);
    expect(find.text('SIGN_IN'), findsNothing);
  });

  test('ActivityLogService deduplicates rapid duplicate audit events', () async {
    SharedPreferences.setMockInitialValues({});
    final written = <(String, AuditLogEntry)>[];
    ActivityLogService.instance.configureRemoteLogStoreForTesting(
      _FakeUserActivityLogStore(written),
    );
    addTearDown(
      () => ActivityLogService.instance.configureRemoteLogStoreForTesting(null),
    );

    await ActivityLogService.instance.loadForAccount('player-99');
    ActivityLogService.instance.recordAudit(
      action: 'npc_interaction',
      actor: 'PLAYER99',
      target: 'Engr. Marco Dela Cruz',
      details: 'Talked to Engr. Marco Dela Cruz in campus (Chapter 1).',
      dedupeWindowMs: 5000,
    );
    ActivityLogService.instance.recordAudit(
      action: 'npc_interaction',
      actor: 'PLAYER99',
      target: 'Engr. Marco Dela Cruz',
      details: 'Talked to Engr. Marco Dela Cruz in campus (Chapter 1).',
      dedupeWindowMs: 5000,
    );

    expect(written.length, 1);
  });

  test('ActivityLogService writes signed-in events to remote userActivityLogs store', () async {
    SharedPreferences.setMockInitialValues({});
    final written = <(String, AuditLogEntry)>[];
    ActivityLogService.instance.configureRemoteLogStoreForTesting(
      _FakeUserActivityLogStore(written),
    );
    addTearDown(
      () => ActivityLogService.instance.configureRemoteLogStoreForTesting(null),
    );

    await ActivityLogService.instance.loadForAccount('player-42');
    ActivityLogService.instance.recordAudit(
      action: 'chapter_complete',
      actor: 'player-42',
      target: 'ch2',
      details: 'Completed Chapter 2 rack verification.',
    );

    expect(written.length, 1);
    expect(written.first.$1, 'player-42');
    expect(written.first.$2.action, 'chapter_complete');
  });

  testWidgets(
    'Live ban auto-logs out active player and shows reason overlay card',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final streamCtrl = StreamController<Map<String, dynamic>?>.broadcast();
      addTearDown(streamCtrl.close);
      final cloudStore = _StreamCloudUserStore(streamCtrl.stream);

      final db = PlayerDatabaseService.instance;
      db.resetForTesting();
      db.configureForTesting(cloudStore: cloudStore);
      addTearDown(db.resetForTesting);

      var signedOut = false;
      AccountModerationGuard.instance
        ..resetForTesting()
        ..configureForTesting(
          signOutHandler: () async {
            signedOut = true;
            db.clearActiveSession();
            NetTraceAppState.instance.signOut();
          },
        );
      addTearDown(AccountModerationGuard.instance.resetForTesting);

      final navKey = GlobalKey<NavigatorState>();
      Future<void>? pendingEnforce;
      db.onAccountRestricted = (restriction) {
        pendingEnforce = AccountModerationGuard.instance.enforce(
          restriction: restriction,
          navigatorKey: navKey,
        );
      };

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          initialRoute: '/game',
          routes: {
            '/game': (_) => const Scaffold(body: Center(child: Text('GAME'))),
            '/login': (_) => const Scaffold(body: Center(child: Text('LOGIN'))),
          },
        ),
      );

      await db.loadForSignedInUser(uid: 'live-player-1', provider: 'google');
      expect(find.text('GAME'), findsOneWidget);

      // Admin bans the player on the spot in Firestore.
      streamCtrl.add({
        'accountStatus': 'banned',
        'statusReason': 'Cheating in classroom exam',
      });
      await tester.pumpAndSettle();

      expect(signedOut, isTrue);
      expect(find.text('LOGIN'), findsOneWidget);
      expect(find.text('ACCOUNT BANNED'), findsOneWidget);
      expect(find.text('Cheating in classroom exam'), findsOneWidget);

      await tester.tap(find.byKey(const Key('restriction_overlay_ok_btn')));
      await tester.pumpAndSettle();

      // Subsequent sign-in attempt while suspended also blocks and triggers guard.
      cloudStore.doc = {
        'accountStatus': 'suspended',
        'statusReason': 'Temporary cooldown',
        'suspendedUntilMs':
            DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch,
      };
      AccountRestrictedException? caught;
      try {
        await db.loadForSignedInUser(uid: 'live-player-1', provider: 'google');
      } on AccountRestrictedException catch (e) {
        caught = e;
      }
      expect(caught, isNotNull);
      expect(caught!.isSuspended, isTrue);
      await pendingEnforce;
      await tester.pumpAndSettle();
      expect(find.text('ACCOUNT SUSPENDED'), findsOneWidget);
      expect(find.text('Temporary cooldown'), findsOneWidget);
    },
  );

  testWidgets('Admin ban/suspend dialog has no overflow under Android landscape keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _InMemoryAdminStore();
    AdminService.instance
      ..resetForTesting()
      ..configureForTesting(
        store: store,
        uidReader: () => 'admin-1',
        emailReader: () => 'admin@oroquieta.edu.ph',
      );
    addTearDown(AdminService.instance.resetForTesting);

    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details);
    addTearDown(() => FlutterError.onError = prevOnError);

    await tester.pumpWidget(
      const MaterialApp(
        home: AdminDashboardScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('admin_tab_1')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('SUSPEND').first);
    await tester.pumpAndSettle();

    // Simulate Android landscape soft keyboard opening while dialog is visible.
    tester.view.viewInsets = const FakeViewPadding(bottom: 265);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    expect(errors, isEmpty);
    expect(find.text('SUSPEND JUAN'), findsOneWidget);
  });

  test('Expired suspension auto-unsuspends in AdminService and on player sign-in', () async {
    SharedPreferences.setMockInitialValues({});
    final store = _InMemoryAdminStore();
    // Set MARIA's suspension expiry in the past.
    store.players[1] = AdminPlayerRecord(
      uid: 'p2',
      fullName: 'Maria Santos',
      nickname: 'MARIA',
      email: 'maria@oroquieta.edu.ph',
      provider: 'google',
      accountStatus: 'suspended',
      statusReason: 'Short timeout',
      suspendedUntilMs:
          DateTime.now().subtract(const Duration(seconds: 5)).millisecondsSinceEpoch,
      chapterIndex: 8,
      saveSlotCount: 1,
      updatedAtMs: 1796653000000,
    );
    AdminService.instance
      ..resetForTesting()
      ..configureForTesting(
        store: store,
        uidReader: () => 'admin-1',
        emailReader: () => 'admin@oroquieta.edu.ph',
      );
    addTearDown(AdminService.instance.resetForTesting);

    // 1. Admin fetchDashboard auto-unsuspends expired player in store & snapshot.
    final snap = await AdminService.instance.fetchDashboard();
    final maria = snap.players.firstWhere((p) => p.uid == 'p2');
    expect(maria.isActive, isTrue);
    expect(maria.accountStatus, 'active');
    expect(store.players.firstWhere((p) => p.uid == 'p2').accountStatus, 'active');

    // 2. PlayerDatabaseService lets expired suspended user sign back in and clears status.
    final streamCtrl = StreamController<Map<String, dynamic>?>.broadcast();
    addTearDown(streamCtrl.close);
    final cloudStore = _StreamCloudUserStore(streamCtrl.stream)
      ..doc = {
        'nickname': 'MARIA',
        'fullName': 'Maria Santos',
        'isGuest': false,
        'accountStatus': 'suspended',
        'statusReason': 'Short timeout',
        'suspendedUntilMs':
            DateTime.now().subtract(const Duration(seconds: 5)).millisecondsSinceEpoch,
      };
    final db = PlayerDatabaseService.instance;
    db.resetForTesting();
    db.configureForTesting(cloudStore: cloudStore);
    addTearDown(db.resetForTesting);

    final restored = await db.loadForSignedInUser(
      uid: 'p2',
      provider: 'google',
    );
    expect(restored, isTrue);
    expect(NetTraceAppState.instance.isAccountRestricted, isFalse);
    expect(cloudStore.doc?['accountStatus'], 'active');
    expect(cloudStore.doc?['suspendedUntilMs'], isNull);
  });

  test('AppConfigService stores runtime config and detects outdated versions', () async {
    final configStore = _InMemoryAppConfigStore();
    final service = AppConfigService.instance;
    service.resetForTesting();
    service.configureForTesting(store: configStore);
    addTearDown(service.resetForTesting);

    await service.saveConfig(
      const AppRuntimeConfig(
        minSupportedVersion: '1.3.0+1',
        maintenanceMode: true,
        maintenanceMessage: 'Database upgrade in progress.',
        requiredTermsVersion: '1.3',
      ),
      updatedBy: 'admin-1',
    );

    final loaded = await service.fetch();
    expect(loaded.maintenanceMode, isTrue);
    expect(loaded.requiredTermsVersion, '1.3');
    expect(loaded.isUpdateRequired('1.2.0+8'), isTrue);
    expect(loaded.isUpdateRequired('1.3.0+1'), isFalse);

    final log = AdminModerationLogRecord.fromDoc('m1', {
      'action': 'suspend',
      'targetUid': 'p2',
      'moderatorUid': 'admin-1',
      'reason': 'Spam',
      'timestampMs': 1796654500000,
    });
    expect(log.action, 'suspend');
    expect(log.targetUid, 'p2');
  });
}

class _InMemoryAppConfigStore implements AppConfigStore {
  AppRuntimeConfig? stored;

  @override
  Future<AppRuntimeConfig?> readRuntimeConfig() async => stored;

  @override
  Future<void> writeRuntimeConfig(AppRuntimeConfig config) async {
    stored = config;
  }

  @override
  Stream<AppRuntimeConfig?> watchRuntimeConfig() => const Stream.empty();
}

class _StreamCloudUserStore implements CloudUserStore {
  _StreamCloudUserStore(this._stream);

  final Stream<Map<String, dynamic>?> _stream;
  Map<String, dynamic>? doc = {
    'nickname': 'LIVE1',
    'fullName': 'Live Player',
    'isGuest': false,
    'accountStatus': 'active',
  };

  @override
  Future<Map<String, dynamic>?> readUserDoc(String uid) async => doc;

  @override
  Future<void> writeUserDoc(String uid, Map<String, dynamic> data) async {
    doc = Map<String, dynamic>.from(data);
  }

  @override
  Future<void> clearUserSaves(String uid) async {
    doc?.remove('saveSlots');
  }

  @override
  Future<void> deleteUserData(String uid) async {
    doc = null;
  }

  @override
  Stream<Map<String, dynamic>?> watchUserDoc(String uid) => _stream;
}

class _FakeUserActivityLogStore implements UserActivityLogStore {
  _FakeUserActivityLogStore(this.written);

  final List<(String, AuditLogEntry)> written;

  @override
  Future<void> writeLog({
    required String uid,
    required AuditLogEntry entry,
  }) async {
    written.add((uid, entry));
  }
}
