import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/admin_service.dart';
import 'package:nettrace_development/services/app_config_service.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/services/leaderboard_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/services/sandbox_presets_service.dart';
import 'package:nettrace_development/services/security_report_service.dart';
import 'package:nettrace_development/services/study_notes_service.dart';

/// Riverpod providers for NetTrace's Firebase service layer.
///
/// Gameplay simulation models (`SandboxTopology`, `OroquietaCampaignController`,
/// and Flame's `OroquietaFlameGame`) stay lean on Flutter's `ChangeNotifier` /
/// `Provider`, while Firebase async/stream data lives in Riverpod so future
/// real-time features (leaderboards, live classroom grading, chat) can build on
/// `AsyncValue` and `StreamProvider` with compile-safe overrides in tests.

final playerDatabaseServiceProvider = Provider<PlayerDatabaseService>(
  (ref) => PlayerDatabaseService.instance,
);

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService.instance,
);

final adminServiceProvider = Provider<AdminService>(
  (ref) => AdminService.instance,
);

final gameUpdatesServiceProvider = Provider<GameUpdatesService>(
  (ref) => GameUpdatesService.instance,
);

final securityReportServiceProvider = Provider<SecurityReportService>(
  (ref) => SecurityReportService.instance,
);

final activityLogServiceProvider = Provider<ActivityLogService>(
  (ref) => ActivityLogService.instance,
);

final appConfigServiceProvider = Provider<AppConfigService>(
  (ref) => AppConfigService.instance,
);

/// Fetches live runtime config (`appConfig/runtime`) from Firestore.
final appRuntimeConfigProvider = FutureProvider.autoDispose<AppRuntimeConfig>((
  ref,
) {
  final configService = ref.watch(appConfigServiceProvider);
  return configService.fetch();
});

final leaderboardServiceProvider = Provider<LeaderboardService>(
  (ref) => LeaderboardService.instance,
);

/// Fetches top campus rankings from Firestore `leaderboards/{uid}`.
final leaderboardEntriesProvider =
    FutureProvider.autoDispose<List<LeaderboardEntry>>((ref) {
      final service = ref.watch(leaderboardServiceProvider);
      return service.fetchTop();
    });

final sandboxPresetsServiceProvider = Provider<SandboxPresetsService>(
  (ref) => SandboxPresetsService.instance,
);

final studyNotesServiceProvider = Provider<StudyNotesService>(
  (ref) => StudyNotesService.instance,
);

/// Fetches dynamic study notes overrides from Firestore `studyNotes`.
final remoteStudyNotesProvider =
    FutureProvider.autoDispose<List<RemoteStudyNote>>((ref) {
      final service = ref.watch(studyNotesServiceProvider);
      return service.fetchNotes();
    });

/// Streams live cloud sync status transitions from [PlayerDatabaseService].
final playerSyncStatusProvider = StreamProvider<PlayerSyncStatus>((ref) {
  final db = ref.watch(playerDatabaseServiceProvider);
  final controller = StreamController<PlayerSyncStatus>();

  void emit() {
    if (!controller.isClosed) {
      controller.add(db.syncStatus.value);
    }
  }

  emit();
  db.syncStatus.addListener(emit);
  ref.onDispose(() {
    db.syncStatus.removeListener(emit);
    controller.close();
  });
  return controller.stream;
});

/// Resolves whether the active signed-in Firebase account has admin access.
final isCurrentUserAdminProvider = FutureProvider.autoDispose<bool>((ref) {
  final adminService = ref.watch(adminServiceProvider);
  return adminService.isCurrentUserAdmin();
});

/// Loads the live Firebase Admin Dashboard snapshot (`users`, `classrooms`,
/// `tasks`, `securityReports`, `gameUpdates`, and `userActivityLogs`).
final adminDashboardSnapshotProvider =
    FutureProvider.autoDispose<AdminDashboardSnapshot>((ref) {
      final adminService = ref.watch(adminServiceProvider);
      return adminService.fetchDashboard();
    });

/// Fetches and merges Firestore `gameUpdates` into player notifications.
final gameUpdatesProvider =
    FutureProvider.autoDispose<List<GameUpdateEntry>>((ref) {
      final updatesService = ref.watch(gameUpdatesServiceProvider);
      return updatesService.loadAndMergeNotifications();
    });
