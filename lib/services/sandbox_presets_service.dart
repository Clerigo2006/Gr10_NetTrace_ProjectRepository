import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SandboxPreset {
  const SandboxPreset({
    required this.id,
    required this.name,
    required this.topology,
    required this.deviceCount,
    required this.linkCount,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final Map<String, dynamic> topology;
  final int deviceCount;
  final int linkCount;
  final int updatedAtMs;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'topology': topology,
    'deviceCount': deviceCount,
    'linkCount': linkCount,
    'updatedAtMs': updatedAtMs,
  };

  factory SandboxPreset.fromJson(String id, Map<String, dynamic> json) {
    final rawTopo = json['topology'];
    final topo = rawTopo is Map
        ? Map<String, dynamic>.from(rawTopo)
        : <String, dynamic>{};
    final devices = (json['deviceCount'] as num?)?.toInt() ??
        (topo['devices'] is List ? (topo['devices'] as List).length : 0);
    final links = (json['linkCount'] as num?)?.toInt() ??
        (topo['links'] is List ? (topo['links'] as List).length : 0);
    return SandboxPreset(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : id,
      name: (json['name'] as String? ?? 'Saved Lab').trim(),
      topology: topo,
      deviceCount: devices,
      linkCount: links,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

abstract class SandboxPresetsStore {
  Future<List<SandboxPreset>> listPresets(String uid);
  Future<void> savePreset(String uid, SandboxPreset preset);
  Future<void> deletePreset(String uid, String presetId);
}

class FirestoreSandboxPresetsStore implements SandboxPresetsStore {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('sandboxPresets');

  @override
  Future<List<SandboxPreset>> listPresets(String uid) async {
    if (Firebase.apps.isEmpty) return const [];
    if (FirebaseAuth.instance.currentUser?.uid != uid) return const [];
    final snap = await _col(
      uid,
    ).orderBy('updatedAtMs', descending: true).limit(30).get();
    return snap.docs
        .map((doc) => SandboxPreset.fromJson(doc.id, doc.data()))
        .toList(growable: false);
  }

  @override
  Future<void> savePreset(String uid, SandboxPreset preset) async {
    if (Firebase.apps.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    await _col(uid).doc(preset.id).set(preset.toJson());
  }

  @override
  Future<void> deletePreset(String uid, String presetId) async {
    if (Firebase.apps.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    await _col(uid).doc(presetId).delete();
  }
}

class SandboxPresetsService {
  SandboxPresetsService._();

  static final SandboxPresetsService instance = SandboxPresetsService._();

  SandboxPresetsStore _store = FirestoreSandboxPresetsStore();

  static String _cacheKey(String scope) => 'nettrace_sandbox_presets_$scope';

  @visibleForTesting
  void configureForTesting({SandboxPresetsStore? store}) {
    if (store != null) _store = store;
  }

  @visibleForTesting
  void resetForTesting() {
    _store = FirestoreSandboxPresetsStore();
  }

  String _scopeUid(String? uid) {
    final trimmed = uid?.trim() ?? '';
    if (trimmed.isNotEmpty) return trimmed;
    if (Firebase.apps.isNotEmpty) {
      return FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    }
    return 'guest';
  }

  Future<List<SandboxPreset>> listPresets({String? uid}) async {
    final scope = _scopeUid(uid);
    final local = await _readLocal(scope);
    if (scope == 'guest') return local;
    try {
      final remote = await _store.listPresets(scope);
      if (remote.isNotEmpty) {
        await _writeLocal(scope, remote);
        return remote;
      }
    } catch (error) {
      debugPrint('Remote sandbox presets read failed: $error');
    }
    return local;
  }

  Future<SandboxPreset> savePreset({
    required String name,
    required Map<String, dynamic> topology,
    String? uid,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Preset name cannot be empty.');
    }
    final scope = _scopeUid(uid);
    final now = DateTime.now().millisecondsSinceEpoch;
    final devices =
        topology['devices'] is List ? (topology['devices'] as List).length : 0;
    final links =
        topology['links'] is List ? (topology['links'] as List).length : 0;
    final preset = SandboxPreset(
      id: 'preset_$now',
      name: cleanName.length > 48 ? cleanName.substring(0, 48) : cleanName,
      topology: Map<String, dynamic>.from(topology),
      deviceCount: devices,
      linkCount: links,
      updatedAtMs: now,
    );

    final current = await _readLocal(scope);
    final updated = [preset, ...current.where((p) => p.id != preset.id)];
    await _writeLocal(scope, updated);

    if (scope != 'guest') {
      try {
        await _store.savePreset(scope, preset);
      } catch (error) {
        debugPrint('Remote sandbox preset save failed: $error');
      }
    }
    return preset;
  }

  Future<void> deletePreset({required String presetId, String? uid}) async {
    final scope = _scopeUid(uid);
    final current = await _readLocal(scope);
    final updated = current.where((p) => p.id != presetId).toList();
    await _writeLocal(scope, updated);
    if (scope != 'guest') {
      try {
        await _store.deletePreset(scope, presetId);
      } catch (error) {
        debugPrint('Remote sandbox preset delete failed: $error');
      }
    }
  }

  Future<List<SandboxPreset>> _readLocal(String scope) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey(scope));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (item) => SandboxPreset.fromJson(
              (item['id'] as String? ?? ''),
              Map<String, dynamic>.from(item),
            ),
          )
          .toList()
        ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeLocal(String scope, List<SandboxPreset> presets) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey(scope),
        jsonEncode(presets.map((p) => p.toJson()).toList()),
      );
    } catch (_) {}
  }
}
