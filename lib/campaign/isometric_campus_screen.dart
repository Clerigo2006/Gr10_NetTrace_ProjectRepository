import 'dart:async';
import 'dart:math' show sqrt;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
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

enum _PauseChoice { resume, brief, save, mainMenu }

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
    _flameGame = OroquietaFlameGame(controller: _controller)
      ..onNpcSightEncounter = _handleSightEncounter
      ..onLockedDoorApproach = _handleLockedDoorApproach;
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

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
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

  void _showRewardBanner(String text) =>
      _showSlideNotification(text, isReward: true);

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
      _flameGame.inputLocked = false;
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
      await _flameGame.loadCurrentMap();
      if (mounted && !reduceMotion) {
        await _roomTransitionController.reverse().orCancel;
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
        break;

      case ContextActionKind.inspectRack:
        final previousStep = _controller.tutorialStep;
        await _flameGame.playObjectInteractFx(
          kind: ContextActionKind.inspectRack,
        );
        if (!mounted) return;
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
    if (_controller.inWhiteRoom) _flameGame.inputLocked = true;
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

      final outcome = _controller.interactWithNpc(npcId);
      if (outcome.celebrateNpc) {
        _flameGame.triggerNpcReaction(
          npcId,
          emote: 'GG!',
          color: const Color(0xFF22C55E),
        );
      }
      final picked = await _showDialogue(
        outcome.dialoguePages,
        speakerId: npcId,
      );
      if (!mounted) return;

      final roomSlug = _controller.currentMapFolder.replaceFirst('rooms/', '');
      final roomEntry = CampaignStoryData.roomStoryMap[roomSlug];
      if (roomEntry != null &&
          roomEntry.npcId == npcId &&
          _controller.isRoomLessonUnlocked(roomSlug) &&
          !_controller.completedRoomLessons.contains(roomSlug) &&
          picked != null) {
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
      }
      if (approachFirst && mounted) {
        await _flameGame.returnNpcHome(npcId);
      }
    } finally {
      _flameGame.inputLocked = false;
      _encounterRunning = false;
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
    _controller.completeRoomLesson(roomSlug);
    if (_controller.areCurrentChapterLessonsComplete) {
      _showRewardBanner(
        '${_controller.currentBossLabel} UNLOCKED! Head to ${OroquietaCampaignController.targetRoomHintForChapter(_controller.currentChapter.number)}',
      );
    } else {
      _showRewardBanner(
        'LESSON ${_controller.completedLessonsInCurrentChapter}/3 COMPLETE!',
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
      _flameGame.inputLocked = false;
      _encounterRunning = false;
    }
  }

  Future<void> _runDoorLockWarning(IsoMapDoor door, DoorLockEvent lock) async {
    if (_encounterRunning || !mounted) return;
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
      _flameGame.inputLocked = false;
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
    _clearMovementInputs();
    setState(() => _playingBusArrival = true);
    try {
      await _flameGame.playBusArrivalAtGateSequence();
    } finally {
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

  Future<void> _handleChapterCompletion(
    List<DialoguePage> completionPages,
  ) async {
    await _showDialogue(completionPages);
    if (!mounted) return;
    await _playTransitionCutsceneIfNeeded();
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
                              top: constraints.maxWidth < 470 ? 52 : 10,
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
                              top: constraints.maxWidth < 470 ? 52 : 10,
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
                        const Text(
                          'PING · CAMPUS TOUR',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: HudPalette.amber,
                            fontSize: 8,
                          ),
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
                  : Text(
                      '$destination${controller.currentObjectiveBannerLabel()}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: accent,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            if (canStartHere) ...[
              const SizedBox(width: 8),
              GamePressable(
                key: const Key('hud_start_lesson_btn'),
                onTap: () => onStartLesson(roomSlug),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'START LESSON',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Color(0xFF0B1220),
                      fontSize: 7,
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
                _PauseMenuOption(
                  label: 'SETTINGS',
                  onTap: onOpenSettings,
                ),
                const SizedBox(height: 8),
                _PauseMenuOption(
                  label: 'STORY BRIEF',
                  onTap: () => Navigator.of(context).pop(_PauseChoice.brief),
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
