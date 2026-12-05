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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A player can hide and restore Ping from the pause menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(806, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final save = CampaignSaveSlot.fromJson({
      'questPhaseName': 'awaitingAccept',
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(home: IsometricCampusScreen(initialSave: save)),
      );
      final game = tester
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
    expect(find.text(CampusTourStop.marco.prompt), findsOneWidget);
    for (final label in ['HIDE CAMPUS TOUR', 'SHOW CAMPUS TOUR']) {
      await tester.tap(find.byKey(const Key('hud_menu_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(
        find.text(CampusTourStop.marco.prompt),
        label.startsWith('HIDE') ? findsNothing : findsOneWidget,
      );
    }
  });

  test(
    'Ping follows the first mission, honors saves and retires after the lesson',
    () {
      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);
      expect(c.campusTourStop, isNull);
      c.gateWelcomeShown = true;
      expect(c.campusTourStop, CampusTourStop.marco);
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
        isTrue,
      );
      resumed.toggleCampusTour();
      expect(resumed.campusTourStop, CampusTourStop.marco);
      resumed.interactWithNpc('marco');
      expect(resumed.campusTourStop, CampusTourStop.entrance);
      resumed.transitionToMap(
        targetFolder: 'rooms/it_hall_1f',
        spawnGx: 13,
        spawnGy: 9.6,
      );
      expect(resumed.campusTourStop, CampusTourStop.helpDesk);
      resumed.transitionToMap(
        targetFolder: 'rooms/it_help_desk',
        spawnGx: 1.6,
        spawnGy: 1.6,
      );
      expect(resumed.campusTourStop, CampusTourStop.firstLesson);
      resumed.completedRoomLessons.add('it_help_desk');
      expect(resumed.campusTourStop, isNull);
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
