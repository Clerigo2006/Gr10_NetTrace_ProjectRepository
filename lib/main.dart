import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/account_setup.dart';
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
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';
import 'package:nettrace_development/widget/game_transitions.dart';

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
      systemNavigationBarColor: NetColors.night,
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
    return MaterialApp(
      navigatorKey: MyApp.navigatorKey,
      scaffoldMessengerKey: MyApp.scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      title: 'NetTrace',
      theme: netTraceTheme(
        transitions: PageTransitionsTheme(
          builders: {
            for (final platform in TargetPlatform.values)
              platform: reduceMotion
                  ? const GamePageTransitions(reduceMotion: true)
                  : switch (platform) {
                      TargetPlatform.android =>
                        const PredictiveBackPageTransitionsBuilder(
                          fallbackColor: NetColors.night,
                        ),
                      TargetPlatform.iOS || TargetPlatform.macOS =>
                        const CupertinoPageTransitionsBuilder(),
                      _ => const GamePageTransitions(),
                    },
          },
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
    );
  }
}
