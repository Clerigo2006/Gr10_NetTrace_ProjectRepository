import 'dart:async';
import 'dart:convert';
import 'dart:math' show sqrt;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/campaign_cutscene_modal.dart';
import 'package:nettrace_development/campaign/campaign_modals.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/classroom/classroom_screen.dart';
import 'package:nettrace_development/flame/flame_sprite_registry.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/flame/oroquieta_flame_game.dart';
import 'package:nettrace_development/flame/world_lighting_fx.dart';
import 'package:nettrace_development/sandbox/device_inspector_modal.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/top_bar_modals.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/virtual_thumbstick.dart';

class IsometricCampusScreen extends StatefulWidget {
  const IsometricCampusScreen({super.key, this.initialSave});

  final CampaignSaveSlot? initialSave;

  @override
  State<IsometricCampusScreen> createState() => _IsometricCampusScreenState();
}

enum _PauseChoice { resume, tour, brief, save, mainMenu }

class _IsometricCampusScreenState extends State<IsometricCampusScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late final OroquietaCampaignController _controller;
  late final OroquietaFlameGame _flameGame;
  final FocusNode _keyboardFocus = FocusNode();
  final Set<LogicalKeyboardKey> _heldKeys = <LogicalKeyboardKey>{};

  String? _notificationText;
  bool _notificationIsReward = false;
  Timer? _notificationTimer;
  late final AnimationController _bannerController;
  late final Animation<Offset> _bannerSlide;
  late final AnimationController _roomTransitionController;
  late final Animation<double> _roomTransition;
  bool _changingMap = false;
  bool _encounterRunning = false;
  bool _playingBusArrival = false;
  late bool _opening;
  bool _kitOpen = false;
  bool _pauseOpen = false;
  int? _tourStepIndex;
  int? _pendingUnlockShowcaseChapter;
  final Set<int> _shownEvidenceWallChapters = <int>{};
  final GlobalKey _worldCanvasKey = GlobalKey();

  Future<String?> _captureWorldThumbnail() async {
    try {
      final renderObject = _worldCanvasKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary ||
          !renderObject.hasSize ||
          renderObject.debugNeedsPaint) {
        return _controller.latestPreviewBase64;
      }
      final ratio = (160.0 / renderObject.size.width).clamp(0.12, 0.35);
      final image = await renderObject.toImage(pixelRatio: ratio);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) return _controller.latestPreviewBase64;
        final encoded = base64Encode(data.buffer.asUint8List());
        _controller.latestPreviewBase64 = encoded;
        return encoded;
      } finally {
        image.dispose();
      }
    } catch (_) {
      return _controller.latestPreviewBase64;
    }
  }

  @override
  void initState() {
    super.initState();
    _opening = widget.initialSave == null;
    WidgetsBinding.instance.addObserver(this);
    _bannerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _bannerSlide =
        Tween<Offset>(
          begin: const Offset(-1.25, 0.0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _bannerController,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );
    _roomTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 125),
      reverseDuration: const Duration(milliseconds: 190),
    );
    _roomTransition = _roomTransitionController.drive(
      CurveTween(curve: Curves.easeInOut),
    );
    _controller = OroquietaCampaignController(
      initialSave: widget.initialSave,
      enforceNpcQuestLoop: true,
    );
    GameAudioService.instance.setMusicScene(
      GameMusicScene.forMapFolder(_controller.currentMapFolder),
    );
    _flameGame = OroquietaFlameGame(controller: _controller)
      ..onNpcSightEncounter = _handleSightEncounter
      ..onLockedDoorApproach = _handleLockedDoorApproach;
    _clueCount = _controller.discoveredGhostClues.length;
    _controller.addListener(_onControllerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (_opening) {
        _flameGame.paused = true;
        await showCampaignCutsceneModal(
          context: context,
          cutscene: CampaignStoryData.cutsceneOpening,
        );
        if (!mounted) return;
        final choice = await showCampaignDialogueModal(
          context: context,
          pages: CampaignStoryData.whiteRoomOffer,
          sceneAsset:
              'assets/images/cutscenes/${CampaignStoryData.whiteRoomScene}.png',
          instructionTargets: _controller.instructionTargets,
          requireChoice: true,
        );
        if (!mounted) return;
        setState(() => _opening = false);
        _keyboardFocus.requestFocus();
        _flameGame.paused = false;
        if (choice == CampaignStoryData.skipWhiteRoomChoice) {
          await _playBusDropoffThenWelcome();
        } else {
          await _transitionMap(
            _controller.enterWhiteRoomTutorial,
            covered: true,
          );
        }
      } else {
        // Resuming from a save slot drops the player right where they saved
        // without replaying the chapter intro dialogue popup.
        _controller.markIntroShown();
      }
    });
  }

  Future<String?> _showDialogue(List<DialoguePage> pages, {String? speakerId}) {
    return showCampaignDialogueModal(
      context: context,
      pages: pages,
      defaultSpeakerId: speakerId,
      anchorForSpeaker: _flameGame.screenHeadForNpc,
      instructionTargets: _controller.instructionTargets,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _clearMovementInputs();
      _flameGame.paused = true;
      _controller.saveProgress();
    } else if (state == AppLifecycleState.resumed) {
      if (!_pauseOpen && !_opening) {
        _flameGame.paused = false;
      }
      if (PlayerDatabaseService.instance.activeUid != null) {
        unawaited(PlayerDatabaseService.instance.syncCurrentState());
      }
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _clearMovementInputs() {
    _heldKeys.clear();
    _flameGame.keyInput.setZero();
    _flameGame.moveInput.setZero();
  }

  late int _clueCount;

  void _onControllerChanged() {
    GameAudioService.instance.setMusicScene(
      GameMusicScene.forMapFolder(_controller.currentMapFolder),
    );
    final count = _controller.discoveredGhostClues.length;
    if (count > _clueCount) GameSfx.clue.play();
    _clueCount = count;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GameAudioService.instance.setMusicScene(GameMusicScene.menu);
    WidgetsBinding.instance.removeObserver(this);
    _notificationTimer?.cancel();
    _bannerController.dispose();
    _roomTransitionController.dispose();
    _clearMovementInputs();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _flameGame.disposeLightingUniforms();
    _keyboardFocus.dispose();
    super.dispose();
  }

  void _setMoveVector(Offset screenDir) {
    _flameGame.moveInput.setValues(screenDir.dx, screenDir.dy);
  }

  void _clearNotificationImmediate() {
    _notificationTimer?.cancel();
    _bannerController.reset();
    if (_notificationText != null) {
      setState(() => _notificationText = null);
    }
  }

  Future<void> _hideSlideNotification() async {
    _notificationTimer?.cancel();
    if (!mounted || _notificationText == null) return;
    await _bannerController.reverse();
    if (mounted) {
      setState(() => _notificationText = null);
    }
  }

  void _showSlideNotification(String text, {required bool isReward}) {
    _notificationTimer?.cancel();
    setState(() {
      _notificationText = text;
      _notificationIsReward = isReward;
    });
    _bannerController.forward(from: 0.0);
    _notificationTimer = Timer(const Duration(seconds: 3), () {
      unawaited(_hideSlideNotification());
    });
  }

  void _showToast(String text) => _showSlideNotification(text, isReward: false);

  void _showRewardBanner(String text, {GameSfx sound = GameSfx.reward}) {
    sound.play();
    _showSlideNotification(text, isReward: true);
  }

  Future<void> _handlePostTaskMentorCheckOutAndHandoff() async {
    if (_encounterRunning ||
        !mounted ||
        !_controller.enforceNpcQuestLoop ||
        _controller.questPhase != ChapterQuestPhase.readyToTurnIn ||
        _controller.isCampaignCompleted) {
      return;
    }

    _encounterRunning = true;
    _clearMovementInputs();
    final String finishedMentorId = _controller.currentChapter.targetNpcId;
    final String finishedTitle = _controller.currentChapter.title;
    final mentorInfo = FlameSpriteRegistry.infoFor(finishedMentorId);

    try {
      // 1. Original task mentor walks over to check on the player and ask if done.
      await _flameGame.spawnAndApproachMentor(
        finishedMentorId,
        emote: '?',
        emoteColor: HudPalette.green,
      );
      if (!mounted) return;

      const String confirmLabel = 'Yes, I am done! Check my fix.';
      const String deferLabel = 'Not yet, let me double-check.';
      final picked = await _showDialogue([
        DialoguePage(
          speakerName: mentorInfo.displayName.toUpperCase(),
          speakerRole: mentorInfo.role.toUpperCase(),
          portraitAsset: mentorInfo.portraitAsset,
          text:
              'Checking in on your work for $finishedTitle! Ready for me to verify the fix?',
          choices: const [
            DialogueChoice(
              label: confirmLabel,
              isQuestion: false,
              advancesAfter: true,
            ),
            DialogueChoice(
              label: deferLabel,
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
      ], speakerId: finishedMentorId);
      if (!mounted) return;

      if (picked == deferLabel) {
        await _flameGame.dismissOrReturnMentor(finishedMentorId);
        return;
      }

      // 2. Turn in the completed chapter, celebrate, award badge, and clear NPC.
      final outcome = _controller.interactWithNpc(finishedMentorId);
      if (outcome.celebrateNpc) {
        _flameGame.triggerNpcReaction(
          finishedMentorId,
          emote: 'GG!',
          color: const Color(0xFF22C55E),
        );
      }
      await _showDialogue(outcome.dialoguePages, speakerId: finishedMentorId);
      if (!mounted) return;

      if (outcome.rewardBanner != null) {
        _showRewardBanner(outcome.rewardBanner!);
      }
      await _flameGame.dismissOrReturnMentor(finishedMentorId);
      if (!mounted) return;

      if (outcome.playChapterTransition) {
        await _playTransitionCutsceneIfNeeded();
        if (!mounted) return;
        await _triggerPostChapterEffects();
        if (!mounted) return;
      }

      // 3. New NPC arrives with an exclamation mark to offer the next task.
      if (!_controller.isCampaignCompleted &&
          _controller.questPhase == ChapterQuestPhase.awaitingAccept) {
        final nextMentorId = _controller.currentChapter.targetNpcId;
        _controller.markEncounteredChapter(_controller.chapterIndex);
        await _flameGame.spawnAndApproachMentor(
          nextMentorId,
          emote: '!',
          emoteColor: HudPalette.amber,
        );
        if (!mounted) return;

        final acceptOutcome = _controller.interactWithNpc(nextMentorId);
        await _showDialogue(
          acceptOutcome.dialoguePages,
          speakerId: nextMentorId,
        );
        if (!mounted) return;

        if (acceptOutcome.rewardBanner != null) {
          _showRewardBanner(acceptOutcome.rewardBanner!);
        }
        await _flameGame.dismissOrReturnMentor(nextMentorId);
      }
    } finally {
      if (_tourStepIndex == null) {
        _flameGame.inputLocked = false;
      }
      _encounterRunning = false;
    }
  }

  Future<void> _transitionMap(
    VoidCallback changeMap, {
    bool covered = false,
  }) async {
    if (_changingMap) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final wasInputLocked = _flameGame.inputLocked;
    setState(() => _changingMap = true);
    _clearMovementInputs();
    _flameGame.inputLocked = true;
    try {
      if (covered || reduceMotion) {
        _roomTransitionController.value = 1;
      } else {
        await _roomTransitionController.forward().orCancel;
      }
      if (!mounted) return;
      changeMap();
      GameSfx.door.play();
      await _flameGame.loadCurrentMap();
      if (mounted && !reduceMotion) {
        await _roomTransitionController.reverse().orCancel;
      }
      if (mounted && _controller.currentMapFolder == 'campus') {
        final pendingChapter = _pendingUnlockShowcaseChapter;
        if (pendingChapter != null) {
          _pendingUnlockShowcaseChapter = null;
          await _playBuildingUnlockShowcase(pendingChapter);
        }
      } else if (mounted && _controller.currentMapFolder.startsWith('rooms/')) {
        final slug = _controller.currentMapFolder.replaceFirst('rooms/', '');
        if (_controller.currentChapterLessonSlugs.contains(slug) &&
            _controller.isRoomLessonUnlocked(slug) &&
            !_controller.completedRoomLessons.contains(slug)) {
          _showToast(
            'LESSON ${_controller.completedLessonsInCurrentChapter + 1}/3 READY · Tap START LESSON!',
          );
        }
      }
    } on TickerCanceled {
      return;
    } finally {
      if (mounted) {
        _roomTransitionController.value = 0;
        _flameGame.inputLocked = wasInputLocked;
        setState(() => _changingMap = false);
      }
    }
  }

  Future<void> _triggerAction(ContextActionTarget action) async {
    if (_changingMap) return;
    _clearMovementInputs();
    if (action.lockedReason != null) {
      GameSfx.locked.play();
      _showToast(action.lockedReason!);
      return;
    }
    switch (action.kind) {
      case ContextActionKind.openBulletin:
        if (_encounterRunning) return;
        final wasLocked = _flameGame.inputLocked;
        _encounterRunning = true;
        _flameGame.inputLocked = true;
        try {
          await showCampusBulletin(context);
        } finally {
          _encounterRunning = false;
          _flameGame.inputLocked = wasLocked;
          if (mounted) _keyboardFocus.requestFocus();
        }
        break;
      case ContextActionKind.enterDoor:
        if (action.door != null) {
          final lock = _controller.checkDoorAccess(action.door!);
          if (lock != null) {
            if (lock.shouldStartCurrentMission) {
              _controller.markEncounteredChapter(_controller.chapterIndex);
              await _runNpcStoryEncounter(
                lock.guardNpcId,
                approachFirst: true,
                isTurnIn: false,
              );
              if (!mounted) return;
              if (_controller.checkDoorAccess(action.door!) == null) {
                _clearNotificationImmediate();
                await _transitionMap(() => _controller.enterDoor(action.door!));
              }
            } else {
              await _runDoorLockWarning(action.door!, lock);
            }
            return;
          }
          final wasWhiteRoom = _controller.inWhiteRoom;
          _clearNotificationImmediate();
          await _transitionMap(() => _controller.enterDoor(action.door!));
          if (mounted && wasWhiteRoom && !_controller.inWhiteRoom) {
            await _playBusDropoffThenWelcome();
          }
        }
        break;

      case ContextActionKind.restockShelf:
        final previousStep = _controller.tutorialStep;
        _controller.restockFromPartsShelf();
        if (!_controller.inWhiteRoom ||
            _controller.tutorialStep != previousStep) {
          GameSfx.supply.play();
        }
        unawaited(
          _flameGame.playObjectInteractFx(
            kind: ContextActionKind.restockShelf,
            floatingLabel: _controller.inWhiteRoom
                ? '+2 STR CABLE'
                : '+4 STR · +3 XVR',
          ),
        );
        if (_controller.inWhiteRoom &&
            _controller.tutorialStep != previousStep) {
          await _showWhiteRoomBriefing();
        }
        break;

      case ContextActionKind.talkNpc:
        final npcId = action.npcId ?? 'marco';
        await _runNpcStoryEncounter(
          npcId,
          approachFirst: false,
          isTurnIn: false,
        );
        if (mounted) {
          await showNpcTaskQuestions(context: context, npcId: npcId);
        }
        break;

      case ContextActionKind.inspectRack:
        final previousStep = _controller.tutorialStep;
        await _flameGame.playObjectInteractFx(
          kind: ContextActionKind.inspectRack,
        );
        if (!mounted) return;
        if (!_controller.inWhiteRoom &&
            _controller.areCurrentChapterLessonsComplete &&
            !_shownEvidenceWallChapters.contains(_controller.chapterIndex)) {
          final proceed = await _showBossEvidenceWallModal();
          if (!mounted || proceed != true) break;
          _shownEvidenceWallChapters.add(_controller.chapterIndex);
        }
        final donePages = await showRackWorkbenchModal(
          context: context,
          controller: _controller,
          rackId: action.rackId,
        );
        if (_controller.inWhiteRoom) {
          if (mounted && _controller.tutorialStep != previousStep) {
            await _showWhiteRoomBriefing();
          }
          break;
        }
        if (donePages != null && mounted) {
          if (donePages.isNotEmpty) {
            await _handleChapterCompletion(donePages);
          } else if (_controller.questPhase ==
              ChapterQuestPhase.readyToTurnIn) {
            await _handlePostTaskMentorCheckOutAndHandoff();
          }
        }
        break;

      case ContextActionKind.openWorkstation:
        if (action.deviceId != null) {
          final dev = _controller.topology.getDevice(action.deviceId!);
          if (dev != null) {
            await _flameGame.playObjectInteractFx(
              kind: ContextActionKind.openWorkstation,
            );
            if (!mounted) return;
            await showDeviceInspectorModal(
              context: context,
              topology: _controller.topology,
              device: dev,
              onSuccessfulPing: _controller.recordSuccessfulPing,
            );
            if (!mounted) return;
            if (_controller.enforceNpcQuestLoop) {
              if (_controller.questPhase == ChapterQuestPhase.inProgress) {
                final msg = _controller.verifyCurrentChapterTask();
                if (msg != null &&
                    _controller.questPhase == ChapterQuestPhase.readyToTurnIn) {
                  GameSfx.task.play();
                  await _handlePostTaskMentorCheckOutAndHandoff();
                }
              }
            } else {
              final donePages = _controller.tryCompleteCurrentChapter();
              if (donePages != null) {
                await _handleChapterCompletion(donePages);
              }
            }
          }
        }
        break;

      case ContextActionKind.openFieldLab:
        final lab = action.fieldLabId != null
            ? BeginnerFieldLabSpec.byId(action.fieldLabId!)
            : null;
        if (lab != null) {
          final beforeCount = _controller.completedFieldLabs.length;
          await _flameGame.playObjectInteractFx(
            kind: ContextActionKind.openFieldLab,
          );
          if (!mounted) return;
          final completed = await showBeginnerFieldLabModal(
            context: context,
            controller: _controller,
            lab: lab,
          );
          if (completed == true && mounted) {
            final newlyDone =
                _controller.completedFieldLabs.length > beforeCount;
            if (newlyDone) {
              _showRewardBanner(
                'FIELD LAB CLEAR: ${lab.rewardLabel.toUpperCase()}',
              );
            } else {
              _showToast('${lab.title} PRACTICE COMPLETE.');
            }
          }
        }
        break;
    }
  }

  void _handleSightEncounter(String npcId, {required bool isTurnIn}) {
    unawaited(
      _runNpcStoryEncounter(npcId, approachFirst: true, isTurnIn: isTurnIn),
    );
  }

  void _handleLockedDoorApproach(IsoMapDoor door, DoorLockEvent lock) {
    if (_encounterRunning || !mounted) return;
    if (lock.shouldStartCurrentMission) {
      _controller.markEncounteredChapter(_controller.chapterIndex);
      unawaited(
        _runNpcStoryEncounter(
          lock.guardNpcId,
          approachFirst: true,
          isTurnIn: false,
        ),
      );
    } else {
      unawaited(_runDoorLockWarning(door, lock));
    }
  }

  Future<void> _runNpcStoryEncounter(
    String npcId, {
    required bool approachFirst,
    required bool isTurnIn,
  }) async {
    if (_encounterRunning || !mounted) return;
    _encounterRunning = true;
    _clearMovementInputs();
    _flameGame.inputLocked = true;
    try {
      if (approachFirst) {
        await _flameGame.approachPlayerWithNpc(
          npcId,
          emote: isTurnIn ? '?' : '!',
          emoteColor: isTurnIn ? HudPalette.green : HudPalette.amber,
        );
        if (!mounted) return;
      } else {
        _flameGame.faceNpcTowardPlayer(npcId);
      }

      final wasAwaitingAccept =
          _controller.questPhase == ChapterQuestPhase.awaitingAccept;
      final outcome = _controller.interactWithNpc(npcId);
      if (outcome.celebrateNpc) {
        _flameGame.triggerNpcReaction(
          npcId,
          emote: 'GG!',
          color: const Color(0xFF22C55E),
        );
      }
      String? picked;
      if (_controller.currentMapFolder == 'campus' &&
          npcId == 'gil' &&
          outcome.dialoguePages.length > 1) {
        picked = await _showDialogue([
          outcome.dialoguePages.first,
        ], speakerId: npcId);
        if (!mounted) return;
        if (picked != null) {
          _showToast(
            'Kuya Gil walks to the guard booth to check the gate log...',
          );
          await _flameGame.walkNpcCheckSpotAndReturn(
            'gil',
            targetGx: 62.5,
            targetGy: 92.5,
          );
          if (!mounted) return;
          picked = await _showDialogue(
            outcome.dialoguePages.sublist(1),
            speakerId: npcId,
          );
        }
      } else {
        picked = await _showDialogue(outcome.dialoguePages, speakerId: npcId);
      }
      if (!mounted) return;

      final roomSlug = _controller.currentMapFolder.replaceFirst('rooms/', '');
      final roomEntry = CampaignStoryData.roomStoryMap[roomSlug];
      if (roomEntry != null &&
          roomEntry.npcId == npcId &&
          _controller.isRoomLessonUnlocked(roomSlug) &&
          !_controller.completedRoomLessons.contains(roomSlug) &&
          picked != null) {
        await _flameGame.walkNpcCheckNearestProp(npcId);
        if (!mounted) return;
        await _finishUnlockedRoomLesson(roomSlug, roomEntry);
        if (!mounted) return;
      }

      if (outcome.sideQuestToOffer != null) {
        final passed = await showSideQuestModal(
          context: context,
          quest: outcome.sideQuestToOffer!,
        );
        if (passed && mounted) {
          _flameGame.triggerNpcReaction(
            npcId,
            emote: 'OK!',
            color: HudPalette.cyan,
          );
          final rewardMsg = _controller.completeSideQuest(
            outcome.sideQuestToOffer!,
          );
          await _showDialogue(
            outcome.sideQuestToOffer!.successPages,
            speakerId: npcId,
          );
          if (mounted) _showRewardBanner(rewardMsg);
        }
      } else if (outcome.rewardBanner != null) {
        _showRewardBanner(outcome.rewardBanner!);
      }

      if (outcome.playChapterTransition && mounted) {
        await _playTransitionCutsceneIfNeeded();
        if (!mounted) return;
        await _triggerPostChapterEffects();
        if (!mounted) return;
      }
      if (npcId == 'kenji' && mounted) {
        await _flameGame.walkNpcOutRoomDoor('kenji');
      } else if (_controller.currentMapFolder == 'campus' &&
          wasAwaitingAccept &&
          _controller.questPhase == ChapterQuestPhase.inProgress &&
          _controller.isQuestGiverForCurrentChapter(npcId) &&
          mounted) {
        await _flameGame.walkMentorIntoBuilding(
          npcId,
          _controller.currentChapter.targetZone,
        );
      } else if (approachFirst && mounted) {
        await _flameGame.returnNpcHome(npcId);
      }
      if (npcId == 'ping' &&
          picked == OroquietaCampaignController.startCampusTourChoice &&
          mounted) {
        unawaited(_startPingCampusTour());
      }
    } finally {
      if (_tourStepIndex == null) {
        _flameGame.inputLocked = false;
      }
      _encounterRunning = false;
    }
  }

  Future<void> _startPingCampusTour() async {
    if (!mounted) return;
    _clearMovementInputs();
    _flameGame.inputLocked = true;
    setState(() => _tourStepIndex = 0);
  }

  Future<void> _goToTourStep(int nextIndex) async {
    if (!mounted) return;
    if (nextIndex < 0 || nextIndex >= _PingCampusTourOverlay.stops.length) {
      _endPingCampusTour();
      return;
    }
    setState(() => _tourStepIndex = nextIndex);
    final stop = _PingCampusTourOverlay.stops[nextIndex];
    if (stop.gx != null && stop.gy != null) {
      unawaited(_flameGame.walkPingAndPlayerToGrid(stop.gx!, stop.gy!));
    } else {
      _flameGame.resumeCameraFollowPlayer();
    }
  }

  void _endPingCampusTour() {
    _flameGame.triggerNpcReaction(
      'ping',
      emote: 'GG!',
      color: const Color(0xFF22C55E),
    );
    _flameGame.resumeCameraFollowPlayer();
    _flameGame.inputLocked = false;
    if (mounted) {
      setState(() => _tourStepIndex = null);
    }
  }

  Future<void> _finishUnlockedRoomLesson(
    String roomSlug,
    RoomStoryEntry roomEntry,
  ) async {
    if (roomEntry.linkedFieldLabId != null &&
        !_controller.completedFieldLabs.contains(roomEntry.linkedFieldLabId!)) {
      final lab = BeginnerFieldLabSpec.byId(roomEntry.linkedFieldLabId!);
      if (lab != null && mounted) {
        final passed = await showBeginnerFieldLabModal(
          context: context,
          controller: _controller,
          lab: lab,
        );
        if (!mounted) return;
        if (passed != true) {
          _showToast(
            'Complete the ${lab.title} mini-game to finish this lesson!',
          );
          return;
        }
      }
    }
    final hadClueBefore =
        roomEntry.ghostClueId != null &&
        _controller.discoveredGhostClues.contains(roomEntry.ghostClueId!);
    _controller.completeRoomLesson(roomSlug);
    final loggedNewClue =
        roomEntry.ghostClueId != null &&
        !hadClueBefore &&
        _controller.discoveredGhostClues.contains(roomEntry.ghostClueId!);
    if (loggedNewClue) {
      _flameGame.triggerNpcReaction(
        'ping',
        emote: '!',
        color: const Color(0xFFF87171),
      );
      await _flameGame.shakeCamera(
        intensity: 5.2,
        duration: const Duration(milliseconds: 240),
      );
      if (!mounted) return;
      _showToast('PING SCANNER · NULL-0 CLUE LOGGED!');
    }
    await _flameGame.repositionRoomNpcAfterLead(
      roomEntry.npcId,
      bossUnlocked: _controller.areCurrentChapterLessonsComplete,
    );
    if (!mounted) return;
    if (_controller.areCurrentChapterLessonsComplete) {
      await _flameGame.shakeCamera(
        intensity: 6.5,
        duration: const Duration(milliseconds: 340),
      );
      if (!mounted) return;
      _showRewardBanner(
        '${_controller.currentBossLabel} UNLOCKED! Head to ${OroquietaCampaignController.targetRoomHintForChapter(_controller.currentChapter.number)}',
      );
    } else {
      _showRewardBanner(
        'LEAD ${_controller.completedLessonsInCurrentChapter}/3 CLEARED!',
        sound: GameSfx.task,
      );
    }
  }

  Future<void> _runRoomLesson(String roomSlug) async {
    if (_encounterRunning || !mounted) return;
    final roomEntry = CampaignStoryData.roomStoryMap[roomSlug];
    if (roomEntry == null) return;
    _encounterRunning = true;
    _clearMovementInputs();
    _flameGame.inputLocked = true;
    try {
      await _flameGame.spawnAndApproachMentor(
        roomEntry.npcId,
        emote: '!',
        emoteColor: HudPalette.cyan,
      );
      if (!mounted) return;
      final wasUnlocked = _controller.isRoomLessonUnlocked(roomSlug);
      final pages = _controller.roomLessonDialoguePages(roomSlug);
      final picked = await _showDialogue(pages, speakerId: roomEntry.npcId);
      if (!mounted) return;
      if (wasUnlocked &&
          !_controller.completedRoomLessons.contains(roomSlug) &&
          picked != null) {
        await _finishUnlockedRoomLesson(roomSlug, roomEntry);
      }
      if (mounted) {
        await _flameGame.dismissOrReturnMentor(roomEntry.npcId);
      }
    } finally {
      if (_tourStepIndex == null) {
        _flameGame.inputLocked = false;
      }
      _encounterRunning = false;
    }
  }

  Future<void> _runDoorLockWarning(IsoMapDoor door, DoorLockEvent lock) async {
    if (_encounterRunning || !mounted) return;
    GameSfx.locked.play();
    _encounterRunning = true;
    _clearMovementInputs();
    try {
      await _flameGame.approachPlayerWithNpc(
        lock.guardNpcId,
        emote: '!',
        emoteColor: const Color(0xFFEF4444),
      );
      if (!mounted) return;
      await _showDialogue(lock.dialoguePages, speakerId: lock.guardNpcId);
      if (!mounted) return;
      _flameGame.nudgePlayerBackFromDoor(door);
      await _flameGame.returnNpcHome(lock.guardNpcId);
    } finally {
      if (_tourStepIndex == null) {
        _flameGame.inputLocked = false;
      }
      _encounterRunning = false;
    }
  }

  Future<void> _showGateWelcomeIfNeeded() async {
    if (_controller.gateWelcomeShown || _encounterRunning || !mounted) return;
    _encounterRunning = true;
    if (_controller.chapterIndex == 0 &&
        _controller.questPhase == ChapterQuestPhase.awaitingAccept &&
        _controller.completedRoomLessons.isEmpty) {
      _controller
        ..campusTourEnabled = true
        ..campusTourPingMet = false;
    }
    _controller.gateWelcomeShown = true;
    _clearMovementInputs();
    try {
      await _flameGame.approachPlayerWithNpc(
        'gil',
        emote: '!',
        emoteColor: HudPalette.amber,
      );
      if (!mounted) return;
      await _showDialogue(
        CampaignStoryData.buildMainGateGilDialogue(
          NetTraceAppState.instance.nickname,
        ),
        speakerId: 'gil',
      );
      if (!mounted) return;
      await _flameGame.returnNpcHome('gil');
    } finally {
      _flameGame.inputLocked = false;
      _encounterRunning = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _playBusDropoffThenWelcome() async {
    if (!mounted) return;
    GameAudioService.instance
      ..playShuttleArrival()
      ..setBusRideAmbienceActive(true);
    _clearMovementInputs();
    setState(() => _playingBusArrival = true);
    try {
      await _flameGame.playBusArrivalAtGateSequence();
    } finally {
      GameAudioService.instance.setBusRideAmbienceActive(false);
      if (mounted) {
        setState(() => _playingBusArrival = false);
      }
    }
    if (!mounted) return;
    await _showGateWelcomeIfNeeded();
  }

  Future<void> _playTransitionCutsceneIfNeeded() async {
    if (!mounted) return;
    if (_controller.isCampaignCompleted) {
      _flameGame.paused = true;
      await showCampaignCutsceneModal(
        context: context,
        cutscene: CampaignStoryData.cutsceneEnding,
      );
      if (mounted) _flameGame.paused = false;
      return;
    }

    final CutsceneSpec? transitionCutscene = switch (_controller.chapterIndex) {
      2 => CampaignStoryData.cutsceneAct1Clear,
      6 => CampaignStoryData.cutsceneAct3Clear,
      10 => CampaignStoryData.cutsceneAct5Clear,
      _ => null,
    };
    if (transitionCutscene != null) {
      _flameGame.paused = true;
      await showCampaignCutsceneModal(
        context: context,
        cutscene: transitionCutscene,
      );
      if (mounted) _flameGame.paused = false;
    }
  }

  Future<bool?> _showBossEvidenceWallModal() {
    final ch = _controller.currentChapter;
    final briefing = _controller.currentBriefing;
    final slugs = _controller.currentChapterLessonSlugs;
    const labels = ['1. CAUSE', '2. SIGNAL', '3. FIX'];

    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          backgroundColor: const Color(0xFF0D1526),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: HudPalette.blue, width: 1.5),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 560,
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.86,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'EVIDENCE WALL · CH.${ch.number} BOSS BRIEFING',
                            style: const TextStyle(
                              fontFamily: 'Silkscreen',
                              color: HudPalette.amber,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        _DayPhaseBadge(phase: _controller.currentDayPhase),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      briefing.stakesLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      briefing.beginnerAnalogy,
                      style: const TextStyle(
                        color: HudPalette.textMuted,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'COLLECTED CLUE CHAIN',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: HudPalette.blue,
                        fontSize: 8.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (int i = 0; i < slugs.length; i++) ...[
                      Builder(
                        builder: (_) {
                          final entry =
                              CampaignStoryData.roomStoryMap[slugs[i]];
                          final stepLabel = i < labels.length
                              ? labels[i]
                              : '${i + 1}. STEP';
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: const Color(0xFF13203A),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: HudPalette.green.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$stepLabel · ${entry?.title ?? slugs[i]}',
                                  style: const TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: HudPalette.green,
                                    fontSize: 8,
                                  ),
                                ),
                                if (entry != null) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    entry.lessonTopic,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF231626),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: const Color(0xFFF97316).withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Image.asset(
                            'assets/images/portraits/kenji.png',
                            width: 36,
                            height: 36,
                            filterQuality: FilterQuality.none,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'FAULT TO CHECK',
                                  style: TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: Color(0xFFFB923C),
                                    fontSize: 8,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  briefing.faultSummary,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text(
                            'CANCEL',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: HudPalette.textMuted,
                              fontSize: 9,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          key: const Key('evidence_wall_deploy_btn'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: HudPalette.amber,
                            foregroundColor: const Color(0xFF0B1220),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text(
                            'DEPLOY TO RACK',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _triggerPostChapterEffects() async {
    if (!mounted || _controller.isCampaignCompleted) return;
    if (_controller.currentMapFolder == 'campus') {
      await _playBuildingUnlockShowcase(_controller.chapterIndex);
    } else {
      _pendingUnlockShowcaseChapter = _controller.chapterIndex;
    }
    if (!mounted) return;
    final briefing = _controller.currentBriefing;
    _showToast(briefing.broadcastLine);
    if (briefing.urgentShake) {
      await _flameGame.shakeCamera(
        intensity: 6.0,
        duration: const Duration(milliseconds: 280),
      );
    }
  }

  Future<void> _playBuildingUnlockShowcase(int chapterIdx) async {
    final unlockTarget =
        OroquietaCampaignController.buildingUnlockTargetForChapter(chapterIdx);
    if (unlockTarget == null ||
        _controller.currentMapFolder != 'campus' ||
        _controller.isCampaignCompleted) {
      return;
    }
    _flameGame.inputLocked = true;
    try {
      await _flameGame.panCameraToGrid(
        unlockTarget.$1,
        unlockTarget.$2,
        duration: const Duration(milliseconds: 520),
      );
      if (!mounted) return;
      await _flameGame.shakeCamera(
        intensity: 5.5,
        duration: const Duration(milliseconds: 260),
        restoreFollow: false,
      );
      if (!mounted) return;
      _showToast('NEW WING UNLOCKED: ${unlockTarget.$3}');
      await _flameGame.repositionNpcToGrid(
        'ping',
        unlockTarget.$1,
        unlockTarget.$2 + 1.4,
        emote: '!',
        emoteColor: const Color(0xFF38BDF8),
      );
      if (!mounted) return;
      final revealDialogue = CampaignStoryData.buildingUnlockDialogue(
        chapterIdx,
        playerName: NetTraceAppState.instance.nickname,
      );
      if (revealDialogue.isNotEmpty) {
        await _showDialogue(revealDialogue, speakerId: 'ping');
        if (!mounted) return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 450));
    } finally {
      if (mounted) {
        _flameGame.resumeCameraFollowPlayer();
        _flameGame.inputLocked = false;
      }
    }
  }

  Future<void> _handleChapterCompletion(
    List<DialoguePage> completionPages,
  ) async {
    GameSfx.reward.play();
    await _showDialogue(completionPages);
    if (!mounted) return;
    await _playTransitionCutsceneIfNeeded();
    if (!mounted) return;
    await _triggerPostChapterEffects();
    if (!mounted) return;

    if (!_controller.enforceNpcQuestLoop &&
        !_controller.isCampaignCompleted &&
        _controller.shouldAutoShowIntro()) {
      _controller.markIntroShown();
      await _showDialogue(_controller.currentChapter.introDialogue);
    }
  }

  static bool _isMoveKey(LogicalKeyboardKey k) {
    return k == LogicalKeyboardKey.keyW ||
        k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.keyS ||
        k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.keyA ||
        k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.keyD ||
        k == LogicalKeyboardKey.arrowRight;
  }

  void _syncKeyInput() {
    double dx = 0;
    double dy = 0;
    if (_heldKeys.contains(LogicalKeyboardKey.keyW) ||
        _heldKeys.contains(LogicalKeyboardKey.arrowUp)) {
      dy -= 1;
    }
    if (_heldKeys.contains(LogicalKeyboardKey.keyS) ||
        _heldKeys.contains(LogicalKeyboardKey.arrowDown)) {
      dy += 1;
    }
    if (_heldKeys.contains(LogicalKeyboardKey.keyA) ||
        _heldKeys.contains(LogicalKeyboardKey.arrowLeft)) {
      dx -= 1;
    }
    if (_heldKeys.contains(LogicalKeyboardKey.keyD) ||
        _heldKeys.contains(LogicalKeyboardKey.arrowRight)) {
      dx += 1;
    }
    final len = sqrt(dx * dx + dy * dy);
    if (len > 0.001) {
      _flameGame.keyInput.setValues(dx / len, dy / len);
    } else {
      _flameGame.keyInput.setZero();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (_changingMap) return KeyEventResult.handled;
    if (_opening) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (_isMoveKey(k)) {
      if (event is KeyDownEvent) {
        if (_heldKeys.add(k)) {
          _syncKeyInput();
        }
      } else if (event is KeyUpEvent) {
        if (_heldKeys.remove(k)) {
          _syncKeyInput();
        }
      }
      return KeyEventResult.handled;
    }
    if (_playingBusArrival) {
      if (event is KeyDownEvent &&
          (k == LogicalKeyboardKey.escape ||
              k == LogicalKeyboardKey.space ||
              k == LogicalKeyboardKey.enter)) {
        _flameGame.skipBusArrivalSequence();
      }
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        k == LogicalKeyboardKey.escape &&
        !_pauseOpen) {
      _showPauseMenu();
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        (k == LogicalKeyboardKey.keyE || k == LogicalKeyboardKey.space)) {
      final near = _controller.nearestContextAction;
      if (near != null) {
        _triggerAction(near);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _openFieldGuide() async {
    _clearMovementInputs();
    if (_controller.inWhiteRoom) {
      await _showWhiteRoomBriefing();
      return;
    }
    final donePages = await showRackWorkbenchModal(
      context: context,
      controller: _controller,
    );
    if (donePages != null && mounted) {
      if (donePages.isNotEmpty) {
        await _handleChapterCompletion(donePages);
      } else if (_controller.questPhase == ChapterQuestPhase.readyToTurnIn) {
        await _handlePostTaskMentorCheckOutAndHandoff();
      }
    }
  }

  Future<void> _showWhiteRoomBriefing() async {
    _flameGame.inputLocked = true;
    _flameGame.faceNpcTowardPlayer('ping');
    try {
      await _showDialogue(
        CampaignStoryData.whiteRoomPingDialogue(_controller.tutorialStep),
        speakerId: 'ping',
      );
    } finally {
      _flameGame.inputLocked = false;
    }
  }

  Future<void> _showPauseMenu() async {
    if (_pauseOpen || _changingMap) return;
    setState(() {
      _pauseOpen = true;
      _kitOpen = false;
    });
    _clearMovementInputs();
    unawaited(_captureWorldThumbnail());
    _flameGame.paused = true;

    _PauseChoice? choice;
    try {
      choice = await showGameDialog<_PauseChoice>(
        context: context,
        barrierDismissible: true,
        builder: (_) => _CampaignPauseDialog(
          chapterNumber: _controller.currentChapter.number,
          completed: _controller.isCampaignCompleted,
          locationLabel: _controller.readableLocationLabel,
          earnedBadges: _controller.earnedBadges,
          onOpenSettings: () => unawaited(
            showSettingsModal(
              context,
              guidedRouteEnabled: _controller.guidedNavigationAvailable
                  ? _controller.campusTourEnabled
                  : null,
              onGuidedRouteChanged: (enabled) {
                if (_controller.campusTourEnabled != enabled) {
                  _controller.toggleCampusTour();
                }
              },
            ),
          ),
        ),
      );
    } finally {
      _flameGame.paused = false;
      if (mounted) {
        setState(() => _pauseOpen = false);
      }
    }

    if (!mounted || choice == null || choice == _PauseChoice.resume) return;
    switch (choice) {
      case _PauseChoice.resume:
        break;
      case _PauseChoice.tour:
        if (_controller.currentMapFolder != 'campus') {
          _controller.exitToCampus();
        }
        await _startPingCampusTour();
        break;
      case _PauseChoice.brief:
        await _showDialogue(_controller.currentChapter.introDialogue);
        break;
      case _PauseChoice.save:
        final saved = await showSaveSlotsModal(
          context: context,
          isSaveMode: true,
          activeController: _controller,
        );
        if (saved != null && mounted) {
          _showToast('Saved progress to Slot ${saved.slotId}.');
        }
        break;
      case _PauseChoice.mainMenu:
        _controller.saveProgress();
        Navigator.of(context).pop();
        break;
    }
  }

  int get _kitItemCount => _controller.inWhiteRoom
      ? _controller.practiceCables
      : _controller.straightCables +
            _controller.crossCables +
            (_controller.hasConsoleCable ? 1 : 0) +
            (_controller.hasSpareRouter ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    final nearAction = _controller.nearestContextAction;
    final notesUnlocked = NetTraceAppState.instance.unlockedLessons.length;

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _opening || _changingMap) return;
        if (_playingBusArrival) {
          _flameGame.skipBusArrivalSequence();
        } else {
          unawaited(_showPauseMenu());
        }
      },
      child: _buildCampus(nearAction, notesUnlocked),
    );
  }

  Widget _buildCampus(ContextActionTarget? nearAction, int notesUnlocked) {
    return Scaffold(
      backgroundColor: const Color(0xFF070D18),
      body: Focus(
        focusNode: _keyboardFocus,
        autofocus: true,
        onFocusChange: (hasFocus) {
          if (!hasFocus) _clearMovementInputs();
        },
        onKeyEvent: _handleKeyEvent,
        child: Stack(
          children: [
            // Full-screen Flame open-world campus and 48 rooms (edge-to-edge)
            Positioned.fill(
              child: RepaintBoundary(
                key: _worldCanvasKey,
                child: GameWidget<OroquietaFlameGame>(
                  game: _flameGame,
                  loadingBuilder: (_) =>
                      const ColoredBox(color: Color(0xFF070D18)),
                ),
              ),
            ),

            // Full-screen GLSL post-atmosphere (sun god-rays, lantern halo, vignette)
            Positioned.fill(
              child: CampusAtmosphereShaderOverlay(
                uniformsListenable: _flameGame.lightingUniforms,
              ),
            ),

            // Keep HUD controls and popups inside safe display cutouts
            if (!_opening)
              Positioned.fill(
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wideScreen = constraints.maxWidth >= 720;
                      final appState = NetTraceAppState.instance;
                      return Stack(
                        children: [
                          // White Room orientation strip OR Campaign Lesson / Boss objective pill
                          if (_controller.inWhiteRoom && !_playingBusArrival)
                            Positioned(
                              left: 12,
                              top: constraints.maxWidth < 640 ? 52 : 10,
                              child: GameEntrance(
                                from: const Offset(-16, 0),
                                child: _WhiteRoomStepPill(
                                  step: _controller.tutorialStep,
                                  targets: _controller.instructionTargets,
                                  maxWidth: (constraints.maxWidth * 0.42).clamp(
                                    210.0,
                                    270.0,
                                  ),
                                ),
                              ),
                            )
                          else if (!_controller.inWhiteRoom &&
                              !_playingBusArrival)
                            Positioned(
                              left: 12,
                              top: constraints.maxWidth < 640 ? 52 : 10,
                              child: GameEntrance(
                                from: const Offset(-16, 0),
                                child: _CampaignObjectivePill(
                                  controller: _controller,
                                  maxWidth: (constraints.maxWidth * 0.40).clamp(
                                    170.0,
                                    270.0,
                                  ),
                                  onStartLesson: _runRoomLesson,
                                ),
                              ),
                            ),

                          // Top-right unified action dock
                          if (!_playingBusArrival)
                            Positioned(
                              right: 12,
                              top: 10,
                              child: GameEntrance(
                                from: const Offset(18, 0),
                                order: 1,
                                child: _TopRightHudBar(
                                  indoors:
                                      _controller.currentMapFolder != 'campus',
                                  inWhiteRoom: _controller.inWhiteRoom,
                                  kitCount: _kitItemCount,
                                  kitOpen: _kitOpen,
                                  notesBadge: '$notesUnlocked/12',
                                  onExitToCampus: () =>
                                      _transitionMap(_controller.exitToCampus),
                                  onOpenFieldGuide: _openFieldGuide,
                                  onToggleKit: () =>
                                      setState(() => _kitOpen = !_kitOpen),
                                  onOpenNotes: () {
                                    _clearMovementInputs();
                                    showNoteModal(context);
                                  },
                                  onOpenMenu: _showPauseMenu,
                                ),
                              ),
                            ),

                          if (_playingBusArrival) ...[
                            Positioned(
                              left: 16,
                              right: 16,
                              top: 14,
                              child: IgnorePointer(
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xDE0B1220),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: HudPalette.cyan,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: const Text(
                                      'ARRIVING AT OROQUIETA CITY CAMPUS GATE',
                                      style: TextStyle(
                                        fontFamily: 'Silkscreen',
                                        color: HudPalette.cyan,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],

                          // Anchored Field Kit cable/router drawer
                          Positioned(
                            top: 48,
                            right: 12,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: constraints.maxWidth - 24,
                              ),
                              child: GameDrawer(
                                open: _kitOpen && !_playingBusArrival,
                                alignment: Alignment.topCenter,
                                child: _FieldKitDrawer(
                                  key: const ValueKey<String>(
                                    'kit_drawer_open',
                                  ),
                                  straightCables: _controller.inWhiteRoom
                                      ? _controller.practiceCables
                                      : _controller.straightCables,
                                  crossCables: _controller.inWhiteRoom
                                      ? 0
                                      : _controller.crossCables,
                                  hasConsoleCable:
                                      !_controller.inWhiteRoom &&
                                      _controller.hasConsoleCable,
                                  hasSpareRouter:
                                      !_controller.inWhiteRoom &&
                                      _controller.hasSpareRouter,
                                  onSelectTip: _showToast,
                                ),
                              ),
                            ),
                          ),

                          // Bottom-left low-profile virtual thumbstick
                          if (!_playingBusArrival)
                            Positioned(
                              right: appState.leftHandedControls
                                  ? 14 +
                                        39 *
                                            (appState.touchControlScale - 1)
                                                .abs()
                                  : null,
                              left: appState.leftHandedControls
                                  ? null
                                  : 14 +
                                        39 *
                                            (appState.touchControlScale - 1)
                                                .abs(),
                              bottom: 14,
                              child: Transform.scale(
                                scale: appState.touchControlScale,
                                child: RepaintBoundary(
                                  child: GameEntrance(
                                    from: const Offset(0, 16),
                                    order: 2,
                                    child: VirtualThumbstick(
                                      onDirectionChanged: _setMoveVector,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          // Unified 3-second left slide notification banner (toast + milestones)
                          if (_notificationText != null)
                            Positioned(
                              top: 52,
                              left: 14,
                              child: SlideTransition(
                                position: _bannerSlide,
                                child: FadeTransition(
                                  opacity: _bannerController,
                                  child: GestureDetector(
                                    onTap: () =>
                                        unawaited(_hideSlideNotification()),
                                    child: _notificationIsReward
                                        ? _RewardFanfareBanner(
                                            text: _notificationText!,
                                          )
                                        : _ToastNotificationBanner(
                                            text: _notificationText!,
                                          ),
                                  ),
                                ),
                              ),
                            ),

                          // Bottom-right pop-in context action trigger
                          if (!_playingBusArrival)
                            Positioned(
                              left: appState.leftHandedControls
                                  ? 14 +
                                        124 *
                                            (appState.touchControlScale - 1)
                                                .abs()
                                  : null,
                              right: appState.leftHandedControls
                                  ? null
                                  : 14 +
                                        124 *
                                            (appState.touchControlScale - 1)
                                                .abs(),
                              bottom: 14,
                              child: Transform.scale(
                                scale: appState.touchControlScale,
                                child: _PopInActionButton(
                                  action: nearAction,
                                  showKeyHint: wideScreen,
                                  onTap: nearAction != null
                                      ? () => _triggerAction(nearAction)
                                      : null,
                                ),
                              ),
                            ),

                          if (_tourStepIndex != null)
                            Positioned.fill(
                              child: _PingCampusTourOverlay(
                                stepIndex: _tourStepIndex!,
                                leftHandedControls: appState.leftHandedControls,
                                narrowTopHud: constraints.maxWidth < 640,
                                onNext: () =>
                                    _goToTourStep(_tourStepIndex! + 1),
                                onBack: _tourStepIndex! > 0
                                    ? () => _goToTourStep(_tourStepIndex! - 1)
                                    : null,
                                onSkip: _endPingCampusTour,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            if (_changingMap)
              Positioned.fill(
                child: AbsorbPointer(
                  child: CustomPaint(
                    painter: _RoomCurtainPainter(_roomTransition),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoomCurtainPainter extends CustomPainter {
  _RoomCurtainPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final value = progress.value;
    if (value == 0) return;
    final height = (size.height * value / 2).ceilToDouble();
    final paint = Paint()..color = const Color(0xFF070D18);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, height), paint);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - height, size.width, height),
      paint,
    );
  }

  @override
  bool shouldRepaint(_RoomCurtainPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _PingTourStop {
  const _PingTourStop({
    required this.badge,
    required this.title,
    required this.body,
    this.gx,
    this.gy,
    this.highlight,
  });

  final String badge;
  final String title;
  final String body;
  final double? gx;
  final double? gy;
  final String? highlight;
}

class _PingCampusTourOverlay extends StatelessWidget {
  const _PingCampusTourOverlay({
    required this.stepIndex,
    required this.leftHandedControls,
    required this.narrowTopHud,
    required this.onNext,
    required this.onSkip,
    this.onBack,
  });

  final int stepIndex;
  final bool leftHandedControls;
  final bool narrowTopHud;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback? onBack;

  static const List<_PingTourStop> stops = [
    _PingTourStop(
      badge: 'CAMPUS & HUD TOUR · 1/13',
      title: 'MEOW! WELCOME TO OROQUIETA CAMPUS',
      body: 'Follow me! I will walk you across all 6 campus buildings and show you every HUD button on screen so you never feel lost!',
    ),
    _PingTourStop(
      badge: 'BUILDING 1/6 · CH. 1–2',
      title: 'BSIT (IT) BUILDING',
      body: 'Your first stop! Learn network basics, straight-through cabling, static IPv4, OSI layers, and Cisco IOS CLI with Engr. Marco, Ate Bea, and Kuya Dodong.',
      gx: 77.5,
      gy: 41.0,
    ),
    _PingTourStop(
      badge: 'BUILDING 2/6 · CH. 3–4',
      title: 'BFPT BUILDING (COLD CHAIN)',
      body: 'After BSIT, you will check cables, crimp T568B connectors, and use MAC addresses and ARP to troubleshoot sensor links.',
      gx: 53.2,
      gy: 62.0,
    ),
    _PingTourStop(
      badge: 'BUILDING 3/6 · CH. 5–6',
      title: 'BTLED BUILDING',
      body: 'Covers binary numbers, IPv4 subnetting (/26 and /30), routing basics, TCP/UDP ports, DNS/DHCP, and SSH security.',
      gx: 97.5,
      gy: 41.0,
    ),
    _PingTourStop(
      badge: 'BUILDING 4/6 · CH. 7–8',
      title: 'REGISTRAR BUILDING',
      body: 'Networking 2 begins here! Learn VLANs, 802.1Q trunking, Port Security, Inter-VLAN routing, Spanning Tree, and EtherChannel.',
      gx: 106.0,
      gy: 64.2,
    ),
    _PingTourStop(
      badge: 'BUILDING 5/6 · CH. 9–10',
      title: 'ADMIN BUILDING',
      body: 'Covers DHCPv4 relay, SLAAC, 2.4 GHz Wi-Fi channels 1/6/11, static and floating routes, OSPF Area 0, ACLs, and NAT/PAT.',
      gx: 79.0,
      gy: 76.0,
    ),
    _PingTourStop(
      badge: 'BUILDING 6/6 · CH. 11–12',
      title: 'INSTRUCTOR (FACULTY) BUILDING',
      body: 'Solve three network faults, trace the incident to its source, and verify the campus network in the Final Defense.',
      gx: 53.2,
      gy: 80.0,
    ),
    _PingTourStop(
      badge: 'HUD FEATURE 1/6 · TOP LEFT',
      title: 'OBJECTIVE & LESSON PILL',
      body: 'Watch this top-left pill! It tells you which Lead (1/3 to 3/3) is next, or when a Wing Rack is unlocked. Inside a room, tap START LEAD here!',
      highlight: 'objective',
    ),
    _PingTourStop(
      badge: 'HUD FEATURE 2/6 · TOP RIGHT',
      title: 'FIELD GUIDE (BOOK ICON)',
      body: 'Tap FIELD GUIDE anytime to see chapter steps, hints, the beginner Glossary, collected Ghost Clues, and interactive Field Labs.',
      highlight: 'fieldGuide',
    ),
    _PingTourStop(
      badge: 'HUD FEATURE 3/6 · TOP RIGHT',
      title: 'FIELD KIT (BAG ICON)',
      body: 'Tap the Bag icon to check your Straight-Through, Cross-Over, and Console cables plus spare routers before opening any Rack.',
      highlight: 'fieldKit',
    ),
    _PingTourStop(
      badge: 'HUD FEATURE 4/6 · TOP RIGHT',
      title: 'NOTES & MENU',
      body: 'NOTES stores unlocked lesson summaries for quick review. MENU lets you manually Save/Load your 3 slots, replay the tutorial, or open Settings.',
      highlight: 'notesMenu',
    ),
    _PingTourStop(
      badge: 'HUD FEATURE 5/6 · MOVEMENT',
      title: 'VIRTUAL D-PAD (OR WASD)',
      body: 'Drag the thumbstick (or use WASD / Arrow keys on keyboard) to walk around campus and enter building doors.',
      highlight: 'dpad',
    ),
    _PingTourStop(
      badge: 'HUD FEATURE 6/6 · INTERACT',
      title: 'CONTEXT ACTION BUTTON',
      body: 'Whenever you stand near an NPC, door, supply shelf, PC, or Server Rack, this button lights up. Tap it (or press E) to interact!',
      highlight: 'action',
    ),
  ];

  Widget _spotlightRing(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x33FBBF24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HudPalette.amber, width: 2.2),
        boxShadow: const [BoxShadow(color: Color(0x88FBBF24), blurRadius: 14)],
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Silkscreen',
          color: HudPalette.amber,
          fontSize: 8,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stop = stops[stepIndex.clamp(0, stops.length - 1)];
    final isLast = stepIndex >= stops.length - 1;
    final h = stop.highlight;
    final Alignment bubbleAlign = (h == 'dpad' || h == 'action')
        ? Alignment.topCenter
        : Alignment.bottomCenter;
    final EdgeInsets bubbleMargin = (h == 'dpad' || h == 'action')
        ? EdgeInsets.fromLTRB(16, narrowTopHud ? 88 : 52, 16, 10)
        : const EdgeInsets.fromLTRB(16, 10, 16, 16);
    final double maxBubbleH = (MediaQuery.of(context).size.height * 0.34).clamp(
      130.0,
      210.0,
    );

    return Stack(
      key: const Key('ping_tour_overlay'),
      children: [
        // HUD Spotlights (campus remains crystal clear with zero backdrop dim)
        if (h == 'objective')
          Positioned(
            left: 12,
            top: narrowTopHud ? 90 : 46,
            child: IgnorePointer(child: _spotlightRing('▲ OBJECTIVE PILL')),
          ),
        if (h == 'fieldGuide')
          Positioned(
            right: 120,
            top: 48,
            child: IgnorePointer(child: _spotlightRing('▲ FIELD GUIDE')),
          ),
        if (h == 'fieldKit')
          Positioned(
            right: 78,
            top: 48,
            child: IgnorePointer(child: _spotlightRing('▲ FIELD KIT')),
          ),
        if (h == 'notesMenu')
          Positioned(
            right: 12,
            top: 48,
            child: IgnorePointer(child: _spotlightRing('▲ NOTES & MENU')),
          ),
        if (h == 'dpad')
          Positioned(
            left: leftHandedControls ? null : 16,
            right: leftHandedControls ? 16 : null,
            bottom: 102,
            child: IgnorePointer(child: _spotlightRing('▼ MOVE STICK')),
          ),
        if (h == 'action')
          Positioned(
            right: leftHandedControls ? null : 16,
            left: leftHandedControls ? 16 : null,
            bottom: 66,
            child: IgnorePointer(child: _spotlightRing('▼ ACTION BUTTON')),
          ),

        // Floating RPG Dialogue Bubble (Ping explains while walking)
        Align(
          alignment: bubbleAlign,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 520, maxHeight: maxBubbleH),
            child: Container(
              margin: bubbleMargin,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xDC08101E),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: HudPalette.cyan.withValues(alpha: 0.75),
                  width: 1.1,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/images/portraits/ping.png',
                            width: 32,
                            height: 32,
                            filterQuality: FilterQuality.none,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text(
                                    'PING (CAMPUS CAT)',
                                    style: TextStyle(
                                      fontFamily: 'Silkscreen',
                                      color: HudPalette.amber,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    stop.badge,
                                    style: const TextStyle(
                                      fontFamily: 'Silkscreen',
                                      color: HudPalette.cyan,
                                      fontSize: 7,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${stop.title}: ${stop.body}',
                                style: const TextStyle(
                                  color: HudPalette.textPrimary,
                                  fontSize: 12,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          key: const Key('tour_skip_btn'),
                          behavior: HitTestBehavior.opaque,
                          onTap: onSkip,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: HudPalette.bgSlotMuted,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: HudPalette.borderSlate,
                                width: 1.2,
                              ),
                            ),
                            child: const Text(
                              'SKIP TOUR',
                              style: TextStyle(
                                fontFamily: 'Silkscreen',
                                color: HudPalette.textMuted,
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (onBack != null) ...[
                              GestureDetector(
                                key: const Key('tour_back_btn'),
                                behavior: HitTestBehavior.opaque,
                                onTap: onBack,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: HudPalette.bgSlot,
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(
                                      color: HudPalette.borderSlate,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: const Text(
                                    'BACK',
                                    style: TextStyle(
                                      fontFamily: 'Silkscreen',
                                      color: HudPalette.textPrimary,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            GestureDetector(
                              key: const Key('tour_next_btn'),
                              behavior: HitTestBehavior.opaque,
                              onTap: onNext,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: HudPalette.amber,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  isLast ? 'FINISH TOUR' : 'NEXT',
                                  style: const TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: Color(0xFF0B1220),
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CampaignObjectivePill extends StatelessWidget {
  const _CampaignObjectivePill({
    required this.controller,
    required this.maxWidth,
    required this.onStartLesson,
  });

  final OroquietaCampaignController controller;
  final double maxWidth;
  final ValueChanged<String> onStartLesson;

  @override
  Widget build(BuildContext context) {
    final String roomSlug = controller.currentMapFolder.replaceFirst(
      'rooms/',
      '',
    );
    final bool canStartHere =
        controller.currentMapFolder.startsWith('rooms/') &&
        controller.currentChapterLessonSlugs.contains(roomSlug) &&
        controller.isRoomLessonUnlocked(roomSlug) &&
        !controller.completedRoomLessons.contains(roomSlug);
    final showBuilding =
        controller.currentMapFolder == 'campus' &&
        controller.gateWelcomeShown &&
        !controller.isCampaignCompleted;
    final destination = showBuilding
        ? '${controller.currentChapter.targetZone.displayName} · '
        : '';
    const accent = HudPalette.blue;
    final tour = controller.campusTourStop;
    final guidedRoute =
        controller.guidedNavigationAvailable && controller.campusTourEnabled;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        key: const Key('hud_objective_pill'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: HudPalette.bgDark,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: accent, width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (guidedRoute) ...[
              Image.asset(
                'assets/images/portraits/ping.png',
                width: 30,
                height: 34,
                filterQuality: FilterQuality.none,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: tour != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'PING · CAMPUS TOUR',
                              style: TextStyle(
                                fontFamily: 'Silkscreen',
                                color: HudPalette.amber,
                                fontSize: 8,
                              ),
                            ),
                            _DayPhaseBadge(phase: controller.currentDayPhase),
                          ],
                        ),
                        Text(
                          tour.prompt,
                          style: const TextStyle(
                            color: accent,
                            fontSize: 12,
                            height: 1.15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )
                  : guidedRoute
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'CH ${controller.currentChapter.number}/12 · ${controller.currentChapter.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Silkscreen',
                                color: HudPalette.amber,
                                fontSize: 7,
                              ),
                            ),
                            _DayPhaseBadge(phase: controller.currentDayPhase),
                          ],
                        ),
                        Text(
                          '$destination${controller.currentObjectiveBannerLabel()}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Silkscreen',
                            color: accent,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          controller.guidedNavigationPrompt,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: HudPalette.textMuted,
                            fontSize: 10,
                            height: 1.15,
                          ),
                        ),
                        if (controller.currentMapFolder == 'campus')
                          Text(
                            'WINGS ONLINE ${controller.repairedBuildingCount}/6',
                            style: const TextStyle(
                              fontFamily: 'Silkscreen',
                              color: HudPalette.green,
                              fontSize: 6.5,
                            ),
                          ),
                      ],
                    )
                  : Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '$destination${controller.currentObjectiveBannerLabel()}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Silkscreen',
                            color: accent,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        _DayPhaseBadge(phase: controller.currentDayPhase),
                      ],
                    ),
            ),
            if (canStartHere) ...[
              const SizedBox(width: 8),
              GamePressable(
                key: const Key('hud_start_lesson_btn'),
                onTap: () => onStartLesson(roomSlug),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: HudPalette.amber,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'START LEAD',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Color(0xFF0B1220),
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DayPhaseBadge extends StatelessWidget {
  const _DayPhaseBadge({required this.phase});

  final CampusDayPhase phase;

  @override
  Widget build(BuildContext context) {
    final color = Color(phase.badgeHex);
    return Container(
      key: const Key('hud_day_phase_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 0.8),
      ),
      child: Text(
        phase.label,
        style: TextStyle(fontFamily: 'Silkscreen', color: color, fontSize: 6.5),
      ),
    );
  }
}

class _WhiteRoomStepPill extends StatelessWidget {
  const _WhiteRoomStepPill({
    required this.step,
    required this.targets,
    required this.maxWidth,
  });

  final WhiteRoomStep step;
  final Iterable<String> targets;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xDE0B1220),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: HudPalette.blue, width: 1.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'STEP ${step.index + 1}/${WhiteRoomStep.values.length} · ${step.title}',
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: HudPalette.blue,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            CampaignInstructionText(
              step.prompt,
              targets: targets,
              style: const TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 10,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopRightHudBar extends StatelessWidget {
  const _TopRightHudBar({
    required this.indoors,
    required this.inWhiteRoom,
    required this.kitCount,
    required this.kitOpen,
    required this.notesBadge,
    required this.onExitToCampus,
    required this.onOpenFieldGuide,
    required this.onToggleKit,
    required this.onOpenNotes,
    required this.onOpenMenu,
  });

  final bool indoors;
  final bool inWhiteRoom;
  final int kitCount;
  final bool kitOpen;
  final String notesBadge;
  final VoidCallback onExitToCampus;
  final VoidCallback onOpenFieldGuide;
  final VoidCallback onToggleKit;
  final VoidCallback onOpenNotes;
  final VoidCallback onOpenMenu;

  static const Color _dividerColor = Color(0xFF1F2E46);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      decoration: BoxDecoration(
        color: HudPalette.bgDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HudPalette.borderSlate, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (indoors && !inWhiteRoom) ...[
              _DockSegment(
                key: const Key('hud_exit_btn'),
                icon: PixelIconKind.exitDoor,
                label: 'EXIT',
                accentColor: HudPalette.cyan,
                onTap: onExitToCampus,
              ),
              Container(width: 1, height: 34, color: _dividerColor),
            ],
            _DockSegment(
              key: const Key('hud_field_guide_btn'),
              icon: PixelIconKind.wrench,
              label: 'FIELD GUIDE',
              accentColor: HudPalette.amber,
              fillColor: const Color(0x1FF3A833),
              onTap: onOpenFieldGuide,
            ),
            Container(width: 1, height: 34, color: _dividerColor),
            _DockSegment(
              key: const Key('hud_kit_toggle'),
              icon: PixelIconKind.kitBag,
              label: '$kitCount',
              accentColor: kitOpen ? HudPalette.amber : HudPalette.cyan,
              fillColor: kitOpen ? const Color(0x22F3A833) : null,
              tooltip: 'Field Kit',
              onTap: onToggleKit,
            ),
            Container(width: 1, height: 34, color: _dividerColor),
            _DockSegment(
              key: const Key('hud_notes_btn'),
              icon: PixelIconKind.notebook,
              label: notesBadge,
              accentColor: HudPalette.cyan,
              tooltip: 'Study Notes',
              onTap: onOpenNotes,
            ),
            Container(width: 1, height: 34, color: _dividerColor),
            _DockSegment(
              key: const Key('hud_menu_btn'),
              icon: PixelIconKind.menu,
              accentColor: HudPalette.textPrimary,
              tooltip: 'Pause Menu',
              onTap: onOpenMenu,
            ),
          ],
        ),
      ),
    );
  }
}

class _DockSegment extends StatelessWidget {
  const _DockSegment({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.label,
    this.fillColor,
    this.tooltip,
  });

  final PixelIconKind icon;
  final Color accentColor;
  final VoidCallback onTap;
  final String? label;
  final Color? fillColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = GamePressable(
      onTap: onTap,
      child: Container(
        height: 34,
        color: fillColor ?? Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: label != null ? 9 : 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelHudIcon(kind: icon, color: accentColor, size: 14),
            if (label != null) ...[
              const SizedBox(width: 5),
              Text(
                label!,
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: accentColor,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: child) : child;
  }
}

class _FieldKitDrawer extends StatelessWidget {
  const _FieldKitDrawer({
    super.key,
    required this.straightCables,
    required this.crossCables,
    required this.hasConsoleCable,
    required this.hasSpareRouter,
    required this.onSelectTip,
  });

  final int straightCables;
  final int crossCables;
  final bool hasConsoleCable;
  final bool hasSpareRouter;
  final ValueChanged<String> onSelectTip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: HudPalette.bgDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HudPalette.cyan, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _KitSlot(
              icon: PixelIconKind.cableStraight,
              code: 'STR',
              count: '$straightCables',
              active: straightCables > 0,
              accent: HudPalette.green,
              onTap: () => onSelectTip(
                'Straight-Through UTP ($straightCables): PC/Server to Switch port.',
              ),
            ),
            const SizedBox(width: 6),
            _KitSlot(
              icon: PixelIconKind.cableCross,
              code: 'XVR',
              count: '$crossCables',
              active: crossCables > 0,
              accent: HudPalette.amber,
              onTap: () => onSelectTip(
                'Cross-Over UTP ($crossCables): connects Switch-to-Switch trunks.',
              ),
            ),
            const SizedBox(width: 6),
            _KitSlot(
              icon: PixelIconKind.cableConsole,
              code: 'CON',
              count: hasConsoleCable ? 'OK' : '0',
              active: hasConsoleCable,
              accent: HudPalette.cyan,
              onTap: () => onSelectTip(
                'Rollover Console Cord: configures Cisco 2911/2960 CLI.',
              ),
            ),
            const SizedBox(width: 6),
            _KitSlot(
              icon: PixelIconKind.router,
              code: '2911',
              count: hasSpareRouter ? '1' : '0',
              active: hasSpareRouter,
              accent: HudPalette.blue,
              onTap: () => onSelectTip(
                'Spare Cisco 2911 Router: replaces damaged BTLED gateway.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KitSlot extends StatelessWidget {
  const _KitSlot({
    required this.icon,
    required this.code,
    required this.count,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  final PixelIconKind icon;
  final String code;
  final String count;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: active ? HudPalette.bgSlot : HudPalette.bgSlotMuted,
          border: Border.all(
            color: active ? accent : HudPalette.borderDim,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelHudIcon(
              kind: icon,
              color: active ? accent : HudPalette.borderSlate,
              size: 13,
            ),
            const SizedBox(width: 4),
            Text(
              code,
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: active ? HudPalette.textPrimary : HudPalette.textMuted,
                fontSize: 8,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              count,
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: active ? accent : HudPalette.borderSlate,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampaignPauseDialog extends StatelessWidget {
  const _CampaignPauseDialog({
    required this.chapterNumber,
    required this.completed,
    required this.locationLabel,
    required this.earnedBadges,
    required this.onOpenSettings,
  });

  final int chapterNumber;
  final bool completed;
  final String locationLabel;
  final Set<String> earnedBadges;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 296,
          maxHeight: (screenH - 32).clamp(240.0, 420.0),
        ),
        child: PixelHudPanel(
          fillColor: HudPalette.bgCard,
          borderColor: HudPalette.cyan,
          glowColor: const Color(0x3338E8FF),
          notchSize: 4,
          borderWidth: 2,
          padding: const EdgeInsets.all(14),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text(
                      'PAUSED',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: HudPalette.cyan,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      color: HudPalette.bgSlot,
                      child: Text(
                        completed ? '12/12 CLEAR' : 'CH $chapterNumber/12',
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: HudPalette.amber,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  locationLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Silkscreen',
                    color: HudPalette.textMuted,
                    fontSize: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'BADGES ${earnedBadges.length}/12',
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: HudPalette.amber,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    ...CampaignStoryData.campusBadges.map((b) {
                      final earned = earnedBadges.contains(b.id);
                      return Container(
                        width: 10,
                        height: 9,
                        margin: const EdgeInsets.only(right: 3),
                        decoration: BoxDecoration(
                          color: earned
                              ? Color(b.colorValue)
                              : const Color(0xFF142136),
                          border: Border.all(
                            color: earned
                                ? Colors.white
                                : const Color(0xFF283A56),
                            width: 1,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 10),
                _PauseMenuOption(
                  label: 'RESUME',
                  highlight: true,
                  onTap: () => Navigator.of(context).pop(_PauseChoice.resume),
                ),
                const SizedBox(height: 8),
                _PauseMenuOption(label: 'SETTINGS', onTap: onOpenSettings),
                const SizedBox(height: 8),
                _PauseMenuOption(
                  label: 'STORY BRIEF',
                  onTap: () => Navigator.of(context).pop(_PauseChoice.brief),
                ),
                const SizedBox(height: 8),
                _PauseMenuOption(
                  label: 'CAMPUS & HUD TOUR',
                  onTap: () => Navigator.of(context).pop(_PauseChoice.tour),
                ),
                const SizedBox(height: 8),
                _PauseMenuOption(
                  label: 'SAVE GAME',
                  onTap: () => Navigator.of(context).pop(_PauseChoice.save),
                ),
                const SizedBox(height: 8),
                _PauseMenuOption(
                  label: 'MAIN MENU',
                  onTap: () => Navigator.of(context).pop(_PauseChoice.mainMenu),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PauseMenuOption extends StatelessWidget {
  const _PauseMenuOption({
    required this.label,
    required this.onTap,
    this.highlight = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: PixelHudPanel(
        fillColor: highlight ? const Color(0xF017253D) : HudPalette.bgSlot,
        borderColor: highlight ? HudPalette.amber : HudPalette.borderSlate,
        notchSize: 3,
        borderWidth: 1.5,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: highlight ? HudPalette.amber : HudPalette.textPrimary,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _PopInActionButton extends StatelessWidget {
  const _PopInActionButton({
    required this.action,
    required this.showKeyHint,
    required this.onTap,
  });

  final ContextActionTarget? action;
  final bool showKeyHint;
  final VoidCallback? onTap;

  PixelIconKind _iconFor(ContextActionKind kind) {
    switch (kind) {
      case ContextActionKind.talkNpc:
        return PixelIconKind.chat;
      case ContextActionKind.enterDoor:
        return PixelIconKind.exitDoor;
      case ContextActionKind.inspectRack:
        return PixelIconKind.rack;
      case ContextActionKind.restockShelf:
        return PixelIconKind.kitBag;
      case ContextActionKind.openWorkstation:
        return PixelIconKind.monitor;
      case ContextActionKind.openFieldLab:
        return PixelIconKind.wrench;
      case ContextActionKind.openBulletin:
        return PixelIconKind.notebook;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = action?.lockedReason == null
        ? HudPalette.blue
        : HudPalette.amber;
    return AnimatedSwitcher(
      duration: gameMotionDuration(context, const Duration(milliseconds: 160)),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, anim) {
        final scale = Tween<double>(begin: 0.92, end: 1.0).animate(anim);
        return SlideTransition(
          position: anim.drive(
            Tween(begin: const Offset(0, 0.3), end: Offset.zero),
          ),
          child: FadeTransition(
            opacity: anim,
            child: ScaleTransition(scale: scale, child: child),
          ),
        );
      },
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      child: action == null
          ? const SizedBox.shrink(key: ValueKey<String>('idle'))
          : GamePressable(
              key: ValueKey<String>(
                '${action!.kind.name}:${action!.promptLabel}',
              ),
              onTap: onTap,
              child: Container(
                height: 38,
                constraints: const BoxConstraints(minWidth: 132, maxWidth: 248),
                decoration: BoxDecoration(
                  color: HudPalette.bgDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent, width: 1.4),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x44FBBF24),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: accent, width: 3)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PixelHudIcon(
                          kind: _iconFor(action!.kind),
                          color: accent,
                          size: 15,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            action!.promptLabel,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: accent,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (showKeyHint) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: HudPalette.bgSlot,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: HudPalette.cyan,
                                width: 1,
                              ),
                            ),
                            child: const Text(
                              'E',
                              style: TextStyle(
                                fontFamily: 'Silkscreen',
                                color: HudPalette.cyan,
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _ToastNotificationBanner extends StatelessWidget {
  const _ToastNotificationBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xEB0B1220),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: HudPalette.cyan, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PixelHudIcon(
            kind: PixelIconKind.info,
            color: HudPalette.cyan,
            size: 12,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: HudPalette.textPrimary,
                fontSize: 8,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardFanfareBanner extends StatelessWidget {
  const _RewardFanfareBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xF20B1220),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: HudPalette.amber, width: 1.6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55F3A833),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PixelHudIcon(
            kind: PixelIconKind.check,
            color: HudPalette.green,
            size: 14,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: HudPalette.amber,
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
