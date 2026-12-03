import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/alarm_provider.dart';
import 'providers/app_settings_provider.dart';
import 'providers/stats_provider.dart';
import 'theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authProvider = AuthProvider();
  await authProvider.init();
  final appSettingsProvider = AppSettingsProvider();
  await appSettingsProvider.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<AppSettingsProvider>.value(
          value: appSettingsProvider,
        ),
        ChangeNotifierProvider<AlarmProvider>(create: (_) => AlarmProvider()),
        ChangeNotifierProvider<StatsProvider>(create: (_) => StatsProvider()),
      ],
      child: const UUpApp(),
    ),
  );
}

class UUpApp extends StatelessWidget {
  const UUpApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final settings = Provider.of<AppSettingsProvider>(context);

    return MaterialApp(
      title: 'U UP',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      locale: Locale(settings.language == 'Nepali' ? 'ne' : 'en'),
      home: auth.isLoggedIn ? const DashboardScreen() : const LoginScreen(),
    );
  }
}
