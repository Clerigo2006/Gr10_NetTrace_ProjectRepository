import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/state/app_state.dart';

abstract class SecurityReportStore {
  Future<void> create({
    required String reporterUid,
    required String category,
    required String details,
    String? reportedPlayer,
  });
}

class FirestoreSecurityReportStore implements SecurityReportStore {
  @override
  Future<void> create({
    required String reporterUid,
    required String category,
    required String details,
    String? reportedPlayer,
  }) async {
    final trimmedTarget = reportedPlayer?.trim() ?? '';
    await FirebaseFirestore.instance.collection('securityReports').add({
      'reporterUid': reporterUid,
      'category': category,
      'details': details,
      if (trimmedTarget.isNotEmpty) 'reportedPlayer': trimmedTarget,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

class SecurityReportService {
  SecurityReportService._();

  static final SecurityReportService instance = SecurityReportService._();

  static const categories = <String, String>{
    'player_behavior': 'Player misconduct',
    'cheating': 'Cheating or exploit',
    'bug_report': 'Game bug or glitch',
    'account_access': 'Account access',
    'privacy_data': 'Privacy or saved data',
    'classroom_access': 'Classroom access',
    'other': 'Other report',
  };

  SecurityReportStore _store = FirestoreSecurityReportStore();
  String? Function() _uidReader = _signedInUid;

  static String? _signedInUid() {
    if (Firebase.apps.isEmpty || NetTraceAppState.instance.isGuest) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  @visibleForTesting
  void configureForTesting({
    SecurityReportStore? store,
    String? Function()? uidReader,
  }) {
    if (store != null) _store = store;
    if (uidReader != null) _uidReader = uidReader;
  }

  @visibleForTesting
  void resetForTesting() {
    _store = FirestoreSecurityReportStore();
    _uidReader = _signedInUid;
  }

  Future<void> submit({
    required String category,
    required String details,
    String? reportedPlayer,
  }) async {
    final reporterUid = _uidReader();
    if (reporterUid == null) {
      throw StateError('Sign in before sending a report.');
    }
    if (!categories.containsKey(category)) {
      throw ArgumentError.value(category, 'category', 'Unknown category.');
    }
    final trimmedDetails = details.trim();
    if (trimmedDetails.length < 20 || trimmedDetails.length > 2000) {
      throw ArgumentError.value(
        details,
        'details',
        'Report details must contain 20 to 2,000 characters.',
      );
    }
    final trimmedTarget = reportedPlayer?.trim();
    await _store.create(
      reporterUid: reporterUid,
      category: category,
      details: trimmedDetails,
      reportedPlayer:
          (trimmedTarget != null && trimmedTarget.isNotEmpty) ? trimmedTarget : null,
    );
    ActivityLogService.instance.recordAudit(
      action: 'player_report',
      actor: reporterUid,
      target: trimmedTarget?.isNotEmpty == true ? trimmedTarget! : category,
      details: 'Submitted report ($category)',
    );
    ActivityLogService.instance.pushNotification(
      title: 'Report submitted',
      body: 'Your ${categories[category]} report was sent to NetTrace admins.',
      category: 'security',
    );
  }
}
