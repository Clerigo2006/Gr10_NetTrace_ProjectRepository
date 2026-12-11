import 'package:flutter/foundation.dart';

class CampaignSaveSlot {
  static const int autoSaveSlotId = 1;

  const CampaignSaveSlot({
    required this.slotId,
    required this.chapterIndex,
    required this.chapterTitle,
    required this.buildingName,
    required this.playerCol,
    required this.playerRow,
    required this.hasSpareRouter,
    required this.straightCables,
    required this.crossCables,
    required this.hasConsoleCable,
    required this.savedAtLabel,
    this.mapFolder = 'campus',
    this.questPhaseName = 'inProgress',
    this.earnedBadges = const <String>{},
    this.completedSideQuests = const <String>{},
    this.completedFieldLabs = const <String>{},
    this.discoveredGhostClues = const <String>{},
    this.visitedLessonRooms = const <String>{},
    this.completedRoomLessons = const <String>{},
    this.whiteRoomStep,
    this.campusTourEnabled = false,
    this.campusTourPingMet = false,
    this.updatedAtMs = 0,
    this.previewImageBase64,
    this.topologyJson,
    this.practiceTopologyJson,
    this.btledRouterId,
    this.bfptSoakedCableReplaced = false,
    this.bfptGatewayPingVerified = false,
    this.btledBurntRouterUnbolted = false,
    this.practiceCables = 0,
    this.practicePduSent = false,
    this.gateWelcomeShown = false,
    this.playerPlacedLinkKeys = const <String>{},
    this.shownIntroChapters = const <int>{},
    this.encounteredChapters = const <int>{},
    this.turnInEncounteredChapters = const <int>{},
  });

  final int slotId;
  final int chapterIndex; // 0..11 active chapter, 12 = completed campaign
  final String chapterTitle;
  final String buildingName;
  final String mapFolder;
  final double playerCol;
  final double playerRow;
  final bool hasSpareRouter;
  final int straightCables;
  final int crossCables;
  final bool hasConsoleCable;
  final String savedAtLabel;
  final String questPhaseName;
  final Set<String> earnedBadges;
  final Set<String> completedSideQuests;
  final Set<String> completedFieldLabs;
  final Set<String> discoveredGhostClues;
  final Set<String> visitedLessonRooms;
  final Set<String> completedRoomLessons;
  final String? whiteRoomStep;
  final bool campusTourEnabled;
  final bool campusTourPingMet;
  final int updatedAtMs;
  final String? previewImageBase64;
  final Map<String, dynamic>? topologyJson;
  final Map<String, dynamic>? practiceTopologyJson;
  final String? btledRouterId;
  final bool bfptSoakedCableReplaced;
  final bool bfptGatewayPingVerified;
  final bool btledBurntRouterUnbolted;
  final int practiceCables;
  final bool practicePduSent;
  final bool gateWelcomeShown;
  final Set<String> playerPlacedLinkKeys;
  final Set<int> shownIntroChapters;
  final Set<int> encounteredChapters;
  final Set<int> turnInEncounteredChapters;

  Map<String, dynamic> toJson() => {
    'slotId': slotId,
    'chapterIndex': chapterIndex,
    'chapterTitle': chapterTitle,
    'buildingName': buildingName,
    'mapFolder': mapFolder,
    'playerCol': playerCol,
    'playerRow': playerRow,
    'hasSpareRouter': hasSpareRouter,
    'straightCables': straightCables,
    'crossCables': crossCables,
    'hasConsoleCable': hasConsoleCable,
    'savedAtLabel': savedAtLabel,
    'questPhaseName': questPhaseName,
    'earnedBadges': earnedBadges.toList(),
    'completedSideQuests': completedSideQuests.toList(),
    'completedFieldLabs': completedFieldLabs.toList(),
    'discoveredGhostClues': discoveredGhostClues.toList(),
    'visitedLessonRooms': visitedLessonRooms.toList(),
    'completedRoomLessons': completedRoomLessons.toList(),
    if (whiteRoomStep != null) 'whiteRoomStep': whiteRoomStep,
    'campusTourEnabled': campusTourEnabled,
    'campusTourPingMet': campusTourPingMet,
    'updatedAtMs': updatedAtMs,
    if (previewImageBase64 != null) 'previewImageBase64': previewImageBase64,
    if (topologyJson != null) 'topologyJson': topologyJson,
    if (practiceTopologyJson != null)
      'practiceTopologyJson': practiceTopologyJson,
    if (btledRouterId != null) 'btledRouterId': btledRouterId,
    'bfptSoakedCableReplaced': bfptSoakedCableReplaced,
    'bfptGatewayPingVerified': bfptGatewayPingVerified,
    'btledBurntRouterUnbolted': btledBurntRouterUnbolted,
    'practiceCables': practiceCables,
    'practicePduSent': practicePduSent,
    'gateWelcomeShown': gateWelcomeShown,
    if (playerPlacedLinkKeys.isNotEmpty)
      'playerPlacedLinkKeys': playerPlacedLinkKeys.toList(),
    if (shownIntroChapters.isNotEmpty)
      'shownIntroChapters': shownIntroChapters.toList(),
    if (encounteredChapters.isNotEmpty)
      'encounteredChapters': encounteredChapters.toList(),
    if (turnInEncounteredChapters.isNotEmpty)
      'turnInEncounteredChapters': turnInEncounteredChapters.toList(),
  };

  factory CampaignSaveSlot.fromJson(Map<String, dynamic> json) {
    Set<String> readSet(String key) {
      final raw = json[key];
      if (raw is Iterable) {
        return raw.map((e) => e.toString()).toSet();
      }
      return <String>{};
    }

    Set<int> readIntSet(String key) {
      final raw = json[key];
      if (raw is Iterable) {
        return raw
            .map((e) => e is num ? e.toInt() : int.tryParse(e.toString()))
            .whereType<int>()
            .toSet();
      }
      return <int>{};
    }

    Map<String, dynamic>? readMap(String key) {
      final raw = json[key];
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
      return null;
    }

    return CampaignSaveSlot(
      slotId: (json['slotId'] as num?)?.toInt() ?? 1,
      chapterIndex: (json['chapterIndex'] as num?)?.toInt() ?? 0,
      chapterTitle:
          json['chapterTitle'] as String? ?? 'CH.1: FIRST LIGHT IN BSIT',
      buildingName: json['buildingName'] as String? ?? 'Main Gate',
      mapFolder: json['mapFolder'] as String? ?? 'campus',
      playerCol: (json['playerCol'] as num?)?.toDouble() ?? 59.5,
      playerRow: (json['playerRow'] as num?)?.toDouble() ?? 94.8,
      hasSpareRouter: json['hasSpareRouter'] as bool? ?? false,
      straightCables: (json['straightCables'] as num?)?.toInt() ?? 0,
      crossCables: (json['crossCables'] as num?)?.toInt() ?? 0,
      hasConsoleCable: json['hasConsoleCable'] as bool? ?? false,
      savedAtLabel: json['savedAtLabel'] as String? ?? '',
      questPhaseName: json['questPhaseName'] as String? ?? 'inProgress',
      earnedBadges: readSet('earnedBadges'),
      completedSideQuests: readSet('completedSideQuests'),
      completedFieldLabs: readSet('completedFieldLabs'),
      discoveredGhostClues: readSet('discoveredGhostClues'),
      visitedLessonRooms: readSet('visitedLessonRooms'),
      completedRoomLessons: readSet('completedRoomLessons'),
      whiteRoomStep: json['whiteRoomStep'] as String?,
      campusTourEnabled: json['campusTourEnabled'] as bool? ?? false,
      campusTourPingMet: json['campusTourPingMet'] as bool? ?? false,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
      previewImageBase64: json['previewImageBase64'] as String?,
      topologyJson: readMap('topologyJson'),
      practiceTopologyJson: readMap('practiceTopologyJson'),
      btledRouterId: json['btledRouterId'] as String?,
      bfptSoakedCableReplaced: json['bfptSoakedCableReplaced'] as bool? ?? false,
      bfptGatewayPingVerified: json['bfptGatewayPingVerified'] as bool? ?? false,
      btledBurntRouterUnbolted:
          json['btledBurntRouterUnbolted'] as bool? ?? false,
      practiceCables: (json['practiceCables'] as num?)?.toInt() ?? 0,
      practicePduSent: json['practicePduSent'] as bool? ?? false,
      gateWelcomeShown: json['gateWelcomeShown'] as bool? ?? false,
      playerPlacedLinkKeys: readSet('playerPlacedLinkKeys'),
      shownIntroChapters: readIntSet('shownIntroChapters'),
      encounteredChapters: readIntSet('encounteredChapters'),
      turnInEncounteredChapters: readIntSet('turnInEncounteredChapters'),
    );
  }
}

class UnlockedLessonNote {
  const UnlockedLessonNote({
    required this.chapterNumber,
    required this.title,
    required this.summary,
  });

  final int chapterNumber;
  final String title;
  final String summary;

  Map<String, dynamic> toJson() => {
    'chapterNumber': chapterNumber,
    'title': title,
    'summary': summary,
  };

  factory UnlockedLessonNote.fromJson(Map<String, dynamic> json) {
    return UnlockedLessonNote(
      chapterNumber: (json['chapterNumber'] as num?)?.toInt() ?? 1,
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
    );
  }
}

/// Shared state for player profile, study scratchpad, audio/motion settings, and campaign saves.
class NetTraceAppState extends ChangeNotifier {
  NetTraceAppState._();

  static final NetTraceAppState instance = NetTraceAppState._();

  static const int minimumAgeYears = 14;
  static const String roleStudent = 'student';
  static const String roleInstructor = 'instructor';

  static String normalizeAccountRole(String? value) {
    return value?.trim().toLowerCase() == roleInstructor
        ? roleInstructor
        : roleStudent;
  }

  String _fullName = 'Guest Student';
  String _nickname = 'GUEST';
  bool _isGuest = true;
  String _accountRole = roleStudent;
  int? _userAge;
  bool _ageConfirmed14Plus = false;
  String _scratchpadText = '';
  double _masterVolume = 0.80;
  double _musicVolume = 0.45;
  double _sfxVolume = 0.90;
  bool _inGameMusicEnabled = true;
  bool _backgroundMotion = true;
  bool _highQualityShaders = true;
  bool _leftHandedControls = false;
  double _touchControlScale = 1.0;
  int? _termsAcceptedAtMs;
  String _termsVersion = '1.3';
  Map<String, dynamic>? _sandboxTopologyJson;
  String _accountStatus = 'active';
  String _statusReason = '';
  int? _suspendedUntilMs;

  final Map<int, CampaignSaveSlot> _saveSlots = {};
  final Map<int, int> _deletedSaveSlots = {};
  int _activeSaveSlot = 1;
  final List<UnlockedLessonNote> _unlockedLessons = [];

  VoidCallback? onPersistRequested;

  String get fullName => _fullName;
  String get nickname => _nickname;
  bool get isGuest => _isGuest;
  String get accountRole => _accountRole;
  bool get isStudent => _accountRole == roleStudent;
  bool get isInstructor => !_isGuest && _accountRole == roleInstructor;
  bool get canAccessInstructorMode => isInstructor;
  int? get userAge => _userAge;
  bool get ageConfirmed14Plus => _ageConfirmed14Plus;
  String get scratchpadText => _scratchpadText;
  double get masterVolume => _masterVolume;
  double get musicVolume => _musicVolume;
  double get sfxVolume => _sfxVolume;
  bool get inGameMusicEnabled => _inGameMusicEnabled;
  bool get backgroundMotion => _backgroundMotion;
  bool get highQualityShaders => _highQualityShaders;
  bool get leftHandedControls => _leftHandedControls;
  double get touchControlScale => _touchControlScale;
  int? get termsAcceptedAtMs => _termsAcceptedAtMs;
  String get termsVersion => _termsVersion;
  bool get hasAcceptedTerms => _termsAcceptedAtMs != null;
  Map<String, dynamic>? get sandboxTopologyJson => _sandboxTopologyJson;
  String get accountStatus => _accountStatus;
  String get statusReason => _statusReason;
  int? get suspendedUntilMs => _suspendedUntilMs;
  bool get isAccountBanned => _accountStatus == 'banned';
  bool get isAccountSuspended =>
      _accountStatus == 'suspended' &&
      (_suspendedUntilMs == null ||
          _suspendedUntilMs! > DateTime.now().millisecondsSinceEpoch);
  bool get isAccountRestricted => isAccountBanned || isAccountSuspended;

  Map<int, CampaignSaveSlot> get saveSlots => Map.unmodifiable(_saveSlots);
  int get activeSaveSlot => _activeSaveSlot;
  bool get hasSavedCampaign => _saveSlots.isNotEmpty;
  List<UnlockedLessonNote> get unlockedLessons =>
      List.unmodifiable(_unlockedLessons);

  int get highestCompletedChapters {
    int best = 0;
    for (final slot in _saveSlots.values) {
      if (slot.chapterIndex > best) {
        best = slot.chapterIndex;
      }
    }
    return best;
  }

  CampaignSaveSlot? get latestSaveSlot {
    if (_saveSlots.containsKey(_activeSaveSlot)) {
      return _saveSlots[_activeSaveSlot];
    }
    if (_saveSlots.isEmpty) return null;
    return _saveSlots.values.last;
  }

  void setActiveSlot(int slotId) {
    _activeSaveSlot = slotId.clamp(1, 3);
    notifyListeners();
    onPersistRequested?.call();
  }

  void writeSaveSlot(CampaignSaveSlot save) {
    final previous = _saveSlots[save.slotId]?.updatedAtMs ?? -1;
    final deleted = _deletedSaveSlots[save.slotId] ?? -1;
    final lastChange = previous > deleted ? previous : deleted;
    if (save.updatedAtMs <= lastChange) {
      save = CampaignSaveSlot.fromJson({
        ...save.toJson(),
        'updatedAtMs': lastChange + 1,
      });
    }
    _deletedSaveSlots.remove(save.slotId);
    _saveSlots[save.slotId] = save;
    _activeSaveSlot = save.slotId;
    notifyListeners();
    onPersistRequested?.call();
  }

  void deleteSaveSlot(int slotId) {
    final slot = _saveSlots.remove(slotId);
    if (slot == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _deletedSaveSlots[slotId] = now > slot.updatedAtMs
        ? now
        : slot.updatedAtMs + 1;
    notifyListeners();
    onPersistRequested?.call();
  }

  void unlockLesson(UnlockedLessonNote note) {
    final exists = _unlockedLessons.any(
      (n) => n.chapterNumber == note.chapterNumber,
    );
    if (!exists) {
      _unlockedLessons.add(note);
      notifyListeners();
      onPersistRequested?.call();
    }
  }

  void setProfile({
    required String fullName,
    required String nickname,
    bool isGuest = false,
    String? accountRole,
    int? userAge,
    bool? ageConfirmed14Plus,
  }) {
    _fullName = fullName.trim();
    _nickname = nickname.trim();
    _isGuest = isGuest;
    if (accountRole != null) {
      _accountRole = normalizeAccountRole(accountRole);
    }
    if (userAge != null) {
      _userAge = userAge;
      if (userAge >= minimumAgeYears) {
        _ageConfirmed14Plus = true;
      }
    }
    if (ageConfirmed14Plus != null) {
      _ageConfirmed14Plus = ageConfirmed14Plus;
    }
    notifyListeners();
    onPersistRequested?.call();
  }

  void signInAsGuest() {
    _fullName = 'Guest Student';
    _nickname = 'GUEST';
    _isGuest = true;
    _accountRole = roleStudent;
    _userAge = null;
    notifyListeners();
  }

  /// Clears campaign saves, unlocked lessons, scratchpad, and sandbox topology
  /// while keeping account identity, role, age verification, and preferences.
  void resetGameProgress() {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final entry in _saveSlots.entries) {
      final slot = entry.value;
      _deletedSaveSlots[entry.key] = now > slot.updatedAtMs
          ? now
          : slot.updatedAtMs + 1;
    }
    _saveSlots.clear();
    _unlockedLessons.clear();
    _sandboxTopologyJson = null;
    _scratchpadText = '';
    _activeSaveSlot = 1;
    notifyListeners();
    onPersistRequested?.call();
  }

  void saveScratchpad(String value) {
    _scratchpadText = value;
    notifyListeners();
    onPersistRequested?.call();
  }

  void setMasterVolume(double value) {
    _masterVolume = value.clamp(0.0, 1.0);
    notifyListeners();
    onPersistRequested?.call();
  }

  void setSfxVolume(double value) {
    _sfxVolume = value.clamp(0.0, 1.0);
    notifyListeners();
    onPersistRequested?.call();
  }

  void setMusicVolume(double value) {
    _musicVolume = value.clamp(0.0, 1.0);
    notifyListeners();
    onPersistRequested?.call();
  }

  void setInGameMusicEnabled(bool enabled) {
    if (_inGameMusicEnabled == enabled) return;
    _inGameMusicEnabled = enabled;
    notifyListeners();
    onPersistRequested?.call();
  }

  void setBackgroundMotion(bool enabled) {
    if (_backgroundMotion == enabled) return;
    _backgroundMotion = enabled;
    notifyListeners();
    onPersistRequested?.call();
  }

  void setHighQualityShaders(bool enabled) {
    if (_highQualityShaders == enabled) return;
    _highQualityShaders = enabled;
    notifyListeners();
    onPersistRequested?.call();
  }

  void setLeftHandedControls(bool enabled) {
    if (_leftHandedControls == enabled) return;
    _leftHandedControls = enabled;
    notifyListeners();
    onPersistRequested?.call();
  }

  void setTouchControlScale(double scale) {
    final value = scale.clamp(0.8, 1.3).toDouble();
    if (_touchControlScale == value) return;
    _touchControlScale = value;
    notifyListeners();
    onPersistRequested?.call();
  }

  void recordTermsAccepted({
    String version = '1.3',
    bool ageConfirmed14Plus = true,
  }) {
    _termsAcceptedAtMs = DateTime.now().millisecondsSinceEpoch;
    _termsVersion = version;
    if (ageConfirmed14Plus) {
      _ageConfirmed14Plus = true;
    }
    notifyListeners();
    onPersistRequested?.call();
  }

  void setSandboxTopologyJson(Map<String, dynamic>? topology) {
    _sandboxTopologyJson = topology == null
        ? null
        : Map<String, dynamic>.from(topology);
    onPersistRequested?.call();
  }

  Map<String, dynamic> toAccountSnapshotJson() {
    return {
      'fullName': _fullName,
      'nickname': _nickname,
      'isGuest': _isGuest,
      'accountRole': _accountRole,
      if (_userAge != null) 'userAge': _userAge,
      'ageConfirmed14Plus': _ageConfirmed14Plus,
      'scratchpadText': _scratchpadText,
      'masterVolume': _masterVolume,
      'musicVolume': _musicVolume,
      'sfxVolume': _sfxVolume,
      'inGameMusicEnabled': _inGameMusicEnabled,
      'backgroundMotion': _backgroundMotion,
      'highQualityShaders': _highQualityShaders,
      'leftHandedControls': _leftHandedControls,
      'touchControlScale': _touchControlScale,
      if (_termsAcceptedAtMs != null) 'termsAcceptedAtMs': _termsAcceptedAtMs,
      'termsVersion': _termsVersion,
      if (_sandboxTopologyJson != null)
        'sandboxTopology': _sandboxTopologyJson,
      'activeSaveSlot': _activeSaveSlot,
      'unlockedLessons': _unlockedLessons.map((e) => e.toJson()).toList(),
      'saveSlots': {
        for (final entry in _saveSlots.entries)
          entry.key.toString(): entry.value.toJson(),
        for (final entry in _deletedSaveSlots.entries)
          entry.key.toString(): {'deleted': true, 'updatedAtMs': entry.value},
      },
    };
  }

  void applyAccountSnapshotJson(Map<String, dynamic> data) {
    _fullName = (data['fullName'] as String?)?.trim().isNotEmpty == true
        ? (data['fullName'] as String).trim()
        : 'Guest Student';
    _nickname = (data['nickname'] as String?)?.trim().isNotEmpty == true
        ? (data['nickname'] as String).trim()
        : 'GUEST';
    _isGuest = data['isGuest'] as bool? ?? (_nickname == 'GUEST');
    _accountRole = _isGuest
        ? roleStudent
        : normalizeAccountRole(data['accountRole'] as String?);
    final rawAge = (data['userAge'] as num?)?.toInt();
    _userAge = (rawAge != null && rawAge > 0 && rawAge < 150) ? rawAge : null;
    _ageConfirmed14Plus =
        (data['ageConfirmed14Plus'] as bool?) ??
        (_userAge != null && _userAge! >= minimumAgeYears) ||
        (_termsAcceptedAtMs != null && data['termsVersion'] == '1.3');
    _scratchpadText = data['scratchpadText'] as String? ?? '';
    _masterVolume = (data['masterVolume'] as num?)?.toDouble() ?? 0.80;
    _musicVolume = (data['musicVolume'] as num?)?.toDouble() ?? 0.45;
    _sfxVolume = (data['sfxVolume'] as num?)?.toDouble() ?? 0.90;
    _inGameMusicEnabled = data['inGameMusicEnabled'] as bool? ?? true;
    _backgroundMotion = data['backgroundMotion'] as bool? ?? true;
    _highQualityShaders = data['highQualityShaders'] as bool? ?? true;
    _leftHandedControls = data['leftHandedControls'] as bool? ?? false;
    _touchControlScale =
        ((data['touchControlScale'] as num?)?.toDouble() ?? 1.0)
            .clamp(0.8, 1.3)
            .toDouble();
    _termsAcceptedAtMs = (data['termsAcceptedAtMs'] as num?)?.toInt();
    _termsVersion = (data['termsVersion'] as String?) ?? '1.3';
    if (_termsVersion == '1.3' && _termsAcceptedAtMs != null) {
      _ageConfirmed14Plus = true;
    }
    _accountStatus = (data['accountStatus'] as String?)?.trim() ?? 'active';
    _statusReason = (data['statusReason'] as String?)?.trim() ?? '';
    _suspendedUntilMs = (data['suspendedUntilMs'] as num?)?.toInt();
    _sandboxTopologyJson = data['sandboxTopology'] is Map
        ? Map<String, dynamic>.from(data['sandboxTopology'] as Map)
        : null;
    _activeSaveSlot = ((data['activeSaveSlot'] as num?)?.toInt() ?? 1).clamp(
      1,
      3,
    );

    _unlockedLessons.clear();
    final rawLessons = data['unlockedLessons'];
    if (rawLessons is Iterable) {
      for (final item in rawLessons) {
        if (item is Map) {
          _unlockedLessons.add(
            UnlockedLessonNote.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    _saveSlots.clear();
    _deletedSaveSlots.clear();
    final rawSlots = data['saveSlots'];
    if (rawSlots is Map) {
      for (final entry in rawSlots.entries) {
        if (entry.value is Map) {
          final record = Map<String, dynamic>.from(entry.value as Map);
          if (record['deleted'] == true) {
            final slotId = int.tryParse(entry.key.toString());
            final timestamp = record['updatedAtMs'];
            if (slotId != null && timestamp is num) {
              _deletedSaveSlots[slotId] = timestamp.toInt();
            }
          } else {
            final slot = CampaignSaveSlot.fromJson(record);
            _saveSlots[slot.slotId] = slot;
          }
        }
      }
    }
    notifyListeners();
  }

  void signOut() {
    _fullName = 'Guest Student';
    _nickname = 'GUEST';
    _isGuest = true;
    _accountRole = roleStudent;
    _userAge = null;
    _ageConfirmed14Plus = false;
    _scratchpadText = '';
    _saveSlots.clear();
    _deletedSaveSlots.clear();
    _unlockedLessons.clear();
    _activeSaveSlot = 1;
    _termsAcceptedAtMs = null;
    _sandboxTopologyJson = null;
    notifyListeners();
  }
}
