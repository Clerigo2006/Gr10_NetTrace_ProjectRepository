import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/account_setup.dart';
import 'package:nettrace_development/campaign/isometric_campus_screen.dart';
import 'package:nettrace_development/firebase_options.dart';
import 'package:nettrace_development/load_assets_screen.dart';
import 'package:nettrace_development/login_page.dart';
import 'package:nettrace_development/main_menu.dart';
import 'package:nettrace_development/sandbox/sandbox_screen.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/state/app_state.dart';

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
    runApp(const MyApp());
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NetTrace',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFF3A833),
          secondary: Color(0xFF5C6BC0),
          surface: Color(0xFF141C2E),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF141C2E),
          contentTextStyle: TextStyle(
            fontFamily: 'Silkscreen',
            color: Colors.white,
            fontSize: 11,
          ),
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Color(0xFF546082), width: 2),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoadAssetsScreen(),
        '/login': (context) => const LoginPage(),
        '/account-setup': (context) => const AccountSetup(),
        '/main-menu': (context) => const MainMenu(),
        '/sandbox': (context) => const SandboxScreen(),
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
