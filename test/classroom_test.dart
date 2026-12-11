import 'package:flame/game.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/isometric_campus_screen.dart';
import 'package:nettrace_development/flame/campus_bulletin.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/flame/oroquieta_flame_game.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/classroom/classroom_repository.dart';
import 'package:nettrace_development/classroom/classroom_screen.dart';

class _ClassroomStore implements ClassroomRepository {
  static const code = 'A12B34C56D78';
  static const taskId = 'task';
  Classroom? room;
  bool joined = false;
  ClassroomTask? publication;
  final List<ClassroomTask> postedTasks = [];
  List<int> answerKey = [];
  TaskAttempt? playerAttempt;
  final Map<String, TaskAttempt> attempts = {};
  final Map<String, List<int>> answerKeys = {};
  final List<ClassroomMember> studentMembers = [];
  final List<ClassroomAnnouncement> postedAnnouncements = [];
  Object? failure;

  @override
  bool get signedIn => true;

  @override
  Future<Classroom?> activeClassroom({required bool instructor}) async =>
      instructor || joined ? room : null;

  @override
  Future<Classroom> createClassroom(String name) async {
    if (failure != null) throw failure!;
    return room = Classroom(code, name);
  }

  @override
  Future<Classroom> joinClassroom(String classCode) async {
    if (classCode != code || room == null) {
      throw StateError('Classroom missing');
    }
    joined = true;
    return room!;
  }

  @override
  Future<List<ClassroomMember>> members(String code) async =>
      List.of(studentMembers);

  @override
  Future<void> removeMember(String code, String uid) async {
    studentMembers.removeWhere((member) => member.uid == uid);
  }

  @override
  Future<void> leaveClassroom(String code) async {
    joined = false;
  }

  @override
  Future<List<ClassroomTask>> tasks(String code) async =>
      postedTasks.isNotEmpty ? List.of(postedTasks) : [?publication];

  @override
  Future<void> publishTask(
    String code,
    ClassroomTask task,
    List<int> answers,
  ) async {
    publication = ClassroomTask(
      taskId,
      task.title,
      task.instructions,
      task.questions,
      kind: task.kind,
      targetNpcId: task.targetNpcId,
    );
    postedTasks.add(publication!);
    answerKey = List.of(answers);
    answerKeys[taskId] = List.of(answers);
  }

  @override
  Future<List<int>> taskAnswerKey(String code, String taskId) async =>
      List.of(answerKeys[taskId] ?? answerKey);

  @override
  Future<void> updateTask(
    String code,
    ClassroomTask task,
    List<int> answers,
  ) async {
    final index = postedTasks.indexWhere((item) => item.id == task.id);
    if (index != -1) {
      postedTasks[index] = task;
    }
    if (publication?.id == task.id) {
      publication = task;
    }
    answerKeys[task.id] = List.of(answers);
    if (task.id == taskId) {
      answerKey = List.of(answers);
    }
  }

  @override
  Future<void> deleteTask(String code, String taskId) async {
    postedTasks.removeWhere((item) => item.id == taskId);
    if (publication?.id == taskId) {
      publication = null;
    }
    attempts.remove(taskId);
    answerKeys.remove(taskId);
    if (taskId == _ClassroomStore.taskId) {
      playerAttempt = null;
      answerKey = const [];
    }
  }

  @override
  Future<TaskAttempt?> attempt(String code, String taskId) async =>
      attempts[taskId] ??
      (taskId == _ClassroomStore.taskId ? playerAttempt : null);

  @override
  Future<void> acceptTask(String code, String taskId) async {
    final attempt = attempts.putIfAbsent(
      taskId,
      () => const TaskAttempt('student123', 'Student', null),
    );
    if (taskId == _ClassroomStore.taskId) playerAttempt ??= attempt;
  }

  @override
  Future<void> submitTask(
    String code,
    String taskId,
    List<int> answers, {
    Map<String, dynamic>? topologySnapshot,
  }) async {
    final existing = attempts[taskId] ?? playerAttempt!;
    final submitted = TaskAttempt(
      existing.playerId,
      existing.nickname,
      List.of(answers),
      topologySnapshot: topologySnapshot,
    );
    attempts[taskId] = submitted;
    if (taskId == _ClassroomStore.taskId) playerAttempt = submitted;
  }

  @override
  Future<void> gradeAttempt(
    String code,
    String taskId,
    String studentUid, {
    required int score,
    String? feedback,
  }) async {
    final existing = attempts[taskId] ?? playerAttempt;
    if (existing == null || existing.playerId != studentUid) return;
    final graded = TaskAttempt(
      existing.playerId,
      existing.nickname,
      existing.answers,
      instructorScore: score,
      instructorFeedback: feedback,
      gradedAtMs: DateTime.now().millisecondsSinceEpoch,
      topologySnapshot: existing.topologySnapshot,
    );
    attempts[taskId] = graded;
    if (taskId == _ClassroomStore.taskId) playerAttempt = graded;
  }

  @override
  Future<TaskResults> results(String code, String taskId) async => TaskResults(
    answerKeys[taskId] ?? answerKey,
    [?attempts[taskId] ?? playerAttempt],
  );

  @override
  Future<List<AuditLogEntry>> auditLogs(String code) async =>
      ActivityLogService.instance.auditLogs;

  @override
  Future<List<ClassroomAnnouncement>> announcements(String code) async =>
      List.of(postedAnnouncements);

  @override
  Future<void> postAnnouncement(
    String code, {
    required String title,
    required String message,
  }) async {
    postedAnnouncements.insert(
      0,
      ClassroomAnnouncement(
        id: 'ann_${postedAnnouncements.length + 1}',
        title: title,
        message: message,
        authorUid: 'instructor',
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  @override
  Future<void> deleteAnnouncement(String code, String announcementId) async {
    postedAnnouncements.removeWhere((a) => a.id == announcementId);
  }
}

void main() {
  setUp(() {
    NetTraceAppState.instance.setProfile(
      fullName: 'Classroom Instructor',
      nickname: 'PROF',
      accountRole: NetTraceAppState.roleInstructor,
      userAge: 30,
    );
  });

  tearDown(() {
    NetTraceAppState.instance.signOut();
  });

  testWidgets(
    'Classroom action errors explain network failures and allow retry',
    (tester) async {
      tester.view.physicalSize = const Size(900, 450);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = _ClassroomStore()
        ..failure = FirebaseException(plugin: 'test', code: 'unavailable');

      await tester.pumpWidget(
        MaterialApp(home: InstructorScreen(repository: store)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create classroom'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Classroom name',
        ),
        'Networking 1',
      );
      await tester.tap(find.text('Create').last);
      await tester.pumpAndSettle();

      expect(
        find.text('Network connection lost. Check your connection and retry.'),
        findsOneWidget,
      );

      store.failure = null;
      await tester.tap(find.text('Create').last);
      await tester.pumpAndSettle();
      expect(find.textContaining(_ClassroomStore.code), findsOneWidget);
    },
  );

  testWidgets('Instructor can revoke a student membership', (tester) async {
    tester.view.physicalSize = const Size(900, 450);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _ClassroomStore()
      ..room = const Classroom(_ClassroomStore.code, 'Networking 1')
      ..studentMembers.add(
        const ClassroomMember(uid: 'student-123456', nickname: 'Net Student'),
      );

    await tester.pumpWidget(
      MaterialApp(home: InstructorScreen(repository: store)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage access'));
    await tester.pumpAndSettle();
    expect(find.text('Net Student'), findsOneWidget);

    await tester.tap(find.text('Remove').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove').last);
    await tester.pumpAndSettle();

    expect(store.studentMembers, isEmpty);
    expect(find.text('No students have joined yet.'), findsOneWidget);
  });

  testWidgets('Student can leave a classroom from the campus bulletin', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _ClassroomStore()
      ..room = const Classroom(_ClassroomStore.code, 'Networking 1')
      ..joined = true;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showCampusBulletin(context, repository: store),
              child: const Text('Open bulletin'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open bulletin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave classroom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave').last);
    await tester.pumpAndSettle();

    expect(store.joined, isFalse);
    expect(
      find.text('Enter the code from your instructor to see your tasks.'),
      findsOneWidget,
    );
  });

  testWidgets('Instructor publishes a task that a player accepts and submits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 450);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _ClassroomStore();

    Future<void> tap(String label) async {
      final item = find.text(label).last;
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    Future<void> enter(String label, String value) async {
      final field = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      MaterialApp(home: InstructorScreen(repository: store)),
    );
    await tester.pumpAndSettle();
    await tap('Create classroom');
    await enter('Classroom name', 'Networking 1');
    await tap('Create');
    expect(find.textContaining(_ClassroomStore.code), findsOneWidget);
    await tap('New task');
    await enter('Task title', 'Port check');
    await enter('Instructions (optional)', 'Use the network diagram.');
    await enter('Question 1', 'Select the device that connects networks.');
    await enter('Option 1', 'Printer');
    await enter('Option 2', 'Router');
    await enter('Option 3', 'Keyboard');
    await enter('Option 4', 'Monitor');
    final answerSelector = find.byType(DropdownButton<int>);
    await tester.ensureVisible(answerSelector);
    await tester.tap(answerSelector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Option 2').hitTestable().last);
    await tester.pumpAndSettle();
    await tap('Publish task');
    expect(find.text('Port check'), findsOneWidget);
    expect(store.answerKey, [1]);

    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('player'),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showCampusBulletin(context, repository: store),
              child: const Text('Open bulletin'),
            ),
          ),
        ),
      ),
    );
    await tap('Open bulletin');
    await tap('Join with class code');
    await enter('Class code', _ClassroomStore.code.toLowerCase());
    await tap('Join');
    await tap('Open task');
    expect(find.text('Use the network diagram.'), findsOneWidget);
    await tap('Accept task');
    expect(store.playerAttempt!.answers, isNull);
    expect(find.text('Select correct option'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Submit answers'),
          )
          .onPressed,
      isNull,
    );
    await tap('Router');
    await tap('Submit answers');
    expect(find.textContaining('Submitted.'), findsOneWidget);
    expect(store.playerAttempt!.answers, [1]);

    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('teacher'),
        home: InstructorScreen(repository: store),
      ),
    );
    await tester.pumpAndSettle();
    await tap('View scores');
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('1 / 1'), findsOneWidget);
  });

  testWidgets('Player can accept multiple tasks from the bulletin', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _ClassroomStore()
      ..room = const Classroom(_ClassroomStore.code, 'Networking 1')
      ..joined = true
      ..postedTasks.addAll([
        const ClassroomTask('task-a', 'Addressing review', '', [
          TaskQuestion('Which device routes traffic?', [
            'Switch',
            'Router',
            'Printer',
            'Hub',
          ]),
        ]),
        const ClassroomTask('task-b', 'Cable review', '', [
          TaskQuestion('Which cable connects unlike devices?', [
            'Straight-through',
            'Crossover',
            'Console',
            'Fiber patch',
          ]),
        ]),
      ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showCampusBulletin(context, repository: store),
              child: const Text('Open bulletin'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open bulletin'));
    await tester.pumpAndSettle();

    for (final title in ['Addressing review', 'Cable review']) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept task'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close').last);
      await tester.pumpAndSettle();
    }

    expect(store.attempts.keys, containsAll(['task-a', 'task-b']));
    expect(find.text('Posted · 2    Active · 2'), findsOneWidget);
    expect(find.text('Accepted'), findsNWidgets(2));
  });

  testWidgets('Instructor can publish an NPC assignment', (tester) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _ClassroomStore();

    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label).last);
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    Future<void> enter(String label, String value) async {
      final field = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      MaterialApp(home: InstructorScreen(repository: store)),
    );
    await tester.pumpAndSettle();
    await tap('Create classroom');
    await enter('Classroom name', 'Networking 1');
    await tap('Create');
    await tap('New task');

    await tester.tap(find.byType(DropdownButtonFormField<ClassroomTaskKind>));
    await tester.pumpAndSettle();
    await tap('Talk to an NPC');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tap('Engr. Marco Dela Cruz');
    await enter('Task title', 'Router check');
    await enter('Task directions', 'Ask Marco about router commands.');
    await enter('Question 1', 'Which command shows routes?');
    await enter('Option 1', 'show ip route');
    await enter('Option 2', 'show vlan');
    await enter('Option 3', 'show version');
    await enter('Option 4', 'show interfaces');
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tap('Option 1');
    await tap('Publish task');

    expect(store.publication?.kind, ClassroomTaskKind.npcMission);
    expect(store.publication?.targetNpcId, 'marco');
    expect(store.publication?.instructions, 'Ask Marco about router commands.');
  });

  testWidgets('Instructor can publish a Cisco-style lab', (tester) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _ClassroomStore();

    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label).last);
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    Future<void> enter(String label, String value) async {
      final field = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      MaterialApp(home: InstructorScreen(repository: store)),
    );
    await tester.pumpAndSettle();
    await tap('Create classroom');
    await enter('Classroom name', 'Networking 1');
    await tap('Create');
    await tap('New task');

    await tester.tap(find.byType(DropdownButtonFormField<ClassroomTaskKind>));
    await tester.pumpAndSettle();
    await tap('Cisco-style lab');
    await enter('Task title', 'Configure router access');
    await enter(
      'Cisco lab instructions',
      'Set the hostname and secure console access.',
    );
    await enter('Checkpoint 1', 'Which command sets the hostname?');
    await enter('Option 1', 'hostname R1');
    await enter('Option 2', 'enable secret');
    await enter('Option 3', 'service password-encryption');
    await enter('Option 4', 'banner motd');
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tap('Option 1');
    await tap('Publish task');

    expect(store.publication?.kind, ClassroomTaskKind.ciscoLab);
    expect(
      store.publication?.instructions,
      'Set the hostname and secure console access.',
    );
  });

  testWidgets('Talking to an assigned NPC opens its accepted task', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _ClassroomStore()
      ..room = const Classroom(_ClassroomStore.code, 'Networking 1')
      ..joined = true
      ..postedTasks.addAll([
        const ClassroomTask(
          'marco-task',
          'Router check',
          'Ask Marco about the router.',
          [
            TaskQuestion('Which command shows the routing table?', [
              'show ip route',
              'show vlan',
              'show interfaces',
              'show version',
            ]),
          ],
          kind: ClassroomTaskKind.npcMission,
          targetNpcId: 'marco',
        ),
        const ClassroomTask(
          'bea-task',
          'Help-desk check',
          '',
          [
            TaskQuestion('Question', ['A', 'B', 'C', 'D']),
          ],
          kind: ClassroomTaskKind.npcMission,
          targetNpcId: 'bea',
        ),
      ])
      ..attempts['marco-task'] = const TaskAttempt(
        'student123',
        'Student',
        null,
      );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showNpcTaskQuestions(
                context: context,
                npcId: 'marco',
                repository: store,
              ),
              child: const Text('Talk to Marco'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Talk to Marco'));
    await tester.pumpAndSettle();

    expect(find.text('Router check'), findsOneWidget);
    final question = find.text('1. Which command shows the routing table?');
    final dialogScroll = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(question, 200, scrollable: dialogScroll);
    expect(question, findsOneWidget);
    expect(find.text('Help-desk check'), findsNothing);
    final answer = find.widgetWithText(RadioListTile<int>, 'show ip route');
    await tester.scrollUntilVisible(answer, 200, scrollable: dialogScroll);
    await tester.tap(answer);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Submit answers'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Submit answers'));
    await tester.pumpAndSettle();
    expect(store.attempts['marco-task']?.answers, [0]);
  });

  test('Tasks without a format retain the legacy quiz behavior', () {
    expect(ClassroomTaskKind.fromValue(null), ClassroomTaskKind.quiz);
  });

  testWidgets('Campus bulletin stands on grass and opens from the sidewalk', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(806, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (col, row) = OroquietaCampaignController.bulletinPosition;
    final save = CampaignSaveSlot(
      slotId: 1,
      chapterIndex: 0,
      chapterTitle: 'First Light',
      buildingName: 'Campus',
      playerCol: col + 1.5,
      playerRow: row,
      hasSpareRouter: false,
      straightCables: 0,
      crossCables: 0,
      hasConsoleCable: false,
      savedAtLabel: '',
      questPhaseName: 'awaitingAccept',
    );
    late final OroquietaFlameGame game;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(home: IsometricCampusScreen(initialSave: save)),
      );
      game = tester
          .widget<GameWidget<OroquietaFlameGame>>(
            find.byType(GameWidget<OroquietaFlameGame>),
          )
          .game!;
      for (var frame = 0; frame < 500; frame++) {
        if (game.controller.nearestContextAction?.kind ==
            ContextActionKind.openBulletin) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump(const Duration(milliseconds: 16));
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final map = game.world.children.whereType<IsoMapComponent>().single;
    expect(map.children.whereType<CampusBulletin>(), hasLength(1));
    expect(map.blocked(col, row), isTrue);
    final tiles = map.data['tilemap'];
    int terrain(double x, double y) =>
        tiles['data'][y.floor() * (tiles['w'] as int) + x.floor()] as int;
    expect(terrain(col, row), isIn([0, 1, 2, 29])); // Campus grass variants.
    expect(terrain(col + 1.5, row), 8); // West sidewalk.
    expect(map.blocked(col + 1.5, row), isFalse);
    expect(map.blocked(59.5, 50.5), isFalse); // Former crosswalk location.
    await tester.tap(find.text('OPEN CAMPUS BULLETIN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Campus Bulletin'), findsOneWidget);
    expect(game.inputLocked, isTrue);
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(game.inputLocked, isFalse);

    Future<void> switchMap(String folder, double x, double y) async {
      game.controller.transitionToMap(
        targetFolder: folder,
        spawnGx: x,
        spawnGy: y,
      );
      await tester.runAsync(() async {
        for (var frame = 0; frame < 300; frame++) {
          await Future<void>.delayed(const Duration(milliseconds: 16));
          await tester.pump(const Duration(milliseconds: 16));
          if (game.world.children.whereType<IsoMapComponent>().any(
            (map) => map.folder == folder && map.isLoadedMap,
          )) {
            return;
          }
        }
      });
      expect(
        game.world.children.whereType<IsoMapComponent>().single.folder,
        folder,
      );
      expect(tester.takeException(), isNull);
    }

    await switchMap('rooms/it_hall_1f', 13, 9.6);
    await switchMap('campus', 59.5, 70);
    expect(find.text('OPEN CAMPUS BULLETIN'), findsNothing);
  });

  testWidgets('Instructor can edit and delete an existing task', (
    tester,
  ) async {
    final store = _ClassroomStore()
      ..room = const Classroom(_ClassroomStore.code, 'BSIT 1A')
      ..postedTasks.add(
        const ClassroomTask(
          'task-edit-1',
          'Subnetting Drill',
          'Answer before Friday.',
          [
            TaskQuestion('What is /24?', [
              '255.255.255.0',
              '255.255.0.0',
              '255.0.0.0',
              '255.255.255.128',
            ]),
          ],
        ),
      )
      ..answerKeys['task-edit-1'] = [0];

    await tester.pumpWidget(MaterialApp(home: InstructorScreen(repository: store)));
    await tester.pumpAndSettle();

    expect(find.text('Subnetting Drill'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit task'));
    await tester.pumpAndSettle();

    expect(find.text('Edit task'), findsOneWidget);
    final titleField = find.byWidgetPredicate(
      (widget) =>
          widget is TextFormField && widget.initialValue == 'Subnetting Drill',
    );
    await tester.enterText(titleField, 'Subnetting Drill v2');
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Subnetting Drill v2'), findsOneWidget);
    expect(store.postedTasks.single.title, 'Subnetting Drill v2');

    await tester.tap(find.byTooltip('Delete task'));
    await tester.pumpAndSettle();
    expect(find.text('Delete task?'), findsOneWidget);

    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(store.postedTasks, isEmpty);
    expect(find.text('No tasks posted.'), findsOneWidget);
  });

  testWidgets('Instructor Mode supports task search, duplicate check, and reports', (
    tester,
  ) async {
    final store = _ClassroomStore()
      ..room = const Classroom(_ClassroomStore.code, 'BSIT 1A')
      ..postedTasks.addAll([
        const ClassroomTask(
          'task-1',
          'VLAN Trunking',
          'Configure 802.1Q.',
          [
            TaskQuestion('Which tag is native?', [
              'VLAN 1',
              'VLAN 10',
              'VLAN 20',
              'VLAN 99',
            ]),
          ],
        ),
        const ClassroomTask(
          'task-2',
          'OSPF Area 0',
          'Verify neighbor adjacency.',
          [
            TaskQuestion('What is backbone area?', [
              'Area 0',
              'Area 1',
              'Area 2',
              'Area 51',
            ]),
          ],
        ),
      ])
      ..answerKeys['task-1'] = [0]
      ..answerKeys['task-2'] = [0];

    await tester.pumpWidget(MaterialApp(home: InstructorScreen(repository: store)));
    await tester.pumpAndSettle();

    expect(find.text('VLAN Trunking'), findsOneWidget);
    expect(find.text('OSPF Area 0'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search tasks'),
      'OSPF',
    );
    await tester.pumpAndSettle();
    expect(find.text('OSPF Area 0'), findsOneWidget);
    expect(find.text('VLAN Trunking'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'Search tasks'), '');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Classroom Report'), findsOneWidget);
    expect(find.text('Copy CSV'), findsOneWidget);
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Task title'),
      'VLAN Trunking',
    );
    await tester.ensureVisible(find.text('Publish task'));
    await tester.tap(find.text('Publish task'));
    await tester.pumpAndSettle();
    expect(
      find.text('A task with this title already exists in this classroom.'),
      findsOneWidget,
    );
  });

  testWidgets('Classroom supports deadlines, lab proof, and instructor grading', (
    tester,
  ) async {
    NetTraceAppState.instance.setSandboxTopologyJson({
      'devices': [
        {'id': 'r1', 'type': 'router'},
        {'id': 's1', 'type': 'switch'},
      ],
      'links': [
        {'id': 'l1', 'a': 'r1', 'b': 's1'},
      ],
    });
    addTearDown(() => NetTraceAppState.instance.setSandboxTopologyJson(null));

    final pastDueTask = ClassroomTask(
      'task-expired',
      'Expired Lab',
      'No late submissions.',
      const [
        TaskQuestion('Subnet mask for /24?', ['255.255.255.0', '/16', '/8', '/32']),
      ],
      dueAtMs: DateTime.now().subtract(const Duration(minutes: 5)).millisecondsSinceEpoch,
    );
    expect(pastDueTask.isPastDue, isTrue);
    expect(pastDueTask.canAcceptSubmissions, isFalse);

    final store = _ClassroomStore()
      ..room = const Classroom(_ClassroomStore.code, 'BSIT 1A')
      ..joined = true
      ..publication = const ClassroomTask(
        _ClassroomStore.taskId,
        'Cisco Lab Proof',
        'Wire R1 to S1.',
        [
          TaskQuestion('Which command saves NVRAM?', [
            'copy run start',
            'reload',
            'erase startup',
            'no shut',
          ]),
        ],
        kind: ClassroomTaskKind.ciscoLab,
      )
      ..answerKey = [0];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showCampusBulletin(context, repository: store),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cisco Lab Proof'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept task'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Attach Sandbox topology proof (2 devices, 1 links)'), findsOneWidget);

    await tester.tap(find.text('copy run start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit answers'));
    await tester.pumpAndSettle();

    expect(store.playerAttempt?.topologySnapshot, isNotNull);
    expect((store.playerAttempt!.topologySnapshot!['devices'] as List).length, 2);

    await store.gradeAttempt(
      _ClassroomStore.code,
      _ClassroomStore.taskId,
      'student123',
      score: 1,
      feedback: 'Clean VLAN wiring!',
    );
    expect(store.playerAttempt?.isGraded, isTrue);
    expect(store.playerAttempt?.instructorScore, 1);
    expect(store.playerAttempt?.instructorFeedback, 'Clean VLAN wiring!');
  });

  testWidgets('Classroom shows instructor announcements to students', (
    tester,
  ) async {
    final store = _ClassroomStore()
      ..room = const Classroom(_ClassroomStore.code, 'BSIT 1A')
      ..joined = true;
    await store.postAnnouncement(
      _ClassroomStore.code,
      title: 'Lab Quiz Friday',
      message: 'Review VLAN trunking before 2 PM.',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showCampusBulletin(context, repository: store),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Lab Quiz Friday'), findsOneWidget);
    expect(find.text('Review VLAN trunking before 2 PM.'), findsOneWidget);
  });
}
