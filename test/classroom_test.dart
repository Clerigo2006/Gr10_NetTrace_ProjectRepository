import 'package:flame/game.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/isometric_campus_screen.dart';
import 'package:nettrace_development/flame/campus_bulletin.dart';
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
  List<int> answerKey = [];
  TaskAttempt? playerAttempt;
  final List<ClassroomMember> studentMembers = [];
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
  Future<List<ClassroomTask>> tasks(String code) async => [?publication];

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
    );
    answerKey = List.of(answers);
  }

  @override
  Future<TaskAttempt?> attempt(String code, String taskId) async =>
      playerAttempt;

  @override
  Future<void> acceptTask(String code, String taskId) async {
    playerAttempt ??= const TaskAttempt('student123', 'Student', null);
  }

  @override
  Future<void> submitTask(String code, String taskId, List<int> answers) async {
    final existing = playerAttempt!;
    playerAttempt = TaskAttempt(
      existing.playerId,
      existing.nickname,
      List.of(answers),
    );
  }

  @override
  Future<TaskResults> results(String code, String taskId) async =>
      TaskResults(answerKey, [?playerAttempt]);
}

void main() {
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
}
