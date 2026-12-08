import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/account_setup.dart';
import 'package:nettrace_development/admin/admin_dashboard_screen.dart';
import 'package:nettrace_development/campaign/isometric_campus_screen.dart';
import 'package:nettrace_development/classroom/classroom_screen.dart';
import 'package:nettrace_development/firebase_options.dart';
import 'package:nettrace_development/load_assets_screen.dart';
import 'package:nettrace_development/login_page.dart';
import 'package:nettrace_development/main_menu.dart';
import 'package:nettrace_development/sandbox/sandbox_screen.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/services/offline_guard_service.dart';
import 'package:nettrace_development/state/app_providers.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/account_restriction_overlay.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/leaderboard_screen.dart';
import 'package:nettrace_development/widget/nettrace_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await PlayerDatabaseService.instance.init();

  // Bound decoded Flutter image cache to conserve mobile RAM alongside Flame atlases.
  PaintingBinding.instance.imageCache
    ..maximumSize = 120
    ..maximumSizeBytes = 64 << 20;

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Color(0xFF070D18),
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]).then((_) {
    unawaited(GameAudioService.instance.initialize());
    runApp(const MyApp());
  });
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    OfflineGuardService.instance.start(
      navigatorKey: MyApp.navigatorKey,
      scaffoldMessengerKey: MyApp.scaffoldMessengerKey,
    );
    PlayerDatabaseService.instance.onAccountRestricted = (restriction) {
      unawaited(
        AccountModerationGuard.instance.enforce(
          restriction: restriction,
          navigatorKey: MyApp.navigatorKey,
        ),
      );
    };
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        OfflineGuardService.instance.checkAndEnforce(
          navigatorKey: MyApp.navigatorKey,
          scaffoldMessengerKey: MyApp.scaffoldMessengerKey,
        ),
      );
    }
  }

  @override
  void dispose() {
    OfflineGuardService.instance.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return NetTraceProviders(
      child: MaterialApp(
      navigatorKey: MyApp.navigatorKey,
      scaffoldMessengerKey: MyApp.scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      title: 'NetTrace',
      // NetTraceTheme.apply styles inputs, buttons, dropdowns, radios,
      // tooltips, and snack bars so stock widgets match the game panels.
      theme: NetTraceTheme.apply(
        ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: Colors.black,
          pageTransitionsTheme: PageTransitionsTheme(
            builders: {
              for (final platform in TargetPlatform.values)
                platform: reduceMotion
                    ? const GamePageTransitions(reduceMotion: true)
                    : switch (platform) {
                        TargetPlatform.android =>
                          const PredictiveBackPageTransitionsBuilder(
                            fallbackColor: Color(0xFF070D18),
                          ),
                        TargetPlatform.iOS || TargetPlatform.macOS =>
                          const CupertinoPageTransitionsBuilder(),
                        _ => const GamePageTransitions(),
                      },
            },
          ),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFF3A833),
            secondary: Color(0xFF5C6BC0),
            surface: Color(0xFF141C2E),
          ),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoadAssetsScreen(),
        '/login': (context) => const LoginPage(),
        '/account-setup': (context) => const AccountSetup(),
        '/main-menu': (context) => const MainMenu(),
        '/sandbox': (context) => const SandboxScreen(),
        '/instructor': (context) => const InstructorScreen(),
        '/admin': (context) => const AdminDashboardScreen(),
        '/leaderboard': (context) => const LeaderboardScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/campaign') {
          final save = settings.arguments is CampaignSaveSlot
              ? settings.arguments as CampaignSaveSlot
              : null;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => IsometricCampusScreen(initialSave: save),
          );
        }
        return null;
      },
      ),
    );
  }
}
