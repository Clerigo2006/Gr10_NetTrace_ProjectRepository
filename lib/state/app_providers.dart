import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' as riverpod;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/admin_service.dart';
import 'package:nettrace_development/services/game_updates_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:provider/provider.dart';

/// Root state container combining:
/// - Riverpod [riverpod.ProviderScope] for the Firebase async/stream service layer
/// - `provider` [MultiProvider] for lean `ChangeNotifier` / `ValueNotifier` UI
///   and Flame gameplay controllers.
class NetTraceProviders extends StatelessWidget {
  const NetTraceProviders({
    super.key,
    required this.child,
    this.appState,
    this.activityLog,
    this.gameUpdates,
    this.adminService,
    this.syncStatus,
    this.riverpodOverrides = const [],
  });

  final Widget child;
  final NetTraceAppState? appState;
  final ActivityLogService? activityLog;
  final GameUpdatesService? gameUpdates;
  final AdminService? adminService;
  final ValueNotifier<PlayerSyncStatus>? syncStatus;
  final List<Override> riverpodOverrides;

  @override
  Widget build(BuildContext context) {
    return riverpod.ProviderScope(
      overrides: riverpodOverrides,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<NetTraceAppState>.value(
            value: appState ?? NetTraceAppState.instance,
          ),
          ChangeNotifierProvider<ActivityLogService>.value(
            value: activityLog ?? ActivityLogService.instance,
          ),
          ChangeNotifierProvider<GameUpdatesService>.value(
            value: gameUpdates ?? GameUpdatesService.instance,
          ),
          ChangeNotifierProvider<AdminService>.value(
            value: adminService ?? AdminService.instance,
          ),
          ValueListenableProvider<PlayerSyncStatus>.value(
            value: syncStatus ?? PlayerDatabaseService.instance.syncStatus,
          ),
        ],
        child: child,
      ),
    );
  }
}

/// Safe Provider lookup helpers that use scoped Providers when [NetTraceProviders]
/// is present and fall back to the singleton instance in isolated widget tests.
extension NetTraceProviderContext on BuildContext {
  NetTraceAppState readAppState() {
    try {
      return Provider.of<NetTraceAppState>(this, listen: false);
    } on ProviderNotFoundException {
      return NetTraceAppState.instance;
    }
  }

  NetTraceAppState watchAppState() {
    try {
      return Provider.of<NetTraceAppState>(this, listen: true);
    } on ProviderNotFoundException {
      return NetTraceAppState.instance;
    }
  }

  ActivityLogService readActivityLog() {
    try {
      return Provider.of<ActivityLogService>(this, listen: false);
    } on ProviderNotFoundException {
      return ActivityLogService.instance;
    }
  }

  ActivityLogService watchActivityLog() {
    try {
      return Provider.of<ActivityLogService>(this, listen: true);
    } on ProviderNotFoundException {
      return ActivityLogService.instance;
    }
  }

  GameUpdatesService readGameUpdates() {
    try {
      return Provider.of<GameUpdatesService>(this, listen: false);
    } on ProviderNotFoundException {
      return GameUpdatesService.instance;
    }
  }

  AdminService readAdminService() {
    try {
      return Provider.of<AdminService>(this, listen: false);
    } on ProviderNotFoundException {
      return AdminService.instance;
    }
  }

  PlayerSyncStatus watchSyncStatus() {
    try {
      return Provider.of<PlayerSyncStatus>(this, listen: true);
    } on ProviderNotFoundException {
      return PlayerDatabaseService.instance.syncStatus.value;
    }
  }
}
