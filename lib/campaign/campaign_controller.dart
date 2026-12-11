import 'dart:math' show sqrt;
import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/beginner_field_labs.dart';
import 'package:nettrace_development/campaign/campaign_story_data.dart';
import 'package:nettrace_development/campaign/white_room_tutorial.dart';
import 'package:nettrace_development/campaign/campus_tour.dart';
import 'package:nettrace_development/flame/flame_sprite_registry.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/sandbox/network_engine.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/state/app_state.dart';

export 'package:nettrace_development/campaign/beginner_field_labs.dart';
export 'package:nettrace_development/campaign/campaign_story_data.dart';
export 'package:nettrace_development/campaign/white_room_tutorial.dart';

enum CampusZoneId {
  walkway,
  bsitBuilding,
  registrar,
  facultyBuilding,
  bfptBuilding,
  btledBuilding,
  adminBuilding,
}

extension CampusZoneLabel on CampusZoneId {
  String get displayName {
    switch (this) {
      case CampusZoneId.walkway:
        return 'OROQUIETA CAMPUS';
      case CampusZoneId.bsitBuilding:
        return 'BSIT BUILDING';
      case CampusZoneId.registrar:
        return 'REGISTRAR BUILDING';
      case CampusZoneId.facultyBuilding:
        return 'FACULTY BUILDING';
      case CampusZoneId.bfptBuilding:
        return 'BFPT BUILDING';
      case CampusZoneId.btledBuilding:
        return 'BTLED BUILDING';
      case CampusZoneId.adminBuilding:
        return 'ADMIN BUILDING';
    }
  }

  String get shortCode {
    switch (this) {
      case CampusZoneId.walkway:
        return 'CAMPUS';
      case CampusZoneId.bsitBuilding:
        return 'BSIT';
      case CampusZoneId.registrar:
        return 'REGISTRAR';
      case CampusZoneId.facultyBuilding:
        return 'FACULTY';
      case CampusZoneId.bfptBuilding:
        return 'BFPT';
      case CampusZoneId.btledBuilding:
        return 'BTLED';
      case CampusZoneId.adminBuilding:
        return 'ADMIN';
    }
  }
}

enum ContextActionKind {
  enterDoor,
  talkNpc,
  restockShelf,
  inspectRack,
  openWorkstation,
  openFieldLab,
  openBulletin,
}

class ContextActionTarget {
  const ContextActionTarget({
    required this.kind,
    required this.promptLabel,
    this.door,
    this.npcId,
    this.rackId,
    this.deviceId,
    this.fieldLabId,
    this.lockedReason,
  });

  final ContextActionKind kind;
  final String promptLabel;
  final IsoMapDoor? door;
  final String? npcId;
  final String? rackId;
  final String? deviceId;
  final String? fieldLabId;
  final String? lockedReason;
}

class ChapterStepCheck {
  const ChapterStepCheck({
    required this.description,
    required this.completed,
    this.hint,
    this.cliCommands = const <String>[],
  });

  final String description;
  final bool completed;
  final String? hint;
  final List<String> cliCommands;

  /// Returns a non-spoilery per-step clue for the task checklist and CLI.
  String get effectiveHint {
    if (hint != null && hint!.trim().isNotEmpty) return hint!.trim();
    final lower = description.toLowerCase();
    if (lower.contains('power on')) {
      return 'Tap the device to inspect it, then toggle its PWR pill ON.';
    }
    if (lower.contains('console')) {
      return 'Use the cyan Console cable from a PC RS-232 port to the device Console0 port.';
    }
    if (lower.contains('cable') ||
        lower.contains('wire') ||
        lower.contains('connect') ||
        lower.contains('link')) {
      return 'Select the matching copper/fiber cable in the tray, then tap both devices and choose their ports.';
    }
    if (lower.contains('vlan') && lower.contains('trunk')) {
      return 'In Switch CLI: enter interface config (conf t -> int <port>) and set switchport mode trunk.';
    }
    if (lower.contains('vlan')) {
      return 'In Switch CLI: create the VLAN in global config (vlan <id>) or assign a port (switchport access vlan <id>).';
    }
    if (lower.contains('dhcp')) {
      return 'Configure the DHCP pool on the Router (ip dhcp pool -> network -> default-router) or enable DHCP in Server Services.';
    }
    if (lower.contains('dns')) {
      return 'Open the Server Services tab and add the hostname-to-IP record in DNS.';
    }
    if (lower.contains('ospf')) {
      return 'In Router CLI: enter router ospf <process-id> and advertise connected networks with wildcard masks.';
    }
    if (lower.contains('nat')) {
      return 'Mark inside/outside interfaces (ip nat inside / outside) and bind your ACL to the NAT overload rule.';
    }
    if (lower.contains('acl') || lower.contains('access-list')) {
      return 'Define an access-list in global config and apply it to the interface with ip access-group.';
    }
    if (lower.contains('static route') || lower.contains('default route')) {
      return 'In Router CLI global config: use ip route <dest-network> <mask> <next-hop>.';
    }
    if (lower.contains('no shut') ||
        lower.contains('interface') ||
        lower.contains('gateway') ||
        lower.contains('ip')) {
      return 'Enter interface config (conf t -> int <port>), set ip address <ip> <mask>, and run no shut.';
    }
    if (lower.contains('ping') || lower.contains('pdu')) {
      return 'Use the PDU Ping tool on the toolbar or run ping <target> from a host Command Prompt.';
    }
    return 'Inspect the target device and verify its ports, CLI config, or services.';
  }
}

class ChapterSpec {
  const ChapterSpec({
    required this.number,
    required this.courseTag,
    required this.title,
    required this.targetZone,
    required this.targetNpcId,
    required this.shortObjective,
    required this.conceptSummary,
    required this.introDialogue,
    required this.completionDialogue,
  });

  final int number;
  final String courseTag;
  final String title;
  final CampusZoneId targetZone;
  final String targetNpcId;
  final String shortObjective;
  final String conceptSummary;
  final List<DialoguePage> introDialogue;
  final List<DialoguePage> completionDialogue;
}

enum ChapterQuestPhase {
  awaitingAccept,
  inProgress,
  readyToTurnIn,
}

enum QuestMarkerKind {
  none,
  mainAccept,
  mainTurnIn,
  sideQuest,
  roomLead,
}

class NpcInteractionOutcome {
  const NpcInteractionOutcome({
    required this.dialoguePages,
    this.rewardBanner,
    this.earnedBadge,
    this.sideQuestToOffer,
    this.celebrateNpc = false,
    this.playChapterTransition = false,
  });

  final List<DialoguePage> dialoguePages;
  final String? rewardBanner;
  final NetworkBadgeSpec? earnedBadge;
  final SideQuestSpec? sideQuestToOffer;
  final bool celebrateNpc;
  final bool playChapterTransition;
}

enum CampusDayPhase {
  dawn('DAWN', 0xFFFBBF24),
  morning('MORNING', 0xFF38BDF8);

  const CampusDayPhase(this.label, this.badgeHex);
  final String label;
  final int badgeHex;
}

class DoorLockEvent {
  const DoorLockEvent({
    required this.guardNpcId,
    required this.shouldStartCurrentMission,
    required this.dialoguePages,
  });

  final String guardNpcId;
  final bool shouldStartCurrentMission;
  final List<DialoguePage> dialoguePages;
}

/// Manages the Oroquieta City Open-World Campus + 48 `rooms_v2` interiors,
/// `nettrace_sprites_v3` cast dialogues, and 6 Networking 1 & 2 chapters.
class OroquietaCampaignController extends ChangeNotifier {
  OroquietaCampaignController({
    CampaignSaveSlot? initialSave,
    this.enforceNpcQuestLoop = false,
  }) {
    questPhase = enforceNpcQuestLoop
        ? ChapterQuestPhase.awaitingAccept
        : ChapterQuestPhase.inProgress;
    _initCampusNetwork();
    _initPracticeLab();
    if (initialSave != null) {
      _restoreFromSave(initialSave);
    }
  }

  final bool enforceNpcQuestLoop;

  static const bulletinPosition = (55.0, 53.0);

  static const Set<String> _supplyPropNames = {
    'cabinet',
    'cart',
    'locker',
    'crate',
    'boxstack',
    'files_cart',
  };

  static const Set<String> _rackPropNames = {
    'rack',
    'router',
    'switch',
    'firewall',
    'router_stand',
    'rack_pallet',
    'patch',
    'ups',
    'workbench',
    'noc_wall',
    'server',
  };

  static const Set<String> _pcPropNames = {
    'pc',
    'pcdesk',
    'triage_desk',
    'counter',
  };

  static const Set<String> _fieldLabPropNames = {
    'desk',
    'steel_table',
    'printer',
    'screen',
    'panel_table',
    'cctv_desk',
    'table',
    'sealer',
    'armchair',
    'water',
  };

  static Set<String> get supplyPropNames => _supplyPropNames;
  static Set<String> get rackPropNames => _rackPropNames;
  static Set<String> get pcPropNames => _pcPropNames;
  static Set<String> get fieldLabPropNames => _fieldLabPropNames;

  late final SandboxTopology topology;
  late final SandboxTopology practiceTopology;
  IsoMapComponent? _activeMap;

  // Live Network Device IDs across the Oroquieta Campus
  late final String bsitServerId;
  late final String bsitSwitchId;
  late final String bsitLabPcId;
  late final String coreRouterId;
  late final String bfptSwitchId;
  late final String bfptPcId;
  late final String bfptSensorPcId;
  late final String regSwitchId;
  late final String registrarPcId;
  late final String regKioskId;
  late final String facultySwitchId;
  late final String facultyPcId;
  late final String caseAPcId;
  late final String caseCPcId;
  late final String facultyGuestPcId;
  late final String btledSwitchId;
  late final String btledPcId;
  late final String adminRouterId;
  late final String adminSwitchId;
  late final String adminApId;
  late final String accountingPcId;
  late final String ispRouterId;
  late final String rogueRigId;
  late String practicePcId;
  late String practiceSwitchId;
  late String practiceServerId;
  String? btledRouterId;

  // Active Map & Player Coordinates (starts at Oroquieta Main Gate arrival)
  String currentMapFolder = 'campus';
  double playerCol = 59.5;
  double playerRow = 94.8;

  // Campaign Progress, Prologue Tutorial, Ghost Hunt & Field Kit Inventory
  int chapterIndex = 0; // 0..11, 12 = finished all 12 chapters
  bool hasSpareRouter = false;
  int straightCables = 0;
  int crossCables = 0;
  bool hasConsoleCable = false;
  bool bfptSoakedCableReplaced = false;
  bool bfptGatewayPingVerified = false;
  bool btledBurntRouterUnbolted = false;

  bool tutorialCompleted = false;
  WhiteRoomStep _tutorialStep = WhiteRoomStep.move;
  WhiteRoomStep get tutorialStep => _tutorialStep;
  int practiceCables = 0;
  bool _practicePduSent = false;
  bool get practicePduSent => _practicePduSent;
  bool gateWelcomeShown = false;
  bool campusTourEnabled = false;
  bool campusTourPingMet = false;

  bool get campusTourAvailable => gateWelcomeShown && !inWhiteRoom &&
      chapterIndex == 0 && !completedRoomLessons.contains('it_help_desk') &&
      questPhase != ChapterQuestPhase.readyToTurnIn;

  bool get guidedNavigationAvailable =>
      gateWelcomeShown && !inWhiteRoom && !isCampaignCompleted;

  int get repairedBuildingCount => CampusZoneId.values
      .where(
        (zone) =>
            zone != CampusZoneId.walkway &&
            isZoneRepaired(zone),
      )
      .length;

  String get guidedNavigationPrompt {
    final tourStop = campusTourStop;
    if (tourStop != null) return tourStop.prompt;
    if (!gateWelcomeShown) {
      return 'Walk to Kuya Gil at the Main Gate to check in and hear the blackout report.';
    }
    if (questPhase == ChapterQuestPhase.readyToTurnIn) {
      return 'Rack verified! Report to $currentChapterMentorName to claim your badge and unlock the next wing.';
    }
    if (currentMapFolder == 'campus') {
      if (questPhase == ChapterQuestPhase.awaitingAccept) {
        return 'Head to ${currentChapter.targetZone.displayName} and talk to $currentChapterMentorName (${currentBriefing.stakesLabel}).';
      }
      return 'Enter ${currentChapter.targetZone.displayName}: ${currentChapter.shortObjective}';
    }
    final nextSlug = nextLessonRoomSlug;
    if (nextSlug != null) {
      final entry = CampaignStoryData.roomStoryMap[nextSlug];
      final title = entry?.title ?? nextSlug;
      final npcName = entry != null
          ? FlameSpriteRegistry.infoFor(entry.npcId).displayName
          : 'your team';
      return 'Go to $title and talk to $npcName (Lead ${completedLessonsInCurrentChapter + 1}/3).';
    }
    return 'Inspect the Rack in ${targetRoomHintForChapter(currentChapter.number)}: ${currentChapter.shortObjective}';
  }

  void toggleCampusTour() {
    campusTourEnabled = !campusTourEnabled;
    notifyListeners();
  }

  void recordSuccessfulPing(String sourceDeviceId, String targetIp) {
    if (chapterIndex != 2 ||
        sourceDeviceId != bfptPcId ||
        targetIp != '192.168.30.1' ||
        bfptGatewayPingVerified) {
      return;
    }
    bfptGatewayPingVerified = true;
    notifyListeners();
  }

  CampusTourStop? get campusTourStop {
    if (!campusTourAvailable || !campusTourEnabled) return null;
    if (questPhase == ChapterQuestPhase.awaitingAccept) {
      if (currentMapFolder != 'campus') return CampusTourStop.campus;
      return campusTourPingMet ? CampusTourStop.marco : CampusTourStop.ping;
    }
    return switch (currentMapFolder) {
      'campus' => CampusTourStop.entrance,
      'rooms/it_hall_1f' => CampusTourStop.helpDesk,
      'rooms/it_help_desk' => CampusTourStop.firstLesson,
      'rooms/it_hall_2f' => CampusTourStop.firstFloor,
      _ => _activeMap?.folder == currentMapFolder &&
          _activeMap!.doors.any((d) => d.toFolder == 'rooms/it_hall_1f' || d.toFolder == 'rooms/it_hall_2f')
          ? CampusTourStop.hall : CampusTourStop.campus,
    };
  }

  ChapterQuestPhase questPhase = ChapterQuestPhase.inProgress;

  final Set<int> _shownIntroChapters = {};
  final Set<int> _encounteredChapters = {};
  final Set<int> _turnInEncounteredChapters = {};
  final Set<String> _playerPlacedLinks = <String>{};
  final Set<String> discoveredGhostClues = <String>{};
  final Set<String> visitedLessonRooms = <String>{};
  final Set<String> completedRoomLessons = <String>{};
  final Set<String> earnedBadges = <String>{};
  final Set<String> completedSideQuests = <String>{};
  final Set<String> completedFieldLabs = <String>{};

  /// Authoritative single home map per cast member so NPCs stay in one area.
  static const Map<String, String> npcHomeFolder = {
    'gil': 'campus',
    'marco': 'campus',
    'cora': 'campus',
    'tonyo': 'campus',
    'elena': 'campus',
    'benjie': 'campus',
    'alfonso': 'campus',
    'ping': 'campus',
    'bea': 'rooms/it_help_desk',
    'dodong': 'rooms/it_computer_lab1',
    'vic': 'rooms/reg_wiring_closet',
    'lito': 'rooms/reg_records_room',
    'liza': 'rooms/bfpt_cold_entrance',
    'jessa': 'rooms/bfpt_sensor_control',
    'marissa': 'rooms/instr_case_lab_b',
    'isidro': 'rooms/instr_defense_room',
    'rowena': 'rooms/btled_teaching_lab',
    'jay': 'rooms/btled_math_lab',
    'aileen': 'rooms/btled_transport_room',
    'cesar': 'rooms/btled_services_lab',
    'grace': 'rooms/admin_accounting_office',
    'jo': 'rooms/admin_conference_room',
    'tomas': 'rooms/admin_mailroom',
    'joshua': 'campus',
    'hazel': 'campus',
    'ryan': 'campus',
    'troy': 'campus',
    'jerome': 'campus',
    'ivan': 'campus',
    'bianca': 'rooms/it_hall_1f',
    'ace': 'rooms/it_hall_1f',
    'kenji': 'rooms/it_computer_lab1',
    'ethan': 'rooms/it_computer_lab1',
    'nathan': 'rooms/it_server_room',
    'cecille': 'rooms/it_help_desk',
    'kurt': 'rooms/it_model_room',
    'lance': 'rooms/it_hall_2f',
    'gio': 'rooms/it_hall_2f',
    'samantha': 'rooms/bfpt_hall_1f',
    'sofia': 'rooms/bfpt_qc_lab',
    'rico': 'rooms/bfpt_cold_entrance',
    'mark': 'rooms/bfpt_packaging_lab',
    'bryan': 'rooms/bfpt_packaging_lab',
    'clarisse': 'rooms/btled_hall_1f',
    'denise': 'rooms/btled_hall_2f',
    'yna': 'rooms/btled_math_lab',
    'harold': 'rooms/btled_router_workshop',
    'tin': 'rooms/btled_teaching_lab',
    'jasmine': 'rooms/reg_front_counter',
    'mae': 'rooms/reg_enrollment_hall',
    'lyka': 'rooms/reg_records_room',
    'pamela': 'rooms/instr_hall_1f',
    'abby': 'rooms/admin_hall_1f',
    'janelle': 'rooms/admin_hall_2f',
    'luis': 'rooms/admin_conference_room',
  };

  bool shouldSpawnNpcInMap(String rawOrSpriteId, String folder) {
    final id = FlameSpriteRegistry.infoFor(rawOrSpriteId).id;
    if (id == 'ping') {
      return folder == 'campus' ||
          folder == WhiteRoomStep.folder;
    }
    final home = npcHomeFolder[id];
    return home == null || home == folder;
  }

  static const String startCampusTourChoice =
      'Take me on the Campus & HUD Tour!';

  @override
  void dispose() {
    topology.dispose();
    practiceTopology.dispose();
    super.dispose();
  }

  void attachActiveMap(IsoMapComponent mapComp) {
    _activeMap = mapComp;
    Future<void>.microtask(() {
      if (hasListeners) notifyListeners();
    });
  }

  void unregisterNpcInteraction(IsoNpcSpawn spawn) {
    if (_activeMap?.npcSpawns.remove(spawn) == true) {
      notifyListeners();
    }
  }

  bool get isCampaignCompleted => chapterIndex >= chapters.length;

  ChapterSpec get currentChapter =>
      chapters[chapterIndex.clamp(0, chapters.length - 1)];

  String get currentChapterMentorName =>
      FlameSpriteRegistry.infoFor(currentChapter.targetNpcId).displayName;

  bool hasEncounteredChapter(int chapterIdx) =>
      _encounteredChapters.contains(chapterIdx);

  void markEncounteredChapter(int chapterIdx) {
    _encounteredChapters.add(chapterIdx);
  }

  bool hasTurnInEncounteredChapter(int chapterIdx) =>
      _turnInEncounteredChapters.contains(chapterIdx);

  void markTurnInEncounteredChapter(int chapterIdx) {
    _turnInEncounteredChapters.add(chapterIdx);
  }

  bool isQuestGiverForCurrentChapter(String npcId) {
    if (isCampaignCompleted) return false;
    return npcId == currentChapter.targetNpcId;
  }

  String outdoorGuardNpcForZone(CampusZoneId zone) {
    switch (zone) {
      case CampusZoneId.bsitBuilding:
        return 'marco';
      case CampusZoneId.registrar:
        return 'cora';
      case CampusZoneId.bfptBuilding:
        return 'tonyo';
      case CampusZoneId.facultyBuilding:
        return 'elena';
      case CampusZoneId.btledBuilding:
        return 'benjie';
      case CampusZoneId.adminBuilding:
        return 'alfonso';
      case CampusZoneId.walkway:
        return 'gil';
    }
  }

  bool isZoneUnlockedForEntry(CampusZoneId zone) {
    if (isCampaignCompleted || !enforceNpcQuestLoop) return true;
    if (zone == CampusZoneId.walkway) return true;
    if (!gateWelcomeShown) return false;
    switch (zone) {
      case CampusZoneId.bsitBuilding:
        return chapterIndex > 0 ||
            (chapterIndex == 0 &&
                questPhase != ChapterQuestPhase.awaitingAccept);
      case CampusZoneId.bfptBuilding:
        return chapterIndex > 2 ||
            (chapterIndex == 2 &&
                questPhase != ChapterQuestPhase.awaitingAccept);
      case CampusZoneId.btledBuilding:
        return chapterIndex > 4 ||
            (chapterIndex == 4 &&
                questPhase != ChapterQuestPhase.awaitingAccept);
      case CampusZoneId.registrar:
        return chapterIndex > 6 ||
            (chapterIndex == 6 &&
                questPhase != ChapterQuestPhase.awaitingAccept);
      case CampusZoneId.adminBuilding:
        return chapterIndex > 8 ||
            (chapterIndex == 8 &&
                questPhase != ChapterQuestPhase.awaitingAccept);
      case CampusZoneId.facultyBuilding:
        return chapterIndex > 10 ||
            (chapterIndex == 10 &&
                questPhase != ChapterQuestPhase.awaitingAccept);
      case CampusZoneId.walkway:
        return true;
    }
  }

  bool isFolderUnlockedForEntry(String targetFolder) {
    if (targetFolder == 'campus' ||
        targetFolder == WhiteRoomStep.folder) {
      return true;
    }
    return isZoneUnlockedForEntry(zoneForFolder(targetFolder));
  }

  /// Reports whether `zone` has finished its repair chapters (turns LEDs green).
  bool isZoneRepaired(CampusZoneId zone) {
    switch (zone) {
      case CampusZoneId.walkway:
        return true;
      case CampusZoneId.bsitBuilding:
        return chapterIndex >= 2 ||
            (chapterIndex == 1 &&
                questPhase == ChapterQuestPhase.readyToTurnIn);
      case CampusZoneId.bfptBuilding:
        return chapterIndex >= 4 ||
            (chapterIndex == 3 &&
                questPhase == ChapterQuestPhase.readyToTurnIn);
      case CampusZoneId.btledBuilding:
        return chapterIndex >= 6 ||
            (chapterIndex == 5 &&
                questPhase == ChapterQuestPhase.readyToTurnIn);
      case CampusZoneId.registrar:
        return chapterIndex >= 8 ||
            (chapterIndex == 7 &&
                questPhase == ChapterQuestPhase.readyToTurnIn);
      case CampusZoneId.adminBuilding:
        return chapterIndex >= 10 ||
            (chapterIndex == 9 &&
                questPhase == ChapterQuestPhase.readyToTurnIn);
      case CampusZoneId.facultyBuilding:
        return isCampaignCompleted ||
            (chapterIndex == 11 &&
                questPhase == ChapterQuestPhase.readyToTurnIn);
    }
  }

  CampusZoneId? _zoneForOutdoorGuard(String npcId) {
    switch (npcId) {
      case 'marco':
        return CampusZoneId.bsitBuilding;
      case 'cora':
        return CampusZoneId.registrar;
      case 'tonyo':
        return CampusZoneId.bfptBuilding;
      case 'elena':
        return CampusZoneId.facultyBuilding;
      case 'benjie':
        return CampusZoneId.btledBuilding;
      case 'alfonso':
        return CampusZoneId.adminBuilding;
      default:
        return null;
    }
  }

  List<DialoguePage> _buildOffLimitsPages(
    String guardId,
    CampusZoneId zone,
  ) {
    final guardInfo = FlameSpriteRegistry.infoFor(guardId);
    final activeBuilding = currentChapter.targetZone.displayName;
    final activeMentor = currentChapterMentorName;
    final nick = NetTraceAppState.instance.nickname.trim().isEmpty
        ? 'BSIT Intern'
        : NetTraceAppState.instance.nickname.trim();

    final String guardLine;
    if (questPhase == ChapterQuestPhase.readyToTurnIn) {
      guardLine =
          'Hold on! ${zone.displayName} is still off-limits until you report your finished fix to $activeMentor and collect your badge.';
    } else {
      switch (zone) {
        case CampusZoneId.bfptBuilding:
          guardLine =
              'BFPT is off-limits until you finish the BSIT repairs. Check in with $activeMentor first.';
          break;
        case CampusZoneId.btledBuilding:
          guardLine =
              'BTLED is off-limits until you finish the BFPT repairs. Check in with $activeMentor first.';
          break;
        case CampusZoneId.registrar:
          guardLine =
              'The Registrar is off-limits until you restore BSIT, BFPT, and BTLED. Check in with $activeMentor first.';
          break;
        case CampusZoneId.adminBuilding:
          guardLine =
              'Admin is off-limits until you finish the Registrar repairs. Check in with $activeMentor first.';
          break;
        case CampusZoneId.facultyBuilding:
          guardLine =
              'The Instructor Building is off-limits until you restore the first five wings. Check in with $activeMentor first.';
          break;
        default:
          guardLine =
              'Hold on! ${zone.displayName} is still off-limits. Finish $activeBuilding with $activeMentor first.';
      }
    }

    return [
      DialoguePage(
        speakerName: guardInfo.displayName.toUpperCase(),
        speakerRole: guardInfo.role.toUpperCase(),
        portraitAsset: guardInfo.portraitAsset,
        text: guardLine,
      ),
      DialoguePage(
        speakerName: nick.toUpperCase(),
        speakerRole: 'BSIT INTERN',
        portraitAsset: 'assets/images/portraits/player.png',
        text:
            'Makes sense! Heading back to $activeBuilding to help $activeMentor first.',
      ),
    ];
  }

  DoorLockEvent? checkDoorAccess(IsoMapDoor door) {
    final target = door.toFolder;
    if (target == null || isFolderUnlockedForEntry(target)) return null;

    final zone = zoneForFolder(target);
    final nick = NetTraceAppState.instance.nickname.trim().isEmpty
        ? 'BSIT Intern'
        : NetTraceAppState.instance.nickname.trim();

    if (!gateWelcomeShown) {
      return DoorLockEvent(
        guardNpcId: 'gil',
        shouldStartCurrentMission: false,
        dialoguePages: [
          const DialoguePage(
            speakerName: 'KUYA GIL',
            speakerRole: 'CAMPUS SECURITY · MAIN GATE',
            portraitAsset: 'assets/images/portraits/gil.png',
            text:
                'Hold on! Buildings are off-limits until you check in with me at the Main Gate.',
          ),
          DialoguePage(
            speakerName: nick.toUpperCase(),
            speakerRole: 'BSIT INTERN',
            portraitAsset: 'assets/images/portraits/player.png',
            text: 'Understood, Kuya Gil. Checking in with you now.',
          ),
        ],
      );
    }

    final guardId = outdoorGuardNpcForZone(zone);
    if (zone == currentChapter.targetZone &&
        questPhase == ChapterQuestPhase.awaitingAccept &&
        currentChapter.targetNpcId == guardId) {
      return DoorLockEvent(
        guardNpcId: currentChapter.targetNpcId,
        shouldStartCurrentMission: true,
        dialoguePages: const [],
      );
    }

    return DoorLockEvent(
      guardNpcId: guardId,
      shouldStartCurrentMission: false,
      dialoguePages: _buildOffLimitsPages(guardId, zone),
    );
  }

  SideQuestSpec? sideQuestForNpc(String npcId) {
    if (inWhiteRoom) return null;
    for (final sq in CampaignStoryData.sideQuests) {
      if (sq.npcId == npcId && !completedSideQuests.contains(sq.id)) {
        return sq;
      }
    }
    return null;
  }

  QuestMarkerKind markerKindForNpc(String npcId) {
    if (inWhiteRoom) {
      return (npcId == 'ping' && tutorialStep == WhiteRoomStep.meet)
          ? QuestMarkerKind.mainAccept
          : QuestMarkerKind.none;
    }
    if (!isCampaignCompleted && isQuestGiverForCurrentChapter(npcId)) {
      if (!enforceNpcQuestLoop) return QuestMarkerKind.mainAccept;
      switch (questPhase) {
        case ChapterQuestPhase.awaitingAccept:
          return QuestMarkerKind.mainAccept;
        case ChapterQuestPhase.inProgress:
          return QuestMarkerKind.none;
        case ChapterQuestPhase.readyToTurnIn:
          return QuestMarkerKind.mainTurnIn;
      }
    }
    if (sideQuestForNpc(npcId) != null) {
      return QuestMarkerKind.sideQuest;
    }
    if (!isCampaignCompleted && currentMapFolder.startsWith('rooms/')) {
      final roomSlug = currentMapFolder.replaceFirst('rooms/', '');
      if (roomSlug == nextLessonRoomSlug &&
          isRoomLessonUnlocked(roomSlug) &&
          !completedRoomLessons.contains(roomSlug)) {
        final roomEntry = CampaignStoryData.roomStoryMap[roomSlug];
        if (roomEntry != null && roomEntry.npcId == npcId) {
          return QuestMarkerKind.roomLead;
        }
      }
    }
    return QuestMarkerKind.none;
  }

  String get hudObjectiveText {
    if (isCampaignCompleted) return 'ALL 12 CHAPTERS COMPLETE: CAMPUS ONLINE';
    if (!enforceNpcQuestLoop) return currentChapter.shortObjective;
    switch (questPhase) {
      case ChapterQuestPhase.awaitingAccept:
        return 'Meet $currentChapterMentorName (${currentChapter.targetZone.shortCode}) for Mission ${currentChapter.number}.';
      case ChapterQuestPhase.inProgress:
        return currentChapter.shortObjective;
      case ChapterQuestPhase.readyToTurnIn:
        return 'Task solved! Report back to $currentChapterMentorName for your badge.';
    }
  }

  String? get targetNpcIdForCurrentChapter =>
      isCampaignCompleted ? null : currentChapter.targetNpcId;

  /// Grid coordinates `(gx, gy)` of the active chapter building door on campus.
  (double, double)? get targetBuildingCampusCoord {
    if (isCampaignCompleted) return null;
    switch (currentChapter.targetZone) {
      case CampusZoneId.bsitBuilding:
        return (77.5, 40.0);
      case CampusZoneId.btledBuilding:
        return (97.5, 40.0);
      case CampusZoneId.bfptBuilding:
        return (53.0, 62.0);
      case CampusZoneId.facultyBuilding:
        return (53.0, 80.0);
      case CampusZoneId.adminBuilding:
        return (79.0, 75.4);
      case CampusZoneId.registrar:
        return (106.0, 63.5);
      case CampusZoneId.walkway:
        return null;
    }
  }

  bool shouldAutoShowIntro() {
    if (isCampaignCompleted) return false;
    return !_shownIntroChapters.contains(chapterIndex);
  }

  void markIntroShown() {
    _shownIntroChapters.add(chapterIndex);
  }

  CampusZoneId get playerZone => zoneForFolder(currentMapFolder);

  CampusZoneId zoneForFolder(String folder) {
    if (folder == 'campus') return CampusZoneId.walkway;
    final name = folder.replaceFirst('rooms/', '');
    if (name.startsWith('it_')) return CampusZoneId.bsitBuilding;
    if (name.startsWith('reg_')) return CampusZoneId.registrar;
    if (name.startsWith('bfpt_')) return CampusZoneId.bfptBuilding;
    if (name.startsWith('instr_')) return CampusZoneId.facultyBuilding;
    if (name.startsWith('btled_')) return CampusZoneId.btledBuilding;
    if (name.startsWith('admin_')) return CampusZoneId.adminBuilding;
    return CampusZoneId.walkway;
  }

  bool get inWhiteRoom => currentMapFolder == WhiteRoomStep.folder;

  Iterable<String> get instructionTargets => [
    'White Room',
    'Blue marker',
    'Practice Rack',
    'Supply Cabinet',
    'Main Gate',
    'Field Guide',
    'Field Kit',
    'Start Lesson',
    'Verify Task',
    'Verify Practice',
    'Select',
    'Straight-Through',
    'IP Config',
    'PDU Ping',
    'Command Prompt',
    for (final zone in CampusZoneId.values) ...[zone.displayName, zone.shortCode],
    for (final room in CampaignStoryData.roomStoryMap.values) room.title,
    for (final door in _activeMap?.doors ?? const <IsoMapDoor>[]) door.label,
    for (final device in (inWhiteRoom ? practiceTopology : topology).devices) device.hostname,
  ];

  bool isObjectiveDoor(IsoMapDoor door) {
    final target = door.toFolder;
    if (target == null ||
        inWhiteRoom ||
        isCampaignCompleted ||
        !gateWelcomeShown) {
      return false;
    }
    if (currentMapFolder == 'campus') {
      return zoneForFolder(target) == currentChapter.targetZone;
    }
    return guidedObjectiveFolders.contains(target);
  }

  Set<String> get guidedObjectiveFolders {
    final lesson = nextLessonRoomSlug;
    if (lesson != null) return {'rooms/$lesson'};
    if (enforceNpcQuestLoop && questPhase == ChapterQuestPhase.readyToTurnIn) {
      return {npcHomeFolder[currentChapter.targetNpcId] ?? 'campus'};
    }
    return targetRackRoomFoldersForChapter(currentChapter.number);
  }

  String get readableLocationLabel {
    if (inWhiteRoom) {
      return 'WHITE ROOM · ORIENTATION';
    }
    if (currentMapFolder == 'campus') {
      return 'OROQUIETA CITY CAMPUS GROUNDS';
    }
    final roomSlug = currentMapFolder
        .replaceFirst('rooms/', '')
        .replaceAll('_', ' ')
        .toUpperCase();
    return '${playerZone.displayName} · $roomSlug';
  }

  void _initCampusNetwork() {
    _playerPlacedLinks.clear();
    topology = SandboxTopology();
    topology.clearCanvas();

    // BSIT Building (`it_server_room` & `it_computer_lab1`)
    final bsitSrv = topology.addDevice(
      DeviceType.server,
      const Offset(120, 120),
    )..hostname = 'BSIT-Server';
    bsitSrv.ports.add(
      NetworkPort(
        name: 'FastEthernet1',
        shortName: 'Fa1',
        macAddress: '0001.42ff.0020',
        mode: PortMode.routed,
        adminUp: true,
        ipAddress: '192.168.22.2',
        subnetMask: '255.255.255.0',
      ),
    );
    bsitSrv.poweredOn = false;
    bsitServerId = bsitSrv.id;

    final bsitSw = topology.addDevice(
      DeviceType.switch2960,
      const Offset(260, 180),
    )..hostname = 'BSIT-SW1';
    bsitSw.ports.add(
      NetworkPort(
        name: 'GigabitEthernet0/3',
        shortName: 'Gi0/3',
        macAddress: '0001.42ff.0003',
        mode: PortMode.access,
        adminUp: true,
      ),
    );
    bsitSwitchId = bsitSw.id;
    bsitSw.vlans[20] = 'FACULTY';
    bsitSw.getPort('FastEthernet0/4')!.accessVlan = 20;

    final bsitPc = topology.addDevice(
      DeviceType.pc,
      const Offset(120, 260),
    )..hostname = 'BSIT-LabPC';
    bsitPc.primaryNic!
      ..ipAddress = '192.168.10.10'
      ..subnetMask = '255.255.255.0';
    bsitPc.defaultGateway = '192.168.10.1';
    bsitPc.dnsServer = '192.168.10.2';
    bsitLabPcId = bsitPc.id;

    final coreRtr = topology.addDevice(
      DeviceType.router2911,
      const Offset(420, 120),
    )..hostname = 'Core-R1';
    coreRtr.ports.add(
      NetworkPort(
        name: 'GigabitEthernet0/4',
        shortName: 'Gi0/4',
        macAddress: '0001.42ff.0004',
        mode: PortMode.routed,
        adminUp: false,
      ),
    );
    coreRouterId = coreRtr.id;
    topology.connectDevices(
      deviceAId: coreRtr.id,
      deviceBId: bsitSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'GigabitEthernet0/0',
      portBName: 'GigabitEthernet0/1',
      instantConverge: true,
    );

    // Registrar Building (`reg_front_counter` & `reg_wiring_closet`)
    final regSw = topology.addDevice(
      DeviceType.switch2960,
      const Offset(560, 180),
    )..hostname = 'Reg-SW1';
    regSwitchId = regSw.id;
    topology.connectDevices(
      deviceAId: coreRtr.id,
      deviceBId: regSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'GigabitEthernet0/1',
      portBName: 'GigabitEthernet0/1',
      instantConverge: true,
    );

    final regPc = topology.addDevice(
      DeviceType.pc,
      const Offset(690, 120),
    )..hostname = 'Registrar-PC';
    regPc.primaryNic!
      ..ipAddress = '192.168.20.10'
      ..subnetMask = '255.255.255.0';
    registrarPcId = regPc.id;
    topology.connectDevices(
      deviceAId: regPc.id,
      deviceBId: regSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/1',
      instantConverge: true,
    );

    final regKiosk = topology.addDevice(
      DeviceType.laptop,
      const Offset(690, 230),
    )..hostname = 'Reg-Kiosk';
    regKiosk.primaryNic!
      ..ipAddress = '192.168.20.99'
      ..subnetMask = '255.255.255.0';
    regKioskId = regKiosk.id;
    topology.connectDevices(
      deviceAId: regKiosk.id,
      deviceBId: regSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/2',
      instantConverge: true,
    );

    // BFPT Building (`bfpt_repair_workshop` & `bfpt_sensor_control`)
    final bfptSw = topology.addDevice(
      DeviceType.switch2960,
      const Offset(420, 310),
    )..hostname = 'BFPT-SW1';
    bfptSw.getPort('FastEthernet0/2')!.adminUp = false;
    bfptSwitchId = bfptSw.id;

    final bfptPc = topology.addDevice(
      DeviceType.pc,
      const Offset(420, 430),
    )..hostname = 'BFPT-PC1';
    bfptPc.primaryNic!
      ..ipAddress = '192.168.30.10'
      ..subnetMask = '255.255.255.192';
    bfptPc.defaultGateway = '192.168.30.1';
    bfptPc.dnsServer = '192.168.10.2';
    bfptPcId = bfptPc.id;
    topology.connectDevices(
      deviceAId: bfptPc.id,
      deviceBId: bfptSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/1',
      instantConverge: true,
    );

    final bfptSensor = topology.addDevice(
      DeviceType.pc,
      const Offset(560, 430),
    )..hostname = 'BFPT-Sensor';
    bfptSensor.primaryNic!
      ..ipAddress = '192.168.30.11'
      ..subnetMask = '255.255.255.192';
    bfptSensor.defaultGateway = '192.168.30.1';
    bfptSensor.dnsServer = '192.168.10.2';
    bfptSensorPcId = bfptSensor.id;
    topology.connectDevices(
      deviceAId: bfptSensor.id,
      deviceBId: bfptSw.id,
      requestedCable: CableType.crossOver,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/2',
      instantConverge: true,
    );

    // Instructor Building (`instr_case_lab_a`, `instr_case_lab_b`, `instr_case_lab_c`)
    final facSw = topology.addDevice(
      DeviceType.switch2960,
      const Offset(740, 220),
    )..hostname = 'Faculty-SW1';
    facultySwitchId = facSw.id;

    // Ticket 2 fault: wrong /30 subnet mask and wrong default gateway
    final facPc = topology.addDevice(
      DeviceType.pc,
      const Offset(880, 140),
    )..hostname = 'Faculty-PC1';
    facPc.primaryNic!
      ..ipAddress = '192.168.22.10'
      ..subnetMask = '255.255.255.252';
    facPc.defaultGateway = '192.168.99.1';
    facPc.dnsServer = '192.168.22.2';
    facultyPcId = facPc.id;
    topology.connectDevices(
      deviceAId: facPc.id,
      deviceBId: facSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/1',
      instantConverge: true,
    );

    final guestPc = topology.addDevice(
      DeviceType.laptop,
      const Offset(880, 220),
    )..hostname = 'Student-Kiosk';
    guestPc.primaryNic!
      ..ipAddress = '192.168.22.99'
      ..subnetMask = '255.255.255.0';
    facultyGuestPcId = guestPc.id;
    topology.connectDevices(
      deviceAId: guestPc.id,
      deviceBId: facSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/2',
      instantConverge: true,
    );

    // Ticket 1 fault: wrong Cross-Over cable between PC and Switch
    final caseAPc = topology.addDevice(
      DeviceType.pc,
      const Offset(880, 310),
    )..hostname = 'CaseA-PC';
    caseAPc.primaryNic!
      ..ipAddress = '192.168.22.11'
      ..subnetMask = '255.255.255.0';
    caseAPc.defaultGateway = '192.168.22.1';
    caseAPc.dnsServer = '192.168.22.2';
    caseAPcId = caseAPc.id;
    topology.connectDevices(
      deviceAId: caseAPc.id,
      deviceBId: facSw.id,
      requestedCable: CableType.crossOver,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/3',
      instantConverge: true,
    );

    // Ticket 3 fault: wrong DNS server IP
    final caseCPc = topology.addDevice(
      DeviceType.pc,
      const Offset(880, 400),
    )..hostname = 'CaseC-PC';
    caseCPc.primaryNic!
      ..ipAddress = '192.168.22.12'
      ..subnetMask = '255.255.255.0';
    caseCPc.defaultGateway = '192.168.22.1';
    caseCPc.dnsServer = '192.168.99.99';
    caseCPcId = caseCPc.id;
    topology.connectDevices(
      deviceAId: caseCPc.id,
      deviceBId: facSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/4',
      instantConverge: true,
    );

    // BTLED Building (`btled_router_workshop` & `btled_teaching_lab`)
    final btledSw = topology.addDevice(
      DeviceType.switch2960,
      const Offset(740, 420),
    )..hostname = 'BTLED-SW1';
    btledSwitchId = btledSw.id;

    final btledPc = topology.addDevice(
      DeviceType.pc,
      const Offset(880, 420),
    )..hostname = 'BTLED-PC1';
    btledPc.primaryNic!
      ..ipAddress = '192.168.40.10'
      ..subnetMask = '255.255.255.0';
    btledPc.defaultGateway = '192.168.40.1';
    btledPc.dnsServer = '192.168.10.2';
    btledPcId = btledPc.id;
    topology.connectDevices(
      deviceAId: btledPc.id,
      deviceBId: btledSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/1',
      instantConverge: true,
    );

    // Admin Building (`admin_wireless_lab` & `admin_accounting_office` & `admin_mailroom`)
    final adminR3 = topology.addDevice(
      DeviceType.router2911,
      const Offset(580, 260),
    )..hostname = 'Admin-R3';
    adminRouterId = adminR3.id;
    topology.connectDevices(
      deviceAId: adminR3.id,
      deviceBId: coreRtr.id,
      requestedCable: CableType.crossOver,
      portAName: 'GigabitEthernet0/2',
      portBName: 'GigabitEthernet0/4',
      instantConverge: true,
    );

    final adminSw = topology.addDevice(
      DeviceType.switch2960,
      const Offset(580, 355),
    )..hostname = 'Admin-SW1';
    adminSwitchId = adminSw.id;
    topology.connectDevices(
      deviceAId: adminR3.id,
      deviceBId: adminSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'GigabitEthernet0/1',
      portBName: 'GigabitEthernet0/1',
      instantConverge: true,
    );

    final acctPc = topology.addDevice(
      DeviceType.pc,
      const Offset(470, 445),
    )..hostname = 'Accounting-PC';
    acctPc.primaryNic!
      ..ipAddress = '192.168.50.10'
      ..subnetMask = '255.255.255.0';
    acctPc.defaultGateway = '192.168.50.1';
    acctPc.dnsServer = '192.168.10.2';
    accountingPcId = acctPc.id;
    topology.connectDevices(
      deviceAId: acctPc.id,
      deviceBId: adminSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/1',
      instantConverge: true,
    );

    final adminAp = topology.addDevice(
      DeviceType.router2911,
      const Offset(690, 445),
    )..hostname = 'Admin-AP';
    adminApId = adminAp.id;
    topology.connectDevices(
      deviceAId: adminAp.id,
      deviceBId: adminSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'GigabitEthernet0/0',
      portBName: 'FastEthernet0/2',
      instantConverge: true,
    );

    final ispR0 = topology.addDevice(
      DeviceType.router2911,
      const Offset(980, 120),
    )..hostname = 'ISP-R0';
    ispR0.getPort('GigabitEthernet0/0')!
      ..ipAddress = '203.177.12.1'
      ..subnetMask = '255.255.255.252'
      ..adminUp = true;
    ispRouterId = ispR0.id;
    topology.connectDevices(
      deviceAId: adminR3.id,
      deviceBId: ispR0.id,
      requestedCable: CableType.crossOver,
      portAName: 'GigabitEthernet0/0',
      portBName: 'GigabitEthernet0/0',
      instantConverge: true,
    );

    // Security Operations Ghost Hunt Rig (`instr_security_ops`)
    final rogue = topology.addDevice(
      DeviceType.router2911,
      const Offset(980, 340),
    )..hostname = 'Rogue-Rig';
    rogue.getPort('GigabitEthernet0/0')!
      ..ipAddress = '192.168.99.254'
      ..subnetMask = '255.255.255.0'
      ..adminUp = true;
    rogueRigId = rogue.id;
    topology.connectDevices(
      deviceAId: rogue.id,
      deviceBId: bsitSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'GigabitEthernet0/0',
      portBName: 'FastEthernet0/8',
      instantConverge: true,
    );
  }

  bool _practiceInitialized = false;

  void _initPracticeLab() {
    if (_practiceInitialized) {
      practiceTopology.clearCanvas();
    } else {
      practiceTopology = SandboxTopology()..clearCanvas();
      _practiceInitialized = true;
    }

    final pPc = practiceTopology.addDevice(
      DeviceType.pc,
      const Offset(160, 220),
    )..hostname = 'Computer';
    practicePcId = pPc.id;

    final pSw = practiceTopology.addDevice(
      DeviceType.switch2960,
      const Offset(340, 160),
    )..hostname = 'Switch';
    practiceSwitchId = pSw.id;

    final pSrv = practiceTopology.addDevice(
      DeviceType.server,
      const Offset(520, 220),
    )..hostname = 'Server';
    practiceServerId = pSrv.id;
    pSrv.primaryNic!
      ..ipAddress = practiceServerIp
      ..subnetMask = practiceSubnetMask;
    practiceTopology.connectDevices(
      deviceAId: pSrv.id,
      deviceBId: pSw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/2',
      instantConverge: true,
    );

    pSrv.poweredOn = false;
    practiceCables = 0;
    _practicePduSent = false;
  }

  void enterWhiteRoomTutorial() {
    _initPracticeLab();
    tutorialCompleted = false;
    _tutorialStep = WhiteRoomStep.move;
    transitionToMap(
      targetFolder: WhiteRoomStep.folder,
      spawnGx: WhiteRoomStep.start.$1,
      spawnGy: WhiteRoomStep.start.$2,
    );
  }

  void _restoreWhiteRoomCheckpoint(String? stepName) {
    final step = WhiteRoomStep.values.asNameMap()[stepName];
    if (step == null) {
      playerCol = WhiteRoomStep.start.$1;
      playerRow = WhiteRoomStep.start.$2;
      return;
    }
    _tutorialStep = step;
    if (step.index >= WhiteRoomStep.link.index) practiceCables = 2;
    if (step.index >= WhiteRoomStep.address.index) {
      practiceTopology.getDevice(practiceServerId)!.poweredOn = true;
      practiceTopology.connectDevices(
        deviceAId: practicePcId,
        deviceBId: practiceSwitchId,
        requestedCable: CableType.straightThrough,
        portAName: 'FastEthernet0',
        portBName: 'FastEthernet0/1',
        instantConverge: true,
      );
      practiceCables--;
    }
    if (step.index >= WhiteRoomStep.test.index) {
      practiceTopology.getDevice(practicePcId)!.primaryNic!
        ..ipAddress = practicePcIp
        ..subnetMask = practiceSubnetMask;
    }
    _practicePduSent = step == WhiteRoomStep.exit;
  }

  void completeWhiteRoomAndArriveAtGate() {
    if (!inWhiteRoom || tutorialStep != WhiteRoomStep.exit) return;
    tutorialCompleted = true;
    transitionToMap(
      targetFolder: 'campus',
      spawnGx: 59.5,
      spawnGy: 94.8,
    );
  }

  static const practicePcIp = '192.168.1.10';
  static const practiceServerIp = '192.168.1.2';
  static const practiceSubnetMask = '255.255.255.0';

  NetworkLink? _practiceHostLink(String hostId) {
    final linkId = practiceTopology.getDevice(hostId)?.primaryNic?.connectedLinkId;
    for (final link in practiceTopology.links) {
      if (link.id == linkId) return link;
    }
    return null;
  }

  bool get practicePcWired {
    final link = _practiceHostLink(practicePcId);
    return link != null &&
        link.cableType == CableType.straightThrough &&
        (link.deviceAId == practiceSwitchId || link.deviceBId == practiceSwitchId);
  }

  bool get practiceLinkUp {
    final link = _practiceHostLink(practicePcId);
    return link != null && practicePcWired && practiceTopology.isDataLinkOperational(link);
  }

  bool get practiceServerLinkUp {
    final link = _practiceHostLink(practiceServerId);
    return link != null && practiceTopology.isDataLinkOperational(link);
  }

  bool get practiceServerOn =>
      practiceTopology.getDevice(practiceServerId)!.poweredOn;

  bool get practicePcAddressSet => _practiceAddressMatches(practicePcId, practicePcIp);
  bool get practiceServerAddressSet => _practiceAddressMatches(practiceServerId, practiceServerIp);

  bool _practiceAddressMatches(String deviceId, String address) {
    final nic = practiceTopology.getDevice(deviceId)?.primaryNic;
    return nic?.ipAddress == address && nic?.subnetMask == practiceSubnetMask;
  }

  bool finishPracticeTask() {
    if (!inWhiteRoom || !tutorialStep.usesRack || !practiceLinkUp || !practiceServerLinkUp) {
      return false;
    }
    if (tutorialStep != WhiteRoomStep.link &&
        (!practicePcAddressSet || !practiceServerAddressSet)) {
      return false;
    }
    if (tutorialStep == WhiteRoomStep.test) {
      if (!practicePduSent) return false;
      final ping = practiceTopology.tracePacket(
        sourceDeviceId: practicePcId,
        targetIp: practiceServerIp,
        animate: false,
      );
      if (!ping.success) return false;
    }

    _tutorialStep = WhiteRoomStep.values[tutorialStep.index + 1];
    notifyListeners();
    return true;
  }

  String? connectPracticeCable({
    required String deviceAId,
    required String deviceBId,
    required CableType cableType,
    required String portAName,
    required String portBName,
  }) {
    if (cableType == CableType.straightThrough && practiceCables <= 0) {
      return 'No practice cables left. Unplug an existing cord first.';
    }
    final err = practiceTopology.connectDevices(
      deviceAId: deviceAId,
      deviceBId: deviceBId,
      requestedCable: cableType,
      portAName: portAName,
      portBName: portBName,
    );
    if (err != null) return err;
    if (cableType == CableType.straightThrough) {
      practiceCables--;
    }
    notifyListeners();
    return null;
  }

  String unplugPracticeCable(String linkId) {
    final link = practiceTopology.links.cast<NetworkLink?>().firstWhere(
          (l) => l != null && l.id == linkId,
          orElse: () => null,
        );
    if (link == null) return 'Cable missing.';
    final isStraight = link.cableType == CableType.straightThrough;
    practiceTopology.removeLink(linkId);
    if (isStraight) practiceCables++;
    notifyListeners();
    return 'Unplugged practice cable.';
  }

  void recordPracticePdu(String sourceId, String destinationId, String summary) {
    if (tutorialStep != WhiteRoomStep.test ||
        sourceId != practicePcId || destinationId != practiceServerId) {
      return;
    }
    _practicePduSent = summary.contains('SUCCESSFUL');
    notifyListeners();
  }

  void discoverGhostClue(String clueId) {
    if (discoveredGhostClues.add(clueId)) {
      notifyListeners();
    }
  }

  bool _canWalkTo(double gx, double gy) {
    final map = _activeMap;
    if (map == null || !map.isLoadedMap || map.folder != currentMapFolder) {
      if (inWhiteRoom) {
        final b = WhiteRoomStep.bounds;
        return gx >= b[0] + 0.22 && gy >= b[1] + 0.22 &&
            gx <= b[2] - 0.22 && gy <= b[3] - 0.22;
      }
      return gx >= 1.0 && gy >= 1.0 && gx <= 119.0 && gy <= 99.0;
    }
    return !map.blocked(gx, gy);
  }

  String _lastHudActionKey = '';
  int _lastHudDistM = -2;

  /// Smooth dt-driven walk step used by the Flame game loop. Only notifies
  /// Flutter HUD listeners when the context action or rounded waypoint metres
  /// changes, eliminating per-frame UI rebuilds on mobile.
  bool movePlayerStep(double dCol, double dRow) {
    final nextCol = playerCol + dCol;
    final nextRow = playerRow + dRow;
    var moved = false;
    if (_canWalkTo(nextCol, nextRow)) {
      playerCol = nextCol;
      playerRow = nextRow;
      moved = true;
    } else if (_canWalkTo(nextCol, playerRow)) {
      playerCol = nextCol;
      moved = true;
    } else if (_canWalkTo(playerCol, nextRow)) {
      playerRow = nextRow;
      moved = true;
    }
    if (!moved) return false;

    if (inWhiteRoom && tutorialStep == WhiteRoomStep.move) {
      final (gx, gy) = WhiteRoomStep.movementTarget;
      final dx = playerCol - gx;
      final dy = playerRow - gy;
      if (dx * dx + dy * dy <= 0.64) {
        _tutorialStep = WhiteRoomStep.meet;
        notifyListeners();
      }
    }

    final near = nearestContextAction;
    final actionKey =
        near == null ? '' : '${near.kind.index}:${near.promptLabel}';
    int distM = -1;
    if (currentMapFolder == 'campus') {
      final coord = targetBuildingCampusCoord;
      if (coord != null) {
        final dx = coord.$1 - playerCol;
        final dy = coord.$2 - playerRow;
        distM = sqrt(dx * dx + dy * dy).round();
      }
    }
    if (actionKey != _lastHudActionKey || distM != _lastHudDistM) {
      _lastHudActionKey = actionKey;
      _lastHudDistM = distM;
      notifyListeners();
    }
    return true;
  }

  void movePlayerBy(double dCol, double dRow) {
    if (movePlayerStep(dCol, dRow)) {
      notifyListeners();
    }
  }

  void transitionToMap({
    required String targetFolder,
    required double spawnGx,
    required double spawnGy,
  }) {
    currentMapFolder = targetFolder;
    playerCol = spawnGx;
    playerRow = spawnGy;
    notifyListeners();
  }

  void exitToCampus() {
    if (inWhiteRoom) {
      completeWhiteRoomAndArriveAtGate();
      return;
    }
    final (gx, gy) = switch (playerZone) {
      CampusZoneId.bsitBuilding => (77.5, 40.0),
      CampusZoneId.btledBuilding => (97.5, 40.0),
      CampusZoneId.bfptBuilding => (53.0, 62.0),
      CampusZoneId.facultyBuilding => (53.0, 80.0),
      CampusZoneId.adminBuilding => (79.0, 75.4),
      CampusZoneId.registrar => (106.0, 63.5),
      _ => (59.5, 94.8),
    };
    transitionToMap(
      targetFolder: 'campus',
      spawnGx: gx,
      spawnGy: gy,
    );
  }

  void enterDoor(IsoMapDoor door) {
    if (door.toFolder == null) return;
    if (inWhiteRoom && door.toFolder == 'campus') {
      completeWhiteRoomAndArriveAtGate();
      return;
    }
    transitionToMap(
      targetFolder: door.toFolder!,
      spawnGx: door.spawnThere[0],
      spawnGy: door.spawnThere[1],
    );
  }

  ContextActionTarget? _whiteRoomAction(IsoMapComponent map) {
    switch (tutorialStep) {
      case WhiteRoomStep.move:
        return null;
      case WhiteRoomStep.meet:
        return map.npcNear(playerCol, playerRow) == null
            ? null
            : const ContextActionTarget(
                kind: ContextActionKind.talkNpc,
                promptLabel: 'TALK TO PING',
                npcId: 'ping',
              );
      case WhiteRoomStep.supplies:
        return map.equipmentNear(playerCol, playerRow, matchingNames: _supplyPropNames) == null
            ? null
            : const ContextActionTarget(
                kind: ContextActionKind.restockShelf,
                promptLabel: 'COLLECT PRACTICE CABLES',
              );
      case WhiteRoomStep.link:
      case WhiteRoomStep.address:
      case WhiteRoomStep.test:
        return map.equipmentNear(playerCol, playerRow, matchingNames: _rackPropNames) == null
            ? null
            : const ContextActionTarget(
                kind: ContextActionKind.inspectRack,
                promptLabel: 'OPEN PRACTICE RACK',
                rackId: 'rack_tutorial',
              );
      case WhiteRoomStep.exit:
        final door = map.doorNear(playerCol, playerRow);
        return door == null
            ? null
            : ContextActionTarget(
                kind: ContextActionKind.enterDoor,
                promptLabel: 'ENTER MAIN GATE',
                door: door,
              );
    }
  }

  /// Resolves the closest interactive object, NPC, or doorway around the player.
  ContextActionTarget? get nearestContextAction {
    final map = _activeMap;
    if (map == null || !map.isLoadedMap || map.folder != currentMapFolder) return null;
    if (inWhiteRoom) return _whiteRoomAction(map);

    if (currentMapFolder == 'campus' &&
        (playerCol - bulletinPosition.$1).abs() <= 2.1 &&
        (playerRow - bulletinPosition.$2).abs() <= 2.1) {
      return const ContextActionTarget(
        kind: ContextActionKind.openBulletin,
        promptLabel: 'OPEN CAMPUS BULLETIN',
      );
    }

    // 1. Nearby NPC (`marco`, `cora`, `vic`, `liza`, `tonyo`, `marissa`, `benjie`, etc.)
    final npc = map.npcNear(playerCol, playerRow);
    if (npc != null) {
      final info = FlameSpriteRegistry.infoFor(npc.spriteId);
      final name = info.displayName.toUpperCase();
      final parts = name.split(' ');
      final shortName =
          name.length > 14 && parts.length >= 2 ? '${parts[0]} ${parts[1]}' : name;
      return ContextActionTarget(
        kind: ContextActionKind.talkNpc,
        promptLabel: 'TALK: $shortName',
        npcId: info.id,
      );
    }

    // 2. Nearby Door / Stairs
    final door = map.doorNear(playerCol, playerRow);
    if (door != null && door.toFolder != null) {
      final lock = checkDoorAccess(door);
      final isLocked = lock != null && !lock.shouldStartCurrentMission;
      return ContextActionTarget(
        kind: ContextActionKind.enterDoor,
        promptLabel: isLocked
            ? 'OFF-LIMITS: ${door.label.toUpperCase()}'
            : 'ENTER: ${door.label.toUpperCase()}',
        door: door,
      );
    }

    if (currentMapFolder != 'campus') {
      final zone = playerZone;

      final rackObj = map.equipmentNear(
        playerCol,
        playerRow,
        matchingNames: _rackPropNames,
      );
      if (rackObj != null) {
        final rackId = _rackIdForZone(zone);
        if (rackId != null) {
          final blockReason = storyTaskBlockReasonForCurrentRoom(isRack: true);
          if (blockReason != null) {
            return ContextActionTarget(
              kind: ContextActionKind.inspectRack,
              promptLabel: _blockedPromptLabelForCurrentState(),
              rackId: rackId,
              lockedReason: blockReason,
            );
          }
          return ContextActionTarget(
            kind: ContextActionKind.inspectRack,
            promptLabel: 'INSPECT ${zone.displayName} RACK',
            rackId: rackId,
          );
        }
      }

      final shelfObj = map.equipmentNear(
        playerCol,
        playerRow,
        matchingNames: _supplyPropNames,
      );
      if (shelfObj != null) {
        return const ContextActionTarget(
          kind: ContextActionKind.restockShelf,
          promptLabel: 'RESTOCK FIELD KIT',
        );
      }

      final pcObj = map.equipmentNear(
        playerCol,
        playerRow,
        matchingNames: _pcPropNames,
      );
      if (pcObj != null) {
        final devId = _workstationDeviceForZone(zone);
        if (devId != null) {
          final blockReason = storyTaskBlockReasonForCurrentRoom(isRack: false);
          if (blockReason != null) {
            return ContextActionTarget(
              kind: ContextActionKind.openWorkstation,
              promptLabel: _blockedPromptLabelForCurrentState(),
              deviceId: devId,
              lockedReason: blockReason,
            );
          }
          final dev = topology.getDevice(devId);
          return ContextActionTarget(
            kind: ContextActionKind.openWorkstation,
            promptLabel: 'USE ${dev?.hostname.toUpperCase() ?? 'PC'}',
            deviceId: devId,
          );
        }
      }

      final labObj = map.equipmentNear(
        playerCol,
        playerRow,
        matchingNames: _fieldLabPropNames,
      );
      if (labObj != null) {
        final lab = BeginnerFieldLabSpec.forRoomAndProp(
          currentMapFolder,
          labObj.name,
        );
        if (lab != null) {
          return ContextActionTarget(
            kind: ContextActionKind.openFieldLab,
            promptLabel: 'LAB: ${lab.title}',
            fieldLabId: lab.id,
          );
        }
      }
    }

    return null;
  }

  /// Ordered 3-room lesson sequence for each chapter (1..12).
  /// Odd chapters end with a Semi-Boss rack exam; even chapters end with a Final Boss rack exam.
  static List<String> lessonRoomSlugsForChapter(int chapterNumber) {
    switch (chapterNumber) {
      case 1:
        return const ['it_help_desk', 'it_computer_lab1', 'it_server_room'];
      case 2:
        return const ['it_model_room', 'it_console_room', 'it_noc_office'];
      case 3:
        return const [
          'bfpt_cold_entrance',
          'bfpt_packaging_lab',
          'bfpt_processing_floor',
        ];
      case 4:
        return const [
          'bfpt_sensor_control',
          'bfpt_repair_workshop',
          'bfpt_qc_lab',
        ];
      case 5:
        return const [
          'btled_math_lab',
          'btled_teaching_lab',
          'btled_router_workshop',
        ];
      case 6:
        return const [
          'btled_transport_room',
          'btled_services_lab',
          'btled_security_lab',
        ];
      case 7:
        return const [
          'reg_records_room',
          'reg_wiring_closet',
          'reg_front_counter',
        ];
      case 8:
        return const [
          'reg_server_room',
          'reg_archive_room',
          'reg_enrollment_hall',
        ];
      case 9:
        return const [
          'admin_server_closet',
          'admin_conference_room',
          'admin_mailroom',
        ];
      case 10:
        return const [
          'admin_accounting_office',
          'admin_security_office',
          'admin_reyes_office',
        ];
      case 11:
        return const [
          'instr_case_lab_a',
          'instr_case_lab_b',
          'instr_case_lab_c',
        ];
      case 12:
        return const [
          'instr_design_studio',
          'instr_security_ops',
          'instr_defense_room',
        ];
      default:
        return const [];
    }
  }

  bool get isCurrentChapterSemiBoss => currentChapter.number.isOdd;

  String get currentBossLabel =>
      isCurrentChapterSemiBoss ? 'SEMI-BOSS' : 'FINAL BOSS';

  CampusDayPhase get currentDayPhase =>
      chapterIndex < 4 ? CampusDayPhase.dawn : CampusDayPhase.morning;

  /// Campus grid coordinates to pan toward when a chapter unlocks a new building.
  static (double gx, double gy, String label)? buildingUnlockTargetForChapter(
    int chapterIndex,
  ) {
    switch (chapterIndex) {
      case 0:
        return (77.5, 41.0, 'BSIT BUILDING');
      case 2:
        return (53.2, 62.0, 'BFPT BUILDING');
      case 4:
        return (97.5, 41.0, 'BTLED BUILDING');
      case 6:
        return (106.0, 64.2, 'REGISTRAR BUILDING');
      case 8:
        return (79.0, 76.0, 'ADMIN BUILDING');
      case 10:
        return (53.2, 80.0, 'INSTRUCTOR BUILDING');
      default:
        return null;
    }
  }

  List<String> get currentChapterLessonSlugs =>
      lessonRoomSlugsForChapter(currentChapter.number);

  int get completedLessonsInCurrentChapter => currentChapterLessonSlugs
      .where(completedRoomLessons.contains)
      .length;

  String? get nextLessonRoomSlug {
    for (final slug in currentChapterLessonSlugs) {
      if (!completedRoomLessons.contains(slug)) return slug;
    }
    return null;
  }

  bool get areCurrentChapterLessonsComplete =>
      isCampaignCompleted || nextLessonRoomSlug == null;

  bool isRoomLessonUnlocked(String roomSlug) {
    if (isCampaignCompleted) return true;
    for (int ch = 1; ch < currentChapter.number; ch++) {
      if (lessonRoomSlugsForChapter(ch).contains(roomSlug)) {
        return true;
      }
    }
    if (completedRoomLessons.contains(roomSlug)) return true;
    return nextLessonRoomSlug == roomSlug;
  }

  void completeRoomLesson(String roomSlug) {
    visitedLessonRooms.add(roomSlug);
    completedRoomLessons.add(roomSlug);
    notifyListeners();
  }

  void completeCurrentChapterLessonsForTest() {
    for (final slug in currentChapterLessonSlugs) {
      visitedLessonRooms.add(slug);
      completedRoomLessons.add(slug);
    }
    notifyListeners();
  }

  /// Returns the lesson dialogue pages for [roomSlug], or a reminder if an
  /// earlier lesson in the current chapter must be completed first.
  List<DialoguePage> roomLessonDialoguePages(String roomSlug) {
    final roomEntry = CampaignStoryData.roomStoryMap[roomSlug];
    if (roomEntry == null) return const [];
    if (!isRoomLessonUnlocked(roomSlug)) {
      final nextSlug = nextLessonRoomSlug;
      final nextEntry =
          nextSlug != null ? CampaignStoryData.roomStoryMap[nextSlug] : null;
      final nextTitle = nextEntry?.title ?? 'the previous lesson room';
      final firstPage = roomEntry.dialoguePages.first;
      return [
        DialoguePage(
          speakerName: firstPage.speakerName,
          speakerRole: 'LESSON LOCKED · ${roomEntry.title}',
          portraitAsset: firstPage.portraitAsset,
          text:
              'Hold on! We cover "${roomEntry.lessonTopic}" right after you finish Lesson ${completedLessonsInCurrentChapter + 1}/3 in $nextTitle. Head there first so the concepts build step by step!',
        ),
      ];
    }
    visitedLessonRooms.add(roomSlug);
    if (roomEntry.ghostClueId != null) {
      discoveredGhostClues.add(roomEntry.ghostClueId!);
    }
    notifyListeners();
    return roomEntry.dialoguePages;
  }

  String currentObjectiveBannerLabel() {
    if (isCampaignCompleted) {
      return 'CASE CLOSED · ALL 6 WINGS ONLINE';
    }
    final nextSlug = nextLessonRoomSlug;
    if (nextSlug != null) {
      final entry = CampaignStoryData.roomStoryMap[nextSlug];
      final roomTitle = entry?.title ?? nextSlug;
      return 'LEAD ${completedLessonsInCurrentChapter + 1}/3 · $roomTitle';
    }
    if (enforceNpcQuestLoop && questPhase == ChapterQuestPhase.readyToTurnIn) {
      return 'REPORT TO ${currentChapterMentorName.toUpperCase()} · CLAIM BADGE';
    }
    return 'REPAIR RACK · ${targetRoomHintForChapter(currentChapter.number)}';
  }

  static Set<String> targetRackRoomFoldersForChapter(int chapterNumber) {
    switch (chapterNumber) {
      case 1:
        return const {'rooms/it_server_room'};
      case 2:
        return const {'rooms/it_console_room'};
      case 3:
        return const {'rooms/bfpt_repair_workshop'};
      case 4:
        return const {'rooms/bfpt_repair_workshop'};
      case 5:
        return const {'rooms/btled_router_workshop'};
      case 6:
        return const {'rooms/btled_services_lab'};
      case 7:
        return const {'rooms/reg_wiring_closet'};
      case 8:
        return const {'rooms/reg_server_room'};
      case 9:
        return const {'rooms/admin_conference_room'};
      case 10:
        return const {'rooms/admin_server_closet'};
      case 11:
        return const {'rooms/instr_case_lab_b'};
      case 12:
        return const {'rooms/instr_security_ops'};
      default:
        return const {};
    }
  }

  static Set<String> targetWorkstationRoomFoldersForChapter(int chapterNumber) {
    switch (chapterNumber) {
      case 1:
      case 2:
        return const {'rooms/it_computer_lab1'};
      case 3:
        return const {'rooms/bfpt_cold_entrance'};
      case 4:
        return const {'rooms/bfpt_sensor_control'};
      case 5:
      case 6:
        return const {'rooms/btled_teaching_lab'};
      case 7:
      case 8:
        return const {'rooms/reg_front_counter'};
      case 9:
      case 10:
        return const {'rooms/admin_accounting_office'};
      case 11:
        return const {
          'rooms/instr_case_lab_a',
          'rooms/instr_case_lab_b',
          'rooms/instr_case_lab_c',
        };
      case 12:
        return const {'rooms/instr_defense_room'};
      default:
        return const {};
    }
  }

  static Set<String> targetRoomFoldersForChapter(int chapterNumber) {
    return {
      ...targetRackRoomFoldersForChapter(chapterNumber),
      ...targetWorkstationRoomFoldersForChapter(chapterNumber),
    };
  }

  static String targetRoomHintForChapter(
    int chapterNumber, {
    bool isRack = true,
  }) {
    if (isRack) {
      switch (chapterNumber) {
        case 1:
          return 'IT Server Room (1F-R1)';
        case 2:
          return 'IT Console Room (2F-R2)';
        case 3:
        case 4:
          return 'BFPT Repair Workshop (2F-R2)';
        case 5:
          return 'BTLED Router Workshop (1F-R3)';
        case 6:
          return 'BTLED Services Lab (2F-R2)';
        case 7:
          return 'Registrar Wiring Closet (1F-R2)';
        case 8:
          return 'Registrar Server Room (2F-R1)';
        case 9:
          return 'Admin Conference Room (1F-R2)';
        case 10:
          return 'Admin Server Closet (1F-R1)';
        case 11:
          return 'Instructor Case Lab B (1F-R2)';
        case 12:
          return 'Instructor Security Ops (2F-R2)';
        default:
          return 'the target mission rack room';
      }
    }
    switch (chapterNumber) {
      case 1:
      case 2:
        return 'IT Computer Lab 1 (1F-R2)';
      case 3:
        return 'BFPT Cold Entrance (1F-R3)';
      case 4:
        return 'BFPT Sensor Control (2F-R2)';
      case 5:
      case 6:
        return 'BTLED Teaching Lab (1F-R2)';
      case 7:
      case 8:
        return 'Registrar Front Counter (1F-R1)';
      case 9:
      case 10:
        return 'Admin Accounting Office (2F-R2)';
      case 11:
        return 'Instructor Case Labs A, B, or C (1F)';
      case 12:
        return 'Instructor Defense Room (2F-R3)';
      default:
        return 'the target workstation room';
    }
  }

  String _blockedPromptLabelForCurrentState() {
    if (!areCurrentChapterLessonsComplete) {
      return 'FINISH LESSON ${completedLessonsInCurrentChapter + 1}/3 FIRST';
    }
    if (enforceNpcQuestLoop && questPhase == ChapterQuestPhase.awaitingAccept) {
      return 'TALK TO ${currentChapterMentorName.toUpperCase()} FIRST';
    }
    if (enforceNpcQuestLoop && questPhase == ChapterQuestPhase.readyToTurnIn) {
      return 'REPORT TO ${currentChapterMentorName.toUpperCase()}';
    }
    return 'WRONG ROOM · CHECK FIELD GUIDE';
  }

  /// Returns a redirect message when the player cannot run the current
  /// main-story rack or workstation task from [currentMapFolder].
  String? storyTaskBlockReasonForCurrentRoom({bool isRack = true}) {
    if (isCampaignCompleted) return null;
    if (!areCurrentChapterLessonsComplete) {
      final nextSlug = nextLessonRoomSlug!;
      final roomName =
          CampaignStoryData.roomStoryMap[nextSlug]?.title ?? nextSlug;
      return 'Finish Lesson ${completedLessonsInCurrentChapter + 1}/3 in $roomName first to unlock the $currentBossLabel!';
    }
    if (enforceNpcQuestLoop && questPhase == ChapterQuestPhase.awaitingAccept) {
      return 'Talk to $currentChapterMentorName first to start Mission ${currentChapter.number}.';
    }
    if (enforceNpcQuestLoop && questPhase == ChapterQuestPhase.readyToTurnIn) {
      return 'Mission ${currentChapter.number} is solved! Report back to $currentChapterMentorName.';
    }
    final allowed = isRack
        ? targetRackRoomFoldersForChapter(currentChapter.number)
        : targetWorkstationRoomFoldersForChapter(currentChapter.number);
    if (!allowed.contains(currentMapFolder)) {
      final kind = isRack ? 'rack' : 'workstation';
      return 'Wrong room for Ch.${currentChapter.number} $kind! Head to ${targetRoomHintForChapter(currentChapter.number, isRack: isRack)}.';
    }
    return null;
  }

  String? _rackIdForZone(CampusZoneId zone) {
    if (currentMapFolder.contains('security_ops')) {
      return 'rack_sec_ops';
    }
    switch (zone) {
      case CampusZoneId.bsitBuilding:
        return 'rack_bsit';
      case CampusZoneId.bfptBuilding:
        return 'rack_bfpt';
      case CampusZoneId.facultyBuilding:
        return 'rack_faculty';
      case CampusZoneId.btledBuilding:
        return 'rack_btled';
      case CampusZoneId.adminBuilding:
        return 'rack_admin';
      case CampusZoneId.registrar:
        return 'rack_registrar';
      default:
        return null;
    }
  }

  String? _workstationDeviceForZone(CampusZoneId zone) {
    switch (zone) {
      case CampusZoneId.bsitBuilding:
        return bsitLabPcId;
      case CampusZoneId.registrar:
        return registrarPcId;
      case CampusZoneId.bfptBuilding:
        return currentMapFolder.contains('sensor') ? bfptSensorPcId : bfptPcId;
      case CampusZoneId.facultyBuilding:
        if (currentMapFolder.contains('case_lab_a')) return caseAPcId;
        if (currentMapFolder.contains('case_lab_c')) return caseCPcId;
        return facultyPcId;
      case CampusZoneId.btledBuilding:
        return btledPcId;
      case CampusZoneId.adminBuilding:
        return currentMapFolder.contains('conference')
            ? adminApId
            : accountingPcId;
      default:
        return null;
    }
  }

  /// Quick room jump list for the Field Guide so beginners can fast-travel to key rooms if needed.
  static const List<(String, String, double, double)> keyLocations = [
    ('White Room Tutorial', WhiteRoomStep.folder, 7.0, 9.4),
    ('Main Gate Drop-Off', 'campus', 59.5, 94.8),
    ('IT · Server Room (1F-R1)', 'rooms/it_server_room', 1.6, 1.6),
    ('IT · Computer Lab 1 (1F-R2)', 'rooms/it_computer_lab1', 1.6, 1.6),
    ('BFPT · Repair Workshop (2F-R2)', 'rooms/bfpt_repair_workshop', 1.6, 1.6),
    ('BFPT · Cold Entrance (1F-R3)', 'rooms/bfpt_cold_entrance', 1.6, 1.6),
    ('BFPT · Sensor Control (2F-R2)', 'rooms/bfpt_sensor_control', 1.6, 1.6),
    ('BTLED · Router Workshop (1F-R3)', 'rooms/btled_router_workshop', 1.6, 1.6),
    ('BTLED · Teaching Lab (1F-R2)', 'rooms/btled_teaching_lab', 1.6, 1.6),
    ('Registrar · Front Counter (1F-R1)', 'rooms/reg_front_counter', 1.6, 1.6),
    ('Registrar · Wiring Closet (1F-R2)', 'rooms/reg_wiring_closet', 1.6, 1.6),
    ('Admin · Conference Room WLAN (1F-R2)', 'rooms/admin_conference_room', 1.6, 1.6),
    ('Admin · Accounting Office (2F-R2)', 'rooms/admin_accounting_office', 1.6, 1.6),
    ('Instructor · Case Lab A (1F-R1)', 'rooms/instr_case_lab_a', 1.6, 1.6),
    ('Instructor · Case Lab B (1F-R2)', 'rooms/instr_case_lab_b', 1.6, 1.6),
    ('Instructor · Case Lab C (1F-R3)', 'rooms/instr_case_lab_c', 1.6, 1.6),
    ('Instructor · Security Ops (2F-R2)', 'rooms/instr_security_ops', 1.6, 1.6),
    ('Instructor · Defense Room (2F-R3)', 'rooms/instr_defense_room', 1.6, 1.6),
  ];

  // -------------------------------------------------------------------------
  // Physical Layer 1 Rack Repair Actions
  // -------------------------------------------------------------------------
  String restockFromPartsShelf() {
    if (inWhiteRoom) {
      if (tutorialStep != WhiteRoomStep.supplies) return tutorialStep.prompt;
      practiceCables = 2;
      _tutorialStep = WhiteRoomStep.link;
      notifyListeners();
      return 'Collected 2 straight-through cables.';
    }
    straightCables = 4;
    crossCables = 3;
    hasConsoleCable = true;
    hasSpareRouter = btledRouterId == null;
    notifyListeners();
    return 'Restocked Field Kit: 4 Straight cables, 3 Cross-Over cables, Console cord, and Spare 2911 Router.';
  }

  String powerOnBsitServer() {
    final srv = topology.getDevice(bsitServerId)!;
    srv.poweredOn = true;
    topology.notifyConfigChanged();
    notifyListeners();
    return 'Powered on BSIT-Server.';
  }

  String patchBsitLanCables() {
    if (straightCables < 2) {
      return 'Restock Straight-Through cables from a BSIT cabinet or cart first.';
    }
    final srv = topology.getDevice(bsitServerId)!;
    final pc = topology.getDevice(bsitLabPcId)!;
    int used = 0;
    if (srv.primaryNic?.connectedLinkId == null) {
      topology.connectDevices(
        deviceAId: bsitServerId,
        deviceBId: bsitSwitchId,
        requestedCable: CableType.straightThrough,
        portAName: 'FastEthernet0',
        portBName: 'FastEthernet0/1',
        instantConverge: true,
      );
      used++;
    }
    if (pc.primaryNic?.connectedLinkId == null) {
      topology.connectDevices(
        deviceAId: bsitLabPcId,
        deviceBId: bsitSwitchId,
        requestedCable: CableType.straightThrough,
        portAName: 'FastEthernet0',
        portBName: 'FastEthernet0/2',
        instantConverge: true,
      );
      used++;
    }
    straightCables = (straightCables - used).clamp(0, 10);
    notifyListeners();
    return 'Patched BSIT-Server and BSIT-LabPC into BSIT-SW1 with Straight-Through cables.';
  }

  String replaceBfptSoakedUplink() {
    if (bfptSoakedCableReplaced) {
      return 'BFPT uplink cable is already replaced.';
    }
    if (straightCables < 1) {
      return 'Restock a Straight-Through cable in the BSIT Building first.';
    }
    topology.connectDevices(
      deviceAId: coreRouterId,
      deviceBId: bfptSwitchId,
      requestedCable: CableType.straightThrough,
      portAName: 'GigabitEthernet0/2',
      portBName: 'GigabitEthernet0/1',
      instantConverge: true,
    );
    straightCables--;
    bfptSoakedCableReplaced = true;
    notifyListeners();
    return 'Replaced water-damaged uplink between Core-R1(Gi0/2) and BFPT-SW1(Gi0/1).';
  }

  /// Attaches the Ch.5 Faculty VLAN 20 server feed (`BSIT-Server(Fa1) <-> BSIT-SW1(Fa0/4)`).
  /// Kept disconnected during Chapters 1-4 so BSIT-Server does not look pre-wired in Ch.1.
  void ensureChapter5Vlan20Feed() {
    final srv = topology.getDevice(bsitServerId);
    final sw = topology.getDevice(bsitSwitchId);
    if (srv == null || sw == null) return;
    sw.vlans[20] = 'FACULTY';
    final fa04 = sw.getPort('FastEthernet0/4');
    final fa1 = srv.getPort('FastEthernet1');
    if (fa1 == null || fa04 == null) return;
    fa04.accessVlan = 20;
    if (fa1.connectedLinkId != null || fa04.connectedLinkId != null) return;
    topology.connectDevices(
      deviceAId: srv.id,
      deviceBId: sw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet1',
      portBName: 'FastEthernet0/4',
      instantConverge: true,
    );
  }

  void ensureDay6InstructorTrunk() {
    ensureChapter5Vlan20Feed();
    final facSw = topology.getDevice(facultySwitchId);
    final bsitSw = topology.getDevice(bsitSwitchId);
    if (facSw == null || bsitSw == null) return;
    facSw.vlans[10] = 'STUDENT';
    facSw.vlans[20] = 'FACULTY';
    facSw.getPort('FastEthernet0/1')?.mode = PortMode.access;
    facSw.getPort('FastEthernet0/1')?.accessVlan = 20;
    facSw.getPort('FastEthernet0/2')?.mode = PortMode.access;
    facSw.getPort('FastEthernet0/2')?.accessVlan = 10;
    facSw.getPort('FastEthernet0/3')?.mode = PortMode.access;
    facSw.getPort('FastEthernet0/3')?.accessVlan = 20;
    facSw.getPort('FastEthernet0/4')?.mode = PortMode.access;
    facSw.getPort('FastEthernet0/4')?.accessVlan = 20;

    final facGi1 = facSw.getPort('GigabitEthernet0/1');
    final bsitGi2 = bsitSw.getPort('GigabitEthernet0/2');
    if (facGi1 != null && bsitGi2 != null) {
      if (facGi1.connectedLinkId == null && bsitGi2.connectedLinkId == null) {
        topology.connectDevices(
          deviceAId: facultySwitchId,
          deviceBId: bsitSwitchId,
          requestedCable: CableType.crossOver,
          portAName: 'GigabitEthernet0/1',
          portBName: 'GigabitEthernet0/2',
          instantConverge: true,
        );
      }
      facGi1.mode = PortMode.trunk;
      bsitGi2.mode = PortMode.trunk;
    }
  }

  String patchRegistrarTrunk() {
    ensureChapter5Vlan20Feed();
    final regSw = topology.getDevice(regSwitchId)!;
    if (regSw.getPort('GigabitEthernet0/2')?.connectedLinkId != null) {
      return 'Cross-Over trunk between Reg-SW1 and BSIT-SW1 is already attached.';
    }
    if (crossCables < 1) {
      return 'Restock a Copper Cross-Over cable from any supply cabinet first.';
    }
    topology.connectDevices(
      deviceAId: regSwitchId,
      deviceBId: bsitSwitchId,
      requestedCable: CableType.crossOver,
      portAName: 'GigabitEthernet0/2',
      portBName: 'GigabitEthernet0/3',
      instantConverge: true,
    );
    crossCables--;
    notifyListeners();
    return 'Connected Reg-SW1(Gi0/2) to BSIT-SW1(Gi0/3) with a Cross-Over cable.';
  }

  String patchFacultyInterSwitchTrunk() {
    ensureChapter5Vlan20Feed();
    final facSw = topology.getDevice(facultySwitchId)!;
    if (facSw.getPort('GigabitEthernet0/1')?.connectedLinkId != null) {
      return 'Cross-Over link between Faculty-SW1 and BSIT-SW1 is already attached.';
    }
    if (crossCables < 1) {
      return 'Restock a Copper Cross-Over cable in the BSIT Building first.';
    }
    topology.connectDevices(
      deviceAId: facultySwitchId,
      deviceBId: bsitSwitchId,
      requestedCable: CableType.crossOver,
      portAName: 'GigabitEthernet0/1',
      portBName: 'GigabitEthernet0/2',
      instantConverge: true,
    );
    crossCables--;
    notifyListeners();
    return 'Connected Faculty-SW1(Gi0/1) to BSIT-SW1(Gi0/2) with a Cross-Over cable.';
  }

  String replaceBtledBurntRouter() {
    if (btledRouterId != null) {
      return 'BTLED-R2 replacement router is already mounted and cabled.';
    }
    if (!hasSpareRouter) {
      return 'Restock the Spare 2911 Router in the BSIT Building first.';
    }
    if (crossCables < 1 || straightCables < 1) {
      return 'You need 1 Cross-Over cable and 1 Straight-Through cable in your Field Kit.';
    }

    final btledR2 = topology.addDevice(
      DeviceType.router2911,
      const Offset(600, 420),
    )..hostname = 'BTLED-R2';
    btledRouterId = btledR2.id;
    btledBurntRouterUnbolted = true;
    hasSpareRouter = false;
    crossCables--;
    straightCables--;

    topology.connectDevices(
      deviceAId: coreRouterId,
      deviceBId: btledR2.id,
      requestedCable: CableType.crossOver,
      portAName: 'GigabitEthernet0/3',
      portBName: 'GigabitEthernet0/0',
      instantConverge: true,
    );
    topology.connectDevices(
      deviceAId: btledR2.id,
      deviceBId: btledSwitchId,
      requestedCable: CableType.straightThrough,
      portAName: 'GigabitEthernet0/1',
      portBName: 'GigabitEthernet0/1',
      instantConverge: true,
    );

    notifyListeners();
    return 'Mounted BTLED-R2 and cabled Gi0/0 (to Core-R1 Gi0/3) and Gi0/1 (to BTLED-SW1).';
  }

  // -------------------------------------------------------------------------
  // Interactive Cisco Packet Tracer Workbench Helpers
  // -------------------------------------------------------------------------
  Set<String> deviceIdsForRack(String rackId) {
    switch (rackId) {
      case 'rack_tutorial':
        return practiceTopology.devices.map((d) => d.id).toSet();
      case 'rack_bsit':
        return {
          bsitServerId,
          bsitSwitchId,
          bsitLabPcId,
          coreRouterId,
        };
      case 'rack_registrar':
        return {
          coreRouterId,
          regSwitchId,
          registrarPcId,
          regKioskId,
          bsitSwitchId,
          bsitServerId,
        };
      case 'rack_bfpt':
        return {
          coreRouterId,
          bfptSwitchId,
          bfptPcId,
          bfptSensorPcId,
          bsitSwitchId,
          bsitServerId,
        };
      case 'rack_faculty':
        return {
          facultySwitchId,
          facultyPcId,
          caseAPcId,
          caseCPcId,
          facultyGuestPcId,
          bsitSwitchId,
          bsitServerId,
        };
      case 'rack_btled':
        return {
          coreRouterId,
          ?btledRouterId,
          btledSwitchId,
          btledPcId,
          bsitSwitchId,
          bsitServerId,
        };
      case 'rack_admin':
        return {
          coreRouterId,
          bsitSwitchId,
          bsitServerId,
          bfptSwitchId,
          bfptPcId,
          adminRouterId,
          adminSwitchId,
          adminApId,
          accountingPcId,
          ispRouterId,
        };
      case 'rack_sec_ops':
        return {
          bsitSwitchId,
          bsitServerId,
          rogueRigId,
        };
      default:
        return topology.devices.map((d) => d.id).toSet();
    }
  }

  String? connectCampaignCable({
    required String deviceAId,
    required String deviceBId,
    required CableType cableType,
    required String portAName,
    required String portBName,
  }) {
    if (cableType == CableType.straightThrough && straightCables <= 0) {
      return 'Out of Straight-Through cables. Restock at a BSIT supply cabinet.';
    }
    if (cableType == CableType.crossOver && crossCables <= 0) {
      return 'Out of Cross-Over cables. Restock at a BSIT supply cabinet.';
    }
    if (cableType == CableType.console && !hasConsoleCable) {
      return 'No Console rollover cord in Field Kit. Restock at a BSIT cabinet.';
    }

    final err = topology.connectDevices(
      deviceAId: deviceAId,
      deviceBId: deviceBId,
      requestedCable: cableType,
      portAName: portAName,
      portBName: portBName,
    );
    if (err != null) return err;

    if (cableType == CableType.straightThrough) {
      straightCables--;
    } else if (cableType == CableType.crossOver) {
      crossCables--;
    }

    final attachedLinkId =
        topology.getDevice(deviceAId)?.getPort(portAName)?.connectedLinkId;
    if (attachedLinkId != null) {
      _playerPlacedLinks.add(attachedLinkId);
    }

    final isCoreGi2ToBfpt = ((deviceAId == coreRouterId &&
                portAName == 'GigabitEthernet0/2' &&
                deviceBId == bfptSwitchId) ||
            (deviceBId == coreRouterId &&
                portBName == 'GigabitEthernet0/2' &&
                deviceAId == bfptSwitchId)) &&
        cableType == CableType.straightThrough;
    if (isCoreGi2ToBfpt) {
      bfptSoakedCableReplaced = true;
    }

    notifyListeners();
    return null;
  }

  String unplugCampaignCable(String linkId) {
    final link = topology.links.cast<NetworkLink?>().firstWhere(
          (l) => l != null && l.id == linkId,
          orElse: () => null,
        );
    if (link == null) return 'Cable missing.';

    final isFacultyVlan20TrunkFeed = (link.deviceAId == bsitServerId &&
            link.portAName == 'FastEthernet1' &&
            link.deviceBId == bsitSwitchId &&
            link.portBName == 'FastEthernet0/4') ||
        (link.deviceBId == bsitServerId &&
            link.portBName == 'FastEthernet1' &&
            link.deviceAId == bsitSwitchId &&
            link.portAName == 'FastEthernet0/4');
    if (chapterIndex < 6 && isFacultyVlan20TrunkFeed) {
      return 'BSIT-Server(Fa1) to BSIT-SW1(Fa0/4) carries Ch.5 Faculty VLAN 20. Wire Fa0 to Fa0/1 or Fa0/2.';
    }

    final cableType = link.cableType;
    final refunded = _playerPlacedLinks.remove(linkId);
    topology.removeLink(linkId);

    if (refunded) {
      if (cableType == CableType.straightThrough) {
        straightCables++;
      } else if (cableType == CableType.crossOver) {
        crossCables++;
      }
    }

    if (topology
            .getDevice(coreRouterId)
            ?.getPort('GigabitEthernet0/2')
            ?.connectedLinkId ==
        null) {
      bfptSoakedCableReplaced = false;
    }

    notifyListeners();
    return refunded
        ? 'Unplugged cable and returned it to Field Kit.'
        : 'Unplugged cable.';
  }

  String mountSpareBtledRouter() {
    if (btledRouterId != null) {
      return 'BTLED-R2 is already mounted.';
    }
    if (!hasSpareRouter) {
      return 'Restock the Spare 2911 Router in the BSIT Building first.';
    }

    final btledR2 = topology.addDevice(
      DeviceType.router2911,
      const Offset(600, 420),
    )..hostname = 'BTLED-R2';
    btledRouterId = btledR2.id;
    btledBurntRouterUnbolted = true;
    hasSpareRouter = false;

    notifyListeners();
    return 'Mounted BTLED-R2. Wire Gi0/0 to Core-R1(Gi0/3) with Cross-Over and Gi0/1 to BTLED-SW1(Gi0/1) with Straight-Through.';
  }

  // -------------------------------------------------------------------------
  // Live Step-by-Step Chapter Verification
  // -------------------------------------------------------------------------
  List<ChapterStepCheck> currentChapterSteps() {
    switch (chapterIndex) {
      case 0:
        return _checkChapter1Steps();
      case 1:
        return _checkChapter2Steps();
      case 2:
        return _checkChapter3Steps();
      case 3:
        return _checkChapter4Steps();
      case 4:
        return _checkChapter5Steps();
      case 5:
        return _checkChapter6Steps();
      case 6:
        return _checkChapter7Steps();
      case 7:
        return _checkChapter8Steps();
      case 8:
        return _checkChapter9Steps();
      case 9:
        return _checkChapter10Steps();
      case 10:
        return _checkChapter11Steps();
      case 11:
        return _checkChapter12Steps();
      default:
        return const [];
    }
  }

  NetworkLink? _linkForPort(NetworkPort? port) {
    final linkId = port?.connectedLinkId;
    if (linkId == null) return null;
    for (final link in topology.links) {
      if (link.id == linkId) return link;
    }
    return null;
  }

  bool _isHostPatchedToBsitLan(NetworkDevice host) {
    final nic = host.primaryNic;
    final link = _linkForPort(nic);
    if (nic == null || link == null) return false;
    if (link.cableType != CableType.straightThrough) return false;

    final peerId = link.deviceAId == host.id ? link.deviceBId : link.deviceAId;
    final peerPortName =
        link.deviceAId == host.id ? link.portBName : link.portAName;
    if (peerId != bsitSwitchId) return false;

    final sw = topology.getDevice(bsitSwitchId);
    final swPort = sw?.getPort(peerPortName);
    if (swPort == null ||
        swPort.mode != PortMode.access ||
        swPort.accessVlan != 1) {
      return false;
    }
    return topology.isDataLinkOperational(link);
  }

  // CH.1 · Day 1 IT Building (1F-R1, 1F-R2): Topologies, Cabling & IPv4 LAN
  List<ChapterStepCheck> _checkChapter1Steps() {
    final srv = topology.getDevice(bsitServerId)!;
    final pc = topology.getDevice(bsitLabPcId)!;
    final srvPatched = _isHostPatchedToBsitLan(srv);
    final pcPatched = _isHostPatchedToBsitLan(pc);
    final cabled = srvPatched && pcPatched;
    final srvIpOk = srv.primaryNic?.ipAddress == '192.168.10.2' &&
        srv.primaryNic?.subnetMask == '255.255.255.0';
    final pingOk = srv.poweredOn &&
        cabled &&
        srvIpOk &&
        topology
            .tracePacket(sourceDeviceId: bsitLabPcId, targetIp: '192.168.10.2')
            .success;

    return [
      ChapterStepCheck(
        description:
            'Enter BSIT Server Room and restock cables from a supply cabinet or cart.',
        completed: straightCables > 0 || cabled,
        hint:
            'Walk up to the supply cabinet or cart in BSIT Server Room and interact with it to pick up Straight-Through cables.',
      ),
      ChapterStepCheck(
        description:
            'BSIT-Server and BSIT-LabPC need active links to BSIT-SW1 on VLAN 1.',
        completed: srv.poweredOn && cabled,
        hint:
            '1. Tap BSIT-Server and switch PWR to ON.\n'
            '2. Select Copper Straight-Through cable in the bottom tray.\n'
            '3. Tap BSIT-Server (Fa0) -> BSIT-SW1 (Fa0/1).\n'
            '4. Tap BSIT-LabPC (Fa0) -> BSIT-SW1 (Fa0/2).',
      ),
      ChapterStepCheck(
        description: 'Set BSIT-Server IPv4 to 192.168.10.2 / 255.255.255.0.',
        completed: srvIpOk,
        hint:
            'Tap BSIT-Server -> IP Config tab, enter IP 192.168.10.2 and Subnet Mask 255.255.255.0, then tap APPLY.',
      ),
      ChapterStepCheck(
        description: 'Verify BSIT-LabPC reaches 192.168.10.2 on the local LAN.',
        completed: pingOk,
        hint:
            'Tap PDU Ping in the toolbar, then tap BSIT-LabPC and BSIT-Server (or open BSIT-LabPC -> Terminal and run the command below):',
        cliCommands: const [
          'ping 192.168.10.2',
        ],
      ),
    ];
  }

  // CH.2 · Day 1 IT Building (1F-R3..2F-R3): Protocols, OSI & Cisco IOS Config
  List<ChapterStepCheck> _checkChapter2Steps() {
    final bsitSw = topology.getDevice(bsitSwitchId)!;
    final core = topology.getDevice(coreRouterId)!;
    final gi0 = core.getPort('GigabitEthernet0/0')!;
    final srv = topology.getDevice(bsitServerId)!;

    final bannerOk = bsitSw.bannerMotd.trim().isNotEmpty;
    final gi0Ok = gi0.adminUp &&
        gi0.ipAddress == '192.168.10.1' &&
        gi0.subnetMask == '255.255.255.0';
    final srvGwOk = srv.defaultGateway == '192.168.10.1';
    final pingGwOk = gi0Ok &&
        srvGwOk &&
        topology
            .tracePacket(sourceDeviceId: bsitLabPcId, targetIp: '192.168.10.1')
            .success;

    return [
      ChapterStepCheck(
        description:
            'BSIT-SW1 must display a login banner.',
        completed: bannerOk,
        hint: 'Tap BSIT-SW1 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'banner motd #IT Dept Only#',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Core-R1 Gi0/0 must serve as the 192.168.10.1/24 gateway.',
        completed: gi0Ok,
        hint: 'Tap Core-R1 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'interface gi0/0',
          'ip address 192.168.10.1 255.255.255.0',
          'no shutdown',
          'end',
        ],
      ),
      ChapterStepCheck(
        description: 'Set BSIT-Server Default Gateway to 192.168.10.1.',
        completed: srvGwOk,
        hint:
            'Tap BSIT-Server -> IP Config tab, set Default Gateway to 192.168.10.1, then tap APPLY.',
      ),
      ChapterStepCheck(
        description:
            'Verify BSIT-LabPC reaches Core-R1 gateway (192.168.10.1).',
        completed: pingGwOk,
        hint:
            'Tap PDU Ping -> BSIT-LabPC -> Core-R1, or open BSIT-LabPC -> Terminal and run:',
        cliCommands: const [
          'ping 192.168.10.1',
        ],
      ),
    ];
  }

  // CH.3 · Day 2 BFPT Building (1F-R1..1F-R3): Physical Layer & UTP Media
  List<ChapterStepCheck> _checkChapter3Steps() {
    final core = topology.getDevice(coreRouterId)!;
    final gi2 = core.getPort('GigabitEthernet0/2')!;
    final bfptSw = topology.getDevice(bfptSwitchId)!;
    final swGi1 = bfptSw.getPort('GigabitEthernet0/1')!;
    final uplinkLink = _linkForPort(swGi1);

    final gi2Ok = gi2.adminUp &&
        gi2.ipAddress == '192.168.30.1' &&
        gi2.subnetMask == '255.255.255.192';
    final linkUp = bfptSoakedCableReplaced &&
        uplinkLink != null &&
        topology.isDataLinkOperational(uplinkLink);
    final reachGwOk = bfptGatewayPingVerified &&
        linkUp &&
        gi2Ok &&
        topology
            .tracePacket(sourceDeviceId: bfptPcId, targetIp: '192.168.30.1')
            .success;

    return [
      ChapterStepCheck(
        description:
            'Replace the water-damaged Core-R1(Gi0/2) to BFPT-SW1(Gi0/1) UTP cable.',
        completed: bfptSoakedCableReplaced,
        hint:
            '1. Tap Remove Cable and click the soaked link between Core-R1 and BFPT-SW1.\n'
            '2. Select Copper Straight-Through cable.\n'
            '3. Tap Core-R1 (Gi0/2) -> BFPT-SW1 (Gi0/1).',
      ),
      ChapterStepCheck(
        description:
            'Core-R1 Gi0/2 must serve as the 192.168.30.1/26 gateway.',
        completed: gi2Ok,
        hint: 'Tap Core-R1 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'interface gi0/2',
          'ip address 192.168.30.1 255.255.255.192',
          'no shutdown',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'BFPT-SW1 Gi0/1 must forward traffic.',
        completed: linkUp,
        hint:
            'After replacing the cable and bringing Core-R1 Gi0/2 up, tap Fast Forward Time (or wait for amber STP LEDs to turn green).',
      ),
      ChapterStepCheck(
        description:
            'Verify BFPT-PC1 (192.168.30.10/26) reaches its gateway 192.168.30.1.',
        completed: reachGwOk,
        hint:
            'Tap PDU Ping -> BFPT-PC1 -> Core-R1, or open BFPT-PC1 -> Terminal and run:',
        cliCommands: const [
          'ping 192.168.30.1',
        ],
      ),
    ];
  }

  // CH.4 · Day 2 BFPT Building (2F-R1..2F-R3): ARP & L1/L2 Troubleshooting
  List<ChapterStepCheck> _checkChapter4Steps() {
    final bfptSw = topology.getDevice(bfptSwitchId)!;
    final fa2 = bfptSw.getPort('FastEthernet0/2')!;
    final sensor = topology.getDevice(bfptSensorPcId)!;
    final sensorLink = _linkForPort(sensor.primaryNic);

    final cableFixed = sensorLink != null &&
        sensorLink.cableType == CableType.straightThrough &&
        (sensorLink.deviceAId == bfptSwitchId ||
            sensorLink.deviceBId == bfptSwitchId);
    final portUp = fa2.adminUp;
    final l2PingOk = cableFixed &&
        portUp &&
        topology
            .tracePacket(sourceDeviceId: bfptPcId, targetIp: '192.168.30.11')
            .success;
    final crossWingOk = l2PingOk &&
        topology
            .tracePacket(
              sourceDeviceId: bfptSensorPcId,
              targetIp: '192.168.10.2',
            )
            .success;

    return [
      ChapterStepCheck(
        description:
            'Restore the physical link between BFPT-Sensor Fa0 and BFPT-SW1 Fa0/2.',
        completed: cableFixed,
        hint:
            '1. Tap Remove Cable and click the wrong link on BFPT-Sensor.\n'
            '2. Select Copper Straight-Through cable.\n'
            '3. Tap BFPT-Sensor (Fa0) -> BFPT-SW1 (Fa0/2).',
      ),
      ChapterStepCheck(
        description: 'Re-enable shutdown port Fa0/2 on BFPT-SW1 in IOS CLI.',
        completed: portUp,
        hint: 'Tap BFPT-SW1 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'interface fa0/2',
          'no shutdown',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify BFPT-PC1 resolves ARP and reaches BFPT-Sensor (192.168.30.11).',
        completed: l2PingOk,
        hint:
            'Tap PDU Ping -> BFPT-PC1 -> BFPT-Sensor, or open BFPT-PC1 -> Terminal and run:',
        cliCommands: const [
          'ping 192.168.30.11',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify BFPT-Sensor reaches BSIT-Server (192.168.10.2) across Core-R1.',
        completed: crossWingOk,
        hint:
            'Tap PDU Ping -> BFPT-Sensor -> BSIT-Server, or open BFPT-Sensor -> Terminal and run:',
        cliCommands: const [
          'ping 192.168.10.2',
        ],
      ),
    ];
  }

  // CH.5 · Day 3 BTLED Building (1F-R1..1F-R3): Subnetting, Static Routing & IPv6
  List<ChapterStepCheck> _checkChapter5Steps() {
    final core = topology.getDevice(coreRouterId)!;
    final coreGi3 = core.getPort('GigabitEthernet0/3')!;
    final btledR2 =
        btledRouterId != null ? topology.getDevice(btledRouterId!) : null;

    final mounted = btledR2 != null;
    final coreWanOk = coreGi3.adminUp &&
        coreGi3.ipAddress == '10.0.0.1' &&
        coreGi3.subnetMask == '255.255.255.252' &&
        core.staticRoutes.any(
          (r) => r.network == '192.168.40.0' && r.nextHop == '10.0.0.2',
        );
    final r2PortsAndRoutesOk = btledR2 != null &&
        btledR2.getPort('GigabitEthernet0/0')!.adminUp &&
        btledR2.getPort('GigabitEthernet0/0')!.ipAddress == '10.0.0.2' &&
        btledR2.getPort('GigabitEthernet0/0')!.subnetMask ==
            '255.255.255.252' &&
        btledR2.getPort('GigabitEthernet0/1')!.adminUp &&
        btledR2.getPort('GigabitEthernet0/1')!.ipAddress == '192.168.40.1' &&
        btledR2.getPort('GigabitEthernet0/1')!.subnetMask == '255.255.255.0' &&
        btledR2.staticRoutes.any(
          (r) => r.network == '0.0.0.0' && r.nextHop == '10.0.0.1',
        );
    final ipv6Ok = btledR2 != null &&
        btledR2.ipv6RoutingEnabled &&
        btledR2
            .getPort('GigabitEthernet0/1')!
            .ipv6Address
            .startsWith('2001:db8:40::');
    final icmpOk = mounted &&
        coreWanOk &&
        r2PortsAndRoutesOk &&
        topology
            .tracePacket(sourceDeviceId: btledPcId, targetIp: '192.168.10.2')
            .success;

    return [
      ChapterStepCheck(
        description:
            'Mount Spare 2911 (BTLED-R2) and wire Gi0/0 <-> Core-R1(Gi0/3) and Gi0/1 <-> BTLED-SW1(Gi0/1).',
        completed: mounted &&
            btledR2.getPort('GigabitEthernet0/0')!.connectedLinkId != null &&
            btledR2.getPort('GigabitEthernet0/1')!.connectedLinkId != null,
        hint:
            '1. Tap Mount Spare 2911 in the workbench action bar.\n'
            '2. Connect Cross-Over cable: BTLED-R2 (Gi0/0) -> Core-R1 (Gi0/3).\n'
            '3. Connect Straight-Through cable: BTLED-R2 (Gi0/1) -> BTLED-SW1 (Gi0/1).',
      ),
      ChapterStepCheck(
        description:
            'Route between Core-R1 (10.0.0.1/30) and BTLED-R2 (10.0.0.2/30). BTLED uses 192.168.40.1/24 as its LAN gateway and Core-R1 as its default route.',
        completed: coreWanOk && r2PortsAndRoutesOk,
        hint: 'Run these commands on Core-R1 CLI, then on BTLED-R2 CLI:',
        cliCommands: const [
          '# On Core-R1 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/3',
          'ip address 10.0.0.1 255.255.255.252',
          'no shutdown',
          'exit',
          'ip route 192.168.40.0 255.255.255.0 10.0.0.2',
          'end',
          '# On BTLED-R2 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/0',
          'ip address 10.0.0.2 255.255.255.252',
          'no shutdown',
          'exit',
          'interface gi0/1',
          'ip address 192.168.40.1 255.255.255.0',
          'no shutdown',
          'exit',
          'ip route 0.0.0.0 0.0.0.0 10.0.0.1',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Provide IPv6 routing with 2001:db8:40::1/64 on BTLED-R2 Gi0/1.',
        completed: ipv6Ok,
        hint: 'Tap BTLED-R2 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'ipv6 unicast-routing',
          'interface gi0/1',
          'ipv6 address 2001:db8:40::1/64',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify BTLED-PC1 (192.168.40.10) reaches BSIT-Server (192.168.10.2) via ICMP.',
        completed: icmpOk,
        hint:
            'Tap PDU Ping -> BTLED-PC1 -> BSIT-Server, or open BTLED-PC1 -> Terminal and run:',
        cliCommands: const [
          'ping 192.168.10.2',
        ],
      ),
    ];
  }

  // CH.6 · Day 3 BTLED Building (2F-R1..2F-R3): Transport, DNS, SSH & Security
  List<ChapterStepCheck> _checkChapter6Steps() {
    final srv = topology.getDevice(bsitServerId)!;
    final btledR2 =
        btledRouterId != null ? topology.getDevice(btledRouterId!) : null;
    final dnsOk = srv.dnsServiceEnabled &&
        srv.dnsRecords.any(
          (r) =>
              r.domain.toLowerCase() == 'enroll.oroquieta.edu.ph' &&
              r.ipAddress == '192.168.10.2',
        );
    final sshHardened = btledR2 != null &&
        btledR2.sshEnabled &&
        btledR2.enableSecret.trim().isNotEmpty;
    final dnsResolveOk = dnsOk &&
        topology.resolveDomain(btledPcId, 'enroll.oroquieta.edu.ph').success;
    final reachDomainOk = dnsResolveOk &&
        topology
            .tracePacket(sourceDeviceId: btledPcId, targetIp: '192.168.10.2')
            .success;

    return [
      ChapterStepCheck(
        description:
            'Enable DNS on BSIT-Server with A record enroll.oroquieta.edu.ph -> 192.168.10.2.',
        completed: dnsOk,
        hint:
            'Tap BSIT-Server -> Services tab, toggle DNS ON, add Domain enroll.oroquieta.edu.ph with IP 192.168.10.2, then tap ADD.',
      ),
      ChapterStepCheck(
        description:
            'Secure BTLED-R2 with enable secret and SSH v2.',
        completed: sshHardened,
        hint: 'Tap BTLED-R2 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'enable secret nettrace',
          'ip domain-name oroquieta.edu.ph',
          'crypto key generate rsa',
          'ip ssh version 2',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify BTLED-PC1 resolves enroll.oroquieta.edu.ph over UDP DNS.',
        completed: dnsResolveOk,
        hint: 'Tap BTLED-PC1 -> Terminal tab, then run:',
        cliCommands: const [
          'nslookup enroll.oroquieta.edu.ph',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify Act I campus reachability from BTLED-PC1 to BSIT-Server.',
        completed: reachDomainOk,
        hint:
            'Tap PDU Ping -> BTLED-PC1 -> BSIT-Server, or open BTLED-PC1 -> Terminal and run:',
        cliCommands: const [
          'ping 192.168.10.2',
        ],
      ),
    ];
  }

  // CH.7 · Day 4 Registrar Building (1F-R1..1F-R3): Port Security, VLANs & Trunking
  List<ChapterStepCheck> _checkChapter7Steps() {
    final regSw = topology.getDevice(regSwitchId)!;
    final bsitSw = topology.getDevice(bsitSwitchId)!;
    final fa1 = regSw.getPort('FastEthernet0/1')!;
    final fa2 = regSw.getPort('FastEthernet0/2')!;
    final regGi2 = regSw.getPort('GigabitEthernet0/2')!;
    final bsitGi3 = bsitSw.getPort('GigabitEthernet0/3')!;

    final portSecOk = fa1.portSecurityEnabled &&
        fa1.portSecurityMaxMac >= 1 &&
        fa1.portSecuritySticky;
    final vlansOk = regSw.vlans.containsKey(10) &&
        regSw.vlans.containsKey(20) &&
        fa1.mode == PortMode.access &&
        fa1.accessVlan == 20 &&
        fa2.mode == PortMode.access &&
        fa2.accessVlan == 10;
    final trunkOk = regGi2.connectedLinkId != null &&
        regGi2.mode == PortMode.trunk &&
        bsitGi3.mode == PortMode.trunk;
    final isolatedOk = vlansOk &&
        !topology
            .tracePacket(
              sourceDeviceId: regKioskId,
              targetIp: '192.168.20.10',
            )
            .success;

    return [
      ChapterStepCheck(
        description:
            'Enable sticky port security (max 1 MAC) on Reg-SW1 Fa0/1.',
        completed: portSecOk,
        hint: 'Tap Reg-SW1 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'interface fa0/1',
          'switchport mode access',
          'switchport port-security',
          'switchport port-security maximum 1',
          'switchport port-security mac-address sticky',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Create VLAN 10 & VLAN 20 on Reg-SW1; place Fa0/1 in VLAN 20 and Fa0/2 in VLAN 10.',
        completed: vlansOk,
        hint: 'Tap Reg-SW1 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'vlan 10',
          'name STUDENT',
          'exit',
          'vlan 20',
          'name REGISTRAR',
          'exit',
          'interface fa0/1',
          'switchport mode access',
          'switchport access vlan 20',
          'exit',
          'interface fa0/2',
          'switchport mode access',
          'switchport access vlan 10',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Patch Cross-Over link Reg-SW1(Gi0/2) <-> BSIT-SW1(Gi0/3) and set 802.1Q trunk on both.',
        completed: trunkOk,
        hint:
            '1. Connect Cross-Over cable: Reg-SW1 (Gi0/2) -> BSIT-SW1 (Gi0/3).\n'
            '2. Run trunk commands on both switches:',
        cliCommands: const [
          '# On Reg-SW1 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/2',
          'switchport mode trunk',
          'end',
          '# On BSIT-SW1 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/3',
          'switchport mode trunk',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Confirm Reg-Kiosk (VLAN 10) stays isolated from Registrar-PC (192.168.20.10).',
        completed: isolatedOk,
        hint:
            'Keep Reg-Kiosk on Fa0/2 (VLAN 10) and Registrar-PC on Fa0/1 (VLAN 20). Ping between them must fail.',
      ),
    ];
  }

  // CH.8 · Day 4 Registrar Building (2F-R1..2F-R3): Inter-VLAN, STP & EtherChannel
  List<ChapterStepCheck> _checkChapter8Steps() {
    final core = topology.getDevice(coreRouterId)!;
    final coreGi1 = core.getPort('GigabitEthernet0/1')!;
    final regSw = topology.getDevice(regSwitchId)!;
    final bsitSw = topology.getDevice(bsitSwitchId)!;
    final regPc = topology.getDevice(registrarPcId)!;

    final interVlanGwOk = coreGi1.adminUp &&
        coreGi1.ipAddress == '192.168.20.1' &&
        coreGi1.subnetMask == '255.255.255.0' &&
        regSw.getPort('GigabitEthernet0/1')!.accessVlan == 20 &&
        regPc.defaultGateway == '192.168.20.1' &&
        regPc.dnsServer == '192.168.10.2';
    final stpOk = regSw.rapidPvstEnabled && bsitSw.stpPriority <= 24576;
    final etherOk = regSw.getPort('GigabitEthernet0/2')!.channelGroup != null &&
        bsitSw.getPort('GigabitEthernet0/3')!.channelGroup != null;
    final reachPortalOk = interVlanGwOk &&
        topology
            .resolveDomain(registrarPcId, 'enroll.oroquieta.edu.ph')
            .success &&
        topology
            .tracePacket(sourceDeviceId: registrarPcId, targetIp: '192.168.10.2')
            .success;

    return [
      ChapterStepCheck(
        description:
            'Configure Core-R1 Gi0/1 (192.168.20.1/24), Reg-SW1 Gi0/1 VLAN 20, and Registrar-PC GW/DNS.',
        completed: interVlanGwOk,
        hint:
            '1. Run the CLI commands below on Core-R1 and Reg-SW1.\n'
            '2. Open Registrar-PC -> IP Config: set Gateway 192.168.20.1 and DNS 192.168.10.2, then tap APPLY.',
        cliCommands: const [
          '# On Core-R1 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/1',
          'ip address 192.168.20.1 255.255.255.0',
          'no shutdown',
          'end',
          '# On Reg-SW1 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/1',
          'switchport mode access',
          'switchport access vlan 20',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Enable Rapid PVST+ on Reg-SW1 and set BSIT-SW1 STP priority <= 24576.',
        completed: stpOk,
        hint: 'Run these commands on Reg-SW1 CLI and BSIT-SW1 CLI:',
        cliCommands: const [
          '# On Reg-SW1 CLI:',
          'enable',
          'configure terminal',
          'spanning-tree mode rapid-pvst',
          'end',
          '# On BSIT-SW1 CLI:',
          'enable',
          'configure terminal',
          'spanning-tree vlan 1 priority 4096',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Configure LACP EtherChannel (group 1, active mode) on Reg-SW1 Gi0/2 & BSIT-SW1 Gi0/3.',
        completed: etherOk,
        hint: 'Run these commands on Reg-SW1 CLI and BSIT-SW1 CLI:',
        cliCommands: const [
          '# On Reg-SW1 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/2',
          'channel-group 1 mode active',
          'end',
          '# On BSIT-SW1 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/3',
          'channel-group 1 mode active',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify Registrar-PC resolves and reaches enroll.oroquieta.edu.ph.',
        completed: reachPortalOk,
        hint: 'Tap Registrar-PC -> Terminal tab, then run:',
        cliCommands: const [
          'nslookup enroll.oroquieta.edu.ph',
          'ping 192.168.10.2',
        ],
      ),
    ];
  }

  // CH.9 · Day 5 Admin Building (1F-R1..1F-R3): DHCPv4/v6, Wireless LAN & Static Routing
  List<ChapterStepCheck> _checkChapter9Steps() {
    final core = topology.getDevice(coreRouterId)!;
    final bfptPc = topology.getDevice(bfptPcId)!;
    final adminR3 = topology.getDevice(adminRouterId)!;
    final adminAp = topology.getDevice(adminApId)!;
    final r3Gi0 = adminR3.getPort('GigabitEthernet0/0')!;
    final r3Gi1 = adminR3.getPort('GigabitEthernet0/1')!;
    final apGi0 = adminAp.getPort('GigabitEthernet0/0')!;

    final dhcpOk = core.dhcpPools.values.any(
          (p) =>
              p.network == '192.168.30.0' &&
              p.mask == '255.255.255.192' &&
              p.defaultGateway == '192.168.30.1',
        ) &&
        bfptPc.useDhcp &&
        (bfptPc.primaryNic?.ipAddress.startsWith('192.168.30.') ?? false);
    final wlanOk = adminAp.wirelessWlanEnabled &&
        adminAp.wirelessSsid.trim().isNotEmpty &&
        apGi0.adminUp &&
        apGi0.ipAddress == '192.168.50.2';
    final staticWanOk = r3Gi1.adminUp &&
        r3Gi1.ipAddress == '192.168.50.1' &&
        r3Gi0.adminUp &&
        r3Gi0.ipAddress == '203.177.12.2' &&
        adminR3.staticRoutes.any(
          (r) => r.network == '0.0.0.0' && r.nextHop == '203.177.12.1',
        );
    final wanReachOk = staticWanOk &&
        topology
            .tracePacket(
              sourceDeviceId: accountingPcId,
              targetIp: '203.177.12.1',
            )
            .success;

    return [
      ChapterStepCheck(
        description:
            'Create Core-R1 DHCPv4 pool BFPT (192.168.30.0/26) and renew DHCP on BFPT-PC1.',
        completed: dhcpOk,
        hint:
            '1. Run the DHCP pool commands on Core-R1 CLI.\n'
            '2. Tap BFPT-PC1 -> IP Config tab, switch to DHCP, and tap RENEW.',
        cliCommands: const [
          'enable',
          'configure terminal',
          'ip dhcp pool BFPT',
          'network 192.168.30.0 255.255.255.192',
          'default-router 192.168.30.1',
          'dns-server 192.168.10.2',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Configure Admin-AP WPA2 network OROQUIETA-ADMIN and Gi0/0 (192.168.50.2/24).',
        completed: wlanOk,
        hint: 'Tap Admin-AP -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'wlan OROQUIETA-ADMIN wpa2',
          'interface gi0/0',
          'ip address 192.168.50.2 255.255.255.0',
          'no shutdown',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Configure Admin-R3 Gi0/1 (192.168.50.1/24), Gi0/0 (203.177.12.2/30), and default static route via 203.177.12.1.',
        completed: staticWanOk,
        hint: 'Tap Admin-R3 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'interface gi0/1',
          'ip address 192.168.50.1 255.255.255.0',
          'no shutdown',
          'exit',
          'interface gi0/0',
          'ip address 203.177.12.2 255.255.255.252',
          'no shutdown',
          'exit',
          'ip route 0.0.0.0 0.0.0.0 203.177.12.1',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify Accounting-PC reaches ISP-R0 WAN gateway (203.177.12.1).',
        completed: wanReachOk,
        hint:
            'Tap PDU Ping -> Accounting-PC -> ISP-R0, or open Accounting-PC -> Terminal and run:',
        cliCommands: const [
          'ping 203.177.12.1',
        ],
      ),
    ];
  }

  // CH.10 · Day 5 Admin Building (2F-R1..2F-R3): OSPF, ACLs & NAT/PAT
  List<ChapterStepCheck> _checkChapter10Steps() {
    final core = topology.getDevice(coreRouterId)!;
    final adminR3 = topology.getDevice(adminRouterId)!;
    final coreGi4 = core.getPort('GigabitEthernet0/4')!;
    final r3Gi2 = adminR3.getPort('GigabitEthernet0/2')!;
    final r3Gi1 = adminR3.getPort('GigabitEthernet0/1')!;
    final r3Gi0 = adminR3.getPort('GigabitEthernet0/0')!;

    final backboneOk = coreGi4.adminUp &&
        coreGi4.ipAddress == '172.16.0.1' &&
        coreGi4.subnetMask == '255.255.255.252' &&
        r3Gi2.adminUp &&
        r3Gi2.ipAddress == '172.16.0.2' &&
        r3Gi2.subnetMask == '255.255.255.252';
    final ospfOk = core.ospfProcessId != null &&
        core.ospfNetworks.any((n) => n.network == '172.16.0.0') &&
        adminR3.ospfProcessId != null &&
        adminR3.ospfNetworks.any((n) => n.network == '172.16.0.0') &&
        adminR3.ospfNetworks.any((n) => n.network == '192.168.50.0');
    final aclNatOk = adminR3.aclRules.isNotEmpty &&
        adminR3.natOverloadEnabled &&
        r3Gi1.natDirection == 'inside' &&
        r3Gi0.natDirection == 'outside';
    final campusOspfOk = backboneOk &&
        ospfOk &&
        topology
            .tracePacket(
              sourceDeviceId: accountingPcId,
              targetIp: '192.168.10.2',
            )
            .success;

    return [
      ChapterStepCheck(
        description:
            'Configure Core-R1 Gi0/4 (172.16.0.1/30) and Admin-R3 Gi0/2 (172.16.0.2/30) with both interfaces up.',
        completed: backboneOk,
        hint: 'Run these commands on Core-R1 CLI and Admin-R3 CLI:',
        cliCommands: const [
          '# On Core-R1 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/4',
          'ip address 172.16.0.1 255.255.255.252',
          'no shutdown',
          'end',
          '# On Admin-R3 CLI:',
          'enable',
          'configure terminal',
          'interface gi0/2',
          'ip address 172.16.0.2 255.255.255.252',
          'no shutdown',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Enable OSPF Area 0 (process 1) on Core-R1 and Admin-R3 for 172.16.0.0/30 and local LANs.',
        completed: ospfOk,
        hint: 'Run these OSPF commands on Core-R1 CLI and Admin-R3 CLI:',
        cliCommands: const [
          '# On Core-R1 CLI:',
          'enable',
          'configure terminal',
          'router ospf 1',
          'network 172.16.0.0 0.0.0.3 area 0',
          'network 192.168.10.0 0.0.0.255 area 0',
          'end',
          '# On Admin-R3 CLI:',
          'enable',
          'configure terminal',
          'router ospf 1',
          'network 172.16.0.0 0.0.0.3 area 0',
          'network 192.168.50.0 0.0.0.255 area 0',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Configure Admin-R3 ACL 1 and NAT/PAT overload for the 192.168.50.0/24 LAN.',
        completed: aclNatOk,
        hint: 'Tap Admin-R3 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'access-list 1 permit 192.168.50.0 0.0.0.255',
          'interface gi0/1',
          'ip nat inside',
          'exit',
          'interface gi0/0',
          'ip nat outside',
          'exit',
          'ip nat inside source list 1 interface gi0/0 overload',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify Accounting-PC reaches BSIT-Server (192.168.10.2) via OSPF.',
        completed: campusOspfOk,
        hint:
            'Tap PDU Ping -> Accounting-PC -> BSIT-Server, or open Accounting-PC -> Terminal and run:',
        cliCommands: const [
          'ping 192.168.10.2',
        ],
      ),
    ];
  }

  // CH.11 · Day 6 Instructor Building: Three Networking 1 Fault Tickets
  List<ChapterStepCheck> _checkChapter11Steps() {
    ensureDay6InstructorTrunk();
    final caseA = topology.getDevice(caseAPcId)!;
    final caseALink = _linkForPort(caseA.primaryNic);
    final facPc = topology.getDevice(facultyPcId)!;
    final caseC = topology.getDevice(caseCPcId)!;

    final ticket1Ok = caseALink != null &&
        caseALink.cableType == CableType.straightThrough &&
        (caseALink.deviceAId == facultySwitchId ||
            caseALink.deviceBId == facultySwitchId);
    final ticket2Ok = facPc.primaryNic?.ipAddress == '192.168.22.10' &&
        facPc.primaryNic?.subnetMask == '255.255.255.0' &&
        facPc.defaultGateway == '192.168.22.1';
    final ticket3Ok = caseC.dnsServer == '192.168.22.2' &&
        topology.resolveDomain(caseCPcId, 'enroll.oroquieta.edu.ph').success;
    final allReachOk = ticket1Ok &&
        ticket2Ok &&
        ticket3Ok &&
        topology
            .tracePacket(sourceDeviceId: caseAPcId, targetIp: '192.168.22.2')
            .success &&
        topology
            .tracePacket(sourceDeviceId: facultyPcId, targetIp: '192.168.22.2')
            .success;

    return [
      ChapterStepCheck(
        description:
            'Ticket 1: CaseA-PC has lost its link to Faculty-SW1 Fa0/3.',
        completed: ticket1Ok,
        hint:
            '1. Tap Remove Cable and click any wrong link on CaseA-PC (if present).\n'
            '2. Select Copper Straight-Through cable.\n'
            '3. Tap CaseA-PC (Fa0) -> Faculty-SW1 (Fa0/3).',
      ),
      ChapterStepCheck(
        description:
            'Ticket 2: Restore Faculty-PC1 access beyond its 192.168.22.0/24 LAN. Its gateway is 192.168.22.1.',
        completed: ticket2Ok,
        hint:
            'Tap Faculty-PC1 -> IP Config tab, set IP 192.168.22.10, Subnet Mask 255.255.255.0, Default Gateway 192.168.22.1, then tap APPLY.',
      ),
      ChapterStepCheck(
        description:
            'Ticket 3: CaseC-PC cannot resolve enroll.oroquieta.edu.ph. The campus DNS server is 192.168.22.2.',
        completed: ticket3Ok,
        hint:
            'Tap CaseC-PC -> IP Config tab, set DNS Server to 192.168.22.2, then tap APPLY.',
      ),
      ChapterStepCheck(
        description:
            'Verify CaseA-PC, Faculty-PC1, and CaseC-PC all reach BSIT-Server (192.168.22.2).',
        completed: allReachOk,
        hint:
            'Use PDU Ping from CaseA-PC, Faculty-PC1, and CaseC-PC to 192.168.22.2, or open Terminal and run:',
        cliCommands: const [
          'ping 192.168.22.2',
        ],
      ),
    ];
  }

  // CH.12 · Day 6 Instructor Building: Network Design, Rogue-Device Security & Final Defense
  List<ChapterStepCheck> _checkChapter12Steps() {
    ensureDay6InstructorTrunk();
    final facSw = topology.getDevice(facultySwitchId)!;
    final facFa1 = facSw.getPort('FastEthernet0/1')!;
    final bsitSw = topology.getDevice(bsitSwitchId)!;
    final rogueLink = _linkForPort(bsitSw.getPort('FastEthernet0/8'));
    final rogueDev = topology.getDevice(rogueRigId);

    final secHardened = facFa1.portSecurityEnabled &&
        facFa1.portSecuritySticky &&
        !topology
            .tracePacket(
              sourceDeviceId: facultyGuestPcId,
              targetIp: '192.168.22.10',
            )
            .success;
    final rogueContained = rogueDev == null ||
        !rogueDev.poweredOn ||
        rogueLink == null ||
        !topology.isDataLinkOperational(rogueLink);
    final edgeOk = topology
            .tracePacket(
              sourceDeviceId: accountingPcId,
              targetIp: '192.168.10.2',
            )
            .success &&
        topology
            .tracePacket(
              sourceDeviceId: accountingPcId,
              targetIp: '203.177.12.1',
            )
            .success;
    final fullCampusOk = secHardened &&
        rogueContained &&
        edgeOk &&
        topology
            .tracePacket(
              sourceDeviceId: registrarPcId,
              targetIp: '192.168.10.2',
            )
            .success &&
        topology
            .tracePacket(sourceDeviceId: bfptPcId, targetIp: '192.168.10.2')
            .success &&
        topology
            .tracePacket(sourceDeviceId: btledPcId, targetIp: '192.168.10.2')
            .success &&
        topology
            .tracePacket(sourceDeviceId: facultyPcId, targetIp: '192.168.22.2')
            .success;

    return [
      ChapterStepCheck(
        description:
            'Design Hardening: Enable sticky port security on Faculty-SW1 Fa0/1 and keep Student-Kiosk isolated.',
        completed: secHardened,
        hint: 'Tap Faculty-SW1 -> CLI tab, then type in order:',
        cliCommands: const [
          'enable',
          'configure terminal',
          'interface fa0/1',
          'switchport mode access',
          'switchport port-security',
          'switchport port-security maximum 1',
          'switchport port-security mac-address sticky',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Security Ops: Unplug or shut down Rogue-Rig on BSIT-SW1(Fa0/8) inside Security Ops.',
        completed: rogueContained,
        hint:
            'Tap BSIT-SW1 -> CLI tab and shut down Fa0/8 (or unplug Rogue-Rig):',
        cliCommands: const [
          'enable',
          'configure terminal',
          'interface fa0/8',
          'shutdown',
          'end',
        ],
      ),
      ChapterStepCheck(
        description:
            'Verify Admin OSPF and ISP WAN reachability remain healthy.',
        completed: edgeOk,
        hint: 'Tap Accounting-PC -> Terminal tab, then run:',
        cliCommands: const [
          'ping 192.168.10.2',
          'ping 203.177.12.1',
        ],
      ),
      ChapterStepCheck(
        description:
            'Final Defense Audit: Verify Registrar, BFPT, BTLED, Accounting, and Instructor wings reach BSIT-Server.',
        completed: fullCampusOk,
        hint:
            'All campus wings must reach BSIT-Server (192.168.10.2 / 192.168.22.2). Tap VERIFY RACK once all steps above show [OK].',
      ),
    ];
  }

  NetworkBadgeSpec? _turnInCurrentChapter() {
    if (isCampaignCompleted) return null;
    final finishedIdx = chapterIndex;
    final finishedSpec = currentChapter;
    NetTraceAppState.instance.unlockLesson(
      UnlockedLessonNote(
        chapterNumber: finishedSpec.number,
        title: 'CH.${finishedSpec.number}: ${finishedSpec.title}',
        summary: finishedSpec.conceptSummary,
      ),
    );

    NetworkBadgeSpec? badge;
    if (finishedIdx >= 0 &&
        finishedIdx < CampaignStoryData.campusBadges.length) {
      badge = CampaignStoryData.campusBadges[finishedIdx];
      earnedBadges.add(badge.id);
    }

    chapterIndex++;
    if (chapterIndex >= 6) {
      ensureChapter5Vlan20Feed();
    }
    if (chapterIndex >= 10) {
      ensureDay6InstructorTrunk();
    }
    if (enforceNpcQuestLoop && !isCampaignCompleted) {
      questPhase = ChapterQuestPhase.awaitingAccept;
    }
    final giverName =
        FlameSpriteRegistry.infoFor(finishedSpec.targetNpcId).displayName;
    ActivityLogService.instance.recordAudit(
      action: 'story_quest_complete',
      actor: NetTraceAppState.instance.nickname,
      target: 'Ch.${finishedSpec.number}: ${finishedSpec.title}',
      details:
          'Completed Chapter ${finishedSpec.number} (${finishedSpec.title}) given by $giverName.',
      dedupeWindowMs: 2000,
    );
    saveProgress();
    notifyListeners();
    return badge;
  }

  /// Diagnoses the next missing requirement for the active chapter.
  String diagnoseCurrentChapterFailure() {
    if (chapterIndex == 0) {
      final srv = topology.getDevice(bsitServerId)!;
      final pc = topology.getDevice(bsitLabPcId)!;
      if (!srv.poweredOn) {
        return 'BSIT-Server has no power.';
      }
      for (final (host, label) in [
        (srv, 'BSIT-Server'),
        (pc, 'BSIT-LabPC'),
      ]) {
        final link = _linkForPort(host.primaryNic);
        if (link == null) {
          return '$label Fa0 has no link.';
        }
        final peerId =
            link.deviceAId == host.id ? link.deviceBId : link.deviceAId;
        final peerPortName =
            link.deviceAId == host.id ? link.portBName : link.portAName;
        if (peerId != bsitSwitchId) {
          return '$label has no direct link to BSIT-SW1.';
        }
        if (link.cableType != CableType.straightThrough) {
          return '$label Fa0 has a physical link fault.';
        }
        if (!link.converged) {
          return 'The switch port is still converging.';
        }
        final swPort = topology.getDevice(bsitSwitchId)?.getPort(peerPortName);
        if (swPort == null ||
            swPort.mode != PortMode.access ||
            swPort.accessVlan != 1) {
          return '$label is outside the VLAN 1 access network.';
        }
      }
      final srvIpOk = srv.primaryNic?.ipAddress == '192.168.10.2' &&
          srv.primaryNic?.subnetMask == '255.255.255.0';
      if (!srvIpOk) {
        return 'BSIT-Server does not match the LAN address plan.';
      }
      final res = topology.tracePacket(
        sourceDeviceId: bsitLabPcId,
        targetIp: '192.168.10.2',
      );
      if (!res.success) {
        return 'Ping failed: ${res.message}';
      }
    }
    final pending = currentChapterSteps().where((s) => !s.completed).toList();
    if (pending.isNotEmpty) {
      final next = pending.first;
      return 'Check incomplete: ${next.description}';
    }
    return 'Checklist still has incomplete steps.';
  }

  /// Verifies the active chapter's technical checklist inside the Rack Workbench.
  /// Under `enforceNpcQuestLoop`, moves to `readyToTurnIn` instead of advancing.
  String? verifyCurrentChapterTask() {
    if (isCampaignCompleted) return null;
    final checks = currentChapterSteps();
    if (!checks.every((c) => c.completed)) {
      notifyListeners();
      return null;
    }
    if (enforceNpcQuestLoop) {
      questPhase = ChapterQuestPhase.readyToTurnIn;
      notifyListeners();
      return 'TASK SOLVED! Report back to $currentChapterMentorName!';
    }
    _turnInCurrentChapter();
    return 'MISSION ${currentChapter.number} COMPLETE!';
  }

  List<DialoguePage>? tryCompleteCurrentChapter() {
    if (isCampaignCompleted) return null;
    final checks = currentChapterSteps();
    if (!checks.every((c) => c.completed)) {
      notifyListeners();
      return null;
    }
    final finishedSpec = currentChapter;
    _turnInCurrentChapter();
    return finishedSpec.completionDialogue;
  }

  String? latestPreviewBase64;

  String _linkEndpointKey(NetworkLink link) =>
      '${link.deviceAId}|${link.portAName}|${link.deviceBId}|${link.portBName}';

  void saveProgress([int? targetSlot, String? previewImageBase64]) {
    final slot = targetSlot ?? CampaignSaveSlot.autoSaveSlotId;
    final preview = previewImageBase64 ?? latestPreviewBase64;
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final title = isCampaignCompleted
        ? 'CAMPUS RESTORED (12/12)'
        : 'CH.${currentChapter.number}: ${currentChapter.title}';
    final placedLinkKeys = <String>{};
    for (final linkId in _playerPlacedLinks) {
      final link = topology.links.where((l) => l.id == linkId).firstOrNull;
      if (link != null) {
        placedLinkKeys.add(_linkEndpointKey(link));
      }
    }

    NetTraceAppState.instance.writeSaveSlot(
      CampaignSaveSlot(
        slotId: slot,
        chapterIndex: chapterIndex,
        chapterTitle: title,
        buildingName: readableLocationLabel,
        mapFolder: currentMapFolder,
        playerCol: playerCol,
        playerRow: playerRow,
        hasSpareRouter: hasSpareRouter,
        straightCables: straightCables,
        crossCables: crossCables,
        hasConsoleCable: hasConsoleCable,
        questPhaseName: questPhase.name,
        earnedBadges: Set<String>.from(earnedBadges),
        completedSideQuests: Set<String>.from(completedSideQuests),
        completedFieldLabs: Set<String>.from(completedFieldLabs),
        discoveredGhostClues: Set<String>.from(discoveredGhostClues),
        visitedLessonRooms: Set<String>.from(visitedLessonRooms),
        completedRoomLessons: Set<String>.from(completedRoomLessons),
        whiteRoomStep: inWhiteRoom ? tutorialStep.name : null,
        campusTourEnabled: campusTourEnabled,
        campusTourPingMet: campusTourPingMet,
        updatedAtMs: now.millisecondsSinceEpoch,
        previewImageBase64: preview,
        topologyJson: topology.toJson(),
        practiceTopologyJson: practiceTopology.toJson(),
        btledRouterId: btledRouterId,
        bfptSoakedCableReplaced: bfptSoakedCableReplaced,
        bfptGatewayPingVerified: bfptGatewayPingVerified,
        btledBurntRouterUnbolted: btledBurntRouterUnbolted,
        practiceCables: practiceCables,
        practicePduSent: _practicePduSent,
        gateWelcomeShown: gateWelcomeShown,
        playerPlacedLinkKeys: placedLinkKeys,
        shownIntroChapters: Set<int>.from(_shownIntroChapters),
        encounteredChapters: Set<int>.from(_encounteredChapters),
        turnInEncounteredChapters: Set<int>.from(_turnInEncounteredChapters),
        savedAtLabel:
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} $hh:$mm',
      ),
    );
  }

  void _restoreFromSave(CampaignSaveSlot save) {
    earnedBadges
      ..clear()
      ..addAll(save.earnedBadges);
    completedSideQuests
      ..clear()
      ..addAll(save.completedSideQuests);
    completedFieldLabs
      ..clear()
      ..addAll(save.completedFieldLabs);
    discoveredGhostClues
      ..clear()
      ..addAll(save.discoveredGhostClues);
    visitedLessonRooms
      ..clear()
      ..addAll(save.visitedLessonRooms);
    completedRoomLessons
      ..clear()
      ..addAll(save.completedRoomLessons);
    if (save.completedRoomLessons.isEmpty && save.chapterIndex > 0) {
      for (int ch = 1; ch <= save.chapterIndex; ch++) {
        completedRoomLessons.addAll(lessonRoomSlugsForChapter(ch));
      }
    }
    final restoredExactTopology =
        save.topologyJson != null && topology.loadFromJson(save.topologyJson!);
    if (restoredExactTopology) {
      btledRouterId = save.btledRouterId ?? btledRouterId;
      bfptSoakedCableReplaced = save.bfptSoakedCableReplaced;
      bfptGatewayPingVerified = save.bfptGatewayPingVerified;
      btledBurntRouterUnbolted = save.btledBurntRouterUnbolted;
      _playerPlacedLinks.clear();
      if (save.playerPlacedLinkKeys.isNotEmpty) {
        for (final link in topology.links) {
          if (save.playerPlacedLinkKeys.contains(_linkEndpointKey(link))) {
            _playerPlacedLinks.add(link.id);
          }
        }
      }
    } else {
      if (save.chapterIndex >= 1) {
      straightCables = 4;
      powerOnBsitServer();
      patchBsitLanCables();
      final srv = topology.getDevice(bsitServerId)!;
      srv.primaryNic!
        ..ipAddress = '192.168.10.2'
        ..subnetMask = '255.255.255.0';
    }
    if (save.chapterIndex >= 2) {
      topology.getDevice(bsitSwitchId)!.bannerMotd = 'IT Dept Only';
      final core = topology.getDevice(coreRouterId)!;
      core.getPort('GigabitEthernet0/0')!
        ..ipAddress = '192.168.10.1'
        ..subnetMask = '255.255.255.0'
        ..adminUp = true;
      topology.getDevice(bsitServerId)!.defaultGateway = '192.168.10.1';
    }
    if (save.chapterIndex >= 3) {
      straightCables = 2;
      replaceBfptSoakedUplink();
      final core = topology.getDevice(coreRouterId)!;
      core.getPort('GigabitEthernet0/2')!
        ..ipAddress = '192.168.30.1'
        ..subnetMask = '255.255.255.192'
        ..adminUp = true;
    }
    if (save.chapterIndex >= 4) {
      final sensor = topology.getDevice(bfptSensorPcId)!;
      final oldLinkId = sensor.primaryNic?.connectedLinkId;
      if (oldLinkId != null) {
        topology.removeLink(oldLinkId);
      }
      topology.connectDevices(
        deviceAId: bfptSensorPcId,
        deviceBId: bfptSwitchId,
        requestedCable: CableType.straightThrough,
        portAName: 'FastEthernet0',
        portBName: 'FastEthernet0/2',
        instantConverge: true,
      );
      topology
          .getDevice(bfptSwitchId)!
          .getPort('FastEthernet0/2')!
          .adminUp = true;
    }
    if (save.chapterIndex >= 5) {
      hasSpareRouter = true;
      crossCables = 2;
      straightCables = 2;
      replaceBtledBurntRouter();
      final core = topology.getDevice(coreRouterId)!;
      core.getPort('GigabitEthernet0/3')!
        ..ipAddress = '10.0.0.1'
        ..subnetMask = '255.255.255.252'
        ..adminUp = true;
      core.staticRoutes.add(
        StaticRoute(
          network: '192.168.40.0',
          mask: '255.255.255.0',
          nextHop: '10.0.0.2',
        ),
      );
      final r2 = topology.getDevice(btledRouterId!)!;
      r2.getPort('GigabitEthernet0/0')!
        ..ipAddress = '10.0.0.2'
        ..subnetMask = '255.255.255.252'
        ..adminUp = true;
      r2.getPort('GigabitEthernet0/1')!
        ..ipAddress = '192.168.40.1'
        ..subnetMask = '255.255.255.0'
        ..adminUp = true;
      r2.ipv6RoutingEnabled = true;
      r2.getPort('GigabitEthernet0/1')!.ipv6Address = '2001:db8:40::1/64';
      r2.staticRoutes.add(
        StaticRoute(
          network: '0.0.0.0',
          mask: '0.0.0.0',
          nextHop: '10.0.0.1',
        ),
      );
    }
    if (save.chapterIndex >= 6) {
      ensureChapter5Vlan20Feed();
      final srv = topology.getDevice(bsitServerId)!;
      srv.dnsServiceEnabled = true;
      srv.dnsRecords.add(
        DnsRecord(domain: 'enroll.oroquieta.edu.ph', ipAddress: '192.168.10.2'),
      );
      final r2 = btledRouterId != null ? topology.getDevice(btledRouterId!) : null;
      if (r2 != null) {
        r2.sshEnabled = true;
        r2.enableSecret = 'nettrace';
      }
    }
    if (save.chapterIndex >= 7) {
      crossCables = 2;
      patchRegistrarTrunk();
      final regSw = topology.getDevice(regSwitchId)!;
      final bsitSw = topology.getDevice(bsitSwitchId)!;
      regSw.vlans[10] = 'STUDENT';
      regSw.vlans[20] = 'REGISTRAR';
      regSw.getPort('FastEthernet0/1')!
        ..mode = PortMode.access
        ..accessVlan = 20
        ..portSecurityEnabled = true
        ..portSecurityMaxMac = 1
        ..portSecuritySticky = true;
      regSw.getPort('FastEthernet0/2')!
        ..mode = PortMode.access
        ..accessVlan = 10;
      regSw.getPort('GigabitEthernet0/2')!.mode = PortMode.trunk;
      bsitSw.getPort('GigabitEthernet0/3')!.mode = PortMode.trunk;
    }
    if (save.chapterIndex >= 8) {
      final core = topology.getDevice(coreRouterId)!;
      core.getPort('GigabitEthernet0/1')!
        ..ipAddress = '192.168.20.1'
        ..subnetMask = '255.255.255.0'
        ..adminUp = true;
      final regSw = topology.getDevice(regSwitchId)!;
      final bsitSw = topology.getDevice(bsitSwitchId)!;
      regSw.getPort('GigabitEthernet0/1')!.accessVlan = 20;
      regSw.rapidPvstEnabled = true;
      bsitSw.stpPriority = 4096;
      regSw.getPort('GigabitEthernet0/2')!
        ..channelGroup = 1
        ..channelMode = 'active';
      bsitSw.getPort('GigabitEthernet0/3')!
        ..channelGroup = 1
        ..channelMode = 'active';
      final regPc = topology.getDevice(registrarPcId)!;
      regPc.defaultGateway = '192.168.20.1';
      regPc.dnsServer = '192.168.10.2';
    }
    if (save.chapterIndex >= 9) {
      final core = topology.getDevice(coreRouterId)!;
      core.dhcpPools['BFPT'] = DhcpPool(
        name: 'BFPT',
        network: '192.168.30.0',
        mask: '255.255.255.192',
        defaultGateway: '192.168.30.1',
        dnsServer: '192.168.10.2',
      );
      topology.requestDhcp(bfptPcId, silent: true);
      final adminAp = topology.getDevice(adminApId)!;
      adminAp.wirelessWlanEnabled = true;
      adminAp.wirelessSsid = 'OROQUIETA-ADMIN';
      adminAp.wirelessSecurityMode = 'WPA2';
      adminAp.getPort('GigabitEthernet0/0')!
        ..ipAddress = '192.168.50.2'
        ..subnetMask = '255.255.255.0'
        ..adminUp = true;
      final adminR3 = topology.getDevice(adminRouterId)!;
      adminR3.getPort('GigabitEthernet0/1')!
        ..ipAddress = '192.168.50.1'
        ..subnetMask = '255.255.255.0'
        ..adminUp = true;
      adminR3.getPort('GigabitEthernet0/0')!
        ..ipAddress = '203.177.12.2'
        ..subnetMask = '255.255.255.252'
        ..adminUp = true;
      adminR3.staticRoutes.add(
        StaticRoute(
          network: '0.0.0.0',
          mask: '0.0.0.0',
          nextHop: '203.177.12.1',
        ),
      );
    }
    if (save.chapterIndex >= 10) {
      ensureDay6InstructorTrunk();
      final core = topology.getDevice(coreRouterId)!;
      core.getPort('GigabitEthernet0/4')!
        ..ipAddress = '172.16.0.1'
        ..subnetMask = '255.255.255.252'
        ..adminUp = true;
      core.ospfProcessId = 1;
      core.ospfNetworks.addAll([
        OspfNetwork(network: '172.16.0.0', wildcard: '0.0.0.3', area: 0),
        OspfNetwork(network: '192.168.10.0', wildcard: '0.0.0.255', area: 0),
      ]);
      final adminR3 = topology.getDevice(adminRouterId)!;
      adminR3.getPort('GigabitEthernet0/2')!
        ..ipAddress = '172.16.0.2'
        ..subnetMask = '255.255.255.252'
        ..adminUp = true;
      adminR3.ospfProcessId = 1;
      adminR3.ospfNetworks.addAll([
        OspfNetwork(network: '172.16.0.0', wildcard: '0.0.0.3', area: 0),
        OspfNetwork(network: '192.168.50.0', wildcard: '0.0.0.255', area: 0),
      ]);
      adminR3.aclRules.add(
        AclRule(
          listId: '1',
          permit: true,
          protocol: 'ip',
          srcIp: '192.168.50.0',
          srcWildcard: '0.0.0.255',
          dstIp: '0.0.0.0',
          dstWildcard: '255.255.255.255',
        ),
      );
      adminR3.getPort('GigabitEthernet0/1')!.natDirection = 'inside';
      adminR3.getPort('GigabitEthernet0/0')!.natDirection = 'outside';
      adminR3.natOverloadEnabled = true;
      adminR3.natSourceAcl = '1';
      adminR3.natOutsideInterface = 'GigabitEthernet0/0';
    }
    if (save.chapterIndex >= 11) {
      final caseA = topology.getDevice(caseAPcId)!;
      final oldLinkId = caseA.primaryNic?.connectedLinkId;
      if (oldLinkId != null) {
        topology.removeLink(oldLinkId);
      }
      topology.connectDevices(
        deviceAId: caseAPcId,
        deviceBId: facultySwitchId,
        requestedCable: CableType.straightThrough,
        portAName: 'FastEthernet0',
        portBName: 'FastEthernet0/3',
        instantConverge: true,
      );
      final facPc = topology.getDevice(facultyPcId)!;
      facPc.primaryNic!
        ..ipAddress = '192.168.22.10'
        ..subnetMask = '255.255.255.0';
      facPc.defaultGateway = '192.168.22.1';
      topology.getDevice(caseCPcId)!.dnsServer = '192.168.22.2';
    }
    if (save.chapterIndex >= 12) {
      final facSw = topology.getDevice(facultySwitchId)!;
      facSw.getPort('FastEthernet0/1')!
        ..portSecurityEnabled = true
        ..portSecurityMaxMac = 1
        ..portSecuritySticky = true;
      topology.getDevice(bsitSwitchId)!.getPort('FastEthernet0/8')!.adminUp =
          false;
    }
    }

    chapterIndex = save.chapterIndex;
    campusTourEnabled = save.campusTourEnabled;
    campusTourPingMet = save.campusTourPingMet;
    currentMapFolder = save.mapFolder;
    playerCol = save.playerCol;
    playerRow = save.playerRow;
    tutorialCompleted = !inWhiteRoom;
    if (inWhiteRoom) {
      final restoredPractice = save.practiceTopologyJson != null &&
          practiceTopology.loadFromJson(save.practiceTopologyJson!);
      if (restoredPractice) {
        practicePcId = practiceTopology.devices
                .where((d) => d.type == DeviceType.pc)
                .firstOrNull
                ?.id ??
            practicePcId;
        practiceSwitchId = practiceTopology.devices
                .where((d) => d.type == DeviceType.switch2960)
                .firstOrNull
                ?.id ??
            practiceSwitchId;
        practiceServerId = practiceTopology.devices
                .where((d) => d.type == DeviceType.server)
                .firstOrNull
                ?.id ??
            practiceServerId;
        practiceCables = save.practiceCables;
        _practicePduSent = save.practicePduSent;
        _tutorialStep = WhiteRoomStep.values
                .where((s) => s.name == save.whiteRoomStep)
                .firstOrNull ??
            WhiteRoomStep.move;
      } else {
        _restoreWhiteRoomCheckpoint(save.whiteRoomStep);
      }
    }
    if (save.gateWelcomeShown ||
        !inWhiteRoom ||
        save.chapterIndex > 0 ||
        save.earnedBadges.isNotEmpty ||
        save.questPhaseName != ChapterQuestPhase.awaitingAccept.name) {
      gateWelcomeShown = true;
    }
    hasSpareRouter = save.hasSpareRouter;
    straightCables = save.straightCables;
    crossCables = save.crossCables;
    hasConsoleCable = save.hasConsoleCable;
    _shownIntroChapters.addAll(save.shownIntroChapters);
    _encounteredChapters.addAll(save.encounteredChapters);
    _turnInEncounteredChapters.addAll(save.turnInEncounteredChapters);
    for (int i = 0; i < chapterIndex && i < chapters.length; i++) {
      _shownIntroChapters.add(i);
      if (i < CampaignStoryData.campusBadges.length) {
        earnedBadges.add(CampaignStoryData.campusBadges[i].id);
      }
    }
    if (enforceNpcQuestLoop && !isCampaignCompleted) {
      final solved = currentChapterSteps().every((s) => s.completed);
      if (solved ||
          save.questPhaseName == ChapterQuestPhase.readyToTurnIn.name) {
        questPhase = ChapterQuestPhase.readyToTurnIn;
      } else if (save.questPhaseName == ChapterQuestPhase.inProgress.name) {
        questPhase = ChapterQuestPhase.inProgress;
      } else {
        questPhase = ChapterQuestPhase.awaitingAccept;
      }
      if (questPhase != ChapterQuestPhase.awaitingAccept) {
        _shownIntroChapters.add(chapterIndex);
        _encounteredChapters.add(chapterIndex);
      }
    }
  }

  String completeSideQuest(SideQuestSpec quest) {
    final bool firstClear = completedSideQuests.add(quest.id);
    straightCables += quest.rewardStraight;
    crossCables += quest.rewardCross;
    if (quest.ghostClueId != null) {
      discoveredGhostClues.add(quest.ghostClueId!);
    }
    if (firstClear) {
      final giverName = FlameSpriteRegistry.infoFor(quest.npcId).displayName;
      ActivityLogService.instance.recordAudit(
        action: 'side_quest_complete',
        actor: NetTraceAppState.instance.nickname,
        target: quest.title,
        details:
            'Completed side quest "${quest.title}" given by $giverName (${quest.rewardLabel}).',
        dedupeWindowMs: 2000,
      );
    }
    notifyListeners();
    return 'REWARD RECEIVED: ${quest.rewardLabel.toUpperCase()}';
  }

  String completeFieldLab(BeginnerFieldLabSpec lab) {
    final bool firstClear = completedFieldLabs.add(lab.id);
    if (firstClear) {
      straightCables += lab.rewardStraight;
      crossCables += lab.rewardCross;
      if (lab.rewardConsole) {
        hasConsoleCable = true;
      }
      ActivityLogService.instance.recordAudit(
        action: 'field_lab_complete',
        actor: NetTraceAppState.instance.nickname,
        target: lab.title,
        details:
            'Completed field lab "${lab.title}" in ${lab.buildingLabel} (${lab.rewardLabel}).',
        dedupeWindowMs: 2000,
      );
    }
    notifyListeners();
    return firstClear
        ? 'LAB REWARD: ${lab.rewardLabel.toUpperCase()}'
        : 'LAB PRACTICE COMPLETE.';
  }

  List<DialoguePage> _localizePlayerPages(
    List<DialoguePage> pages,
    String upperPlayerName,
  ) {
    return pages.map((page) {
      final localizedChoices = page.choices.isEmpty
          ? const <DialogueChoice>[]
          : page.choices
              .map(
                (c) => DialogueChoice(
                  label: c.label,
                  advancesAfter: c.advancesAfter,
                  isQuestion: c.isQuestion,
                  responsePages:
                      _localizePlayerPages(c.responsePages, upperPlayerName),
                ),
              )
              .toList(growable: false);
      final isPlayer =
          page.portraitAsset == 'assets/images/portraits/player.png';
      return DialoguePage(
        speakerName: isPlayer ? upperPlayerName : page.speakerName,
        speakerRole: page.speakerRole,
        portraitAsset: page.portraitAsset,
        text: page.text,
        choices: localizedChoices,
        isQuiz: page.isQuiz,
      );
    }).toList(growable: false);
  }

  List<DialoguePage> _withPlayerBackAndForth(
    List<DialoguePage> pages, {
    required String playerReply,
    DialoguePage? openingPlayerLine,
  }) {
    final nick = NetTraceAppState.instance.nickname.trim().isEmpty
        ? 'BSIT Intern'
        : NetTraceAppState.instance.nickname.trim();
    final upper = nick.toUpperCase();
    return [
      ?openingPlayerLine,
      ..._localizePlayerPages(pages, upper),
      DialoguePage(
        speakerName: upper,
        speakerRole: 'BSIT INTERN',
        portraitAsset: 'assets/images/portraits/player.png',
        text: playerReply,
      ),
    ];
  }

  String _campusPingWhySummary() {
    switch (chapterIndex) {
      case 0:
        return 'Cables join hosts to a switch, IPv4 numbers label each machine, and ping tests the local path.';
      case 1:
        return 'Cisco IOS banners greet admins in global config, and a Default Gateway gives local servers an exit router port.';
      case 2:
        return 'Physical UTP cables carry electrical signals across /26 subnets (62 usable seats) up to Core-R1.';
      case 3:
        return 'Data link troubleshooting checks media pinouts, port shutdown state, and ARP resolution between Ethernet peers.';
      case 4:
        return 'Point-to-point /30 links, static routes, and IPv6 addresses connect multi-router wings across campus.';
      case 5:
        return 'DNS translates hostnames over UDP, while SSH v2 and enable secret protect router console management.';
      case 6:
        return 'Sticky port security locks one MAC per jack, VLANs separate rooms, and 802.1Q trunks tag traffic between switches.';
      case 7:
        return 'Core-R1 routes between VLANs, Rapid PVST+ converges loops fast, and LACP EtherChannel bundles uplinks.';
      case 8:
        return 'IOS DHCPv4 leases /26 addresses, Admin-AP broadcasts WPA2 Wi-Fi, and default static routes point to the ISP edge.';
      case 9:
        return 'Single-area OSPF exchanges campus routes on demand, while ACL 1 and NAT overload share one public WAN IP.';
      case 10:
        return 'Instructor fault tickets revisit Layer 1 cabling, IPv4 subnet masks and gateways, and DNS server pointers.';
      case 11:
        return 'Hardened access ports, disconnected rogue routers, and verified multi-wing pings protect campus availability.';
      default:
        return 'You finished all 12 chapters and restored all six buildings.';
    }
  }

  String _campusPingDirections() {
    if (isCampaignCompleted) {
      return 'Every building across Oroquieta City Campus runs green! Visit any building to explore all 36 rooms.';
    }
    final ch = currentChapter;
    final building = ch.targetZone.displayName;
    final mentor = currentChapterMentorName;
    if (questPhase == ChapterQuestPhase.readyToTurnIn) {
      switch (chapterIndex) {
        case 1:
          return 'You passed the IOS checks. Talk to Kuya Dodong in Computer Lab 1 (1F) to claim your badge.';
        case 3:
          return 'BFPT Layer 1 and 2 faults are fixed! Report to Prof. Liza inside BFPT Cold Entrance (1F).';
        case 5:
          return 'You restored BTLED services. Report to Ma\'am Rowena in the Teaching Lab (1F) for your badge.';
        case 7:
          return 'You passed the Registrar checks. Report to Mr. Vic in the Wiring Closet (1F).';
        case 9:
          return 'OSPF and NAT/PAT checks passed! Report to Ms. Grace inside Admin Accounting Office (2F).';
        case 11:
          return 'All Final Defense checks passed! Report to Prof. Isidro inside Instructor Defense Room (2F).';
        default:
          return 'Your task in $building passed! Step back outside $building and report to $mentor for your next badge.';
      }
    }
    if (questPhase == ChapterQuestPhase.inProgress) {
      return 'Your rack is in ${targetRoomHintForChapter(ch.number)}.';
    }
    switch (chapterIndex) {
      case 0:
        return 'Walk north along the main walkway to the IT Building and meet Engr. Marco outside.';
      case 1:
        return 'Visit Kuya Dodong in Computer Lab 1 (1F) of the BSIT Building.';
      case 2:
        return 'Walk west across the plaza to the BFPT Building and speak with Mang Tonyo outside.';
      case 3:
        return 'Enter the BFPT Building and speak with Prof. Liza inside Cold Entrance (1F).';
      case 4:
        return 'Walk north to the BTLED Building on the upper-right wing and meet Sir Benjie outside.';
      case 5:
        return 'Meet Ma\'am Rowena in the BTLED Teaching Lab (1F).';
      case 6:
        return 'Walk east across the central courtyard to the Registrar Building and speak with Ate Cora outside.';
      case 7:
        return 'Meet Mr. Vic in the Registrar Wiring Closet (1F).';
      case 8:
        return 'Walk south to the Admin Building and meet Dr. Alfonso outside.';
      case 9:
        return 'Enter the Admin Building and go upstairs to Accounting Office (2F) to meet Ms. Grace.';
      case 10:
        return 'Walk southwest to the Instructor Building and speak with Prof. Elena outside.';
      case 11:
        return 'Enter the Instructor Building and climb to the Defense Room (2F) to meet Prof. Isidro.';
      default:
        return 'Head toward $building to meet $mentor.';
    }
  }

  /// Resolves a Pokemon-style RPG interaction when speaking with `npcId`.
  NpcInteractionOutcome interactWithNpc(String npcId) {
    if (inWhiteRoom && npcId == 'ping') {
      return NpcInteractionOutcome(dialoguePages: dialogueForNpc('ping'));
    }

    if (enforceNpcQuestLoop &&
        !isCampaignCompleted &&
        isQuestGiverForCurrentChapter(npcId)) {
      final ch = currentChapter;
      if (questPhase == ChapterQuestPhase.awaitingAccept) {
        questPhase = ChapterQuestPhase.inProgress;
        _shownIntroChapters.add(chapterIndex);
        notifyListeners();
        return NpcInteractionOutcome(
          dialoguePages: _withPlayerBackAndForth(
            ch.introDialogue,
            playerReply:
                'Count on me! Stepping inside ${ch.targetZone.displayName} now to fix ${ch.title}.',
          ),
          rewardBanner: 'MISSION ACCEPTED: CH ${ch.number} · ${ch.title}',
        );
      }

      if (questPhase == ChapterQuestPhase.inProgress) {
        final checks = currentChapterSteps();
        if (checks.every((s) => s.completed)) {
          questPhase = ChapterQuestPhase.readyToTurnIn;
        } else {
          final nextStep = checks.firstWhere((s) => !s.completed);
          final info = FlameSpriteRegistry.infoFor(npcId);
          return NpcInteractionOutcome(
            dialoguePages: [
              DialoguePage(
                speakerName: info.displayName.toUpperCase(),
                speakerRole: 'MISSION ${ch.number}/${chapters.length} IN PROGRESS',
                portraitAsset: info.portraitAsset,
                text:
                    'Still working on ${ch.title}? Next step: ${nextStep.description}',
              ),
            ],
          );
        }
      }

      if (questPhase == ChapterQuestPhase.readyToTurnIn) {
        final nick = NetTraceAppState.instance.nickname.trim().isEmpty
            ? 'BSIT Intern'
            : NetTraceAppState.instance.nickname.trim();
        final finishedDialogue = _withPlayerBackAndForth(
          ch.completionDialogue,
          openingPlayerLine: DialoguePage(
            speakerName: nick.toUpperCase(),
            speakerRole: 'BSIT INTERN',
            portraitAsset: 'assets/images/portraits/player.png',
            text:
                '${ch.title} is verified and online!',
          ),
          playerReply: isCampaignCompleted || chapterIndex == chapters.length - 1
              ? 'Glad the whole Oroquieta City campus is online!'
              : 'Thanks! Moving to the next building now.',
        );
        final badge = _turnInCurrentChapter();
        return NpcInteractionOutcome(
          dialoguePages: finishedDialogue,
          rewardBanner: badge != null
              ? 'BADGE EARNED: ${badge.name.toUpperCase()}'
              : 'MISSION COMPLETE!',
          earnedBadge: badge,
          celebrateNpc: true,
          playChapterTransition: true,
        );
      }
    }

    final sq = sideQuestForNpc(npcId);
    if (sq != null) {
      return NpcInteractionOutcome(
        dialoguePages: sq.introPages,
        sideQuestToOffer: sq,
      );
    }

    final firstCampusTourVisit =
        currentMapFolder == 'campus' &&
        npcId == 'ping' &&
        campusTourStop == CampusTourStop.ping;
    final beforeClues = discoveredGhostClues.length;
    final pages = dialogueForNpc(npcId);
    if (firstCampusTourVisit) {
      campusTourPingMet = true;
      notifyListeners();
      final page = pages.first;
      return NpcInteractionOutcome(
        dialoguePages: [
          DialoguePage(
            speakerName: page.speakerName,
            speakerRole: 'CAMPUS TOUR · PING',
            portraitAsset: page.portraitAsset,
            text:
                'Meow! I am Ping, your campus guide. Oroquieta has the BSIT, BFPT, BTLED, Registrar, Admin, and Instructor buildings. Want me to tour you around all 6 buildings and show you every HUD button on screen?',
            choices: [
              const DialogueChoice(
                label: startCampusTourChoice,
                isQuestion: false,
                advancesAfter: true,
              ),
              const DialogueChoice(
                label: 'Maybe later, I will explore first.',
                isQuestion: false,
                advancesAfter: true,
              ),
            ],
          ),
        ],
      );
    }
    final afterClues = discoveredGhostClues.length;
    return NpcInteractionOutcome(
      dialoguePages: pages,
      rewardBanner: afterClues > beforeClues
          ? 'GHOST CLUE LOGGED ($afterClues/5)'
          : null,
    );
  }

  // -------------------------------------------------------------------------
  // Dialogue Lookup for All 24 Official `cast_manifest.json` Characters & 36 Rooms
  // -------------------------------------------------------------------------
  ChapterStoryBriefing get currentBriefing =>
      CampaignStoryData.briefingForChapter(currentChapter.number);

  List<DialoguePage> dialogueForNpc(String npcId) {
    final info = FlameSpriteRegistry.infoFor(npcId);

    // 1. White Room Tutorial Guide or Outdoor Campus Guide (Ping)
    if (inWhiteRoom && npcId == 'ping') {
      if (tutorialStep == WhiteRoomStep.meet) {
        _tutorialStep = WhiteRoomStep.supplies;
        notifyListeners();
      }
      return CampaignStoryData.whiteRoomPingDialogue(tutorialStep);
    }

    if (currentMapFolder == 'campus' && npcId == 'ping') {
      final directions = _campusPingDirections();
      final steps = currentChapterSteps();
      final pending = steps.where((s) => !s.completed).toList();
      final progress = pending.isEmpty
          ? 'All rack checks passed. Report to $currentChapterMentorName.'
          : '${steps.length - pending.length} of ${steps.length} rack checks passed. The Field Guide lists the requirements.';
      return [
        DialoguePage(
          speakerName: 'PING (CAMPUS CAT)',
          speakerRole: 'CAMPUS GUIDE · ASK ME ANYTHING',
          portraitAsset: 'assets/images/portraits/ping.png',
          text:
              'Meow! Need a paw around Oroquieta Campus? Pick what you want to ask.',
          choices: [
            DialogueChoice(
              label: 'Where should I go next?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PING (CAMPUS CAT)',
                  speakerRole: 'WHERE TO GO NEXT',
                  portraitAsset: 'assets/images/portraits/ping.png',
                  text: directions,
                ),
              ],
            ),
            if (!isCampaignCompleted) ...[
              DialogueChoice(
                label: 'What does this chapter teach?',
                isQuestion: true,
                advancesAfter: false,
                responsePages: [
                  DialoguePage(
                    speakerName: 'PING (CAMPUS CAT)',
                    speakerRole: 'WHY THIS MATTERS · CH.${currentChapter.number}',
                    portraitAsset: 'assets/images/portraits/ping.png',
                    text: _campusPingWhySummary(),
                  ),
                  DialoguePage(
                    speakerName: 'PING (CAMPUS CAT)',
                    speakerRole: 'CAMPUS PA · ${currentBriefing.stakesLabel.toUpperCase()}',
                    portraitAsset: 'assets/images/portraits/ping.png',
                    text: currentBriefing.broadcastLine,
                  ),
                  DialoguePage(
                    speakerName: 'KENJI TANAKA',
                    speakerRole: 'STUDENT TECH · FAULT REPORT',
                    portraitAsset: 'assets/images/portraits/kenji.png',
                    text: currentBriefing.faultSummary,
                  ),
                ],
              ),
              DialogueChoice(
                label: 'Check my rack progress.',
                isQuestion: true,
                advancesAfter: false,
                responsePages: [
                  DialoguePage(
                    speakerName: 'PING (CAMPUS CAT)',
                    speakerRole: 'CH.${currentChapter.number} RACK PROGRESS',
                    portraitAsset: 'assets/images/portraits/ping.png',
                    text: progress,
                  ),
                ],
              ),
            ],
            const DialogueChoice(
              label: 'Thanks, Ping! Heading out now.',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
      ];
    }

    // 2. Campus Main Gate Welcome (Kuya Gil)
    if (currentMapFolder == 'campus' && npcId == 'gil') {
      gateWelcomeShown = true;
      notifyListeners();
      return CampaignStoryData.buildMainGateGilDialogue(
        NetTraceAppState.instance.nickname,
      );
    }

    // 2b. Locked campus building guards warn player the building is off-limits
    if (currentMapFolder == 'campus' &&
        enforceNpcQuestLoop &&
        !isCampaignCompleted) {
      final guardZone = _zoneForOutdoorGuard(npcId);
      if (guardZone != null &&
          guardZone != currentChapter.targetZone &&
          !isZoneUnlockedForEntry(guardZone)) {
        return _buildOffLimitsPages(npcId, guardZone);
      }
    }

    // 3. Specific Room Story & Lesson Dialogue (only when speaking to that room's mentor)
    final roomSlug = currentMapFolder.replaceFirst('rooms/', '');
    final roomEntry = CampaignStoryData.roomStoryMap[roomSlug];
    if (currentMapFolder != 'campus' &&
        roomEntry != null &&
        roomEntry.dialoguePages.isNotEmpty &&
        roomEntry.dialoguePages.first.portraitAsset.endsWith('/$npcId.png')) {
      return roomLessonDialoguePages(roomSlug);
    }

    if (!isCampaignCompleted) {
      final ch = currentChapter;
      if (npcId == ch.targetNpcId) {
        return ch.introDialogue;
      }
    }

    switch (npcId) {
      case 'ping':
        return [
          DialoguePage(
            speakerName: 'PING (CAMPUS CAT)',
            speakerRole: 'SCANNER COLLAR · ${currentBriefing.stakesLabel.toUpperCase()}',
            portraitAsset: 'assets/images/portraits/ping.png',
            text: 'Mrrrow! ${currentObjectiveBannerLabel()}.',
          ),
        ];
      case 'kenji':
        final repaired =
            questPhase == ChapterQuestPhase.readyToTurnIn || isCampaignCompleted;
        return [
          DialoguePage(
            speakerName: 'KENJI TANAKA',
            speakerRole: repaired
                ? 'RIVAL TECH · TRACE VERIFIED'
                : 'RIVAL TECH · RACK INSPECTION',
            portraitAsset: 'assets/images/portraits/kenji.png',
            text: repaired
                ? 'Your rack passed the checks. Save the logs so we can compare them with the other buildings.'
                : 'I came to check the rack after I saw my ID on the alert. ${currentBriefing.faultSummary} Save the log before you change anything.',
            choices: [
              DialogueChoice(
                label: 'What were you checking on the rack?',
                isQuestion: true,
                advancesAfter: false,
                responsePages: [
                  DialoguePage(
                    speakerName: 'KENJI TANAKA',
                    speakerRole: 'RIVAL TECH · CLUE NOTE',
                    portraitAsset: 'assets/images/portraits/kenji.png',
                    text: 'I traced the dead links across the switch logs. Check the rack ports yourself.',
                  ),
                ],
              ),
              const DialogueChoice(
                label: 'Watch me fix it, Kenji.',
                isQuestion: false,
                advancesAfter: true,
              ),
            ],
          ),
        ];
      case 'marco':
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text: chapterIndex >= 1
                ? 'IT Building core LAN is stable! Check your Field Guide for the next campus department.'
                : 'Check the BSIT Server Room rack and power on BSIT-Server to bring IT Building online.',
          ),
        ];
      case 'bea':
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text:
                'Welcome to the BSIT Help Desk! Grab spare patch cords from the supply cabinets in the Server Room or Lab 1 whenever your Field Kit runs low.',
          ),
        ];
      case 'dodong':
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text: chapterIndex >= 2
                ? 'You verified the BSIT-SW1 banner and the Core-R1 gateway.'
                : 'Walk up to any PC desk in Lab 1 or configure BSIT-SW1 banner motd and Core-R1 Gi0/0 in Chapter 2.',
          ),
        ];
      case 'cora':
      case 'vic':
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text: chapterIndex >= 8
                ? 'Registrar VLANs, sticky port security, Rapid PVST+, and LACP EtherChannel keep queues moving!'
                : 'In Chapters 7 and 8, the Registrar covers VLAN trunks, Rapid PVST+, and EtherChannel.',
          ),
        ];
      case 'liza':
      case 'tonyo':
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text: chapterIndex >= 4
                ? 'Both BFPT-PC1 and BFPT-Sensor pass Layer 1 and Layer 2 checks without fault!'
                : 'Use the BFPT rack in Chapters 3 and 4 to replace the soaked uplink and fix the sensor links.',
          ),
        ];
      case 'elena':
      case 'marissa':
      case 'isidro':
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text: isCampaignCompleted
                ? 'All three fault tickets, Rogue-Rig containment, and campus defense checks passed!'
                : 'Chapters 11 and 12 take you through Case Labs A to C, Security Ops, and the Defense Room.',
          ),
        ];
      case 'benjie':
      case 'rowena':
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text: chapterIndex >= 6
                ? 'You restored dual-stack routing, DNS, and SSH v2 in BTLED.'
                : 'In Chapters 5 and 6, install the spare 2911 in the BTLED Router Workshop and check routing, DNS, and SSH.',
          ),
        ];
      case 'alfonso':
      case 'grace':
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text: chapterIndex >= 10
                ? 'DHCPv4, WPA2 Wi-Fi, OSPF Area 0, and NAT/PAT overload connect Admin out to the ISP edge!'
                : 'Chapters 9 and 10 cover DHCPv4, wireless LANs, OSPF Area 0, ACLs, and NAT/PAT in Admin.',
          ),
        ];
      default:
        final homeFolder = npcHomeFolder[info.id] ?? currentMapFolder;
        final studentZoneOnline = homeFolder == 'campus'
            ? (chapterIndex >= 1 || isCampaignCompleted)
            : isZoneRepaired(zoneForFolder(homeFolder));
        final studentPages = CampaignStoryData.buildStudentDialogue(
          info.id,
          isOnline: isCampaignCompleted || studentZoneOnline,
        );
        if (studentPages != null) {
          return _localizePlayerPages(
            studentPages,
            NetTraceAppState.instance.nickname.trim().isEmpty
                ? 'BSIT INTERN'
                : NetTraceAppState.instance.nickname.trim().toUpperCase(),
          );
        }
        return [
          DialoguePage(
            speakerName: info.displayName.toUpperCase(),
            speakerRole: info.role.toUpperCase(),
            portraitAsset: info.portraitAsset,
            text: isCampaignCompleted
                ? 'All campus buildings here in Oroquieta City are back online. Great work out there!'
                : 'Keep following your Field Guide checklist to bring all campus departments back online.',
          ),
        ];
    }
  }

  // -------------------------------------------------------------------------
  // Campaign chapters for Networking 1 and 2.
  // -------------------------------------------------------------------------
  static const List<ChapterSpec> chapters = [
    // CHAPTER 1: DAY 1 · IT BUILDING (PART 1)
    ChapterSpec(
      number: 1,
      courseTag: 'CH. 1 · NETWORK TOPOLOGIES AND LAN IPV4',
      title: 'FIRST LIGHT IN BSIT',
      targetZone: CampusZoneId.bsitBuilding,
      targetNpcId: 'marco',
      shortObjective:
          'Restore local service between BSIT-LabPC and BSIT-Server at 192.168.10.2.',
      conceptSummary:
          'Star networks link PCs and Servers to a Switch with Straight-Through cables. Devices in 192.168.10.0/24 talk directly and verify reachability with ping.',
      introDialogue: [
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'BSIT BUILDING · CH. 1 · INITIAL REPORT',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Enrollment opens at eight. The BSIT network is down, and Kenji’s ID appears in the switch log. Start at the Help Desk so we can trace the outage.',
          choices: [
            DialogueChoice(
              label: 'Wait, who is Kenji?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Tell me about Kenji and the switch log.',
                ),
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'BSIT BUILDING · SWITCH LOG',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      'Kenji is a student technician. We found a cable fault in Lab 1 and an unknown device on Fa0/8. Compare the two records as you check the rooms.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'What is my exact job in BSIT?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Tell me straight: what do I do first?',
                ),
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'YOUR MISSION · 3 LEADS + 1 RACK',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      'Check 3 leads inside BSIT: Ate Bea (Help Desk), Kuya Dodong (Lab 1), and Nathan (Server Room). Each clue unlocks the Server Rack so you can wire BSIT-Server back online.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'On it! Checking Help Desk first.',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'LEAD 1/3 · HELP DESK LOBBY',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Step inside BSIT and talk to Ate Bea at the Help Desk first. Ping is watching the trace with you!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'BSIT ONLINE · LEAD CLEARED',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'BSIT-Server just answered on 192.168.10.2! Here is your First Light Badge—and look at the log: someone wiped our Default Gateway from the 2nd floor!',
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'NEXT · CHAPTER 2 · 2F MODEL ROOM',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Head upstairs to the Model Room right now. If NULL-0 stripped our gateway, BSIT still cannot reach the other campus wings!',
        ),
      ],
    ),

    // CHAPTER 2: DAY 1 · IT BUILDING (PART 2)
    ChapterSpec(
      number: 2,
      courseTag: 'CH. 2 · OSI, TCP/IP AND CISCO IOS CONFIGURATION',
      title: 'IOS BASIC CONFIGURATION',
      targetZone: CampusZoneId.bsitBuilding,
      targetNpcId: 'dodong',
      shortObjective:
          'Set BSIT-SW1 security banner, enable Core-R1 Gi0/0 (192.168.10.1), and ping the gateway.',
      conceptSummary:
          'Routers strip Layer 2 frames and forward IP packets across building boundaries. Cisco IOS config sets login warnings (banner motd) and activates gateways (no shutdown).',
      introDialogue: [
        DialoguePage(
          speakerName: 'KUYA DODONG REYES',
          speakerRole: 'IT BUILDING · CH.2 · THE HIJACKED EXIT',
          portraitAsset: 'assets/images/portraits/dodong.png',
          text:
              'Good news: BSIT-Server pings inside this room! Bad news: someone shut down our Core-R1 exit door (`Gi0/0`) and wiped the switch warning banner so nobody notices.',
          choices: [
            DialogueChoice(
              label: 'Why can\'t the server reach other buildings yet?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Why is the server trapped inside BSIT?',
                ),
                DialoguePage(
                  speakerName: 'KUYA DODONG REYES',
                  speakerRole: 'DEFAULT GATEWAY EXPLAINED',
                  portraitAsset: 'assets/images/portraits/dodong.png',
                  text:
                      'Think of `Core-R1` (`192.168.10.1`) as the front door out of BSIT. Without an active Default Gateway, packets hit the wall and bounce back.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Where are the 3 leads upstairs?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Which rooms upstairs hold the clues?',
                ),
                DialoguePage(
                  speakerName: 'KUYA DODONG REYES',
                  speakerRole: 'UPSTAIRS INVESTIGATION',
                  portraitAsset: 'assets/images/portraits/dodong.png',
                  text:
                      'Start in the 2F Model Room (how packets wrap across layers), then Console Room (IOS commands), then NOC Office (gateway trace). Then meet me at the Console Rack!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Heading upstairs to 2F Model Room!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'KUYA DODONG REYES',
          speakerRole: 'LEAD 1/3 · MODEL ROOM (2F)',
          portraitAsset: 'assets/images/portraits/dodong.png',
          text:
              'Take the stairs to the 2F Model Room and check in with Lance. Let\'s trace how NULL-0 slipped past our switch.',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'KUYA DODONG REYES',
          speakerRole: 'IT BUILDING ONLINE · ACT I CLEAR',
          portraitAsset: 'assets/images/portraits/dodong.png',
          text:
              'Boom! Core-R1 is wide awake, the banner is locked, and BSIT can talk to the whole campus! Wait—hear that siren across the plaza? BFPT Cold Storage is flashing red!',
        ),
      ],
    ),

    // CHAPTER 3: DAY 2 · BFPT BUILDING (PART 1)
    ChapterSpec(
      number: 3,
      courseTag: 'CH. 3 · PHYSICAL LAYER, MEDIA AND UTP CABLING',
      title: 'COLD CHAIN UPLINK',
      targetZone: CampusZoneId.bfptBuilding,
      targetNpcId: 'tonyo',
      shortObjective:
          'Replace soaked BFPT uplink cable, configure Core-R1 Gi0/2 (/26), and reach 192.168.30.1.',
      conceptSummary:
          'Layer 1 copper UTP attenuates or shorts when waterlogged. A /26 mask (255.255.255.192) allocates 64 addresses (62 usable hosts) per subnet.',
      introDialogue: [
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'BFPT BUILDING · CH.3 · COLD-CHAIN ALARM',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Freezer alarms just blew! Someone swapped our riser cable for a wet, unshielded patch and broke the /26 mask so chiller sensors cannot reach the monitor.',
          choices: [
            DialogueChoice(
              label: 'Was this the storm or NULL-0?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Did storm water soak that cable, or did someone swap it?',
                ),
                DialoguePage(
                  speakerName: 'MANG TONYO',
                  speakerRole: 'ACT II · COLD-CHAIN SABOTAGE',
                  portraitAsset: 'assets/images/portraits/tonyo.png',
                  text:
                      'Water soaked the trench, sure, but the rack mask changed to /24 five minutes ago. NULL-0 used the rain as cover!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Which 3 rooms hold the clues?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Where do I inspect first inside BFPT?',
                ),
                DialoguePage(
                  speakerName: 'MANG TONYO',
                  speakerRole: 'BFPT INVESTIGATION',
                  portraitAsset: 'assets/images/portraits/tonyo.png',
                  text:
                      'Visit Prof. Liza at Cold Storage Entrance (Lead 1/3), Packaging Lab (Lead 2/3), and Processing Floor (Lead 3/3). Then meet me at the Repair Workshop rack!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Checking Cold Storage Entrance!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'LEAD 1/3 · COLD STORAGE ENTRANCE',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Hurry inside BFPT and check in with Prof. Liza at Cold Storage Entrance before those samples warm up!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'BFPT UPLINK ONLINE · NEXT LEAD',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Main riser lights are bright green! Wait—Prof. Liza just radioed from upstairs: the freezer sensor itself is still dead and a switch port was shut down!',
        ),
      ],
    ),

    // CHAPTER 4: DAY 2 · BFPT BUILDING (PART 2)
    ChapterSpec(
      number: 4,
      courseTag: 'CH. 4 · ETHERNET, ARP AND L1/L2 TROUBLESHOOTING',
      title: 'SENSOR LINK RECOVERY',
      targetZone: CampusZoneId.bfptBuilding,
      targetNpcId: 'liza',
      shortObjective:
          'Restore BFPT-Sensor connectivity within its LAN and across the campus network.',
      conceptSummary:
          'Layer 1/2 troubleshooting verifies straight-through vs. cross-over cable pinouts, administratively enabled interfaces (no shutdown), MAC learning, and ARP resolution.',
      introDialogue: [
        DialoguePage(
          speakerName: 'PROF. LIZA MENDOZA',
          speakerRole: 'BFPT BUILDING · CH.4 · SENSOR SABOTAGE',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'The freezer sensor cable is loose, the switch reports collisions, and someone shut down Fa0/2 during the outage.',
          choices: [
            DialogueChoice(
              label: 'Did Ping catch NULL-0\'s trace here?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Did Ping pick up MAC 000c.2999.bad1 on this switch?',
                ),
                DialoguePage(
                  speakerName: 'PROF. LIZA MENDOZA',
                  speakerRole: 'ARP & MAC TRACE',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'Yes! That spoofed MAC flashed on the port seconds before it went admin-down. Check the MAC/ARP logs upstairs so we can prove it.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Where are the 3 BFPT clues?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Which rooms should I sweep next?',
                ),
                DialoguePage(
                  speakerName: 'PROF. LIZA MENDOZA',
                  speakerRole: 'SENSOR RECOVERY LEADS',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'Check Sensor Control Room (2F), Repair Workshop, and Quality Control Lab. Once all 3 leads clear, restore the BFPT Rack!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Checking Sensor Control Room!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'PROF. LIZA MENDOZA',
          speakerRole: 'LEAD 1/3 · SENSOR CONTROL ROOM (2F)',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Head up to Sensor Control Room (2F) and talk to Jessa. Bring those chillers back online!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'PROF. LIZA MENDOZA',
          speakerRole: 'BFPT WING ONLINE · NEXT ALERT',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Chillers stabilized at 3.8 C! You earned the Data Link Guardian Badge. Now head north to BTLED—Sir Benjie reports a burnt roof router and a fake IP server!',
        ),
      ],
    ),

    // CHAPTER 5: DAY 3 · BTLED BUILDING (PART 1)
    ChapterSpec(
      number: 5,
      courseTag: 'CH. 5 · NUMBER SYSTEMS, ROUTING AND IPV6',
      title: 'BTLED DUAL-STACK ROUTER',
      targetZone: CampusZoneId.btledBuilding,
      targetNpcId: 'benjie',
      shortObjective:
          'Mount BTLED-R2, configure /30 + static routes, enable IPv6, and ping 192.168.10.2.',
      conceptSummary:
          'Subnetting creates efficient /30 point-to-point router links (10.0.0.1 & 10.0.0.2). Routers forward off-subnet packets using static routes, and IPv6 unicast-routing enables 128-bit prefixes like 2001:db8:40::/64.',
      introDialogue: [
        DialoguePage(
          speakerName: 'SIR BENJIE ALCANTARA',
          speakerRole: 'BTLED BUILDING · CH.5 · CUT ROOF LINK',
          portraitAsset: 'assets/images/portraits/benjie.png',
          text:
              'Smell that burnt copper? A power surge fried BTLED\'s router and cut our roof link! Worse, someone put a `.3` broadcast IP on our `/30` trunk so static routes drop.',
          choices: [
            DialogueChoice(
              label: 'Ask about Kenji’s badge record.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Did Kenji configure this `/30` link?',
                ),
                DialoguePage(
                  speakerName: 'SIR BENJIE ALCANTARA',
                  speakerRole: 'BTLED BUILDING · ACCESS LOG',
                  portraitAsset: 'assets/images/portraits/benjie.png',
                  text:
                      'The workshop log shows Kenji’s badge, and Kuya Gil logged him at the Registrar at the same time. Save both records so we can trace the change to a device.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Which 3 rooms hold the BTLED leads?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Where do I inspect inside BTLED?',
                ),
                DialoguePage(
                  speakerName: 'SIR BENJIE ALCANTARA',
                  speakerRole: 'BTLED INVESTIGATION',
                  portraitAsset: 'assets/images/portraits/benjie.png',
                  text:
                      'Check Math Lab (binary & `/30`), Teaching Lab (static routes), and Router Workshop (IPv6). Then wire the spare BTLED-R2 router!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Checking Math Lab!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'SIR BENJIE ALCANTARA',
          speakerRole: 'LEAD 1/3 · MATH LAB (1F)',
          portraitAsset: 'assets/images/portraits/benjie.png',
          text:
              'Head into Math Lab (1F) and talk to Jay first. Bring BTLED-R2 back online!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'SIR BENJIE ALCANTARA',
          speakerRole: 'BTLED ROUTING ONLINE · NEXT LEAD',
          portraitAsset: 'assets/images/portraits/benjie.png',
          text:
              'BTLED-R2 is roaring! Next up: students still cannot open `enroll.oroquieta.edu.ph`, and someone left unencrypted Telnet wide open!',
        ),
      ],
    ),

    // CHAPTER 6: DAY 3 · BTLED BUILDING (PART 2 — ACT I FINALE)
    ChapterSpec(
      number: 6,
      courseTag: 'CH. 6 · TRANSPORT, APPLICATIONS AND SECURITY',
      title: 'SECURED APPLICATION SERVICES',
      targetZone: CampusZoneId.btledBuilding,
      targetNpcId: 'rowena',
      shortObjective:
          'Turn on BSIT-Server DNS, enable SSH v2 + enable secret on BTLED-R2, and resolve enroll.oroquieta.edu.ph.',
      conceptSummary:
          'Transport layer protocols carry application traffic: UDP serves fast DNS name lookups, while TCP and SSH v2 protect remote router administration paired with strong enable secret hashing.',
      introDialogue: [
        DialoguePage(
          speakerName: 'MA\'AM ROWENA CASTRO',
          speakerRole: 'BTLED BUILDING · CH.6 · DNS & LOCKOUT',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'NULL-0 just poisoned DNS so `enroll.oroquieta.edu.ph` points to a fake server (`192.168.99.254`), AND left Telnet open so anyone can spy on router passwords!',
          choices: [
            DialogueChoice(
              label: 'How do we stop the DNS spoof and lock logins?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'What fixes both the fake portal and the open login?',
                ),
                DialoguePage(
                  speakerName: 'MA\'AM ROWENA CASTRO',
                  speakerRole: 'DNS + SSH V2',
                  portraitAsset: 'assets/images/portraits/rowena.png',
                  text:
                      'Turn DNS back on at `BSIT-Server` (`192.168.10.2`), hash the router secret, and lock remote lines to encrypted SSH v2.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Where are the 3 BTLED security leads?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Which 3 rooms should I check?',
                ),
                DialoguePage(
                  speakerName: 'MA\'AM ROWENA CASTRO',
                  speakerRole: 'SERVICES INVESTIGATION',
                  portraitAsset: 'assets/images/portraits/rowena.png',
                  text:
                      'Check Transport Room (2F), Services Lab, and Security Lab. Then lock down the Services Lab Rack!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Heading to Transport Room!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'MA\'AM ROWENA CASTRO',
          speakerRole: 'LEAD 1/3 · TRANSPORT ROOM (2F)',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Run up to Transport Room (2F) and talk to Ma\'am Aileen. Let\'s reclaim the enrollment portal!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'MA\'AM ROWENA CASTRO',
          speakerRole: 'BTLED SECURED · REGISTRAR ALERT',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'You restored DNS and secured SSH v2. Students are lining up at the Registrar before enrollment opens, and their kiosks have lost their network access.',
        ),
      ],
    ),

    // CHAPTER 7: DAY 4 · REGISTRAR BUILDING (PART 1)
    ChapterSpec(
      number: 7,
      courseTag: 'CH. 7 · PORT SECURITY, VLANS AND 802.1Q TRUNKS',
      title: 'REGISTRAR VLAN & PORT GUARD',
      targetZone: CampusZoneId.registrar,
      targetNpcId: 'cora',
      shortObjective:
          'Lock Reg-SW1 Fa0/1 port security, isolate VLAN 10/20, and build 802.1Q trunk to BSIT-SW1.',
      conceptSummary:
          'Sticky port security binds one trusted MAC address per switch jack. VLANs split Reg-Kiosk (VLAN 10) away from Registrar-PC (VLAN 20), and 802.1Q trunks carry tagged frames across switches.',
      introDialogue: [
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'REGISTRAR · CH.7 · FROZEN GRADE VAULT',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Enrollment queues are out the door! Someone plugged a rogue laptop into the lobby jack and bridged student kiosks right next to private staff grade PCs.',
          choices: [
            DialogueChoice(
              label: 'How do we wall off student kiosks from grades?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'How can one switch separate public kiosks and staff grades?',
                ),
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'VLANS & PORT GUARD',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'Put kiosks in VLAN 10 and staff in VLAN 20, then lock each wall jack to one trusted MAC with sticky Port Security.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Which 3 rooms hold the Registrar leads?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Where do I inspect first inside Registrar?',
                ),
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'REGISTRAR LEADS',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'Talk to Lito in Records Room, Mr. Vic in Wiring Closet, and Jasmine at Front Counter. Then secure the Wiring Closet Rack!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Checking Records Room!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'LEAD 1/3 · RECORDS ROOM',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Step inside Registrar and talk to Lito in the Records Room first. Keep those grade records sealed!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'VLANS SEALED · NEXT LEAD',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Port guard locked! Now Mr. Vic needs help bridging Staff VLAN 20 to BSIT without triggering a switch loop.',
        ),
      ],
    ),

    // CHAPTER 8: DAY 4 · REGISTRAR BUILDING (PART 2)
    ChapterSpec(
      number: 8,
      courseTag: 'CH. 8 · INTER-VLAN ROUTING, RAPID PVST+ AND ETHERCHANNEL',
      title: 'REGISTRAR CORE REDUNDANCY',
      targetZone: CampusZoneId.registrar,
      targetNpcId: 'vic',
      shortObjective:
          'Configure Core-R1 Gi0/1, Rapid PVST+, LACP EtherChannel, and connect Registrar-PC.',
      conceptSummary:
          'Inter-VLAN routing bridges VLAN 20 Registrar hosts across Core-R1 to BSIT services. Rapid PVST+ eliminates Layer 2 loops fast, while LACP EtherChannel bundles uplinks with channel-group 1 mode active.',
      introDialogue: [
        DialoguePage(
          speakerName: 'MR. VIC MENDOZA',
          speakerRole: 'REGISTRAR · CH.8 · CORE LOOP TRAP',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'Our VLAN walls worked, yet Staff VLAN 20 still cannot reach BSIT—and someone left two unbundled uplinks ready to spin into a freeze loop!',
          choices: [
            DialogueChoice(
              label: 'How do we bundle uplinks without a loop?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Why do twin cables freeze a switch, and how do we fix them?',
                ),
                DialoguePage(
                  speakerName: 'MR. VIC MENDOZA',
                  speakerRole: 'RAPID PVST+ & LACP',
                  portraitAsset: 'assets/images/portraits/vic.png',
                  text:
                      'Two plain links spin broadcasts forever. Rapid PVST+ blocks loops fast, and LACP EtherChannel bonds both links into one super-pipe.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Where are the 3 redundancy leads?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Which 3 rooms do I check upstairs?',
                ),
                DialoguePage(
                  speakerName: 'MR. VIC MENDOZA',
                  speakerRole: 'REGISTRAR CORE LEADS',
                  portraitAsset: 'assets/images/portraits/vic.png',
                  text:
                      'Inspect Registrar Server Room (2F), Archive Room, and Enrollment Hall, then configure the Server Room Rack!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Heading to Registrar Server Room!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'MR. VIC MENDOZA',
          speakerRole: 'LEAD 1/3 · SERVER ROOM (2F)',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'Head up to Registrar Server Room (2F) right now. Bring those enrollment counters online!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'MR. VIC MENDOZA',
          speakerRole: 'REGISTRAR ONLINE · ADMIN ALERT',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'Enrollment screens lit up across every counter! Head south to Admin next—Dr. Alfonso spotted a rogue Wi-Fi beacon!',
        ),
      ],
    ),

    // CHAPTER 9: DAY 5 · ADMIN BUILDING (PART 1)
    ChapterSpec(
      number: 9,
      courseTag: 'CH. 9 · DHCPV4, WIRELESS LAN AND STATIC ROUTING',
      title: 'ADMIN WIRELESS & DHCP',
      targetZone: CampusZoneId.adminBuilding,
      targetNpcId: 'alfonso',
      shortObjective:
          'Deploy Core-R1 DHCPv4 BFPT pool, configure Admin-AP WPA2 Wi-Fi, and route Admin-R3 to ISP-R0.',
      conceptSummary:
          'Router IOS DHCPv4 pools lease addresses over DORA without manual typing. Enterprise wireless controllers broadcast WPA2 SSIDs, while static default routes direct branch edge traffic toward the ISP.',
      introDialogue: [
        DialoguePage(
          speakerName: 'DR. ALFONSO SORIANO',
          speakerRole: 'ADMIN · CH.9 · ROGUE WI-FI BEACON',
          portraitAsset: 'assets/images/portraits/alfonso.png',
          text:
              'Look at the scanner: `FREE_OROQUIETA_TEST` is broadcasting inside Admin to trap staff logins while our real DHCP leases drop!',
          choices: [
            DialogueChoice(
              label: 'How do we replace the fake Wi-Fi and fix DHCP?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'How do we lock down Wi-Fi and restore real IPs?',
                ),
                DialoguePage(
                  speakerName: 'DR. ALFONSO SORIANO',
                  speakerRole: 'WPA2 + DHCPV4 + ISP',
                  portraitAsset: 'assets/images/portraits/alfonso.png',
                  text:
                      'Enable WPA2 on `Admin-AP`, launch the Core-R1 DHCPv4 pool, and point Admin-R3 toward the ISP gateway.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Which 3 rooms hold the Admin leads?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Where do I trace the rogue beacon first?',
                ),
                DialoguePage(
                  speakerName: 'DR. ALFONSO SORIANO',
                  speakerRole: 'ADMIN INVESTIGATION',
                  portraitAsset: 'assets/images/portraits/alfonso.png',
                  text:
                      'Check Server Closet (1F), Conference Room, and Mailroom, then secure the Conference Room Rack!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Heading to Server Closet!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'DR. ALFONSO SORIANO',
          speakerRole: 'LEAD 1/3 · SERVER CLOSET (1F)',
          portraitAsset: 'assets/images/portraits/alfonso.png',
          text:
              'Start in the Admin Server Closet (1F). Shut down that rogue beacon before anyone signs in!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'DR. ALFONSO SORIANO',
          speakerRole: 'ADMIN WI-FI SECURED · NEXT LEAD',
          portraitAsset: 'assets/images/portraits/alfonso.png',
          text:
              'WPA2 and ISP edge links are steady! Next, Ms. Grace needs OSPF Area 0 and an ACL firewall so private Admin PCs can browse safely.',
        ),
      ],
    ),

    // CHAPTER 10: DAY 5 · ADMIN BUILDING (PART 2)
    ChapterSpec(
      number: 10,
      courseTag: 'CH. 10 · OSPF AREA 0, ACLS AND NAT/PAT',
      title: 'CAMPUS OSPF & EDGE FIREWALL',
      targetZone: CampusZoneId.adminBuilding,
      targetNpcId: 'grace',
      shortObjective:
          'Link Core-R1 and Admin-R3 via OSPF Area 0, enforce ACL 1, and enable NAT/PAT overload.',
      conceptSummary:
          'Single-area OSPF exchanges campus subnets across point-to-point links in Area 0. Standard ACLs select internal private prefixes for NAT/PAT overload translation onto the ISP WAN interface.',
      introDialogue: [
        DialoguePage(
          speakerName: 'MS. GRACE VILLARUZ',
          speakerRole: 'ADMIN · CH.10 · CORE OSPF & FIREWALL',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'Marco, Cora, and Tonyo just converged on the IT plaza—NULL-0 poisoned our dynamic routes and flipped ACL 1 to block Admin cloud traffic!',
          choices: [
            DialogueChoice(
              label: 'How do OSPF, ACLs, and NAT work together here?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'What order fixes routing, filtering, and internet access?',
                ),
                DialoguePage(
                  speakerName: 'MS. GRACE VILLARUZ',
                  speakerRole: 'OSPF + ACL + NAT',
                  portraitAsset: 'assets/images/portraits/grace.png',
                  text:
                      'Sync OSPF Area 0 between Core-R1 and Admin-R3, match internal subnets in ACL 1, and turn on NAT/PAT overload.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Which 3 rooms hold the firewall clues?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Where do I inspect upstairs?',
                ),
                DialoguePage(
                  speakerName: 'MS. GRACE VILLARUZ',
                  speakerRole: 'ADMIN EDGE LEADS',
                  portraitAsset: 'assets/images/portraits/grace.png',
                  text:
                      'Check Accounting Office (2F), Security Office, and Dr. Reyes\' Office, then configure the Server Closet Rack!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Heading to Accounting Office!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'MS. GRACE VILLARUZ',
          speakerRole: 'LEAD 1/3 · ACCOUNTING OFFICE (2F)',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'Head up to Accounting Office (2F). Once Admin is locked down, all signs point to the Instructor Building!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'MS. GRACE VILLARUZ',
          speakerRole: 'ACT V CLEAR · SOURCE FOUND',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'OSPF converged and NAT passed! Kuya Gil\'s corkboard trace just locked onto the origin of `000c.2999.bad1`: the Instructor Building!',
        ),
      ],
    ),

    // CHAPTER 11: DAY 6 · INSTRUCTOR BUILDING (PART 1 — THREE N1 TICKETS)
    ChapterSpec(
      number: 11,
      courseTag: 'CH. 11 · NETWORKING 1 TROUBLESHOOTING TICKETS',
      title: 'THREE INSTRUCTOR TICKETS',
      targetZone: CampusZoneId.facultyBuilding,
      targetNpcId: 'elena',
      shortObjective:
          'Resolve the three service outages in Case Labs A, B, and C.',
      conceptSummary:
          'Real field tickets combine Layer 1 media mismatches (Cross-Over on PC-to-Switch), Layer 3 subnet masks/gateways (255.255.255.252 / wrong gateway), and Application Layer DNS server typos.',
      introDialogue: [
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'INSTRUCTOR · CH.11 · THE DECOY TRAPS',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'Every trace points inside this wing! NULL-0 rigged three layered decoy faults across Case Labs A, B, and C to stall anyone chasing `000c.2999.bad1`.',
          choices: [
            DialogueChoice(
              label: 'What did NULL-0 break in Case Labs A, B, and C?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Which faults are blocking those three labs?',
                ),
                DialoguePage(
                  speakerName: 'PROF. ELENA CRUZ',
                  speakerRole: '3-LAYER DECOY TRAPS',
                  portraitAsset: 'assets/images/portraits/elena.png',
                  text:
                      'Lab A has a swapped copper cable (Layer 1), Lab B has a wrong subnet mask and gateway (Layer 3), and Lab C has a broken DNS address (Layer 7).',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Which rooms clear the decoy traps?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'In what order do I sweep the labs?',
                ),
                DialoguePage(
                  speakerName: 'PROF. ELENA CRUZ',
                  speakerRole: 'TRIAGE LEADS',
                  portraitAsset: 'assets/images/portraits/elena.png',
                  text:
                      'Clear Case Lab A, Case Lab B, and Case Lab C, then fix the Case Lab B Rack to unlock Security Ops upstairs!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Heading to Case Lab A!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'LEAD 1/3 · CASE LAB A (1F)',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'Step into Case Lab A (1F) first. Clear all 3 traps so Prof. Isidro can open Security Ops!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'DECOYS CLEARED · FINAL SHOWDOWN',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'Three for three! Head upstairs to Design Studio and Security Ops—Prof. Isidro and the whole team are ready to unplug NULL-0!',
        ),
      ],
    ),

    // CHAPTER 12: DAY 6 · INSTRUCTOR BUILDING (PART 2 — FINAL DEFENSE)
    ChapterSpec(
      number: 12,
      courseTag: 'CH. 12 · NETWORK DESIGN AND FINAL DEFENSE',
      title: 'THE FINAL DEFENSE',
      targetZone: CampusZoneId.facultyBuilding,
      targetNpcId: 'isidro',
      shortObjective:
          'Trace the source in Security Operations (2F), secure the access ports, and pass the campus audit.',
      conceptSummary:
          'Resilient campus design locks access ports with sticky port security, isolates unauthorized rogue hardware in Security Ops, and validates end-to-end reachability across all six wings.',
      introDialogue: [
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'INSTRUCTOR · CH. 12 · FINAL DEFENSE',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'The five clues point to Security Operations. Review the network design, then meet Kuya Gil there to check the device and its logs.',
          choices: [
            DialogueChoice(
              label: 'How do we shut down NULL-0 for good?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Give me the plan for the final audit.',
                ),
                DialoguePage(
                  speakerName: 'PROF. ISIDRO NAVARRO',
                  speakerRole: 'FINAL DEFENSE PLAN',
                  portraitAsset: 'assets/images/portraits/isidro.png',
                  text:
                      'Verify the source in Security Operations, secure the switch’s access ports, and show that each wing can reach BSIT-Server.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Where are the final 3 leads upstairs?',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'BSIT INTERN',
                  speakerRole: 'BSIT INTERN',
                  portraitAsset: 'assets/images/portraits/player.png',
                  text: 'Which 3 rooms come before the Core Rack?',
                ),
                DialoguePage(
                  speakerName: 'PROF. ISIDRO NAVARRO',
                  speakerRole: 'FINAL SHOWDOWN LEADS',
                  portraitAsset: 'assets/images/portraits/isidro.png',
                  text:
                      'Sweep Design Studio (2F), Security Operations, and Defense Room, then shut down the Final Rack in Security Operations!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Heading to Design Studio!',
              isQuestion: false,
              advancesAfter: true,
            ),
          ],
        ),
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'LEAD 1/3 · DESIGN STUDIO (2F)',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'Head up to Design Studio (2F) first. Every mentor on campus is backing your trace!',
        ),
      ],
      completionDialogue: [
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'CASE CLOSED · ALL 6 WINGS ONLINE',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'The panel passed your audit. You took Rogue-Rig offline, and every wing can reach BSIT-Server with zero dropped packets.',
        ),
      ],
    ),
  ];
}
