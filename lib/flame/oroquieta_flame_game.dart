import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/flame/campus_surroundings.dart';
import 'package:nettrace_development/flame/campus_bulletin.dart';
import 'package:nettrace_development/flame/flame_sprite_registry.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/flame/white_room_floor.dart';
import 'package:nettrace_development/flame/campus_tour_trail.dart';
import 'package:nettrace_development/flame/world_ambient_fx.dart';
import 'package:nettrace_development/flame/world_lighting_fx.dart';
import 'package:nettrace_development/state/app_state.dart';

/// Flutter Flame overworld & multi-room interior renderer using the rebuilt
/// 120x100 campus, 48 interior rooms, and `nettrace_sprites_v3` cast.
class OroquietaFlameGame extends FlameGame with TapCallbacks {
  OroquietaFlameGame({required this.controller});

  final OroquietaCampaignController controller;
  late final FlameSpriteRegistry registry;

  /// Normalized touch thumbstick and held-key vectors in screen space (`dx`, `dy`),
  /// stepped at standard walk speed inside `update(dt)`. No run/sprint movement.
  final Vector2 moveInput = Vector2.zero();
  final Vector2 keyInput = Vector2.zero();

  void Function(String npcId, {required bool isTurnIn})? onNpcSightEncounter;
  void Function(IsoMapDoor door, DoorLockEvent lock)? onLockedDoorApproach;
  bool inputLocked = false;

  IsoMapComponent? _isoMap;
  _PlayerV3Component? _player;
  final List<Component> _mapScopedEntities = [];
  final Map<String, (_NpcV3Component, _QuestMarkerV3)> _temporaryMentors = {};

  String _loadedFolder = '';
  bool _switchingMap = false;
  bool _everLoadedMap = false;
  bool _playingArrivalCutscene = false;
  Completer<void>? _mountCompleter;
  ArrivalBusComponent? _activeArrivalBus;
  String? _lastBlockedDoorFolder;
  double _dustCooldown = 0.0;
  double _prevGx = double.nan;
  double _prevGy = double.nan;

  final ValueNotifier<CampusLightingUniforms> lightingUniforms =
      ValueNotifier<CampusLightingUniforms>(const CampusLightingUniforms());
  double _shaderTime = 0.0;
  double _shaderSyncAccum = 0.0;
  double _lastPublishedMode = -1.0;
  double _lastPublishedOnline = -1.0;
  final Set<String> _triggeredRoomLeadsThisVisit = <String>{};
  final Set<int> _triggeredKenjiChapters = <int>{};

  void disposeLightingUniforms() {
    lightingUniforms.dispose();
  }

  @override
  Color backgroundColor() {
    if (controller.inWhiteRoom) return const Color(0xFFEAF2FA);
    if (controller.currentMapFolder == 'campus') return const Color(0xFF4B7F3D);
    return const Color(0xFF070D18);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    registry = FlameSpriteRegistry(images);
    camera.viewfinder.anchor = Anchor.center;
    await _mountMap(controller.currentMapFolder);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.y > 0) {
      final zoom = size.y < 360
          ? 0.90
          : (size.y > 680 ? (size.y / 520.0).clamp(1.0, 1.15) : 1.0);
      camera.viewfinder.zoom = zoom;
    }
  }

  @override
  void onRemove() {
    _activeArrivalBus?.finishImmediately();
    _activeArrivalBus = null;
    if (_mountCompleter != null && !_mountCompleter!.isCompleted) {
      _mountCompleter!.complete();
    }
    _isoMap?.evictImages(images);
    super.onRemove();
  }

  Future<void> loadCurrentMap() async {
    if (!isMounted) return;
    if (_switchingMap) await _mountCompleter?.future;
    if (isMounted && _loadedFolder != controller.currentMapFolder) {
      await _mountMap(controller.currentMapFolder);
    }
  }

  Future<void> _mountMap(String folder) async {
    _switchingMap = true;
    final completer = Completer<void>();
    _mountCompleter = completer;
    try {
      // Remove previous map & free its atlas textures from GPU memory.
      final prevMap = _isoMap;
      if (prevMap != null) {
        prevMap.removeFromParent();
        prevMap.evictImages(images);
        _isoMap = null;
      }
      _mapScopedEntities.clear();
      _temporaryMentors.clear();
      _triggeredRoomLeadsThisVisit.clear();

      final mapComp = IsoMapComponent(folder);
      _isoMap = mapComp;
      await world.add(mapComp);

      final endlessFloor = mapComp.data['endless_floor'] == true;
      if (endlessFloor) {
        await mapComp.addAll([
          WhiteRoomFloor(mapComp),
          WhiteRoomWaypoint(mapComp, () => controller.tutorialStep),
        ]);
      }

      mapComp.npcSpawns.removeWhere(
        (sp) => !controller.shouldSpawnNpcInMap(sp.spriteId, folder),
      );
      if (folder == 'campus' &&
          controller.enforceNpcQuestLoop &&
          !controller.isCampaignCompleted &&
          controller.questPhase == ChapterQuestPhase.inProgress) {
        final activeMentorId = controller.currentChapter.targetNpcId;
        mapComp.npcSpawns.removeWhere(
          (sp) => FlameSpriteRegistry.infoFor(sp.spriteId).id == activeMentorId,
        );
      }
      if (folder == 'campus') {
        final pingIdx = mapComp.npcSpawns.indexWhere(
          (sp) => FlameSpriteRegistry.infoFor(sp.spriteId).id == 'ping',
        );
        if (pingIdx >= 0) {
          mapComp.npcSpawns[pingIdx] = IsoNpcSpawn(
            rawId: 'ping_cat',
            spriteId: 'ping',
            gx: 62.0,
            gy: 90.0,
            dir: 'SW',
          );
        }
      }

      final playerAnims = await registry.loadCharacterAnimations('player');
      final player = _PlayerV3Component(animationsMap: playerAnims);
      _player = player;
      await mapComp.add(player);

      // Spawn all single-home NPCs for this room/campus from `map.json`.
      for (final sp in mapComp.npcSpawns) {
        final info = FlameSpriteRegistry.infoFor(sp.spriteId);
        final anims = await registry.loadCharacterAnimations(info.id);
        final idleState = FlameSpriteRegistry.idleStateForDir(sp.dir);
        double spawnGx = sp.gx;
        double spawnGy = sp.gy;
        if (folder == 'campus') {
          if (info.id == 'ping' && controller.chapterIndex > 0) {
            final target =
                OroquietaCampaignController.buildingUnlockTargetForChapter(
                  controller.chapterIndex,
                ) ??
                OroquietaCampaignController.buildingUnlockTargetForChapter(
                  controller.chapterIndex - 1,
                );
            if (target != null) {
              spawnGx = target.$1;
              spawnGy = target.$2 + 1.4;
            }
          } else if (controller.chapterIndex >= 9) {
            if (info.id == 'cora') {
              spawnGx = 19.0;
              spawnGy = 21.0;
            } else if (info.id == 'tonyo') {
              spawnGx = 21.0;
              spawnGy = 21.0;
            } else if (info.id == 'elena') {
              spawnGx = 20.0;
              spawnGy = 22.5;
            }
          } else if (controller.currentChapter.targetNpcId == info.id) {
            final target =
                OroquietaCampaignController.buildingUnlockTargetForChapter(
                  controller.chapterIndex,
                ) ??
                OroquietaCampaignController.buildingUnlockTargetForChapter(
                  controller.chapterIndex - 1,
                );
            if (target != null) {
              spawnGx = target.$1 + 1.4;
              spawnGy = target.$2 + 1.2;
            }
          } else if (controller.chapterIndex >= 4) {
            // Outdoor students shift toward mid/late campus wings as chapters advance.
            switch (info.id) {
              case 'joshua':
                spawnGx = 95.5;
                spawnGy = 39.5;
                break;
              case 'hazel':
                spawnGx = 104.5;
                spawnGy = 65.5;
                break;
              case 'ryan':
                spawnGx = 77.5;
                spawnGy = 73.5;
                break;
              case 'troy':
                spawnGx = 51.0;
                spawnGy = 63.5;
                break;
            }
          }
        }
        if (spawnGx != sp.gx || spawnGy != sp.gy) {
          final safe = _nearestWalkableSpot(mapComp, spawnGx, spawnGy);
          spawnGx = safe.$1;
          spawnGy = safe.$2;
        }
        final worldPos = mapComp.gridToWorld(spawnGx, spawnGy);
        final prio = mapComp.priorityFor(spawnGx, spawnGy);

        final marker = _QuestMarkerV3(
          npcId: info.id,
          baseY: worldPos.y - 68,
          position: Vector2(worldPos.x, worldPos.y - 68),
          priority: prio + 3,
        );
        final strollTarget = folder == 'campus' && controller.chapterIndex < 9
            ? _campusStrollTargetForNpc(info.id)
            : null;
        final npcComp = _NpcV3Component(
          npcId: info.id,
          label: info.displayName,
          animationsMap: anims,
          initialState: idleState,
          mapRef: mapComp,
          spawnRef: sp,
          marker: marker,
          gx: spawnGx,
          gy: spawnGy,
          strollTarget: strollTarget,
          position: worldPos,
          priority: prio,
        );
        await mapComp.add(npcComp);
        await mapComp.add(marker);
        _mapScopedEntities.add(npcComp);
        _mapScopedEntities.add(marker);
      }

      // Dynamic indoor companion spawning: Ping joins active mission rooms, and
      // the active mentor stands by when the chapter's Boss Rack is ready.
      if (!endlessFloor && folder.startsWith('rooms/')) {
        final roomSlug = folder.replaceFirst('rooms/', '');
        final bool isActiveLeadRoom = controller.currentChapterLessonSlugs
            .contains(roomSlug);
        final bool isTargetRackRoom =
            OroquietaCampaignController.targetRackRoomFoldersForChapter(
              controller.currentChapter.number,
            ).contains(folder);
        if (isActiveLeadRoom || isTargetRackRoom) {
          final double baseCol = controller.playerCol;
          final double baseRow = controller.playerRow;
          await _spawnDynamicIndoorNpc(
            mapComp: mapComp,
            registry: registry,
            npcId: 'ping',
            gx: baseCol + 1.1,
            gy: baseRow + 0.5,
          );
          if (isTargetRackRoom && !controller.isCampaignCompleted) {
            if (controller.areCurrentChapterLessonsComplete &&
                _findNpcComponent(controller.currentChapter.targetNpcId) ==
                    null) {
              await _spawnDynamicIndoorNpc(
                mapComp: mapComp,
                registry: registry,
                npcId: controller.currentChapter.targetNpcId,
                gx: baseCol - 1.1,
                gy: baseRow + 0.5,
              );
            }
            for (final obj in mapComp.objects) {
              if (!OroquietaCampaignController.rackPropNames.contains(
                obj.name,
              )) {
                continue;
              }
              final rPos = mapComp.gridToWorld(obj.centerGx, obj.centerGy);
              final beacon = _RackFaultBeaconComponent(
                isRepaired: () =>
                    controller.questPhase == ChapterQuestPhase.readyToTurnIn ||
                    controller.isCampaignCompleted,
                position: Vector2(rPos.x, rPos.y - 46),
                priority: 99993,
              );
              await mapComp.add(beacon);
              _mapScopedEntities.add(beacon);

              if (_findNpcComponent('kenji') == null) {
                await _spawnDynamicIndoorNpc(
                  mapComp: mapComp,
                  registry: registry,
                  npcId: 'kenji',
                  gx: obj.centerGx + 1.4,
                  gy: obj.centerGy + 1.0,
                );
                _findNpcComponent(
                  'kenji',
                )?.triggerReaction('?', const Color(0xFFFB923C), bounce: true);
              }
              break;
            }
          }
        }
      }

      // Door floating labels inside rooms and campus.
      for (final door in endlessFloor ? const <IsoMapDoor>[] : mapComp.doors) {
        if (door.toFolder == null) continue;
        final dPos = mapComp.gridToWorld(door.centerX, door.centerY);
        final sign = _DoorTagComponent(
          text: door.label.toUpperCase(),
          isObjective: () => controller.isObjectiveDoor(door),
          position: Vector2(dPos.x, dPos.y - 34),
          priority: 99995,
        );
        await mapComp.add(sign);
        _mapScopedEntities.add(sign);
      }

      if (folder == 'campus') {
        final (col, row) = OroquietaCampaignController.bulletinPosition;
        final bulletin = CampusBulletin(
          position: mapComp.gridToWorld(col, row),
          priority: mapComp.priorityFor(col, row),
        );
        mapComp.solids.add([col - 0.44, row - 0.36, col + 0.44, row + 0.36]);
        await mapComp.add(bulletin);
        _mapScopedEntities.add(bulletin);
        final extGround = CampusSurroundingsGroundComponent(mapRef: mapComp);
        final extBackProps = CampusSurroundingsPropsComponent(
          mapRef: mapComp,
          foreground: false,
        );
        final extFrontProps = CampusSurroundingsPropsComponent(
          mapRef: mapComp,
          foreground: true,
        );
        await mapComp.addAll([extGround, extBackProps, extFrontProps]);
        _mapScopedEntities.addAll([extGround, extBackProps, extFrontProps]);
      }

      final shadows = IsoWorldShadowLayer(
        mapRef: mapComp,
        isCampus: folder == 'campus',
      );
      await mapComp.add(shadows);
      _mapScopedEntities.add(shadows);

      if (!endlessFloor) {
        final ambient = IsoMapAmbientOverlayComponent(
          mapRef: mapComp,
          isCampus: folder == 'campus',
          isRoomOnline: () =>
              controller.isZoneRepaired(controller.zoneForFolder(folder)),
        );
        await mapComp.add(ambient);
        _mapScopedEntities.add(ambient);

        final bloom = IsoWorldBloomLayer(
          mapRef: mapComp,
          isCampus: folder == 'campus',
          isRoomOnline: () =>
              controller.isZoneRepaired(controller.zoneForFolder(folder)),
        );
        await mapComp.add(bloom);
        _mapScopedEntities.add(bloom);
      }

      _loadedFolder = folder;
      if (mapComp.blocked(controller.playerCol, controller.playerRow)) {
        final fallback = mapComp.playerStartCoord;
        if (fallback != null) {
          controller.playerCol = fallback[0];
          controller.playerRow = fallback[1];
        }
      }
      controller.attachActiveMap(mapComp);
      if (!endlessFloor) {
        await mapComp.add(
          CampusTourTrail(
            mapComp,
            controller,
            () => inputLocked || _playingArrivalCutscene,
          ),
        );
      }
      _lastBlockedDoorFolder = null;
      _prevGx = double.nan;
      _prevGy = double.nan;
      _syncPlayerInMap(0);

      camera.follow(player, snap: true);
      _everLoadedMap = true;
      _switchingMap = false;
      _publishLightingUniforms(force: true);
      if (!completer.isCompleted) {
        completer.complete();
      }
    } finally {
      _switchingMap = false;
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  @override
  void update(double dt) {
    if (_switchingMap) {
      super.update(dt);
      return;
    }

    if (_loadedFolder != controller.currentMapFolder) {
      super.update(dt);
      _mountMap(controller.currentMapFolder);
      return;
    }

    // Step movement and sync player + camera BEFORE super.update(dt) so the
    // camera locks onto the current frame position with zero 1-frame lag.
    if (!inputLocked) {
      final inputX = moveInput.x + keyInput.x;
      final inputY = moveInput.y + keyInput.y;
      if (inputX.abs() > 0.001 || inputY.abs() > 0.001) {
        final stepDt = dt.clamp(0.0, 0.05);
        var dCol = inputX + inputY;
        var dRow = inputY - inputX;
        final len = math.sqrt(dCol * dCol + dRow * dRow);
        if (len > 0.001) {
          const walkSpeedTilesPerSec = 4.8;
          final strength = math.min(1.0, len / math.sqrt2);
          final dist = walkSpeedTilesPerSec * stepDt * strength;
          dCol = (dCol / len) * dist;
          dRow = (dRow / len) * dist;
          controller.movePlayerStep(dCol, dRow);
        }
      }
    }

    if (!_playingArrivalCutscene) {
      _syncPlayerInMap(dt);
    }
    _syncQuestMarkers();
    _checkLockedDoorProximity();
    _tickLightingUniforms(dt);
    super.update(dt);
  }

  void _tickLightingUniforms(double dt) {
    if (!NetTraceAppState.instance.highQualityShaders) return;
    final double step = dt.clamp(0.0, 0.05);
    _shaderTime += NetTraceAppState.instance.backgroundMotion
        ? step
        : step * 0.25;
    _shaderSyncAccum += step;
    final double mode = _lightingModeForFolder(_loadedFolder);
    final double online =
        controller.isZoneRepaired(controller.zoneForFolder(_loadedFolder))
        ? 1.0
        : 0.0;
    if (_shaderSyncAccum >= 0.033 ||
        mode != _lastPublishedMode ||
        online != _lastPublishedOnline) {
      _publishLightingUniforms();
    }
  }

  double _lightingModeForFolder(String folder) {
    if (folder == 'campus') return 0.0;
    if (folder == WhiteRoomStep.folder) return 2.0;
    return 1.0;
  }

  void _publishLightingUniforms({bool force = false}) {
    _shaderSyncAccum = 0.0;
    final String activeFolder = _loadedFolder.isNotEmpty
        ? _loadedFolder
        : controller.currentMapFolder;
    final double mode = _lightingModeForFolder(activeFolder);
    final double online =
        controller.isZoneRepaired(controller.zoneForFolder(activeFolder))
        ? 1.0
        : 0.0;
    if (!force && !NetTraceAppState.instance.highQualityShaders) return;
    _lastPublishedMode = mode;
    _lastPublishedOnline = online;

    final Vector2 cam = camera.viewfinder.position;
    final Offset camOffset = Offset(cam.x / 640.0, cam.y / 640.0);
    Offset playerUv = const Offset(0.5, 0.5);
    final _PlayerV3Component? p = _player;
    if (p != null && size.x > 1.0 && size.y > 1.0) {
      final double zoom = camera.viewfinder.zoom;
      final double sx = size.x * 0.5 + (p.position.x - cam.x) * zoom;
      final double sy = size.y * 0.5 + ((p.position.y - 28.0) - cam.y) * zoom;
      playerUv = Offset(
        (sx / size.x).clamp(0.1, 0.9),
        (sy / size.y).clamp(0.1, 0.9),
      );
    }

    lightingUniforms.value = CampusLightingUniforms(
      time: _shaderTime,
      mode: mode,
      online: online,
      dayPhase: controller.currentDayPhase.index.toDouble(),
      camOffset: camOffset,
      playerUv: playerUv,
    );
  }

  void _syncPlayerInMap(double dt) {
    final mapComp = _isoMap;
    final p = _player;
    if (mapComp == null || !mapComp.isLoadedMap || p == null) return;

    if (_dustCooldown > 0) {
      _dustCooldown = math.max(0.0, _dustCooldown - dt);
    }

    final gx = controller.playerCol;
    final gy = controller.playerRow;
    if (_prevGx == gx && _prevGy == gy) {
      p.tickIdleHold(dt);
      return;
    }

    final dGx = _prevGx.isNaN ? 0.0 : gx - _prevGx;
    final dGy = _prevGy.isNaN ? 0.0 : gy - _prevGy;
    _prevGx = gx;
    _prevGy = gy;

    final worldPos = mapComp.gridToWorld(gx, gy);
    p.position.setFrom(worldPos);
    camera.viewfinder.position.setFrom(worldPos);
    final newPrio = mapComp.priorityFor(gx, gy);
    if (p.priority != newPrio) {
      p.priority = newPrio;
    }
    p.updateDirectionAndMotion(dGx, dGy);

    if (dt > 0 &&
        controller.currentMapFolder == 'campus' &&
        NetTraceAppState.instance.backgroundMotion &&
        _dustCooldown <= 0 &&
        (dGx.abs() > 0.002 || dGy.abs() > 0.002)) {
      _dustCooldown = 0.24;
      mapComp.add(
        FootstepDustComponent(position: Vector2(worldPos.x, worldPos.y - 2)),
      );
    }

    final playerBox = Rect.fromLTWH(worldPos.x - 24, worldPos.y - 66, 48, 72);
    mapComp.setPlayer(gx, gy, playerBox);
  }

  void _syncQuestMarkers() {
    for (final comp in _mapScopedEntities) {
      if (comp is _QuestMarkerV3) {
        final kind = controller.markerKindForNpc(comp.npcId);
        comp.kind = kind;
        if (inputLocked ||
            _switchingMap ||
            controller.inWhiteRoom ||
            controller.isCampaignCompleted ||
            !controller.gateWelcomeShown) {
          continue;
        }
        final isAccept =
            kind == QuestMarkerKind.mainAccept &&
            !controller.hasEncounteredChapter(controller.chapterIndex);
        final isTurnIn =
            kind == QuestMarkerKind.mainTurnIn &&
            !controller.hasTurnInEncounteredChapter(controller.chapterIndex);
        final String roomSlug = _loadedFolder.startsWith('rooms/')
            ? _loadedFolder.replaceFirst('rooms/', '')
            : '';
        final isRoomLead =
            kind == QuestMarkerKind.roomLead &&
            roomSlug.isNotEmpty &&
            !_triggeredRoomLeadsThisVisit.contains(roomSlug);
        final isKenjiCameo =
            comp.npcId == 'kenji' &&
            roomSlug.isNotEmpty &&
            controller.questPhase == ChapterQuestPhase.inProgress &&
            !_triggeredKenjiChapters.contains(controller.chapterIndex);

        if (isAccept || isTurnIn || isRoomLead || isKenjiCameo) {
          final npc = _findNpcComponent(comp.npcId);
          if (npc != null) {
            final dx = controller.playerCol - npc.gx;
            final dy = controller.playerRow - npc.gy;
            final double triggerRadius = isKenjiCameo
                ? 3.4
                : (isRoomLead ? 2.2 : 3.6);
            if (dx * dx + dy * dy <= triggerRadius * triggerRadius) {
              if (isAccept) {
                controller.markEncounteredChapter(controller.chapterIndex);
              } else if (isTurnIn) {
                controller.markTurnInEncounteredChapter(
                  controller.chapterIndex,
                );
              } else if (isRoomLead) {
                _triggeredRoomLeadsThisVisit.add(roomSlug);
              } else if (isKenjiCameo) {
                _triggeredKenjiChapters.add(controller.chapterIndex);
              }
              onNpcSightEncounter?.call(npc.npcId, isTurnIn: isTurnIn);
              break;
            }
          }
        }
      }
    }
  }

  static (double, double)? _campusStrollTargetForNpc(String npcId) {
    switch (npcId) {
      case 'joshua':
        return (61.5, 79.0);
      case 'hazel':
        return (64.8, 70.5);
      case 'ryan':
        return (63.0, 44.5);
      case 'troy':
        return (52.5, 21.5);
      case 'jerome':
        return (48.0, 25.5);
      case 'ivan':
        return (50.2, 68.5);
      default:
        return null;
    }
  }

  _NpcV3Component? _findNpcComponent(String? npcId) {
    if (npcId == null) return null;
    final targetId = npcId.toLowerCase();
    final temp = _temporaryMentors[targetId];
    if (temp != null) return temp.$1;
    for (final comp in _mapScopedEntities) {
      if (comp is _NpcV3Component && comp.npcId == targetId) {
        return comp;
      }
    }
    return null;
  }

  /// True when `npcId` has a permanent home station on the currently loaded map.
  bool hasPermanentNpc(String npcId) {
    final targetId = npcId.toLowerCase();
    for (final comp in _mapScopedEntities) {
      if (comp is _NpcV3Component &&
          comp.npcId == targetId &&
          !_temporaryMentors.containsKey(targetId)) {
        return true;
      }
    }
    return false;
  }

  /// Ensures `npcId` is present near the player (spawning temporarily from a
  /// nearby doorway if stationed elsewhere) and walks over face-to-face.
  Future<void> spawnAndApproachMentor(
    String npcId, {
    String emote = '?',
    Color emoteColor = const Color(0xFF22C55E),
  }) async {
    final id = npcId.toLowerCase();
    if (_findNpcComponent(id) != null) {
      await approachPlayerWithNpc(id, emote: emote, emoteColor: emoteColor);
      return;
    }

    final mapComp = _isoMap;
    if (mapComp == null || !isMounted || _switchingMap) return;
    inputLocked = true;

    double spawnGx = controller.playerCol;
    double spawnGy = controller.playerRow + 2.6;
    if (mapComp.doors.isNotEmpty) {
      IsoMapDoor nearest = mapComp.doors.first;
      double bestDist = double.infinity;
      for (final d in mapComp.doors) {
        final dx = d.centerX - controller.playerCol;
        final dy = d.centerY - controller.playerRow;
        final dist = dx * dx + dy * dy;
        if (dist < bestDist) {
          bestDist = dist;
          nearest = d;
        }
      }
      spawnGx = nearest.centerX;
      spawnGy = nearest.centerY;
    }

    final info = FlameSpriteRegistry.infoFor(id);
    final anims = await registry.loadCharacterAnimations(id);
    final startWorld = mapComp.gridToWorld(spawnGx, spawnGy);
    final prio = mapComp.priorityFor(spawnGx, spawnGy);
    final marker =
        _QuestMarkerV3(
            npcId: id,
            baseY: startWorld.y - 68,
            position: Vector2(startWorld.x, startWorld.y - 68),
            priority: prio + 3,
          )
          ..kind = emote == '?'
              ? QuestMarkerKind.mainTurnIn
              : QuestMarkerKind.mainAccept;

    final npcComp = _NpcV3Component(
      npcId: id,
      label: info.displayName,
      animationsMap: anims,
      initialState: IsoCharAnimState.idleS,
      mapRef: mapComp,
      spawnRef: IsoNpcSpawn(
        rawId: id,
        spriteId: id,
        gx: spawnGx,
        gy: spawnGy,
        dir: 'S',
      ),
      marker: marker,
      gx: spawnGx,
      gy: spawnGy,
      position: startWorld,
      priority: prio,
    );

    _temporaryMentors[id] = (npcComp, marker);
    await mapComp.add(npcComp);
    await mapComp.add(marker);

    await approachPlayerWithNpc(id, emote: emote, emoteColor: emoteColor);
  }

  /// Returns a permanent NPC to their post or walks out and removes a visitor.
  Future<void> dismissOrReturnMentor(String npcId) async {
    final id = npcId.toLowerCase();
    final temp = _temporaryMentors[id];
    if (temp == null) {
      await returnNpcHome(id);
      return;
    }
    final (npc, marker) = temp;
    if (isMounted && !_switchingMap && _isoMap == npc.mapRef) {
      await npc.walkToGrid(
        npc.homeGx,
        npc.homeGy,
        endFacing: npc.homeIdleState,
        timeout: const Duration(milliseconds: 950),
      );
    }
    _temporaryMentors.remove(id);
    npc.removeFromParent();
    marker.removeFromParent();
    inputLocked = false;
  }

  /// Plays the animated bus ride -> Main Gate drop-off -> walk into campus
  /// right after completing or skipping the White Room tutorial.
  Future<void> playBusArrivalAtGateSequence() async {
    if (!isMounted || !_everLoadedMap || _playingArrivalCutscene) return;

    if (_switchingMap && _mountCompleter != null) {
      await _mountCompleter!.future;
    } else if (_loadedFolder != 'campus') {
      await _mountMap('campus');
    }
    if (!isMounted ||
        _loadedFolder != 'campus' ||
        _isoMap == null ||
        _player == null) {
      return;
    }

    final mapComp = _isoMap!;
    final p = _player!;
    _playingArrivalCutscene = true;
    inputLocked = true;
    p.hiddenInBus = true;

    const double dropGx = 59.5;
    const double dropGy = 99.6;
    const double endGx = 59.5;
    const double endGy = 94.8;
    double stepDustAccum = 0.0;

    final doneCompleter = Completer<void>();
    final bus = ArrivalBusComponent(
      mapRef: mapComp,
      onFrameUpdate: (busGx, walkT, inWalkPhase) {
        if (!isMounted || _isoMap != mapComp) return;
        if (!inWalkPhase) {
          if (p.hiddenInBus) {
            final busCam = mapComp.gridToWorld(busGx + 1.1, 100.4);
            p.position.setFrom(busCam);
            camera.viewfinder.position.setFrom(busCam);
          }
          return;
        }
        final gx = dropGx + (endGx - dropGx) * walkT;
        final gy = dropGy + (endGy - dropGy) * walkT;
        final worldPos = mapComp.gridToWorld(gx, gy);
        p.position.setFrom(worldPos);
        camera.viewfinder.position.setFrom(worldPos);
        p.priority = mapComp.priorityFor(gx, gy);
        p.updateDirectionAndMotion(0.0, -1.0);
        mapComp.setPlayer(
          gx,
          gy,
          Rect.fromLTWH(worldPos.x - 24, worldPos.y - 66, 48, 72),
        );
        controller.playerCol = gx;
        controller.playerRow = gy;
        _prevGx = gx;
        _prevGy = gy;
        stepDustAccum += 0.016;
        if (NetTraceAppState.instance.backgroundMotion &&
            stepDustAccum >= 0.22) {
          stepDustAccum = 0.0;
          mapComp.add(
            FootstepDustComponent(
              position: Vector2(worldPos.x, worldPos.y - 2),
            ),
          );
        }
      },
      onDropOff: () {
        if (!isMounted || _isoMap != mapComp) return;
        p.hiddenInBus = false;
        final worldPos = mapComp.gridToWorld(dropGx, dropGy);
        p.position.setFrom(worldPos);
        camera.viewfinder.position.setFrom(worldPos);
        p.priority = mapComp.priorityFor(dropGx, dropGy);
        p.updateDirectionAndMotion(0.0, -1.0);
        p.tickIdleHold(0.20);
        controller.playerCol = dropGx;
        controller.playerRow = dropGy;
        _prevGx = dropGx;
        _prevGy = dropGy;
        if (NetTraceAppState.instance.backgroundMotion) {
          mapComp.add(
            FootstepDustComponent(
              position: Vector2(worldPos.x, worldPos.y - 2),
            ),
          );
        }
      },
      onWalkComplete: () {
        if (!doneCompleter.isCompleted) {
          doneCompleter.complete();
        }
      },
    );

    _activeArrivalBus = bus;
    // Start camera at approaching bus on highway before first frame draws
    final startPos = mapComp.gridToWorld(bus.startGx + 1.1, 100.4);
    p.position.setFrom(startPos);
    camera.viewfinder.position.setFrom(startPos);
    await mapComp.add(bus);
    _mapScopedEntities.add(bus);

    try {
      await doneCompleter.future;
    } finally {
      _activeArrivalBus = null;
      p.hiddenInBus = false;
      controller.playerCol = endGx;
      controller.playerRow = endGy;
      _prevGx = double.nan;
      _prevGy = double.nan;
      _playingArrivalCutscene = false;
      _syncPlayerInMap(0);
      p.faceToward(mapComp.gridToWorld(endGx, endGy - 3.0));
    }
  }

  void skipBusArrivalSequence() {
    _activeArrivalBus?.finishImmediately();
  }

  int _cameraPanToken = 0;

  /// Smoothly pans the camera to `(gx, gy)` in the active map (e.g. during Ping's tour).
  Future<void> panCameraToGrid(
    double gx,
    double gy, {
    Duration duration = const Duration(milliseconds: 420),
  }) async {
    final mapComp = _isoMap;
    if (mapComp == null || !isMounted || _switchingMap) return;
    final int token = ++_cameraPanToken;
    camera.stop();
    final Vector2 start = camera.viewfinder.position.clone();
    final Vector2 target = mapComp.gridToWorld(gx, gy);
    final int steps = math.max(1, duration.inMilliseconds ~/ 16);
    for (int i = 1; i <= steps; i++) {
      if (!isMounted ||
          _isoMap != mapComp ||
          _switchingMap ||
          token != _cameraPanToken) {
        return;
      }
      final double t = i / steps;
      final double ease = t * t * (3.0 - 2.0 * t);
      camera.viewfinder.position.setValues(
        start.x + (target.x - start.x) * ease,
        start.y + (target.y - start.y) * ease,
      );
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    if (isMounted && _isoMap == mapComp && token == _cameraPanToken) {
      camera.viewfinder.position.setFrom(target);
    }
  }

  /// Restores camera tracking on the player after a guided camera pan.
  void resumeCameraFollowPlayer() {
    _cameraPanToken++;
    final p = _player;
    if (p == null || !isMounted) return;
    camera.follow(p, snap: true);
  }

  /// Finds the nearest non-blocked coordinate around (`gx`, `gy`).
  (double, double) _nearestWalkableSpot(
    IsoMapComponent mapComp,
    double gx,
    double gy,
  ) {
    if (!mapComp.blocked(gx, gy)) return (gx, gy);
    for (int ring = 1; ring <= 8; ring++) {
      final double r = ring * 0.65;
      for (int dx = -1; dx <= 1; dx++) {
        for (int dy = -1; dy <= 1; dy++) {
          if (dx == 0 && dy == 0) continue;
          final double cx = gx + dx * r;
          final double cy = gy + dy * r;
          if (!mapComp.blocked(cx, cy)) return (cx, cy);
        }
      }
    }
    return (gx, gy);
  }

  /// Computes a collision-free grid path from (`startGx`, `startGy`) to
  /// (`goalGx`, `goalGy`) using A* search over walkable map cells.
  List<(double, double)> _findWalkablePath(
    IsoMapComponent mapComp,
    double startGx,
    double startGy,
    double goalGx,
    double goalGy,
  ) {
    final (int sx, int sy) = (startGx.floor(), startGy.floor());
    final (int tx, int ty) = (goalGx.floor(), goalGy.floor());
    if (sx == tx && sy == ty) return [(goalGx, goalGy)];

    int heuristic((int, int) a, (int, int) b) =>
        (a.$1 - b.$1).abs() + (a.$2 - b.$2).abs();

    final start = (sx, sy);
    final goal = (tx, ty);
    final open = <((int, int), int)>[(start, heuristic(start, goal) * 10)];
    final gScore = <(int, int), int>{start: 0};
    final parent = <(int, int), (int, int)>{start: start};
    final closed = <(int, int)>{};

    const dirs = [
      (1, 0, 10),
      (-1, 0, 10),
      (0, 1, 10),
      (0, -1, 10),
      (1, 1, 14),
      (1, -1, 14),
      (-1, 1, 14),
      (-1, -1, 14),
    ];

    var found = false;
    while (open.isNotEmpty && closed.length < 12000) {
      int bestIdx = 0;
      int bestF = open[0].$2;
      for (int i = 1; i < open.length; i++) {
        if (open[i].$2 < bestF) {
          bestF = open[i].$2;
          bestIdx = i;
        }
      }
      final cur = open.removeAt(bestIdx).$1;
      if (!closed.add(cur)) continue;
      if (cur == goal) {
        found = true;
        break;
      }

      final curG = gScore[cur] ?? 0;
      for (final d in dirs) {
        final nx = cur.$1 + d.$1;
        final ny = cur.$2 + d.$2;
        if (nx < 1 || ny < 1 || nx > 119 || ny > 99) continue;
        final next = (nx, ny);
        if (closed.contains(next)) continue;

        final double wx = nx + 0.5;
        final double wy = ny + 0.5;
        if (mapComp.blocked(wx, wy)) continue;

        // Require both orthogonal neighbors clear before stepping diagonally
        // so the player never clips a wall or tree corner.
        if (d.$1 != 0 &&
            d.$2 != 0 &&
            (mapComp.blocked(cur.$1 + d.$1 + 0.5, cur.$2 + 0.5) ||
                mapComp.blocked(cur.$1 + 0.5, cur.$2 + d.$2 + 0.5))) {
          continue;
        }

        final tentativeG = curG + d.$3;
        if (tentativeG < (gScore[next] ?? 1 << 30)) {
          gScore[next] = tentativeG;
          parent[next] = cur;
          open.add((next, tentativeG + heuristic(next, goal) * 10));
        }
      }
    }

    if (!found) return [(goalGx, goalGy)];

    final raw = <(double, double)>[];
    var step = goal;
    while (step != start) {
      raw.add((step.$1 + 0.5, step.$2 + 0.5));
      step = parent[step]!;
    }
    final reversed = raw.reversed.toList();
    if (reversed.isNotEmpty) {
      reversed[reversed.length - 1] = (goalGx, goalGy);
    }
    return reversed;
  }

  /// Smoothly walks Ping ahead while the player follows right behind along
  /// walkable campus paths, keeping the camera locked on the walking pair.
  Future<void> walkPingAndPlayerToGrid(
    double targetGx,
    double targetGy, {
    String emote = '!',
    Color emoteColor = const Color(0xFF38BDF8),
  }) async {
    final mapComp = _isoMap;
    final ping = _findNpcComponent('ping');
    final player = _player;
    if (mapComp == null || player == null || !isMounted || _switchingMap) {
      return;
    }
    final int token = ++_cameraPanToken;
    camera.follow(player, snap: true);

    final (safePingGx, safePingGy) = _nearestWalkableSpot(
      mapComp,
      targetGx,
      targetGy,
    );
    final (safeFollowGx, safeFollowGy) = _nearestWalkableSpot(
      mapComp,
      safePingGx,
      safePingGy + 1.2,
    );

    if (ping != null) {
      ping.homeGx = safePingGx;
      ping.homeGy = safePingGy;
      ping.strollTarget = null;
      ping.triggerReaction(emote, emoteColor, bounce: true);
    }

    final waypoints = _findWalkablePath(
      mapComp,
      controller.playerCol,
      controller.playerRow,
      safeFollowGx,
      safeFollowGy,
    );

    // Walk smoothly at a casual pace (~5.4 tiles/sec) along every sidewalk
    // waypoint so Ping leads ahead and the player walks naturally behind.
    const double playerSpeed = 5.4;
    const double pingSpeed = 5.8;
    const double dtSec = 0.016;
    const double playerStep = playerSpeed * dtSec;
    const double pingStep = pingSpeed * dtSec;

    for (int i = 0; i < waypoints.length; i++) {
      final wp = waypoints[i];
      final pingWp = (i + 2 < waypoints.length)
          ? waypoints[i + 2]
          : (safePingGx, safePingGy);

      int guard = 0;
      while (guard < 90) {
        if (!isMounted ||
            _isoMap != mapComp ||
            _switchingMap ||
            token != _cameraPanToken) {
          return;
        }
        guard++;
        final dx = wp.$1 - controller.playerCol;
        final dy = wp.$2 - controller.playerRow;
        final dist = math.sqrt(dx * dx + dy * dy);
        if (ping != null) {
          ping.stepTowardGrid(pingWp.$1, pingWp.$2, pingStep);
        }
        if (dist <= playerStep) {
          if (!mapComp.blocked(wp.$1, wp.$2)) {
            controller.playerCol = wp.$1;
            controller.playerRow = wp.$2;
          }
          _syncPlayerInMap(dtSec);
          await Future<void>.delayed(const Duration(milliseconds: 16));
          break;
        }
        final sx = (dx / dist) * playerStep;
        final sy = (dy / dist) * playerStep;
        if (!mapComp.blocked(
          controller.playerCol + sx,
          controller.playerRow + sy,
        )) {
          controller.playerCol += sx;
          controller.playerRow += sy;
        } else if (!mapComp.blocked(
          controller.playerCol + sx,
          controller.playerRow,
        )) {
          controller.playerCol += sx;
        } else if (!mapComp.blocked(
          controller.playerCol,
          controller.playerRow + sy,
        )) {
          controller.playerRow += sy;
        } else {
          break;
        }
        _syncPlayerInMap(dtSec);
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
    }

    if (ping != null && isMounted && _isoMap == mapComp) {
      await ping.walkToGrid(
        safePingGx,
        safePingGy,
        timeout: const Duration(milliseconds: 600),
      );
      if (_player != null && isMounted && token == _cameraPanToken) {
        ping.faceToward(_player!.position);
        _player!.faceToward(ping.position);
      }
    }
  }

  /// Shakes the camera briefly for alarms, surges, or dramatic story beats.
  Future<void> shakeCamera({
    double intensity = 7.0,
    Duration duration = const Duration(milliseconds: 360),
    bool restoreFollow = true,
  }) async {
    if (!isMounted || _switchingMap) return;
    final int token = ++_cameraPanToken;
    camera.stop();
    final Vector2 origin = camera.viewfinder.position.clone();
    final int steps = math.max(1, duration.inMilliseconds ~/ 16);
    final rng = math.Random();
    for (int i = 0; i < steps; i++) {
      if (!isMounted || _switchingMap || token != _cameraPanToken) return;
      final double decay = 1.0 - (i / steps);
      final double dx = (rng.nextDouble() * 2.0 - 1.0) * intensity * decay;
      final double dy = (rng.nextDouble() * 2.0 - 1.0) * intensity * decay;
      camera.viewfinder.position.setValues(origin.x + dx, origin.y + dy);
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    if (!isMounted || _switchingMap || token != _cameraPanToken) return;
    camera.viewfinder.position.setFrom(origin);
    if (restoreFollow && _player != null) {
      camera.follow(_player!, snap: true);
    }
  }

  /// Moves `npcId` to a new scenario post (`gx`, `gy`) and updates their home
  /// coordinate so they stay at the active story location instead of returning
  /// to an old spot.
  Future<void> repositionNpcToGrid(
    String npcId,
    double gx,
    double gy, {
    String? emote,
    Color emoteColor = const Color(0xFF38BDF8),
  }) async {
    final mapComp = _isoMap;
    final npc = _findNpcComponent(npcId);
    if (mapComp == null || npc == null || !isMounted || _switchingMap) return;
    final (safeGx, safeGy) = _nearestWalkableSpot(mapComp, gx, gy);
    npc.homeGx = safeGx;
    npc.homeGy = safeGy;
    npc.strollTarget = null;
    if (emote != null && emote.isNotEmpty) {
      npc.triggerReaction(emote, emoteColor, bounce: true);
    }
    await npc.walkToGrid(safeGx, safeGy);
  }

  Future<void> _spawnDynamicIndoorNpc({
    required IsoMapComponent mapComp,
    required FlameSpriteRegistry registry,
    required String npcId,
    required double gx,
    required double gy,
  }) async {
    final info = FlameSpriteRegistry.infoFor(npcId);
    if (_findNpcComponent(info.id) != null) return;
    final (safeGx, safeGy) = _nearestWalkableSpot(mapComp, gx, gy);
    final anims = await registry.loadCharacterAnimations(info.id);
    final spawn = IsoNpcSpawn(
      rawId: info.id,
      spriteId: info.id,
      gx: safeGx,
      gy: safeGy,
      dir: 'SW',
    );
    final worldPos = mapComp.gridToWorld(safeGx, safeGy);
    final prio = mapComp.priorityFor(safeGx, safeGy);
    final marker = _QuestMarkerV3(
      npcId: info.id,
      baseY: worldPos.y - 68,
      position: Vector2(worldPos.x, worldPos.y - 68),
      priority: prio + 3,
    );
    final npcComp = _NpcV3Component(
      npcId: info.id,
      label: info.displayName,
      animationsMap: anims,
      initialState: IsoCharAnimState.idleSW,
      mapRef: mapComp,
      spawnRef: spawn,
      marker: marker,
      gx: safeGx,
      gy: safeGy,
      strollTarget: null,
      position: worldPos,
      priority: prio,
    );
    await mapComp.add(npcComp);
    await mapComp.add(marker);
    _mapScopedEntities.add(npcComp);
    _mapScopedEntities.add(marker);
  }

  /// Repositions a room NPC after their lead completes so they step toward
  /// the next scenario spot (rack/exit) instead of remaining frozen in place.
  Future<void> repositionRoomNpcAfterLead(
    String npcId, {
    bool bossUnlocked = false,
  }) async {
    final mapComp = _isoMap;
    if (mapComp == null || !isMounted || _switchingMap) return;
    final npc = _findNpcComponent(npcId);
    if (npc != null) {
      final double targetGx = (npc.homeGx + controller.playerCol) * 0.5;
      final double targetGy = (npc.homeGy + controller.playerRow) * 0.5;
      await repositionNpcToGrid(
        npcId,
        targetGx,
        targetGy,
        emote: 'GG!',
        emoteColor: const Color(0xFF22C55E),
      );
    }
    if (bossUnlocked) {
      final ping = _findNpcComponent('ping');
      if (ping != null && isMounted && !_switchingMap) {
        await repositionNpcToGrid(
          'ping',
          controller.playerCol + 0.9,
          controller.playerRow - 0.8,
          emote: '!',
          emoteColor: const Color(0xFFFBBF24),
        );
      }
    }
  }

  /// Walks `npcId` to a specific world coordinate (such as a guard booth or
  /// desk), pauses briefly with a check emote, then walks back to the player.
  Future<void> walkNpcCheckSpotAndReturn(
    String npcId, {
    required double targetGx,
    required double targetGy,
    String checkEmote = '?',
    Color checkColor = const Color(0xFF38BDF8),
    String returnEmote = '!',
    Color returnColor = const Color(0xFF22C55E),
  }) async {
    final mapComp = _isoMap;
    final npc = _findNpcComponent(npcId);
    if (mapComp == null || npc == null || !isMounted || _switchingMap) return;
    final (safeGx, safeGy) = _nearestWalkableSpot(mapComp, targetGx, targetGy);
    npc.triggerReaction(checkEmote, checkColor, bounce: true);
    await npc.walkToGrid(
      safeGx,
      safeGy,
      timeout: const Duration(milliseconds: 1100),
    );
    if (!isMounted || _switchingMap) return;
    await Future<void>.delayed(const Duration(milliseconds: 380));
    if (!isMounted || _switchingMap) return;
    await approachPlayerWithNpc(
      npcId,
      emote: returnEmote,
      emoteColor: returnColor,
    );
  }

  /// Walks `npcId` to the nearest non-wall equipment/desk prop in the room to
  /// inspect it physically before stepping back to the player.
  Future<void> walkNpcCheckNearestProp(String npcId) async {
    final mapComp = _isoMap;
    final npc = _findNpcComponent(npcId);
    if (mapComp == null || npc == null || !isMounted || _switchingMap) return;
    IsoObjectEntry? best;
    double bestSq = double.infinity;
    for (final obj in mapComp.objects) {
      final n = obj.name.toLowerCase();
      if (n.contains('wall') ||
          n.contains('tree') ||
          n.contains('pillar') ||
          n.contains('door')) {
        continue;
      }
      final dx = obj.centerGx - npc.gx;
      final dy = obj.centerGy - npc.gy;
      final sq = dx * dx + dy * dy;
      if (sq < bestSq && sq > 0.2) {
        bestSq = sq;
        best = obj;
      }
    }
    if (best == null) return;
    await walkNpcCheckSpotAndReturn(
      npcId,
      targetGx: best.centerGx,
      targetGy: best.centerGy + 0.9,
      checkEmote: '?',
      checkColor: const Color(0xFF38BDF8),
      returnEmote: 'OK!',
      returnColor: const Color(0xFF22C55E),
    );
  }

  /// Walks an outdoor mentor (`marco`, `tonyo`, `cora`, etc.) into the active
  /// building's entrance door after greeting the player, then removes their
  /// outdoor sprite so they wait inside the target room.
  Future<void> walkMentorIntoBuilding(String npcId, CampusZoneId zone) async {
    final mapComp = _isoMap;
    final id = npcId.toLowerCase();
    final npc = _findNpcComponent(id);
    if (mapComp == null || npc == null || !isMounted || _switchingMap) return;
    IsoMapDoor? door;
    for (final d in mapComp.doors) {
      if (d.toFolder != null && controller.zoneForFolder(d.toFolder!) == zone) {
        door = d;
        break;
      }
    }
    if (door != null) {
      final (safeGx, safeGy) = _nearestWalkableSpot(
        mapComp,
        door.centerX,
        door.centerY + 0.5,
      );
      npc.triggerReaction('!', HudPalette.amber, bounce: true);
      await npc.walkToGrid(
        safeGx,
        safeGy,
        timeout: const Duration(milliseconds: 1200),
      );
    }
    if (!isMounted || _switchingMap || _isoMap != mapComp) return;
    final marker = npc.marker;
    _mapScopedEntities.remove(npc);
    mapComp.npcSpawns.remove(npc.spawnRef);
    npc.removeFromParent();
    if (marker != null) {
      _mapScopedEntities.remove(marker);
      marker.removeFromParent();
    }
    controller.movePlayerStep(0, 0);
  }

  /// Walks `npcId` out through the room's exit door and removes them cleanly.
  Future<void> walkNpcOutRoomDoor(String npcId) async {
    final mapComp = _isoMap;
    final id = npcId.toLowerCase();
    final npc = _findNpcComponent(id);
    if (mapComp == null || npc == null || !isMounted || _switchingMap) return;
    if (mapComp.doors.isNotEmpty) {
      final exitDoor = mapComp.doors.first;
      final (safeGx, safeGy) = _nearestWalkableSpot(
        mapComp,
        exitDoor.centerX,
        exitDoor.centerY - 0.3,
      );
      await npc.walkToGrid(
        safeGx,
        safeGy,
        timeout: const Duration(milliseconds: 1300),
      );
    }
    if (!isMounted || _switchingMap || _isoMap != mapComp) return;
    final marker = npc.marker;
    _mapScopedEntities.remove(npc);
    mapComp.npcSpawns.remove(npc.spawnRef);
    npc.removeFromParent();
    if (marker != null) {
      _mapScopedEntities.remove(marker);
      marker.removeFromParent();
    }
    controller.movePlayerStep(0, 0);
  }

  /// Alerts `npcId`, walks them over to the player, and turns both face-to-face.
  Future<void> approachPlayerWithNpc(
    String npcId, {
    String emote = '!',
    Color emoteColor = const Color(0xFFF3A833),
  }) async {
    final npc = _findNpcComponent(npcId);
    if (npc == null || _switchingMap || _isoMap == null) return;

    inputLocked = true;
    if (_player != null) {
      npc.faceToward(_player!.position);
    }
    npc.triggerReaction(emote, emoteColor, bounce: false);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!isMounted || _switchingMap) {
      inputLocked = false;
      return;
    }

    final dx = npc.gx - controller.playerCol;
    final dy = npc.gy - controller.playerRow;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist > 1.55) {
      final rawStopGx = controller.playerCol + (dx / dist) * 1.35;
      final rawStopGy = controller.playerRow + (dy / dist) * 1.35;
      final (stopGx, stopGy) = _nearestWalkableSpot(
        _isoMap!,
        rawStopGx,
        rawStopGy,
      );
      await npc.walkToGrid(stopGx, stopGy);
    }
    if (_player != null) {
      npc.faceToward(_player!.position);
      _player!.faceToward(npc.position);
    }
  }

  /// Walks `npcId` back to their fixed post and unlocks player movement.
  Future<void> returnNpcHome(String npcId) async {
    final npc = _findNpcComponent(npcId);
    if (npc != null && isMounted && !_switchingMap) {
      await npc.walkToGrid(
        npc.homeGx,
        npc.homeGy,
        endFacing: npc.homeIdleState,
      );
    }
    inputLocked = false;
  }

  void _checkLockedDoorProximity() {
    if (inputLocked ||
        _switchingMap ||
        controller.inWhiteRoom ||
        controller.currentMapFolder != 'campus') {
      return;
    }
    final nearDoor = _isoMap?.doorNear(
      controller.playerCol,
      controller.playerRow,
      margin: 1.15,
    );
    if (nearDoor == null || nearDoor.toFolder != _lastBlockedDoorFolder) {
      _lastBlockedDoorFolder = null;
    }
    if (nearDoor == null ||
        nearDoor.toFolder == null ||
        nearDoor.toFolder == _lastBlockedDoorFolder) {
      return;
    }
    final lock = controller.checkDoorAccess(nearDoor);
    if (lock == null) return;
    _lastBlockedDoorFolder = nearDoor.toFolder;
    onLockedDoorApproach?.call(nearDoor, lock);
  }

  /// Steps the player back from a sealed doorway onto the walkway after an off-limits warning.
  void nudgePlayerBackFromDoor(IsoMapDoor door) {
    final bool southFacing = door.rect[2] > door.rect[3];
    final double dirX = southFacing ? 0.0 : 1.0;
    final double dirY = southFacing ? 1.0 : 0.0;
    for (int i = 0; i < 8; i++) {
      controller.movePlayerBy(dirX * 0.26, dirY * 0.26);
    }
    _syncPlayerInMap(0);
  }

  /// Rotates `npcId` to face the player sprite during dialogue.
  void faceNpcTowardPlayer(String? npcId) {
    if (npcId == null || _player == null) return;
    final targetId = npcId.toLowerCase();
    for (final comp in _mapScopedEntities) {
      if (comp is _NpcV3Component && comp.npcId == targetId) {
        comp.faceToward(_player!.position);
        if (controller.inWhiteRoom) _player!.faceToward(comp.position);
        break;
      }
    }
  }

  /// Plays a celebratory bounce or alert bubble over `npcId`.
  void triggerNpcReaction(
    String? npcId, {
    required String emote,
    required Color color,
    bool bounce = true,
  }) {
    if (npcId == null) return;
    final targetId = npcId.toLowerCase();
    for (final comp in _mapScopedEntities) {
      if (comp is _NpcV3Component && comp.npcId == targetId) {
        comp.triggerReaction(emote, color, bounce: bounce);
        break;
      }
    }
  }

  /// Plays squash-and-stretch bounce plus sparkle/scan burst on interacted prop.
  Future<void> playObjectInteractFx({
    required ContextActionKind kind,
    String? floatingLabel,
  }) async {
    final mapComp = _isoMap;
    if (mapComp == null || !mapComp.isLoadedMap || _switchingMap) return;

    final Set<String> names;
    final Color primary;
    final Color secondary;
    final bool scanRing;
    final String? label;

    switch (kind) {
      case ContextActionKind.restockShelf:
        names = OroquietaCampaignController.supplyPropNames;
        primary = const Color(0xFFF3A833);
        secondary = const Color(0xFF38E8FF);
        scanRing = false;
        label = floatingLabel;
        break;
      case ContextActionKind.inspectRack:
        names = OroquietaCampaignController.rackPropNames;
        primary = const Color(0xFF38E8FF);
        secondary = const Color(0xFF22C55E);
        scanRing = true;
        label = floatingLabel ?? 'LINKING RACK';
        break;
      case ContextActionKind.openWorkstation:
        names = OroquietaCampaignController.pcPropNames;
        primary = const Color(0xFF38E8FF);
        secondary = const Color(0xFFFFFFFF);
        scanRing = true;
        label = floatingLabel ?? 'BOOTING PC';
        break;
      case ContextActionKind.openFieldLab:
        names = OroquietaCampaignController.fieldLabPropNames;
        primary = const Color(0xFF4ADE80);
        secondary = const Color(0xFFF3A833);
        scanRing = true;
        label = floatingLabel ?? 'OPENING LAB';
        break;
      default:
        return;
    }

    final obj = mapComp.bounceNearestEquipment(
      controller.playerCol,
      controller.playerRow,
      matchingNames: names,
    );
    final Vector2 burstPos = obj != null
        ? Vector2(obj.basePos.x, obj.basePos.y - obj.sprite.size.y * 0.55)
        : mapComp.gridToWorld(controller.playerCol, controller.playerRow) -
              Vector2(0, 30);

    mapComp.add(
      InteractionBurstEffectComponent(
        position: burstPos,
        primaryColor: primary,
        secondaryColor: secondary,
        showScanRing: scanRing,
        floatingLabel: label,
      ),
    );

    if (scanRing && isMounted) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  /// Projects a speaking character's head position into Flame widget coordinates.
  Offset? screenHeadForNpc(String? npcId) {
    if (_switchingMap ||
        npcId == null ||
        _loadedFolder != controller.currentMapFolder ||
        size.x <= 0 ||
        size.y <= 0) {
      return null;
    }

    final targetId = npcId.toLowerCase();
    Vector2? feetWorld;
    if (targetId == 'player' && _player != null) {
      feetWorld = _player!.position;
    } else {
      for (final comp in _mapScopedEntities) {
        if (comp is _NpcV3Component && comp.npcId == targetId) {
          feetWorld = comp.position;
          break;
        }
      }
    }
    if (feetWorld == null) return null;

    final camPos = camera.viewfinder.position;
    final zoom = camera.viewfinder.zoom;
    final sx = size.x * 0.5 + (feetWorld.x - camPos.x) * zoom;
    final sy = size.y * 0.5 + ((feetWorld.y - 66.0) - camPos.y) * zoom;
    if (sx < 0 || sx > size.x || sy < 0 || sy > size.y) {
      return null;
    }
    return Offset(sx, sy);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (_switchingMap || inputLocked) return;
    final center = size / 2;
    final delta = event.canvasPosition - center;
    if (delta.length > 18) {
      final norm = delta.normalized();
      controller.movePlayerBy(
        (norm.x + norm.y) * 0.55,
        (norm.y - norm.x) * 0.55,
      );
    }
  }
}

enum _IsoFacing { se, sw, ne, nw, s, n, e, w }

_IsoFacing _facingFromWorldDelta(double vx, double vy) {
  final deg = math.atan2(vy, vx) * 180.0 / math.pi;
  if (deg >= -22.5 && deg < 22.5) return _IsoFacing.e;
  if (deg >= 22.5 && deg < 67.5) return _IsoFacing.se;
  if (deg >= 67.5 && deg < 112.5) return _IsoFacing.s;
  if (deg >= 112.5 && deg < 157.5) return _IsoFacing.sw;
  if (deg >= -67.5 && deg < -22.5) return _IsoFacing.ne;
  if (deg >= -112.5 && deg < -67.5) return _IsoFacing.n;
  if (deg >= -157.5 && deg < -112.5) return _IsoFacing.nw;
  return _IsoFacing.w;
}

IsoCharAnimState _animStateForFacing(
  _IsoFacing facing, {
  required bool walking,
}) {
  switch (facing) {
    case _IsoFacing.se:
      return walking ? IsoCharAnimState.walkSE : IsoCharAnimState.idleSE;
    case _IsoFacing.sw:
      return walking ? IsoCharAnimState.walkSW : IsoCharAnimState.idleSW;
    case _IsoFacing.ne:
      return walking ? IsoCharAnimState.walkNE : IsoCharAnimState.idleNE;
    case _IsoFacing.nw:
      return walking ? IsoCharAnimState.walkNW : IsoCharAnimState.idleNW;
    case _IsoFacing.s:
      return walking ? IsoCharAnimState.walkS : IsoCharAnimState.idleS;
    case _IsoFacing.n:
      return walking ? IsoCharAnimState.walkN : IsoCharAnimState.idleN;
    case _IsoFacing.e:
      return walking ? IsoCharAnimState.walkE : IsoCharAnimState.idleE;
    case _IsoFacing.w:
      return walking ? IsoCharAnimState.walkW : IsoCharAnimState.idleW;
  }
}

class _PlayerV3Component
    extends SpriteAnimationGroupComponent<IsoCharAnimState> {
  _PlayerV3Component({
    required Map<IsoCharAnimState, SpriteAnimation> animationsMap,
  }) : super(
         animations: animationsMap,
         current: IsoCharAnimState.idleS,
         size: Vector2(48, 72),
         anchor: FlameSpriteRegistry.characterFeetAnchor,
         paint: FlameSpriteRegistry.pixelPaint(),
       );

  static final Paint _ringPaint = Paint()
    ..color = const Color(0xAA38E8FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8;

  _IsoFacing _facing = _IsoFacing.s;
  double _walkHoldSec = 0;
  bool hiddenInBus = false;
  String? _cachedName;
  TextPainter? _cachedTag;

  void tickIdleHold(double dt) {
    if (_walkHoldSec > 0) {
      _walkHoldSec = math.max(0.0, _walkHoldSec - dt);
      if (_walkHoldSec == 0) {
        current = _animStateForFacing(_facing, walking: false);
      }
    }
  }

  void faceToward(Vector2 targetPos) {
    final dx = targetPos.x - position.x;
    final dy = targetPos.y - position.y;
    if (dx.abs() < 1.0 && dy.abs() < 1.0) return;
    _facing = _facingFromWorldDelta(dx, dy);
    _walkHoldSec = 0;
    current = _animStateForFacing(_facing, walking: false);
  }

  void updateDirectionAndMotion(double dGx, double dGy) {
    final moving = dGx.abs() > 0.001 || dGy.abs() > 0.001;
    if (moving) {
      _walkHoldSec = 0.12;
      _facing = _facingFromWorldDelta(dGx - dGy, (dGx + dGy) * 0.5);
    }
    current = _animStateForFacing(_facing, walking: moving || _walkHoldSec > 0);
  }

  @override
  void render(Canvas canvas) {
    if (hiddenInBus) return;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(17.5, 65.5), width: 20, height: 6.5),
      _charCastShadowPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(24, 65.5), width: 19, height: 7.5),
      _charContactShadowPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(24, 66), width: 30, height: 12),
      _ringPaint,
    );
    super.render(canvas);
    final nick = NetTraceAppState.instance.nickname.toUpperCase();
    if (_cachedName != nick || _cachedTag == null) {
      _cachedName = nick;
      _cachedTag = _buildTag(nick, const Color(0xFF38E8FF));
    }
    _cachedTag!.paint(canvas, Offset(24 - _cachedTag!.width / 2, 70));
  }
}

class _NpcV3Component extends SpriteAnimationGroupComponent<IsoCharAnimState> {
  _NpcV3Component({
    required this.npcId,
    required String label,
    required Map<IsoCharAnimState, SpriteAnimation> animationsMap,
    required IsoCharAnimState initialState,
    required this.mapRef,
    required this.spawnRef,
    required this.marker,
    required this.gx,
    required this.gy,
    this.strollTarget,
    required Vector2 position,
    required super.priority,
  }) : homeGx = gx,
       homeGy = gy,
       homeIdleState = initialState,
       _tag = _buildTag(label, const Color(0xFFFFFFFF)),
       _baseY = position.y,
       _strollPauseSec = 1.4 + ((gx + gy) % 2.0),
       super(
         animations: animationsMap,
         current: initialState,
         size: Vector2(48, 72),
         anchor: FlameSpriteRegistry.characterFeetAnchor,
         position: position,
         paint: FlameSpriteRegistry.pixelPaint(),
       );

  final String npcId;
  final IsoMapComponent mapRef;
  final IsoNpcSpawn spawnRef;
  final _QuestMarkerV3? marker;
  double homeGx;
  double homeGy;
  (double, double)? strollTarget;
  final IsoCharAnimState homeIdleState;
  double gx;
  double gy;
  double _baseY;
  final TextPainter _tag;

  double _reactionSec = 0.0;
  bool _reactionBounce = false;
  String? _reactionEmote;
  Color _reactionColor = const Color(0xFFF3A833);
  double _idleTime = 0.0;
  double _ambientEmoteCooldown = 4.5;
  int _ambientEmoteIdx = 0;

  double _strollPauseSec;
  bool _strollingToAlt = true;
  bool _strollActive = false;

  double? _walkTargetGx;
  double? _walkTargetGy;
  double _walkRemainingSec = 0.0;
  IsoCharAnimState? _walkEndState;
  Completer<void>? _walkCompleter;
  final Queue<Vector2> _followTrail = Queue<Vector2>();
  Vector2? _lastFollowPoint;

  void faceToward(Vector2 targetPos) {
    final dx = targetPos.x - position.x;
    final dy = targetPos.y - _baseY;
    if (dx.abs() < 1.0 && dy.abs() < 1.0) return;
    current = _animStateForFacing(
      _facingFromWorldDelta(dx, dy),
      walking: false,
    );
  }

  void _followPlayer(double dt) {
    final player = mapRef.playerFeet;
    final here = Vector2(gx, gy);
    if (here.distanceToSquared(player) <= 1.45 * 1.45 &&
        _clearFollowPath(here, player)) {
      _followTrail.clear();
      _lastFollowPoint = null;
      faceToward(mapRef.gridToWorld(player.x, player.y));
      return;
    }
    final previous = _lastFollowPoint;
    if (previous == null || previous.distanceToSquared(player) > 0.0049) {
      _followTrail.add(player.clone());
      _lastFollowPoint = player.clone();
    }
    while (_followTrail.isNotEmpty &&
        here.distanceToSquared(_followTrail.first) <= 0.0025) {
      _followTrail.removeFirst();
    }
    if (_followTrail.isEmpty) {
      faceToward(mapRef.gridToWorld(player.x, player.y));
      return;
    }

    final delta = _followTrail.first - here;
    final step = math.min(delta.length, 5.4 * dt.clamp(0.0, 0.05));
    final next = here + delta.normalized() * step;
    if (mapRef.blocked(next.x, next.y, r: 0.12)) return;
    _placeOnGrid(next.x, next.y);
    current = _animStateForFacing(
      _facingFromWorldDelta(delta.x - delta.y, (delta.x + delta.y) * 0.5),
      walking: true,
    );
  }

  bool _clearFollowPath(Vector2 start, Vector2 end) {
    final delta = end - start;
    final samples = (delta.length / 0.12).ceil();
    for (var i = 1; i < samples; i++) {
      final point = start + delta * (i / samples);
      if (mapRef.blocked(point.x, point.y, r: 0.12)) return false;
    }
    return true;
  }

  void _placeOnGrid(double nextGx, double nextGy) {
    gx = spawnRef.gx = nextGx;
    gy = spawnRef.gy = nextGy;
    final worldPos = mapRef.gridToWorld(gx, gy);
    position.setFrom(worldPos);
    _baseY = worldPos.y;
    priority = mapRef.priorityFor(gx, gy);
    marker?.syncTo(worldPos, priority + 3);
  }

  void triggerReaction(String emote, Color color, {bool bounce = true}) {
    _reactionEmote = emote;
    _reactionColor = color;
    _reactionBounce = bounce;
    _reactionSec = 0.75;
  }

  /// Steps this NPC smoothly toward (`targetGx`, `targetGy`) by at most
  /// `maxStep` grid units while respecting map solids and updating walk anim.
  void stepTowardGrid(double targetGx, double targetGy, double maxStep) {
    final dGx = targetGx - gx;
    final dGy = targetGy - gy;
    final dist = math.sqrt(dGx * dGx + dGy * dGy);
    if (dist <= 0.05) {
      current = _animStateForFacing(
        _facingFromWorldDelta(dGx - dGy, (dGx + dGy) * 0.5),
        walking: false,
      );
      return;
    }
    final step = math.min(dist, maxStep);
    final double stepX = (dGx / dist) * step;
    final double stepY = (dGy / dist) * step;
    bool moved = false;
    if (!mapRef.blocked(gx + stepX, gy + stepY)) {
      gx += stepX;
      gy += stepY;
      moved = true;
    } else if (!mapRef.blocked(gx + stepX, gy)) {
      gx += stepX;
      moved = true;
    } else if (!mapRef.blocked(gx, gy + stepY)) {
      gy += stepY;
      moved = true;
    }
    if (moved) {
      spawnRef.gx = gx;
      spawnRef.gy = gy;
      final worldPos = mapRef.gridToWorld(gx, gy);
      position.setFrom(worldPos);
      _baseY = worldPos.y;
      priority = mapRef.priorityFor(gx, gy);
      marker?.syncTo(worldPos, priority + 3);
      current = _animStateForFacing(
        _facingFromWorldDelta(dGx - dGy, (dGx + dGy) * 0.5),
        walking: true,
      );
    }
  }

  Future<void> walkToGrid(
    double targetGx,
    double targetGy, {
    IsoCharAnimState? endFacing,
    Duration timeout = const Duration(milliseconds: 1400),
  }) {
    _finishWalk();
    _walkTargetGx = targetGx;
    _walkTargetGy = targetGy;
    _walkEndState = endFacing;
    _walkRemainingSec = timeout.inMilliseconds / 1000.0;
    final completer = Completer<void>();
    _walkCompleter = completer;
    return completer.future;
  }

  void _finishWalk({bool snapToTarget = false}) {
    final targetGx = _walkTargetGx;
    final targetGy = _walkTargetGy;
    if (snapToTarget && targetGx != null && targetGy != null) {
      gx = targetGx;
      gy = targetGy;
      spawnRef.gx = gx;
      spawnRef.gy = gy;
      final worldPos = mapRef.gridToWorld(gx, gy);
      position.setFrom(worldPos);
      _baseY = worldPos.y;
      priority = mapRef.priorityFor(gx, gy);
      marker?.syncTo(worldPos, priority + 3);
    }
    if (_walkEndState != null) {
      current = _walkEndState!;
    }
    _walkTargetGx = null;
    _walkTargetGy = null;
    _walkEndState = null;
    _walkRemainingSec = 0.0;
    final completer = _walkCompleter;
    _walkCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  @override
  void onRemove() {
    _finishWalk();
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final tGx = _walkTargetGx;
    final tGy = _walkTargetGy;
    if (tGx != null && tGy != null) {
      final stepDt = dt.clamp(0.0, 0.05);
      _walkRemainingSec -= stepDt;
      final dGx = tGx - gx;
      final dGy = tGy - gy;
      final dist = math.sqrt(dGx * dGx + dGy * dGy);
      const npcWalkSpeed = 3.6;
      final maxStep = npcWalkSpeed * stepDt;
      if (dist <= 0.08 || _walkRemainingSec <= 0) {
        final facing =
            _walkEndState ??
            (dist > 0.01
                ? _animStateForFacing(
                    _facingFromWorldDelta(dGx - dGy, (dGx + dGy) * 0.5),
                    walking: false,
                  )
                : current);
        _walkEndState = facing;
        _finishWalk(snapToTarget: !mapRef.blocked(tGx, tGy));
      } else {
        final step = math.min(dist, maxStep);
        final double stepX = (dGx / dist) * step;
        final double stepY = (dGy / dist) * step;
        bool moved = false;
        if (!mapRef.blocked(gx + stepX, gy + stepY)) {
          gx += stepX;
          gy += stepY;
          moved = true;
        } else if (!mapRef.blocked(gx + stepX, gy)) {
          gx += stepX;
          moved = true;
        } else if (!mapRef.blocked(gx, gy + stepY)) {
          gy += stepY;
          moved = true;
        }
        if (!moved) {
          _walkEndState = _animStateForFacing(
            _facingFromWorldDelta(dGx - dGy, (dGx + dGy) * 0.5),
            walking: false,
          );
          _finishWalk(snapToTarget: false);
        } else {
          spawnRef.gx = gx;
          spawnRef.gy = gy;
          final worldPos = mapRef.gridToWorld(gx, gy);
          position.setFrom(worldPos);
          _baseY = worldPos.y;
          priority = mapRef.priorityFor(gx, gy);
          marker?.syncTo(worldPos, priority + 3);
          current = _animStateForFacing(
            _facingFromWorldDelta(dGx - dGy, (dGx + dGy) * 0.5),
            walking: true,
          );
        }
      }
    }
    if (_reactionSec > 0) {
      _reactionSec = math.max(0.0, _reactionSec - dt);
      if (_reactionBounce) {
        final t = _reactionSec / 0.75;
        position.y = _baseY - math.sin(t * math.pi * 2).abs() * 7.0;
      }
      if (_reactionSec == 0) {
        position.y = _baseY;
        _reactionEmote = null;
      }
    }

    final bool motion = NetTraceAppState.instance.backgroundMotion;
    final parentGame = findParent<FlameGame>();
    final bool locked =
        parentGame is OroquietaFlameGame && parentGame.inputLocked;
    final patrol = strollTarget;

    if (npcId == 'ping' &&
        mapRef.folder == WhiteRoomStep.folder &&
        parentGame is OroquietaFlameGame) {
      if (parentGame.controller.tutorialStep.index >=
          WhiteRoomStep.supplies.index) {
        if (!locked) _followPlayer(dt);
      } else if (gx != homeGx || gy != homeGy) {
        _followTrail.clear();
        _lastFollowPoint = null;
        _placeOnGrid(homeGx, homeGy);
        current = homeIdleState;
      }
    }

    if (_walkTargetGx == null && patrol != null && motion && !locked) {
      final pdx = mapRef.playerFeet.x - gx;
      final pdy = mapRef.playerFeet.y - gy;
      final playerTooClose = pdx * pdx + pdy * pdy < 2.4 * 2.4;
      final stepDt = dt.clamp(0.0, 0.05);

      if (playerTooClose) {
        if (_strollActive) {
          _strollActive = false;
          faceToward(
            mapRef.gridToWorld(mapRef.playerFeet.x, mapRef.playerFeet.y),
          );
        }
      } else if (_strollPauseSec > 0) {
        _strollPauseSec = math.max(0.0, _strollPauseSec - stepDt);
      } else {
        final (tx, ty) = _strollingToAlt ? patrol : (homeGx, homeGy);
        final dGx = tx - gx;
        final dGy = ty - gy;
        final dist = math.sqrt(dGx * dGx + dGy * dGy);
        if (dist <= 0.1) {
          _strollActive = false;
          _strollingToAlt = !_strollingToAlt;
          _strollPauseSec = 2.4;
          current = _animStateForFacing(
            _facingFromWorldDelta(dGx - dGy, (dGx + dGy) * 0.5),
            walking: false,
          );
        } else {
          final step = math.min(dist, 1.55 * stepDt);
          final nextGx = gx + (dGx / dist) * step;
          final nextGy = gy + (dGy / dist) * step;
          if (mapRef.blocked(nextGx, nextGy)) {
            _strollActive = false;
            _strollingToAlt = !_strollingToAlt;
            _strollPauseSec = 2.0;
          } else {
            _strollActive = true;
            gx = nextGx;
            gy = nextGy;
            spawnRef.gx = gx;
            spawnRef.gy = gy;
            final worldPos = mapRef.gridToWorld(gx, gy);
            position.setFrom(worldPos);
            _baseY = worldPos.y;
            priority = mapRef.priorityFor(gx, gy);
            marker?.syncTo(worldPos, priority + 3);
            current = _animStateForFacing(
              _facingFromWorldDelta(dGx - dGy, (dGx + dGy) * 0.5),
              walking: true,
            );
          }
        }
      }
    }

    if (_walkTargetGx == null && !_strollActive && motion) {
      _idleTime += dt.clamp(0.0, 0.05);
      scale.y = 1.0 + math.sin(_idleTime * 2.4 + gx + gy) * 0.018;
      if (npcId == 'ping' && _reactionSec <= 0) {
        _ambientEmoteCooldown -= dt.clamp(0.0, 0.05);
        if (_ambientEmoteCooldown <= 0) {
          _ambientEmoteCooldown = 6.5;
          _ambientEmoteIdx++;
          triggerReaction(
            _ambientEmoteIdx.isEven ? '♪' : '...',
            const Color(0xFF38E8FF),
            bounce: false,
          );
        }
      }
    } else if (scale.y != 1.0) {
      scale.y = 1.0;
    }
  }

  @override
  void render(Canvas canvas) {
    final bool isCat = npcId == 'ping';
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(isCat ? 19.0 : 17.5, 65.5),
        width: isCat ? 15.0 : 20.0,
        height: isCat ? 5.0 : 6.5,
      ),
      _charCastShadowPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(24, 65.5),
        width: isCat ? 14.0 : 19.0,
        height: isCat ? 5.5 : 7.5,
      ),
      _charContactShadowPaint,
    );
    super.render(canvas);
    _tag.paint(canvas, Offset(24 - _tag.width / 2, 70));
    if (_reactionSec > 0 && _reactionEmote != null) {
      final bubble = RRect.fromRectAndRadius(
        const Rect.fromLTWH(13, -18, 22, 15),
        const Radius.circular(3),
      );
      canvas.drawRRect(bubble, Paint()..color = const Color(0xEE0B1220));
      canvas.drawRRect(
        bubble,
        Paint()
          ..color = _reactionColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: _reactionEmote,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: _reactionColor,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(24 - tp.width / 2, -10.5 - tp.height / 2));
    }
  }
}

class _QuestMarkerV3 extends PositionComponent {
  _QuestMarkerV3({
    required this.npcId,
    required this.baseY,
    required super.position,
    required super.priority,
  }) : super(size: Vector2(22, 22), anchor: Anchor.bottomCenter);

  final String npcId;
  double baseY;
  QuestMarkerKind kind = QuestMarkerKind.none;
  double _bobSec = 0.0;

  void syncTo(Vector2 npcWorldPos, int newPriority) {
    baseY = npcWorldPos.y - 68;
    position.x = npcWorldPos.x;
    if (kind == QuestMarkerKind.none) {
      position.y = baseY;
    }
    priority = newPriority;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (kind == QuestMarkerKind.none) return;
    _bobSec += dt;
    position.y = baseY - math.sin(_bobSec * 4.5) * 3.0;
  }

  @override
  void render(Canvas canvas) {
    if (kind == QuestMarkerKind.none) return;
    final (String symbol, Color accent) = switch (kind) {
      QuestMarkerKind.mainAccept => ('!', HudPalette.blue),
      QuestMarkerKind.mainTurnIn => ('?', HudPalette.blue),
      QuestMarkerKind.sideQuest => ('!', const Color(0xFF38E8FF)),
      QuestMarkerKind.roomLead => ('!', const Color(0xFFFACC15)),
      QuestMarkerKind.none => ('', const Color(0xFF000000)),
    };
    final rrect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3, 2, 16, 16),
      const Radius.circular(4),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0xEE0B1220));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: symbol,
        style: TextStyle(
          fontFamily: 'Silkscreen',
          color: accent,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(11 - tp.width / 2, 10 - tp.height / 2));
  }
}

class _DoorTagComponent extends PositionComponent {
  _DoorTagComponent({
    required this.text,
    required this.isObjective,
    required super.position,
    required super.priority,
  });

  final String text;
  final bool Function() isObjective;
  final Map<Color, TextPainter> _tags = {};

  @override
  void render(Canvas canvas) {
    final color = isObjective() ? HudPalette.blue : HudPalette.amber;
    final tag = _tags.putIfAbsent(color, () => _buildTag('[$text]', color));
    tag.paint(canvas, Offset(-tag.width / 2, -tag.height / 2));
  }

  @override
  void onRemove() {
    for (final tag in _tags.values) {
      tag.dispose();
    }
    _tags.clear();
    super.onRemove();
  }
}

final Paint _charContactShadowPaint = Paint()..color = const Color(0x6E040814);

final Paint _charCastShadowPaint = Paint()..color = const Color(0x32040814);

TextPainter _buildTag(String text, Color color) {
  return TextPainter(
    text: TextSpan(
      text: ' $text ',
      style: TextStyle(
        fontFamily: 'Silkscreen',
        color: color,
        backgroundColor: const Color(0xC2090E1A),
        fontSize: 7.5,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
}

class _RackFaultBeaconComponent extends PositionComponent {
  _RackFaultBeaconComponent({
    required this.isRepaired,
    required super.position,
    required super.priority,
  });

  final bool Function() isRepaired;
  double _phase = 0.0;
  TextPainter? _faultTag;
  TextPainter? _onlineTag;
  final Paint _ringPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8;

  @override
  void update(double dt) {
    super.update(dt);
    _phase = (_phase + dt * 3.2) % (math.pi * 2);
  }

  @override
  void render(Canvas canvas) {
    final bool ok = isRepaired();
    final Color accent = ok ? const Color(0xFF22C55E) : const Color(0xFFF97316);
    final double pulse = 0.5 + 0.5 * math.sin(_phase);
    final double bobY = -3.0 * pulse;

    _ringPaint.color = accent.withValues(alpha: 0.35 + 0.45 * pulse);
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(0, 26),
        width: 34 + 8 * pulse,
        height: 14 + 4 * pulse,
      ),
      _ringPaint,
    );

    final tag = ok
        ? (_onlineTag ??= _buildTag('RACK ONLINE', accent))
        : (_faultTag ??= _buildTag('FAULT · NULL-0', accent));
    tag.paint(canvas, Offset(-tag.width / 2, -tag.height / 2 + bobY));
  }

  @override
  void onRemove() {
    _faultTag?.dispose();
    _onlineTag?.dispose();
    super.onRemove();
  }
}
