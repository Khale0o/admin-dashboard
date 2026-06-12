import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'widgets/admin_shell.dart';
import 'widgets/auth_gate.dart';

final themeModeNotifier = ValueNotifier(ThemeMode.light);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  runApp(const SmartParkAdminApp());
}

class SmartParkAdminApp extends StatelessWidget {
  const SmartParkAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SmartPark Admin',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: kIsWeb
              ? const AuthGate(child: AdminShell())
              : const _WebOnlyUnsupportedScreen(),
        );
      },
    );
  }
}

class _WebOnlyUnsupportedScreen extends StatelessWidget {
  const _WebOnlyUnsupportedScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('SmartPark Admin is configured for Flutter Web only.'),
      ),
    );
  }
}
