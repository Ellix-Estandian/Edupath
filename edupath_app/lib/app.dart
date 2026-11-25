import 'package:flutter/material.dart';

import 'features/auth/login_page.dart';
import 'core/theme/app_theme.dart';

class ModstyApp extends StatelessWidget {
  const ModstyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Modsty',
      theme: AppTheme.lightTheme,
      home: const LoginPage(),
    );
  }
}
