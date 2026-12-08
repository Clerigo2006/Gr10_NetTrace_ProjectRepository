import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nettrace_development/services/game_updates_service.dart';

/// Live runtime configuration stored in Firestore at `appConfig/runtime`.
class AppRuntimeConfig {
  const AppRuntimeConfig({
    this.minSupportedVersion = '1.0.0+1',
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.requiredTermsVersion = '1.2',
    this.updatedAtMs = 0,
    this.updatedBy = 'system',
  });

  final String minSupportedVersion;
  final bool maintenanceMode;
  final String maintenanceMessage;
  final String requiredTermsVersion;
  final int updatedAtMs;
  final String updatedBy;

  Map<String, dynamic> toJson() => {
    'minSupportedVersion': minSupportedVersion,
    'maintenanceMode': maintenanceMode,
    'maintenanceMessage': maintenanceMessage,
    'requiredTermsVersion': requiredTermsVersion,
    'updatedAtMs': updatedAtMs,
    'updatedBy': updatedBy,
  };

  factory AppRuntimeConfig.fromJson(Map<String, dynamic> json) {
    return AppRuntimeConfig(
      minSupportedVersion:
          (json['minSupportedVersion'] as String?)?.trim().isNotEmpty == true
          ? (json['minSupportedVersion'] as String).trim()
          : '1.0.0+1',
      maintenanceMode: json['maintenanceMode'] as bool? ?? false,
      maintenanceMessage: (json['maintenanceMessage'] as String? ?? '').trim(),
      requiredTermsVersion:
          (json['requiredTermsVersion'] as String?)?.trim().isNotEmpty == true
          ? (json['requiredTermsVersion'] as String).trim()
          : '1.2',
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
      updatedBy: (json['updatedBy'] as String? ?? 'system').trim(),
    );
  }

  AppRuntimeConfig copyWith({
    String? minSupportedVersion,
    bool? maintenanceMode,
    String? maintenanceMessage,
    String? requiredTermsVersion,
    int? updatedAtMs,
    String? updatedBy,
  }) {
    return AppRuntimeConfig(
      minSupportedVersion: minSupportedVersion ?? this.minSupportedVersion,
      maintenanceMode: maintenanceMode ?? this.maintenanceMode,
      maintenanceMessage: maintenanceMessage ?? this.maintenanceMessage,
      requiredTermsVersion: requiredTermsVersion ?? this.requiredTermsVersion,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  /// Returns true when [currentVersion] (e.g. `1.2.0+8`) is older than
  /// [minSupportedVersion].
  bool isUpdateRequired([
    String currentVersion = AppReleaseInfo.currentVersion,
  ]) {
    return compareVersions(currentVersion, minSupportedVersion) < 0;
  }

  static int compareVersions(String a, String b) {
    List<int> parse(String raw) {
      final clean = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
      final plusParts = clean.split('+');
      final core = plusParts.first.split('.').map((p) => int.tryParse(p) ?? 0);
      final list = core.toList();
      while (list.length < 3) {
        list.add(0);
      }
      final build = plusParts.length > 1 ? (int.tryParse(plusParts[1]) ?? 0) : 0;
      return [list[0], list[1], list[2], build];
    }

    final va = parse(a);
    final vb = parse(b);
    for (var i = 0; i < 4; i++) {
      if (va[i] != vb[i]) return va[i].compareTo(vb[i]);
    }
    return 0;
  }
}

abstract class AppConfigStore {
  Future<AppRuntimeConfig?> readRuntimeConfig();
  Future<void> writeRuntimeConfig(AppRuntimeConfig config);
  Stream<AppRuntimeConfig?> watchRuntimeConfig() => const Stream.empty();
}

class FirestoreAppConfigStore implements AppConfigStore {
  static const _collection = 'appConfig';
  static const _docId = 'runtime';

  @override
  Future<AppRuntimeConfig?> readRuntimeConfig() async {
    if (Firebase.apps.isEmpty) return null;
    final snap = await FirebaseFirestore.instance
        .collection(_collection)
        .doc(_docId)
        .get();
    final data = snap.data();
    return data == null ? null : AppRuntimeConfig.fromJson(data);
  }

  @override
  Future<void> writeRuntimeConfig(AppRuntimeConfig config) async {
    if (Firebase.apps.isEmpty) return;
    await FirebaseFirestore.instance
        .collection(_collection)
        .doc(_docId)
        .set({
          ...config.toJson(),
          'serverUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  @override
  Stream<AppRuntimeConfig?> watchRuntimeConfig() {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection(_collection)
        .doc(_docId)
        .snapshots()
        .map((snap) {
          final data = snap.data();
          return data == null ? null : AppRuntimeConfig.fromJson(data);
        });
  }
}

class AppConfigService extends ChangeNotifier {
  AppConfigService._();

  static final AppConfigService instance = AppConfigService._();

  AppConfigStore _store = FirestoreAppConfigStore();
  AppRuntimeConfig _config = const AppRuntimeConfig();
  StreamSubscription<AppRuntimeConfig?>? _sub;

  AppRuntimeConfig get config => _config;

  @visibleForTesting
  void configureForTesting({AppConfigStore? store}) {
    if (store != null) _store = store;
  }

  @visibleForTesting
  void resetForTesting() {
    unawaited(_sub?.cancel());
    _sub = null;
    _store = FirestoreAppConfigStore();
    _config = const AppRuntimeConfig();
  }

  Future<AppRuntimeConfig> fetch() async {
    try {
      final remote = await _store.readRuntimeConfig();
      if (remote != null) {
        _config = remote;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('AppConfig fetch failed: $error');
    }
    return _config;
  }

  void startWatching() {
    unawaited(_sub?.cancel());
    _sub = _store.watchRuntimeConfig().listen(
      (remote) {
        if (remote != null) {
          _config = remote;
          notifyListeners();
        }
      },
      onError: (Object error) {
        debugPrint('AppConfig watch error: $error');
      },
    );
  }

  Future<void> saveConfig(
    AppRuntimeConfig next, {
    String updatedBy = 'admin',
  }) async {
    final stamped = next.copyWith(
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      updatedBy: updatedBy,
    );
    await _store.writeRuntimeConfig(stamped);
    _config = stamped;
    notifyListeners();
  }
}
