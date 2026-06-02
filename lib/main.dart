import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'pages/login_page.dart';
import 'pages/admin_home.dart';
import 'package:adminapp/services/remote/supabase_service.dart';
import 'providers/theme_provider.dart';
import 'core/logging/app_logger.dart';
import 'core/widgets/auth_guard_widget.dart';

import 'services/system/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize structured logging
  AppLogger.init(enabled: true);
  AppLogger.info('Application starting...', tag: 'Main');

  await SupabaseService.initialize();
  await NotificationService.init();

  AppLogger.info('Supabase initialized successfully', tag: 'Main');

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'PT Tejacipta Rekasarana',
      debugShowCheckedModeBanner: false,
      theme: themeProvider.themeData,
      routes: {
        '/login': (context) => const LoginPage(),
      },
      home: SupabaseService.isLoggedIn
          ? const AuthGuardWidget(child: AdminHome())
          : const LoginPage(),
    );
  }
}
