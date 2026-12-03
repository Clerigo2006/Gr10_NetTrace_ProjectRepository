import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class CloudUserStore {
  Future<Map<String, dynamic>?> readUserDoc(String uid);
  Future<void> writeUserDoc(String uid, Map<String, dynamic> data);
  Future<void> deleteSaveSlotField(String uid, int slotId);
}

class FirestoreCloudUserStore implements CloudUserStore {
  @override
  Future<Map<String, dynamic>?> readUserDoc(String uid) async {
    if (Firebase.apps.isEmpty) return null;
    final snap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    return snap.data();
  }

  @override
  Future<void> writeUserDoc(String uid, Map<String, dynamic> data) async {
    if (Firebase.apps.isEmpty) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .set(data, SetOptions(merge: true));
  }

  @override
  Future<void> deleteSaveSlotField(String uid, int slotId) async {
    if (Firebase.apps.isEmpty) return;
    await FirebaseFirestore.instance.collection('users').doc(uid).set(
      {
        'saveSlots': {slotId.toString(): FieldValue.delete()},
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}

class PlayerDatabaseService {
  PlayerDatabaseService._();

  static final PlayerDatabaseService instance = PlayerDatabaseService._();

  static const String _guestCacheKey = 'nettrace_guest_state_v1';
  static String _userCacheKey(String uid) => 'nettrace_user_cache_$uid';

  CloudUserStore _cloudStore = FirestoreCloudUserStore();
  bool _initialized = false;
  bool _suppressPersist = false;
  String? _activeUid;
  String? _activeEmail;
  String? _activeProvider;

  String? get activeUid => _activeUid;

  @visibleForTesting
  void configureForTesting({CloudUserStore? cloudStore}) {
    if (cloudStore != null) {
      _cloudStore = cloudStore;
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _cloudStore = FirestoreCloudUserStore();
    _initialized = false;
    _suppressPersist = false;
    _activeUid = null;
    _activeEmail = null;
    _activeProvider = null;
    NetTraceAppState.instance.onPersistRequested = null;
    NetTraceAppState.instance.onDeleteSlotRequested = null;
  }

  Future<void> init() async {
    if (!_initialized) {
      _initialized = true;
      NetTraceAppState.instance.onPersistRequested = () {
        if (!_suppressPersist) {
          unawaited(syncCurrentState());
        }
      };
      NetTraceAppState.instance.onDeleteSlotRequested = (slotId) {
        if (!_suppressPersist) {
          unawaited(deleteSaveSlot(slotId));
        }
      };
    }
  }

  Future<void> loadGuestState() async {
    await init();
    _activeUid = null;
    _activeEmail = null;
    _activeProvider = 'guest';
    final local = await _readLocalCache(_guestCacheKey);
    if (local != null) {
      _suppressPersist = true;
      NetTraceAppState.instance.applyAccountSnapshotJson(local);
      _suppressPersist = false;
    }
  }

  /// Loads cloud and local progress for [uid], merges newer save slots by
  /// `updatedAtMs`, hydrates [NetTraceAppState.instance], and returns `true` if
  /// an existing non-guest profile is already present.
  Future<bool> loadForSignedInUser({
    required String uid,
    String? email,
    String? provider,
    String? displayName,
  }) async {
    await init();
    _activeUid = uid;
    _activeEmail = email;
    _activeProvider = provider;

    Map<String, dynamic>? cloudData;
    try {
      cloudData = await _cloudStore.readUserDoc(uid);
    } catch (_) {
      cloudData = null;
    }

    final localData = await _readLocalCache(_userCacheKey(uid));
    final Map<String, dynamic> merged = _mergeSnapshots(
      cloudData: cloudData,
      localData: localData,
      displayName: displayName,
    );

    _suppressPersist = true;
    NetTraceAppState.instance.applyAccountSnapshotJson(merged);
    _suppressPersist = false;

    await _writeLocalCache(
      _userCacheKey(uid),
      NetTraceAppState.instance.toAccountSnapshotJson(),
    );

    // If local had newer offline slots or cloud doc didn't exist yet, sync up.
    if (cloudData == null || localData != null) {
      await syncCurrentState();
    }

    final app = NetTraceAppState.instance;
    return !app.isGuest &&
        app.nickname.trim().isNotEmpty &&
        app.nickname.trim().toUpperCase() != 'GUEST';
  }

  Future<void> syncCurrentState() async {
    final snapshot = NetTraceAppState.instance.toAccountSnapshotJson();
    final uid = _activeUid;
    if (uid == null || NetTraceAppState.instance.isGuest) {
      await _writeLocalCache(_guestCacheKey, snapshot);
      return;
    }

    await _writeLocalCache(_userCacheKey(uid), snapshot);

    final payload = <String, dynamic>{
      ...snapshot,
      'uid': uid,
      if (_activeEmail != null && _activeEmail!.isNotEmpty)
        'email': _activeEmail,
      if (_activeProvider != null && _activeProvider!.isNotEmpty)
        'provider': _activeProvider,
      'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
    };

    try {
      await _cloudStore.writeUserDoc(uid, payload);
    } catch (_) {
      // Local cache preserves progress offline until the next online sync.
    }
  }

  Future<void> deleteSaveSlot(int slotId) async {
    final snapshot = NetTraceAppState.instance.toAccountSnapshotJson();
    final uid = _activeUid;
    if (uid == null || NetTraceAppState.instance.isGuest) {
      await _writeLocalCache(_guestCacheKey, snapshot);
      return;
    }

    await _writeLocalCache(_userCacheKey(uid), snapshot);
    try {
      await _cloudStore.deleteSaveSlotField(uid, slotId);
    } catch (_) {
      // Next syncCurrentState will reconcile.
    }
  }

  void clearActiveSession() {
    _activeUid = null;
    _activeEmail = null;
    _activeProvider = null;
  }

  Map<String, dynamic> _mergeSnapshots({
    required Map<String, dynamic>? cloudData,
    required Map<String, dynamic>? localData,
    required String? displayName,
  }) {
    final Map<String, dynamic> base = <String, dynamic>{
      ...?localData,
      ...?cloudData,
    };

    // Merge saveSlots by newest updatedAtMs per slot ID
    final Map<String, dynamic> mergedSlots = <String, dynamic>{};
    void collectSlots(dynamic raw) {
      if (raw is! Map) return;
      for (final entry in raw.entries) {
        final key = entry.key.toString();
        if (entry.value is! Map) continue;
        final candidate = Map<String, dynamic>.from(entry.value as Map);
        final existing = mergedSlots[key];
        if (existing is Map<String, dynamic>) {
          final existingTs = (existing['updatedAtMs'] as num?)?.toInt() ?? 0;
          final candTs = (candidate['updatedAtMs'] as num?)?.toInt() ?? 0;
          if (candTs >= existingTs) {
            mergedSlots[key] = candidate;
          }
        } else {
          mergedSlots[key] = candidate;
        }
      }
    }

    collectSlots(cloudData?['saveSlots']);
    collectSlots(localData?['saveSlots']);
    base['saveSlots'] = mergedSlots;

    // Seed profile from OAuth displayName when no saved nickname exists yet.
    final currentNick = (base['nickname'] as String?)?.trim() ?? '';
    final cleanDisplay = (displayName ?? '').trim();
    if (currentNick.isEmpty || currentNick.toUpperCase() == 'GUEST') {
      if (cleanDisplay.isNotEmpty) {
        base['fullName'] = cleanDisplay;
        base['nickname'] = cleanDisplay.split(' ').first.toUpperCase();
        base['isGuest'] = false;
      } else {
        base['isGuest'] = false;
      }
    } else {
      base['isGuest'] = false;
    }

    return base;
  }

  Future<Map<String, dynamic>?> _readLocalCache(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> _writeLocalCache(
    String key,
    Map<String, dynamic> data,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(data));
    } catch (_) {}
  }
}
