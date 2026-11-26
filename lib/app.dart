import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';

import 'navigation/main_shell.dart';
import 'onboarding/view/onboarding_screen.dart';
import 'theme/app_theme.dart';

class ClassoApp extends StatelessWidget {
  final bool showOnboarding;

  const ClassoApp({
    super.key,
    this.showOnboarding = true,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Classo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorObservers: [
        FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
      ],
      home: showOnboarding ? const OnboardingScreen() : const MainShell(),
    );
  }
}
