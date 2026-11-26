import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  Future<void> init() async {
    await _analytics.setAnalyticsCollectionEnabled(true);
  }

  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    await _analytics.logEvent(
      name: name,
      parameters: parameters,
    );
  }

  Future<void> logOnboardingCompleted() async {
    await logEvent(name: 'onboarding_completed');
  }

  Future<void> logClassAdded({
    required String courseCode,
    required String title,
  }) async {
    await logEvent(
      name: 'class_added',
      parameters: {
        'course_code': courseCode,
        'title': title,
      },
    );
  }

  Future<void> logScreenView(String screenName) async {
    await _analytics.logScreenView(screenName: screenName);
    // Also log a standard event so it appears in standard event tables immediately
    await _analytics.logEvent(
      name: 'screen_visit',
      parameters: {'screen_name': screenName},
    );
  }

  Future<void> logDndAutoTriggered({required bool isActivated}) async {
    await logEvent(
      name: isActivated ? 'dnd_auto_activated' : 'dnd_auto_deactivated',
    );
  }

  Future<void> logReminderToggled({
    required String title,
    required bool isEnabled,
  }) async {
    await logEvent(
      name: 'reminder_toggled',
      parameters: {
        'title': title,
        'is_enabled': isEnabled ? 1 : 0,
      },
    );
  }
}

