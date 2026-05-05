import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'theme.dart';
import 'providers/app_providers.dart';
import 'screens/auth_screen.dart';
import 'screens/shell_screen.dart';
import 'screens/settings_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  
  await NotificationService().initialize();
  await NotificationService().scheduleDailyExpenseReminder();

  runApp(const ProviderScope(child: SalaryPilotApp()));
}

class SalaryPilotApp extends ConsumerWidget {
  const SalaryPilotApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    
    return MaterialApp(
      title: 'SalaryPilot',
      debugShowCheckedModeBanner: false,
      theme: SPTheme.lightTheme,
      darkTheme: SPTheme.darkTheme,
      themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
      home: const AppRouter(),
    );
  }
}

class AppRouter extends ConsumerWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(isLoggedInProvider).when(
      loading: () => const _SplashScreen(),
      error:   (_, __) => const AuthScreen(),
      data:    (isLoggedIn) => isLoggedIn ? const ShellScreen() : const AuthScreen(),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: SPTheme.bg(context),
    body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
          color: SPTheme.accent, borderRadius: BorderRadius.circular(17)),
        child: Icon(Icons.trending_up_rounded, color: Colors.black, size: 32),
      ),
      const SizedBox(height: 20),
      Text('SalaryPilot', style: SPTheme.headline(context, 20)),
      const SizedBox(height: 8),
      Text('Loading your plan...', style: SPTheme.body(context, 13)),
    ])),
  );
}
