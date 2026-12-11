import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class UserActivityLogStore {
  Future<void> writeLog({
    required String uid,
    required AuditLogEntry entry,
  });
}

class FirestoreUserActivityLogStore implements UserActivityLogStore {
  @override
  Future<void> writeLog({
    required String uid,
    required AuditLogEntry entry,
  }) async {
    if (Firebase.apps.isEmpty) return;
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == null || currentUid != uid) return;
    await FirebaseFirestore.instance
        .collection('userActivityLogs')
        .doc(entry.id)
        .set({
      'uid': uid,
      'action': entry.action.length > 60
          ? entry.action.substring(0, 60)
          : entry.action,
      'actor': entry.actor.length > 80
          ? entry.actor.substring(0, 80)
          : entry.actor,
      'target': entry.target.length > 120
          ? entry.target.substring(0, 120)
          : entry.target,
      'details': entry.details.length > 400
          ? entry.details.substring(0, 400)
          : entry.details,
      'timestampMs': entry.timestampMs,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.action,
    required this.actor,
    required this.target,
    required this.details,
    required this.timestampMs,
  });

  final String id;
  final String action;
  final String actor;
  final String target;
  final String details;
  final int timestampMs;

  Map<String, dynamic> toJson() => {
    'id': id,
    'action': action,
    'actor': actor,
    'target': target,
    'details': details,
    'timestampMs': timestampMs,
  };

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) => AuditLogEntry(
    id: json['id'] as String? ?? '',
    action: json['action'] as String? ?? 'event',
    actor: json['actor'] as String? ?? 'system',
    target: json['target'] as String? ?? '',
    details: json['details'] as String? ?? '',
    timestampMs: (json['timestampMs'] as num?)?.toInt() ?? 0,
  );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.read,
    required this.timestampMs,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final bool read;
  final int timestampMs;

  AppNotification copyWith({bool? read}) => AppNotification(
    id: id,
    title: title,
    body: body,
    category: category,
    read: read ?? this.read,
    timestampMs: timestampMs,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'category': category,
    'read': read,
    'timestampMs': timestampMs,
  };

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
    category: json['category'] as String? ?? 'system',
    read: json['read'] as bool? ?? false,
    timestampMs: (json['timestampMs'] as num?)?.toInt() ?? 0,
  );
}

/// Tracks account audit events and user notifications in local storage.
class ActivityLogService extends ChangeNotifier {
  ActivityLogService._();

  static final ActivityLogService instance = ActivityLogService._();

  static const _maxAuditEntries = 100;
  static const _maxNotifications = 60;

  final List<AuditLogEntry> _auditLogs = [];
  final List<AppNotification> _notifications = [];
  UserActivityLogStore _remoteLogStore = FirestoreUserActivityLogStore();
  String _accountScope = 'guest';
  int _counter = 0;
  VoidCallback? onSyncRequested;

  @visibleForTesting
  void configureRemoteLogStoreForTesting(UserActivityLogStore? store) {
    _remoteLogStore = store ?? FirestoreUserActivityLogStore();
  }

  List<AuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationCount =>
      _notifications.where((item) => !item.read).length;

  String _storageKey(String scope) => 'nettrace_activity_v1_$scope';

  Future<void> loadForAccount(String? uid) async {
    _accountScope = (uid == null || uid.trim().isEmpty) ? 'guest' : uid.trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(_accountScope));
      _auditLogs.clear();
      _notifications.clear();
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final rawAudit = decoded['auditLogs'];
          if (rawAudit is List) {
            for (final item in rawAudit) {
              if (item is Map) {
                _auditLogs.add(
                  AuditLogEntry.fromJson(Map<String, dynamic>.from(item)),
                );
              }
            }
          }
          final rawNotes = decoded['notifications'];
          if (rawNotes is List) {
            for (final item in rawNotes) {
              if (item is Map) {
                _notifications.add(
                  AppNotification.fromJson(Map<String, dynamic>.from(item)),
                );
              }
            }
          }
        }
      }
      notifyListeners();
    } catch (_) {
      // Storage may be unavailable in isolated widget tests.
    }
  }

  void clearInMemory() {
    _auditLogs.clear();
    _notifications.clear();
    notifyListeners();
  }

  Map<String, dynamic> toSyncJson() => {
    'auditLogs': _auditLogs.map((entry) => entry.toJson()).toList(),
    'notifications': _notifications.map((note) => note.toJson()).toList(),
    'readNotificationIds': _notifications
        .where((n) => n.read && n.id.isNotEmpty)
        .map((n) => n.id)
        .toList(),
  };

  void mergeFromCloud(Map<String, dynamic>? data) {
    if (data == null) return;
    var changed = false;

    final rawReadIds = data['readNotificationIds'];
    if (rawReadIds is Iterable) {
      final readSet = rawReadIds.map((e) => e.toString()).toSet();
      for (var i = 0; i < _notifications.length; i++) {
        if (!_notifications[i].read && readSet.contains(_notifications[i].id)) {
          _notifications[i] = _notifications[i].copyWith(read: true);
          changed = true;
        }
      }
    }

    final rawAudit = data['auditLogs'];
    if (rawAudit is Iterable) {
      final byId = {for (final entry in _auditLogs) entry.id: entry};
      for (final item in rawAudit) {
        if (item is Map) {
          final parsed = AuditLogEntry.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.id.isNotEmpty && !byId.containsKey(parsed.id)) {
            byId[parsed.id] = parsed;
            changed = true;
          }
        }
      }
      if (changed) {
        final merged = byId.values.toList()
          ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
        _auditLogs
          ..clear()
          ..addAll(merged.take(_maxAuditEntries));
      }
    }

    final rawNotes = data['notifications'];
    if (rawNotes is Iterable) {
      final byId = {for (final note in _notifications) note.id: note};
      for (final item in rawNotes) {
        if (item is Map) {
          final parsed = AppNotification.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.id.isNotEmpty) {
            final existing = byId[parsed.id];
            if (existing == null || (!existing.read && parsed.read)) {
              byId[parsed.id] = parsed;
              changed = true;
            }
          }
        }
      }
      if (changed) {
        final merged = byId.values.toList()
          ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
        _notifications
          ..clear()
          ..addAll(merged.take(_maxNotifications));
      }
    }

    if (changed) {
      notifyListeners();
      _persist();
    }
  }

  void recordAudit({
    required String action,
    required String actor,
    required String target,
    required String details,
    int dedupeWindowMs = 0,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (dedupeWindowMs > 0) {
      for (final existing in _auditLogs) {
        if (now - existing.timestampMs >= dedupeWindowMs) break;
        if (existing.action == action && existing.target == target) {
          return;
        }
      }
    }
    _counter += 1;
    final entry = AuditLogEntry(
      id: 'audit_${now}_$_counter',
      action: action,
      actor: actor,
      target: target,
      details: details,
      timestampMs: now,
    );
    _auditLogs.insert(0, entry);
    if (_auditLogs.length > _maxAuditEntries) {
      _auditLogs.removeRange(_maxAuditEntries, _auditLogs.length);
    }
    notifyListeners();
    _persist();
    if (_accountScope != 'guest') {
      unawaited(
        _remoteLogStore
            .writeLog(uid: _accountScope, entry: entry)
            .catchError((Object error) {
              debugPrint('Remote activity log write failed: $error');
            }),
      );
    }
    onSyncRequested?.call();
  }

  void pushNotification({
    required String title,
    required String body,
    String category = 'system',
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _counter += 1;
    _notifications.insert(
      0,
      AppNotification(
        id: 'note_${now}_$_counter',
        title: title,
        body: body,
        category: category,
        read: false,
        timestampMs: now,
      ),
    );
    if (_notifications.length > _maxNotifications) {
      _notifications.removeRange(_maxNotifications, _notifications.length);
    }
    notifyListeners();
    _persist();
    onSyncRequested?.call();
  }

  void markAllNotificationsRead() {
    var changed = false;
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].read) {
        _notifications[i] = _notifications[i].copyWith(read: true);
        changed = true;
      }
    }
    if (!changed) return;
    notifyListeners();
    _persist();
    onSyncRequested?.call();
  }

  void clearNotifications() {
    if (_notifications.isEmpty) return;
    _notifications.clear();
    notifyListeners();
    _persist();
    onSyncRequested?.call();
  }

  /// Merges global game update notifications while preserving each user's read state.
  void mergeSystemNotifications(List<AppNotification> incoming) {
    if (incoming.isEmpty) return;
    final byId = {for (final note in _notifications) note.id: note};
    var changed = false;
    for (final note in incoming) {
      if (note.id.isEmpty) continue;
      final existing = byId[note.id];
      if (existing == null) {
        byId[note.id] = note;
        changed = true;
      } else if (existing.title != note.title || existing.body != note.body) {
        byId[note.id] = AppNotification(
          id: note.id,
          title: note.title,
          body: note.body,
          category: note.category,
          read: existing.read,
          timestampMs: note.timestampMs,
        );
        changed = true;
      }
    }
    if (!changed) return;
    final merged = byId.values.toList()
      ..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    _notifications
      ..clear()
      ..addAll(merged.take(_maxNotifications));
    notifyListeners();
    _persist();
  }

  void _persist() {
    final scope = _accountScope;
    final payload = jsonEncode({
      'auditLogs': _auditLogs.map((entry) => entry.toJson()).toList(),
      'notifications': _notifications.map((note) => note.toJson()).toList(),
    });
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(_storageKey(scope), payload))
        .catchError((_) => false);
  }
}
