import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/leaderboard_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/services/sandbox_presets_service.dart';
import 'package:nettrace_development/services/study_notes_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/top_bar_modals.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryCloudUserStore implements CloudUserStore {
  final Map<String, Map<String, dynamic>> docs = {};
  bool simulateOffline = false;

  @override
  Stream<Map<String, dynamic>?> watchUserDoc(String uid) =>
      const Stream.empty();

  @override
  Future<Map<String, dynamic>?> readUserDoc(String uid) async {
    if (simulateOffline) throw Exception('Network offline');
    final doc = docs[uid];
    if (doc == null) return null;
    return Map<String, dynamic>.from(doc);
  }

  @override
  Future<void> writeUserDoc(String uid, Map<String, dynamic> data) async {
    if (simulateOffline) throw Exception('Network offline');
    final existing = docs[uid] ?? <String, dynamic>{};
    docs[uid] = {...existing, ...data};
  }

  @override
  Future<void> clearUserSaves(String uid) async {
    final existing = docs[uid];
    if (existing != null) {
      existing.remove('saveSlots');
      existing.remove('sandboxTopology');
      existing['saveSlotCount'] = 0;
    }
  }

  @override
  Future<void> deleteUserData(String uid) async {
    docs.remove(uid);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PlayerDatabaseService.instance.resetForTesting();
    NetTraceAppState.instance.signOut();
  });

  tearDown(() {
    PlayerDatabaseService.instance.resetForTesting();
    NetTraceAppState.instance.signOut();
  });

  test(
    'Player progress saves on Device A and loads identically on Device B',
    () async {
      final cloud = _InMemoryCloudUserStore();
      PlayerDatabaseService.instance.configureForTesting(cloudStore: cloud);

      // Device A signs in as student_01
      final hadProfileA = await PlayerDatabaseService.instance
          .loadForSignedInUser(
            uid: 'student_01',
            email: 'student01@example.com',
            provider: 'google',
            displayName: 'John Clerigo',
          );
      expect(hadProfileA, isFalse);

      final app = NetTraceAppState.instance;
      app.setProfile(fullName: 'John Clerigo', nickname: 'NETTRACER');
      app.saveScratchpad('int g0/0 -> ip add 192.168.10.1');
      app.unlockLesson(
        const UnlockedLessonNote(
          chapterNumber: 1,
          title: 'CH.1: FIRST LIGHT IN BSIT',
          summary: 'Layer 1 cabling and IPv4 connectivity.',
        ),
      );

      final campaignA = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(campaignA.dispose);
      campaignA.chapterIndex = 4;
      campaignA.questPhase = ChapterQuestPhase.inProgress;
      campaignA.earnedBadges.addAll(['ch1_it_lan', 'ch2_ios_cfg']);
      campaignA.completedSideQuests.add('sq_bea_cables');
      campaignA.completedFieldLabs.add('lab_rj45_crimper');
      campaignA.discoveredGhostClues.add('clue_1');
      campaignA.transitionToMap(
        targetFolder: 'rooms/btled_router_workshop',
        spawnGx: 4.5,
        spawnGy: 5.5,
      );
      campaignA.saveProgress(2);

      await PlayerDatabaseService.instance.syncCurrentState();
      expect(cloud.docs['student_01'], isNotNull);

      // Simulate Device B: fresh local storage + clean in-memory state
      PlayerDatabaseService.instance.clearActiveSession();
      app.signOut();
      expect(app.saveSlots, isEmpty);
      expect(app.scratchpadText, isEmpty);

      SharedPreferences.setMockInitialValues({});
      PlayerDatabaseService.instance.resetForTesting();
      PlayerDatabaseService.instance.configureForTesting(cloudStore: cloud);

      final hadProfileB = await PlayerDatabaseService.instance
          .loadForSignedInUser(
            uid: 'student_01',
            email: 'student01@example.com',
            provider: 'facebook',
          );
      expect(hadProfileB, isTrue);
      expect(app.fullName, 'John Clerigo');
      expect(app.nickname, 'NETTRACER');
      expect(app.scratchpadText, 'int g0/0 -> ip add 192.168.10.1');
      expect(app.unlockedLessons.length, 1);
      expect(app.activeSaveSlot, 2);

      final restoredSlot = app.latestSaveSlot!;
      expect(restoredSlot.chapterIndex, 4);
      expect(restoredSlot.mapFolder, 'rooms/btled_router_workshop');

      final campaignB = OroquietaCampaignController(
        initialSave: restoredSlot,
        enforceNpcQuestLoop: true,
      );
      addTearDown(campaignB.dispose);
      expect(campaignB.chapterIndex, 4);
      expect(campaignB.questPhase, ChapterQuestPhase.inProgress);
      expect(
        campaignB.earnedBadges,
        containsAll(['ch1_it_lan', 'ch2_ios_cfg']),
      );
      expect(campaignB.completedSideQuests, contains('sq_bea_cables'));
      expect(campaignB.completedFieldLabs, contains('lab_rj45_crimper'));
      expect(campaignB.discoveredGhostClues, contains('clue_1'));
      expect(campaignB.currentMapFolder, 'rooms/btled_router_workshop');
      expect(campaignB.gateWelcomeShown, isTrue);
      expect(campaignB.tutorialCompleted, isTrue);
      expect(
        campaignB.isFolderUnlockedForEntry('rooms/btled_router_workshop'),
        isTrue,
      );

      // AuthService.signOut() safely clears active session without throwing
      await AuthService.instance.signOut();
      expect(PlayerDatabaseService.instance.activeUid, isNull);
      expect(NetTraceAppState.instance.saveSlots, isEmpty);
    },
  );

  test(
    'Sign-out isolates accounts and offline fallback loads local cache',
    () async {
      final cloud = _InMemoryCloudUserStore();
      PlayerDatabaseService.instance.configureForTesting(cloudStore: cloud);

      await PlayerDatabaseService.instance.loadForSignedInUser(
        uid: 'acc_1',
        provider: 'google',
        displayName: 'Alice',
      );
      expect(
        PlayerDatabaseService.instance.syncStatus.value,
        PlayerSyncStatus.cloudSynced,
      );
      NetTraceAppState.instance.saveScratchpad('Alice secret note');
      NetTraceAppState.instance.setProfile(fullName: 'Alice', nickname: 'ALICE');
      await PlayerDatabaseService.instance.syncCurrentState();

      // Sign out and sign in as acc_2: must not see Alice's note
      PlayerDatabaseService.instance.clearActiveSession();
      NetTraceAppState.instance.signOut();

      await PlayerDatabaseService.instance.loadForSignedInUser(
        uid: 'acc_2',
        provider: 'facebook',
        displayName: 'Bob',
      );
      expect(NetTraceAppState.instance.fullName, 'Bob');
      expect(NetTraceAppState.instance.nickname, 'GUEST');
      expect(NetTraceAppState.instance.scratchpadText, isEmpty);

      // Go offline and re-load acc_1 from SharedPreferences local cache
      PlayerDatabaseService.instance.clearActiveSession();
      NetTraceAppState.instance.signOut();
      cloud.simulateOffline = true;

      final ok = await PlayerDatabaseService.instance.loadForSignedInUser(
        uid: 'acc_1',
        provider: 'google',
      );
      expect(ok, isTrue);
      expect(
        PlayerDatabaseService.instance.syncStatus.value,
        PlayerSyncStatus.localOnly,
      );
      expect(NetTraceAppState.instance.nickname, 'ALICE');
      expect(NetTraceAppState.instance.scratchpadText, 'Alice secret note');

      cloud.simulateOffline = false;
      await PlayerDatabaseService.instance.syncCurrentState();
      expect(
        PlayerDatabaseService.instance.syncStatus.value,
        PlayerSyncStatus.cloudSynced,
      );
    },
  );

  test('Cloud restore failure without a local cache does not create a profile', () async {
    final cloud = _InMemoryCloudUserStore()..simulateOffline = true;
    final database = PlayerDatabaseService.instance
      ..configureForTesting(cloudStore: cloud);

    await expectLater(
      database.loadForSignedInUser(uid: 'returning-player'),
      throwsA(isA<ProfileRestoreException>()),
    );

    expect(NetTraceAppState.instance.nickname, 'GUEST');
    expect(database.syncStatus.value, PlayerSyncStatus.error);
    expect(cloud.docs, isEmpty);
  });

  test(
    'An offline deletion survives sync and the slot can be reused',
    () async {
      final cloud = _InMemoryCloudUserStore();
      final database = PlayerDatabaseService.instance;
      final app = NetTraceAppState.instance;
      final campaign = OroquietaCampaignController();
      addTearDown(campaign.dispose);
      database.configureForTesting(cloudStore: cloud);

      await database.loadForSignedInUser(uid: 'player', displayName: 'Student');
      campaign.saveProgress(2);
      await database.syncCurrentState();
      final oldSave = app.saveSlots[2]!;

      cloud.simulateOffline = true;
      app.saveScratchpad('Check the switch port.');
      app.deleteSaveSlot(2);
      await database.syncCurrentState();
      expect(
        (cloud.docs['player']!['saveSlots'] as Map)['2']['deleted'],
        isNull,
      );

      database.clearActiveSession();
      app.signOut();
      cloud.simulateOffline = false;
      await database.loadForSignedInUser(uid: 'player');
      expect(app.saveSlots, isEmpty);
      expect(app.scratchpadText, 'Check the switch port.');
      expect(
        (cloud.docs['player']!['saveSlots'] as Map)['2']['deleted'],
        isTrue,
      );

      app.writeSaveSlot(oldSave);
      await database.syncCurrentState();
      expect(app.saveSlots[2]!.updatedAtMs, greaterThan(oldSave.updatedAtMs));

      database.clearActiveSession();
      app.signOut();
      SharedPreferences.setMockInitialValues({});
      await database.loadForSignedInUser(uid: 'player');
      expect(app.saveSlots[2], isNotNull);
    },
  );

  test('Backup export/restore validates JSON and logs activity', () async {
    SharedPreferences.setMockInitialValues({});
    final cloud = _InMemoryCloudUserStore();
    final database = PlayerDatabaseService.instance
      ..configureForTesting(cloudStore: cloud);
    addTearDown(database.resetForTesting);

    final app = NetTraceAppState.instance..signOut();
    app.setProfile(fullName: 'Net Ace', nickname: 'NetAce');
    final campaign = OroquietaCampaignController()..chapterIndex = 3;
    addTearDown(campaign.dispose);
    campaign.saveProgress(2);

    final backupJson = database.exportBackupJson();
    expect(backupJson, contains('"nettraceBackup":1'));

    // Reject invalid JSON payloads cleanly without throwing.
    expect(await database.restoreBackupJson('{bad json'), isNotNull);
    expect(
      await database.restoreBackupJson('{"nettraceBackup":99}'),
      isNotNull,
    );

    // Clear state and restore from valid backup.
    app.signOut();
    app.setProfile(fullName: 'Reset User', nickname: 'ResetUser');
    expect(app.saveSlots[2], isNull);

    final restoreError = await database.restoreBackupJson(backupJson);
    expect(restoreError, isNull);
    expect(app.nickname, 'NetAce');
    expect(app.saveSlots[2]?.chapterIndex, 3);
  });

  test(
    'Terms acceptance, audit logs, notifications, and sandbox topology sync to cloud',
    () async {
      SharedPreferences.setMockInitialValues({});
      final cloud = _InMemoryCloudUserStore();
      final database = PlayerDatabaseService.instance
        ..configureForTesting(cloudStore: cloud);
      addTearDown(database.resetForTesting);

      final app = NetTraceAppState.instance..signOut();
      final activity = ActivityLogService.instance..clearInMemory();

      await database.loadForSignedInUser(uid: 'sync-extra-user', displayName: 'Tester');

      app.recordTermsAccepted();
      app.setSandboxTopologyJson({
        'devices': [
          {'id': 'custom_pc', 'name': 'CustomPC'},
        ],
        'links': <Map<String, dynamic>>[],
      });
      activity.recordAudit(
        action: 'SYNC_TEST',
        actor: 'Tester',
        target: 'classroom',
        details: 'Synced audit entry',
      );
      activity.pushNotification(
        title: 'Sync Notice',
        body: 'Cloud notification body',
      );

      await database.syncCurrentState();

      final cloudDoc = cloud.docs['sync-extra-user']!;
      expect(cloudDoc['termsAcceptedAtMs'], isNotNull);
      expect(cloudDoc['termsVersion'], isNotNull);
      expect(cloudDoc['sandboxTopology'], isA<Map>());
      expect(cloudDoc['auditLogs'], isA<List>());
      expect(cloudDoc['notifications'], isA<List>());
      expect(cloudDoc['readNotificationIds'], isA<List>());

      // Clear local state and prefs, then reload from cloud.
      database.clearActiveSession();
      app.signOut();
      activity.clearInMemory();
      SharedPreferences.setMockInitialValues({});

      await database.loadForSignedInUser(uid: 'sync-extra-user');

      expect(app.hasAcceptedTerms, isTrue);
      expect(app.termsAcceptedAtMs, cloudDoc['termsAcceptedAtMs']);
      expect(
        (app.sandboxTopologyJson?['devices'] as List).first['id'],
        'custom_pc',
      );
      expect(
        activity.auditLogs.any((e) => e.details == 'Synced audit entry'),
        isTrue,
      );
      expect(
        activity.notifications.any((n) => n.title == 'Sync Notice'),
        isTrue,
      );
    },
  );

  test(
    'Exact mid-chapter saveProgress syncs to Firebase cloud store and restores on fresh device',
    () async {
      SharedPreferences.setMockInitialValues({});
      final cloud = _InMemoryCloudUserStore();
      final database = PlayerDatabaseService.instance;
      database.resetForTesting();
      database.configureForTesting(cloudStore: cloud);
      final app = NetTraceAppState.instance;
      app.signOut();

      await database.loadForSignedInUser(
        uid: 'exact-progress-user',
        email: 'exact@oroquieta.edu.ph',
        provider: 'google',
      );
      app.setProfile(
        fullName: 'Exact Tester',
        nickname: 'EXACT',
        isGuest: false,
      );

      final ctrl = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(ctrl.dispose);
      ctrl.questPhase = ChapterQuestPhase.inProgress;
      ctrl.straightCables = 4;
      ctrl.powerOnBsitServer();
      ctrl.patchBsitLanCables();
      ctrl.saveProgress(2);

      // Flush pending async cloud sync triggered by writeSaveSlot.
      await database.syncCurrentState();

      final cloudDoc = cloud.docs['exact-progress-user']!;
      final cloudSlot =
          (cloudDoc['saveSlots'] as Map)['2'] as Map<String, dynamic>;
      expect(cloudSlot['topologyJson'], isA<Map>());
      expect(cloudSlot['practiceTopologyJson'], isA<Map>());

      // Simulate signing in on a fresh device (wipe local memory + prefs).
      database.clearActiveSession();
      app.signOut();
      SharedPreferences.setMockInitialValues({});

      await database.loadForSignedInUser(uid: 'exact-progress-user');
      final restoredSlot = app.saveSlots[2]!;
      final restored = OroquietaCampaignController(
        initialSave: restoredSlot,
        enforceNpcQuestLoop: true,
      );
      addTearDown(restored.dispose);

      final steps = restored.currentChapterSteps();
      expect(restored.chapterIndex, 0);
      expect(steps[0].completed, isTrue);
      expect(steps[1].completed, isTrue);
      expect(steps[2].completed, isFalse);
      expect(
        restored.topology.getDevice(restored.bsitServerId)!.poweredOn,
        isTrue,
      );
    },
  );

  testWidgets(
    'LeaderboardService, SandboxPresetsService, and StudyNotesService work end-to-end',
    (tester) async {
      final lbStore = _InMemoryLeaderboardStore();
      LeaderboardService.instance.configureForTesting(store: lbStore);
      addTearDown(LeaderboardService.instance.resetForTesting);

      final presetStore = _InMemoryPresetsStore();
      SandboxPresetsService.instance.configureForTesting(store: presetStore);
      addTearDown(SandboxPresetsService.instance.resetForTesting);

      final notesStore = _InMemoryStudyNotesStore();
      StudyNotesService.instance.configureForTesting(store: notesStore);
      addTearDown(StudyNotesService.instance.resetForTesting);

      // 1. Leaderboard syncs safe profile metrics and ranks descending
      final cloud = _InMemoryCloudUserStore();
      PlayerDatabaseService.instance.configureForTesting(cloudStore: cloud);
      await PlayerDatabaseService.instance.loadForSignedInUser(
        uid: 'lb_u1',
        provider: 'google',
      );
      NetTraceAppState.instance.setProfile(
        fullName: 'Rank One',
        nickname: 'ALPHA',
        isGuest: false,
      );
      NetTraceAppState.instance.writeSaveSlot(
        const CampaignSaveSlot(
          slotId: 1,
          chapterIndex: 9,
          chapterTitle: 'CH.10',
          buildingName: 'IT',
          playerCol: 10,
          playerRow: 10,
          hasSpareRouter: false,
          straightCables: 2,
          crossCables: 1,
          hasConsoleCable: true,
          savedAtLabel: 'Now',
          earnedBadges: {'b1', 'b2'},
          completedFieldLabs: {'f1'},
        ),
      );
      await LeaderboardService.instance.syncFromAppState('lb_u1');
      final ranked = await LeaderboardService.instance.fetchTop();
      expect(ranked.length, 1);
      expect(ranked.first.nickname, 'ALPHA');
      expect(ranked.first.score, 9 * 100 + 2 * 30 + 20);

      // 2. SandboxPresetsService saves, lists, and deletes named presets
      final savedPreset = await SandboxPresetsService.instance.savePreset(
        name: 'OSPF Triangle',
        uid: 'lb_u1',
        topology: {
          'devices': [
            {'id': 'r1'},
            {'id': 'r2'},
            {'id': 'r3'},
          ],
          'links': [
            {'id': 'l1'},
            {'id': 'l2'},
          ],
        },
      );
      expect(savedPreset.deviceCount, 3);
      expect(savedPreset.linkCount, 2);
      final listed = await SandboxPresetsService.instance.listPresets(
        uid: 'lb_u1',
      );
      expect(listed.length, 1);
      expect(listed.first.name, 'OSPF Triangle');
      await SandboxPresetsService.instance.deletePreset(
        presetId: savedPreset.id,
        uid: 'lb_u1',
      );
      expect(
        await SandboxPresetsService.instance.listPresets(uid: 'lb_u1'),
        isEmpty,
      );

      // 3. StudyNotesService publishes remote rows and merges into Study Notes dialog
      await StudyNotesService.instance.publishNote(
        topicKey: 'ios',
        title: 'Save config',
        rows: [
          ['write memory', 'Shortcut to save running-config to NVRAM'],
        ],
      );
      expect(StudyNotesService.instance.extraRowsForTopic('ios').length, 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () => showLeaderboardModal(context),
                    child: const Text('LB'),
                  ),
                  ElevatedButton(
                    onPressed: () => showNoteModal(context),
                    child: const Text('Notes'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('LB'));
      await tester.pumpAndSettle();
      expect(find.text('CAMPUS LEADERBOARD'), findsOneWidget);
      expect(find.text('ALPHA'), findsOneWidget);
      expect(find.text('980 PTS'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Search player...'),
        'NO_SUCH_PLAYER',
      );
      await tester.pumpAndSettle();
      expect(find.text('ALPHA'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextField, 'Search player...'),
        '',
      );
      await tester.pumpAndSettle();
      expect(find.text('ALPHA'), findsOneWidget);
      Navigator.of(tester.element(find.text('CAMPUS LEADERBOARD'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cisco IOS CLI'));
      await tester.pumpAndSettle();
      expect(find.text('write memory'), findsOneWidget);
    },
  );

  test(
    'Account role, age verification, reset progress, and delete account persist properly',
    () async {
      SharedPreferences.setMockInitialValues({});
      final cloud = _InMemoryCloudUserStore();
      final database = PlayerDatabaseService.instance
        ..configureForTesting(cloudStore: cloud);
      addTearDown(database.resetForTesting);

      final app = NetTraceAppState.instance..signOut();
      await database.loadForSignedInUser(
        uid: 'role-user',
        displayName: 'Prof Reyes',
      );
      app.recordTermsAccepted(version: '1.3', ageConfirmed14Plus: true);
      app.setProfile(
        fullName: 'Prof Reyes',
        nickname: 'PROF_R',
        accountRole: NetTraceAppState.roleInstructor,
        userAge: 29,
        ageConfirmed14Plus: true,
      );
      app.writeSaveSlot(
        const CampaignSaveSlot(
          slotId: 1,
          chapterIndex: 4,
          chapterTitle: 'VLANs',
          buildingName: 'BSIT Building',
          playerCol: 4.0,
          playerRow: 5.0,
          hasSpareRouter: false,
          straightCables: 2,
          crossCables: 1,
          hasConsoleCable: true,
          savedAtLabel: 'Just now',
          updatedAtMs: 12345,
        ),
      );
      app.unlockLesson(
        const UnlockedLessonNote(
          chapterNumber: 1,
          title: 'Intro',
          summary: 'CLI basics',
        ),
      );
      await database.syncCurrentState();

      final cloudDoc = cloud.docs['role-user']!;
      expect(cloudDoc['accountRole'], 'instructor');
      expect(cloudDoc['userAge'], 29);
      expect(cloudDoc['ageConfirmed14Plus'], isTrue);
      expect(cloudDoc['termsVersion'], '1.3');

      await database.resetAccountProgress();
      expect(app.saveSlots, isEmpty);
      expect(app.unlockedLessons, isEmpty);
      expect(app.fullName, 'Prof Reyes');
      expect(app.accountRole, 'instructor');
      expect(app.userAge, 29);

      await database.deleteCurrentAccountData();
      expect(cloud.docs.containsKey('role-user'), isFalse);
      expect(app.isGuest, isTrue);
      expect(database.activeUid, isNull);
    },
  );

  testWidgets(
    'Leaderboard hides admins and filters between Student and Instructor roles',
    (tester) async {
      final lbStore = _InMemoryLeaderboardStore();
      await lbStore.upsertEntry(
        const LeaderboardEntry(
          uid: 'stud_1',
          nickname: 'STUD_ACE',
          highestChapter: 5,
          badgeCount: 2,
          fieldLabsCompleted: 1,
          updatedAtMs: 1000,
          accountRole: NetTraceAppState.roleStudent,
        ),
      );
      await lbStore.upsertEntry(
        const LeaderboardEntry(
          uid: 'inst_1',
          nickname: 'PROF_MARCO',
          highestChapter: 8,
          badgeCount: 3,
          fieldLabsCompleted: 2,
          updatedAtMs: 2000,
          accountRole: NetTraceAppState.roleInstructor,
        ),
      );
      await lbStore.upsertEntry(
        const LeaderboardEntry(
          uid: 'admin_1',
          nickname: 'HIDDEN_ADMIN',
          highestChapter: 12,
          badgeCount: 10,
          fieldLabsCompleted: 10,
          updatedAtMs: 3000,
          accountRole: NetTraceAppState.roleInstructor,
          isAdmin: true,
        ),
      );

      LeaderboardService.instance.configureForTesting(store: lbStore);
      addTearDown(LeaderboardService.instance.resetForTesting);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showLeaderboardModal(context),
                child: const Text('OPEN LB'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN LB'));
      await tester.pumpAndSettle();

      // Admin is hidden, both student and instructor show under ALL
      expect(find.text('HIDDEN_ADMIN'), findsNothing);
      expect(find.text('STUD_ACE'), findsOneWidget);
      expect(find.text('PROF_MARCO'), findsOneWidget);

      // Filter to STUDENTS
      await tester.tap(find.byKey(const Key('leaderboard_role_student')));
      await tester.pumpAndSettle();
      expect(find.text('STUD_ACE'), findsOneWidget);
      expect(find.text('PROF_MARCO'), findsNothing);

      // Filter to INSTRUCTORS
      await tester.tap(find.byKey(const Key('leaderboard_role_instructor')));
      await tester.pumpAndSettle();
      expect(find.text('PROF_MARCO'), findsOneWidget);
      expect(find.text('STUD_ACE'), findsNothing);

      // Back to ALL
      await tester.tap(find.byKey(const Key('leaderboard_role_all')));
      await tester.pumpAndSettle();
      expect(find.text('STUD_ACE'), findsOneWidget);
      expect(find.text('PROF_MARCO'), findsOneWidget);
    },
  );
}

class _InMemoryLeaderboardStore implements LeaderboardStore {
  final Map<String, LeaderboardEntry> _entries = {};

  @override
  Future<List<LeaderboardEntry>> listTop({int limit = 25}) async =>
      _entries.values.toList();

  @override
  Future<void> upsertEntry(LeaderboardEntry entry) async {
    _entries[entry.uid] = entry;
  }

  @override
  Future<void> deleteEntry(String uid) async {
    _entries.remove(uid);
  }
}

class _InMemoryPresetsStore implements SandboxPresetsStore {
  final Map<String, List<SandboxPreset>> _byUid = {};

  @override
  Future<void> deletePreset(String uid, String presetId) async {
    _byUid[uid]?.removeWhere((p) => p.id == presetId);
  }

  @override
  Future<List<SandboxPreset>> listPresets(String uid) async =>
      List.from(_byUid[uid] ?? const []);

  @override
  Future<void> savePreset(String uid, SandboxPreset preset) async {
    final list = _byUid.putIfAbsent(uid, () => []);
    list.removeWhere((p) => p.id == preset.id);
    list.insert(0, preset);
  }
}

class _InMemoryStudyNotesStore implements StudyNotesStore {
  final List<RemoteStudyNote> _notes = [];

  @override
  Future<void> deleteNote(String id) async {
    _notes.removeWhere((n) => n.id == id);
  }

  @override
  Future<List<RemoteStudyNote>> listNotes() async => List.from(_notes);

  @override
  Future<void> saveNote(RemoteStudyNote note) async {
    _notes.removeWhere((n) => n.id == note.id);
    _notes.insert(0, note);
  }
}
