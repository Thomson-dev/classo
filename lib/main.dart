import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'database/app_database.dart';
import 'firebase_options.dart';
import 'shared/analytics_service.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AnalyticsService.instance.init();

  final isCompleted = await AppDatabase.instance.isOnboardingCompleted();
  runApp(
    ProviderScope(
      child: ClassoApp(showOnboarding: !isCompleted),
    ),
  );
}
