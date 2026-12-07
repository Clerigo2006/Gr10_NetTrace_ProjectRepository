import 'dart:convert';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/campus_tour.dart';
import 'package:nettrace_development/campaign/isometric_campus_screen.dart';
import 'package:nettrace_development/flame/campus_tour_trail.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/flame/oroquieta_flame_game.dart';
import 'package:nettrace_development/state/app_state.dart';

Future<IsoMapComponent> _loadMap(String folder) async {
  final data = jsonDecode(
    await rootBundle.loadString('assets/images/$folder/map.json'),
  ) as Map<String, dynamic>;
  List<double> coordinates(List raw) =>
      raw.cast<num>().map((n) => n.toDouble()).toList();
  final map = IsoMapComponent(folder)
    ..bounds = coordinates(data['bounds'] as List);
  for (final raw in data['collision'] as List) {
    map.solids.add(coordinates(raw as List));
  }
  for (final raw in data['doors'] as List) {
    final door = raw as Map<String, dynamic>;
    map.doors.add(
      IsoMapDoor(
        rect: coordinates(door['rect'] as List),
        toFolder: door['to'] as String?,
        label: door['label'] as String? ?? 'ENTER',
        spawnThere: coordinates(door['spawn_there'] as List? ?? const []),
      ),
    );
  }
  return map;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A player can hide and restore the guided route from Settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(806, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final save = CampaignSaveSlot.fromJson({
      'questPhaseName': 'awaitingAccept',
      'campusTourEnabled': true,
    });
    late OroquietaFlameGame game;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(home: IsometricCampusScreen(initialSave: save)),
      );
      game = tester
          .widget<GameWidget<OroquietaFlameGame>>(
            find.byType(GameWidget<OroquietaFlameGame>),
          )
          .game!;
      for (var i = 0; i < 500; i++) {
        final maps = game.world.children.whereType<IsoMapComponent>();
        if (maps.isNotEmpty &&
            maps.first.children.whereType<CampusTourTrail>().isNotEmpty) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(
        game.world.children
            .whereType<IsoMapComponent>()
            .single
            .children
            .whereType<CampusTourTrail>(),
        hasLength(1),
      );
    });
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(CampusTourStop.ping.prompt), findsOneWidget);
    for (final size in [const Size(806, 360), const Size(568, 320)]) {
      tester.view.physicalSize = size;
      await tester.pump();
      final objective = tester.getRect(find.byKey(const Key('hud_objective_pill')));
      for (final key in ['hud_field_guide_btn', 'hud_kit_toggle', 'hud_notes_btn', 'hud_menu_btn']) {
        final target = tester.getRect(find.byKey(Key(key)));
        expect(target.width, greaterThanOrEqualTo(48 - 1e-6));
        expect(target.height, greaterThanOrEqualTo(48 - 1e-6));
        expect(target.overlaps(objective), isFalse);
      }
    }
    tester.view.physicalSize = const Size(806, 360);
    await tester.pump();
    final map = game.world.children.whereType<IsoMapComponent>().single;
    final ping = map.npcSpawns.singleWhere((npc) => npc.spriteId == 'ping');
    final trail = map.children.whereType<CampusTourTrail>().single;
    expect(trail.navigationGoal, (ping.gx, ping.gy));

    await tester.tap(find.byKey(const Key('hud_menu_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('HIDE GUIDED ROUTE'), findsNothing);
    expect(game.paused, isTrue);

    await tester.tap(find.text('SETTINGS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('SHOW GUIDED ROUTE'), findsOneWidget);
    expect(game.paused, isTrue);
    var routeRow = find.ancestor(
      of: find.text('SHOW GUIDED ROUTE'),
      matching: find.byType(Row),
    );
    await tester.ensureVisible(routeRow);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.descendant(of: routeRow, matching: find.text('ON')));
    await tester.pump();
    expect(game.controller.campusTourEnabled, isFalse);
    await tester.ensureVisible(find.text('DONE'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('DONE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('PAUSED'), findsOneWidget);

    await tester.tap(find.text('RESUME'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(game.paused, isFalse);
    expect(find.text(CampusTourStop.ping.prompt), findsNothing);

    await tester.tap(find.byKey(const Key('hud_menu_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('SETTINGS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    routeRow = find.ancestor(
      of: find.text('SHOW GUIDED ROUTE'),
      matching: find.byType(Row),
    );
    await tester.ensureVisible(routeRow);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.descendant(of: routeRow, matching: find.text('OFF')));
    await tester.pump();
    expect(game.controller.campusTourEnabled, isTrue);
    await tester.ensureVisible(find.text('DONE'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('DONE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text(CampusTourStop.ping.prompt), findsOneWidget);
  });

  testWidgets('The BSIT entrance takes over after Marco leaves', (tester) async {
    tester.view.physicalSize = const Size(806, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => rootBundle.evict('assets/images/rooms/it_hall_1f/map.json'));
    final save = CampaignSaveSlot.fromJson({
      'questPhaseName': 'awaitingAccept',
      'campusTourEnabled': true,
      'campusTourPingMet': true,
      'playerCol': 77.5,
      'playerRow': 39.4,
    });
    final dialogue = find.byKey(const Key('dialogue_bubble_tap_area'));
    final enter = find.text('ENTER: BSIT BUILDING');

    Future<void> pumpUntil(bool Function() condition) async {
      await tester.runAsync(() async {
        for (var i = 0; i < 500 && !condition(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 16));
        }
      });
      expect(condition(), isTrue);
    }

    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(home: IsometricCampusScreen(initialSave: save)),
      );
    });
    final game = tester
        .widget<GameWidget<OroquietaFlameGame>>(
          find.byType(GameWidget<OroquietaFlameGame>),
        )
        .game!;
    await pumpUntil(() => dialogue.evaluate().isNotEmpty);
    expect(game.controller.questPhase, ChapterQuestPhase.inProgress);
    expect(game.controller.nearestContextAction?.npcId, 'marco');

    await tester.pump(const Duration(milliseconds: 400));
    final accept = find.text('On it! Checking Help Desk first.');
    if (accept.evaluate().isEmpty) {
      await tester.tap(dialogue);
      await tester.pump();
    }
    await tester.tap(accept);
    await tester.pump();
    for (final label in ['NEXT', 'CONTINUE']) {
      if (find.text(label).evaluate().isEmpty) {
        await tester.tap(find.text('SHOW ALL'));
        await tester.pump();
      }
      await tester.tap(find.text(label));
      await tester.pump();
    }

    await pumpUntil(() => enter.evaluate().isNotEmpty);
    expect(game.controller.playerCol, 77.5);
    expect(game.controller.playerRow, 39.4);
    expect(find.text(CampusTourStop.entrance.prompt), findsOneWidget);
    expect(
      game.controller.nearestContextAction?.door?.toFolder,
      'rooms/it_hall_1f',
    );

    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(enter);
    await pumpUntil(
      () =>
          game.controller.currentMapFolder == 'rooms/it_hall_1f' &&
          !game.inputLocked,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('guided navigation follows missions, honors saves, and reaches later chapters', () {
    final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(c.dispose);
    expect(c.campusTourEnabled, isFalse);
    expect(c.campusTourStop, isNull);
    c.campusTourEnabled = true;
    c.gateWelcomeShown = true;
    expect(c.campusTourStop, CampusTourStop.ping);
    c.toggleCampusTour();
    c.saveProgress(1);
    final saved = NetTraceAppState.instance.saveSlots[1]!.toJson();
    expect(CampaignSaveSlot.fromJson(saved).campusTourEnabled, isFalse);
    final resumed = OroquietaCampaignController(
      enforceNpcQuestLoop: true,
      initialSave: CampaignSaveSlot.fromJson(saved),
    );
    addTearDown(resumed.dispose);
    expect(resumed.campusTourStop, isNull);
    expect(
      CampaignSaveSlot.fromJson(Map.of(saved)..remove('campusTourEnabled'))
          .campusTourEnabled,
      isFalse,
    );
    resumed.toggleCampusTour();
    expect(resumed.campusTourStop, CampusTourStop.ping);
    final pingTour = resumed.interactWithNpc('ping');
    expect(pingTour.dialoguePages.single.text, contains('BFPT'));
    expect(resumed.campusTourPingMet, isTrue);
    expect(resumed.campusTourStop, CampusTourStop.marco);
    resumed.saveProgress(1);
    final afterPing = OroquietaCampaignController(
      enforceNpcQuestLoop: true,
      initialSave: NetTraceAppState.instance.saveSlots[1],
    );
    addTearDown(afterPing.dispose);
    expect(afterPing.campusTourPingMet, isTrue);
    expect(afterPing.campusTourStop, CampusTourStop.marco);
    afterPing.interactWithNpc('marco');
    expect(afterPing.campusTourStop, CampusTourStop.entrance);
    afterPing.transitionToMap(
      targetFolder: 'rooms/it_hall_1f',
      spawnGx: 13,
      spawnGy: 9.6,
    );
    expect(afterPing.campusTourStop, CampusTourStop.helpDesk);
    afterPing.transitionToMap(
      targetFolder: 'rooms/it_help_desk',
      spawnGx: 1.6,
      spawnGy: 1.6,
    );
    expect(afterPing.campusTourStop, CampusTourStop.firstLesson);
    afterPing.completedRoomLessons.add('it_help_desk');
    expect(afterPing.campusTourStop, isNull);
    expect(afterPing.guidedNavigationAvailable, isTrue);
    expect(afterPing.guidedNavigationPrompt, contains('COMPUTER LAB 1'));

    afterPing
      ..chapterIndex = 4
      ..currentMapFolder = 'campus';
    expect(afterPing.guidedNavigationPrompt, contains('BTLED BUILDING'));
  });

  test('the route takes chapter two players through the elevator to the second floor', () async {
    final controller = OroquietaCampaignController(enforceNpcQuestLoop: true)
      ..chapterIndex = 1
      ..gateWelcomeShown = true
      ..currentMapFolder = 'rooms/it_hall_1f';
    addTearDown(controller.dispose);
    controller.completedRoomLessons.addAll(
      OroquietaCampaignController.lessonRoomSlugsForChapter(1),
    );
    expect(controller.nextLessonRoomSlug, 'it_model_room');

    final firstFloor = await _loadMap('rooms/it_hall_1f');
    final elevator = firstFloor.doors.singleWhere(
      (door) => door.label == 'ELEVATOR 2F',
    );
    expect(
      CampusTourTrail(firstFloor, controller, () => false).navigationGoal,
      (elevator.centerX, elevator.centerY),
    );

    controller.currentMapFolder = 'rooms/it_hall_2f';
    final secondFloor = await _loadMap('rooms/it_hall_2f');
    final modelRoom = secondFloor.doors.singleWhere(
      (door) => door.toFolder == 'rooms/it_model_room',
    );
    expect(
      CampusTourTrail(secondFloor, controller, () => false).navigationGoal,
      (modelRoom.centerX, modelRoom.centerY),
    );
  });

  test('the guided route reaches each rack after the third lead', () async {
    final controller = OroquietaCampaignController(enforceNpcQuestLoop: true)
      ..gateWelcomeShown = true
      ..questPhase = ChapterQuestPhase.inProgress;
    addTearDown(controller.dispose);

    for (var chapter = 1; chapter <= 12; chapter++) {
      final lessons = OroquietaCampaignController.lessonRoomSlugsForChapter(
        chapter,
      );
      final rack = OroquietaCampaignController.targetRackRoomFoldersForChapter(
        chapter,
      ).single;
      controller
        ..chapterIndex = chapter - 1
        ..completedRoomLessons.addAll(lessons)
        ..currentMapFolder = 'rooms/${lessons.last}';

      final visited = <String>{};
      while (controller.currentMapFolder != rack) {
        final folder = controller.currentMapFolder;
        expect(
          visited.add(folder),
          isTrue,
          reason: 'Chapter $chapter revisits $folder',
        );
        final map = await _loadMap(folder);
        final goal = CampusTourTrail(map, controller, () => false).navigationGoal;
        expect(
          goal,
          isNotNull,
          reason: 'Chapter $chapter has no route from $folder',
        );
        final door = map.doors.singleWhere(
          (d) => (d.centerX, d.centerY) == goal,
        );
        expect(door.toFolder, startsWith('rooms/'));
        controller.currentMapFolder = door.toFolder!;
      }

      final rackMap = await _loadMap(rack);
      final hall = rackMap.doors.single.toFolder!;
      final floor = hall.endsWith('_2f') ? '2F' : '1F';
      final hint = OroquietaCampaignController.targetRoomHintForChapter(
        chapter,
      );
      expect(hint, contains('($floor'), reason: 'Chapter $chapter rack floor');
      expect(
        CampusTourTrail(rackMap, controller, () => false).navigationGoal,
        isNull,
      );
    }
  });

  test(
    'story waypoints remain reachable across all six campus buildings',
    () async {
      final data = jsonDecode(
        await rootBundle.loadString('assets/images/campus/map.json'),
      );
      List<double> coordinates(List raw) =>
          raw.cast<num>().map((n) => n.toDouble()).toList();
      final map = IsoMapComponent('campus')
        ..bounds = coordinates(data['bounds']);
      for (final rect in data['collision']) {
        map.solids.add(coordinates(rect));
      }

      final controller = OroquietaCampaignController()
        ..gateWelcomeShown = true
        ..currentMapFolder = 'campus';
      addTearDown(controller.dispose);
      for (var chapter = 0; chapter < 12; chapter++) {
        controller.chapterIndex = chapter;
        final goal = controller.targetBuildingCampusCoord!;
        final path = CampusTourRoute(
          map,
          goal.$1,
          goal.$2,
        ).steps(controller.playerCol, controller.playerRow, limit: 256);
        expect(path, isNotEmpty, reason: 'Chapter ${chapter + 1} has no route');
        final last = path.last;
        expect(
          math.pow(last.$1 - goal.$1, 2) + math.pow(last.$2 - goal.$2, 2),
          lessThan(1.95 * 1.95),
          reason: 'Chapter ${chapter + 1} route misses its building',
        );
      }
    },
  );

  test(
    'Gate and hall trails reach their interactions without crossing props',
    () async {
      for (final (folder, x, y, npc) in [
        ('campus', 59.5, 94.8, true),
        ('campus', 79.8, 40.4, false),
        ('rooms/it_hall_1f', 13.0, 9.6, false),
      ]) {
        final data = jsonDecode(
          await rootBundle.loadString('assets/images/$folder/map.json'),
        );
        List<double> coordinates(List raw) =>
            raw.cast<num>().map((n) => n.toDouble()).toList();
        final map = IsoMapComponent(folder)
          ..bounds = coordinates(data['bounds']);
        for (final rect in data['collision']) {
          map.solids.add(coordinates(rect));
        }
        final target = folder == 'campus'
            ? 'rooms/it_hall_1f'
            : 'rooms/it_help_desk';
        final rect = coordinates(
          (data['doors'] as List).firstWhere((d) => d['to'] == target)['rect'],
        );
        map.doors.add(
          IsoMapDoor(
            rect: rect,
            toFolder: target,
            label: '',
            spawnThere: const [],
          ),
        );
        final goalX = npc ? 79.8 : map.doors.first.centerX;
        final goalY = npc ? 40.4 : map.doors.first.centerY;
        final path = CampusTourRoute(
          map,
          goalX,
          goalY,
        ).steps(x, y, limit: 256).toList();
        expect(path, isNotEmpty);
        var previous = (x, y);
        for (final tile in path) {
          for (var i = 1; i <= 10; i++) {
            expect(
              map.blocked(
                previous.$1 + (tile.$1 - previous.$1) * i / 10,
                previous.$2 + (tile.$2 - previous.$2) * i / 10,
              ),
              isFalse,
            );
          }
          previous = tile;
        }
        if (npc) {
          expect(
            math.pow(path.last.$1 - goalX, 2) +
                math.pow(path.last.$2 - goalY, 2),
            lessThan(1.95 * 1.95),
          );
        } else {
          expect(map.doorNear(path.last.$1, path.last.$2)?.toFolder, target);
        }
      }
    },
  );
}
