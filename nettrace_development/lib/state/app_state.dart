import 'package:flutter/foundation.dart';

class CampaignSaveSlot {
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
    this.completedFieldLabs = const <String>{},
  });

  final int slotId;
  final int chapterIndex; // 0..5 active chapter, 6 = completed campaign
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
  final Set<String> completedFieldLabs;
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
}

/// Shared state for player profile, study scratchpad, audio/motion settings, and campaign saves.
class NetTraceAppState extends ChangeNotifier {
  NetTraceAppState._();

  static final NetTraceAppState instance = NetTraceAppState._();

  String _fullName = 'Guest Student';
  String _nickname = 'GUEST';
  bool _isGuest = true;
  String _scratchpadText = '';
  double _masterVolume = 0.80;
  double _sfxVolume = 0.90;
  bool _backgroundMotion = true;
  bool _highQualityShaders = true;

  final Map<int, CampaignSaveSlot> _saveSlots = {};
  int _activeSaveSlot = 1;
  final List<UnlockedLessonNote> _unlockedLessons = [];

  String get fullName => _fullName;
  String get nickname => _nickname;
  bool get isGuest => _isGuest;
  String get scratchpadText => _scratchpadText;
  double get masterVolume => _masterVolume;
  double get sfxVolume => _sfxVolume;
  bool get backgroundMotion => _backgroundMotion;
  bool get highQualityShaders => _highQualityShaders;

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
  }

  void writeSaveSlot(CampaignSaveSlot save) {
    _saveSlots[save.slotId] = save;
    _activeSaveSlot = save.slotId;
    notifyListeners();
  }

  void deleteSaveSlot(int slotId) {
    _saveSlots.remove(slotId);
    notifyListeners();
  }

  void unlockLesson(UnlockedLessonNote note) {
    final exists = _unlockedLessons.any(
      (n) => n.chapterNumber == note.chapterNumber,
    );
    if (!exists) {
      _unlockedLessons.add(note);
      notifyListeners();
    }
  }

  void setProfile({
    required String fullName,
    required String nickname,
    bool isGuest = false,
  }) {
    _fullName = fullName.trim();
    _nickname = nickname.trim();
    _isGuest = isGuest;
    notifyListeners();
  }

  void signInAsGuest() {
    _fullName = 'Guest Student';
    _nickname = 'GUEST';
    _isGuest = true;
    notifyListeners();
  }

  void saveScratchpad(String value) {
    _scratchpadText = value;
    notifyListeners();
  }

  void setMasterVolume(double value) {
    _masterVolume = value.clamp(0.0, 1.0);
    notifyListeners();
  }

  void setSfxVolume(double value) {
    _sfxVolume = value.clamp(0.0, 1.0);
    notifyListeners();
  }

  void setBackgroundMotion(bool enabled) {
    if (_backgroundMotion == enabled) return;
    _backgroundMotion = enabled;
    notifyListeners();
  }

  void setHighQualityShaders(bool enabled) {
    if (_highQualityShaders == enabled) return;
    _highQualityShaders = enabled;
    notifyListeners();
  }

  void signOut() {
    _fullName = 'Guest Student';
    _nickname = 'GUEST';
    _isGuest = true;
    notifyListeners();
  }
}
