import 'package:classo/navigation/main_shell.dart';
import 'package:classo/theme/app_theme.dart';
import 'package:flutter/material.dart';

class ClassoApp extends StatelessWidget {
  const ClassoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Classo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const MainShell(),
    );
  }
}

