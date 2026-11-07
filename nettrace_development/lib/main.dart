import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nettrace_development/account_setup.dart';

import 'package:nettrace_development/load_assets_screen.dart';
import 'package:nettrace_development/login_page.dart';
import 'package:nettrace_development/main_menu.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Fullscreen immersive game mode (removes status bar, nav bar, and black camera letterboxing)
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // Force landscape orientation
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
      initialRoute: '/',
      routes: {
        '/': (context) => const LoadAssetsScreen(),
        '/login': (context) => const LoginPage(),
        '/login/accSetp': (context) => const AccountSetup(),
        '/login/accSetp/mainMenu': (context) => const MainMenu(),
      },
    );
  }
}
