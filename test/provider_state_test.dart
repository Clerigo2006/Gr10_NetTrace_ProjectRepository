import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' as riverpod;
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/services/admin_service.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/services/security_report_service.dart';
import 'package:nettrace_development/state/app_providers.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/state/firebase_providers.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'NetTraceProviders exposes shared services and supports selective rebuilds',
    (tester) async {
      NetTraceAppState.instance.setProfile(
        fullName: 'Provider Tester',
        nickname: 'ALPHA',
        isGuest: false,
      );
      PlayerDatabaseService.instance.syncStatus.value =
          PlayerSyncStatus.cloudSynced;

      int nicknameBuilds = 0;

      await tester.pumpWidget(
        NetTraceProviders(
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  Selector<NetTraceAppState, String>(
                    selector: (_, state) => state.nickname,
                    builder: (_, nickname, _) {
                      nicknameBuilds++;
                      return Text('NICK:$nickname');
                    },
                  ),
                  Builder(
                    builder: (ctx) => Text(
                      'SYNC:${ctx.watchSyncStatus().name}|'
                      'UPDATES:${ctx.readGameUpdates().updates.length}|'
                      'ADMIN:${ctx.readAdminService() == AdminService.instance}|'
                      'LOG:${ctx.readActivityLog() == ActivityLogService.instance}',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('NICK:ALPHA'), findsOneWidget);
      expect(find.textContaining('SYNC:cloudSynced'), findsOneWidget);
      expect(find.textContaining('ADMIN:true'), findsOneWidget);
      expect(find.textContaining('LOG:true'), findsOneWidget);
      expect(nicknameBuilds, 1);

      // Unrelated state mutation should NOT rebuild the nickname Selector.
      NetTraceAppState.instance.saveScratchpad('unrelated update');
      await tester.pump();
      expect(nicknameBuilds, 1);

      // Nickname mutation DOES rebuild the Selector.
      NetTraceAppState.instance.setProfile(
        fullName: 'Provider Tester',
        nickname: 'BETA',
        isGuest: false,
      );
      await tester.pump();
      expect(find.text('NICK:BETA'), findsOneWidget);
      expect(nicknameBuilds, 2);
    },
  );

  testWidgets(
    'NetTraceProviderContext helpers fall back cleanly when NetTraceProviders is absent',
    (tester) async {
      NetTraceAppState.instance.setProfile(
        fullName: 'Fallback Tester',
        nickname: 'FALLBACK',
        isGuest: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Text('USER:${ctx.watchAppState().nickname}'),
          ),
        ),
      );

      expect(find.text('USER:FALLBACK'), findsOneWidget);
    },
  );

  testWidgets(
    'Riverpod Firebase layer exposes service providers, live sync stream, and overrides',
    (tester) async {
      PlayerDatabaseService.instance.syncStatus.value = PlayerSyncStatus.idle;

      await tester.pumpWidget(
        NetTraceProviders(
          riverpodOverrides: [
            isCurrentUserAdminProvider.overrideWith((ref) async => true),
          ],
          child: MaterialApp(
            home: riverpod.Consumer(
              builder: (context, ref, _) {
                final sync = ref.watch(playerSyncStatusProvider);
                final isAdmin = ref.watch(isCurrentUserAdminProvider);
                final authOk = ref.read(authServiceProvider) == AuthService.instance;
                final reportOk =
                    ref.read(securityReportServiceProvider) ==
                    SecurityReportService.instance;
                return Text(
                  'SYNC:${sync.value?.name ?? "loading"}|'
                  'ADMIN:${isAdmin.value}|'
                  'AUTH:$authOk|REPORT:$reportOk',
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('SYNC:idle|ADMIN:true|AUTH:true|REPORT:true'), findsOneWidget);

      PlayerDatabaseService.instance.syncStatus.value =
          PlayerSyncStatus.cloudSynced;
      await tester.pumpAndSettle();
      expect(
        find.text('SYNC:cloudSynced|ADMIN:true|AUTH:true|REPORT:true'),
        findsOneWidget,
      );
    },
  );
}
