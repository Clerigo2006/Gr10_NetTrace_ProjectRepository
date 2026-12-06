import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  String _accountScope = 'guest';
  int _counter = 0;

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

  void recordAudit({
    required String action,
    required String actor,
    required String target,
    required String details,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _counter += 1;
    _auditLogs.insert(
      0,
      AuditLogEntry(
        id: 'audit_${now}_$_counter',
        action: action,
        actor: actor,
        target: target,
        details: details,
        timestampMs: now,
      ),
    );
    if (_auditLogs.length > _maxAuditEntries) {
      _auditLogs.removeRange(_maxAuditEntries, _auditLogs.length);
    }
    notifyListeners();
    _persist();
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
  }

  void clearNotifications() {
    if (_notifications.isEmpty) return;
    _notifications.clear();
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
