import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../TimeTable/model/timetable_subject.dart';
import '../TimeTable/provider/timetable_provider.dart';
import '../TimeTable/view/TimeTable.dart';
import '../database/app_database.dart';
import '../home/View/HomeScreen.dart';
import '../settings/view/settings_screen.dart';
import '../shared/analytics_service.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() {
    return _MainShellState();
  }
}

const _white = Color(0xFFFFFFFF);
const _blue = Color(0xFF3E64F0);
const _cream = Color(0xFFFFF6EC);

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('classo/dnd');
  int _currentIndex = 0;
  Timer? _dndTimer;

  @override
  void initState() {
    super.initState();
    FlutterNativeSplash.remove();
    WidgetsBinding.instance.addObserver(this);
    _syncDndState();
    _dndTimer = Timer.periodic(const Duration(seconds: 10), (Timer t) {
      _syncDndState();
    });
  }

  @override
  void dispose() {
    _dndTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncDndState();
    }
  }

  Future<void> _syncDndState() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      final isGranted = await _channel.invokeMethod<bool>('isDndGranted');
      if (isGranted != true) {
        return;
      }

      final isDndFeatureEnabled = await AppDatabase.instance.isDndScheduledForClasses();
      final isDndActive =
          await _channel.invokeMethod<bool>('isDndActive') ?? false;

      // If master switch is OFF, ensure DND is turned off and skip automation
      if (!isDndFeatureEnabled) {
        if (isDndActive) {
          await _channel.invokeMethod('setDndMode', {'enable': false});
        }
        return;
      }

      final subjects = ref.read(timetableProvider);
      final now = DateTime.now();

      // Check if any class is in session right now
      bool inClassNow = false;
      for (final s in subjects) {
        if (s.weekday == now.weekday) {
          final start = DateTime(
            now.year,
            now.month,
            now.day,
            s.startHour,
            s.startMinute,
          );
          final end = DateTime(
            now.year,
            now.month,
            now.day,
            s.endHour,
            s.endMinute,
          );
          if (!now.isBefore(start) && now.isBefore(end)) {
            inClassNow = true;
            break;
          }
        }
      }

      if (inClassNow) {
        if (!isDndActive) {
          await _channel.invokeMethod('setDndMode', {'enable': true});
          await AnalyticsService.instance.logDndAutoTriggered(isActivated: true);
          debugPrint('Classo DND: Class started - turned DND ON');
        }
      } else {
        if (isDndActive) {
          await _channel.invokeMethod('setDndMode', {'enable': false});
          await AnalyticsService.instance.logDndAutoTriggered(isActivated: false);
          debugPrint('Classo DND: Class ended - turned DND OFF');
        }
      }

      await _scheduleUpcomingAlarms(subjects, now);
      await _scheduleClassReminders(subjects, now);
    } catch (e) {
      debugPrint('Classo DND error: $e');
    }
  }

  Future<void> _scheduleClassReminders(
    List<TimetableSubject> subjects,
    DateTime now,
  ) async {
    final isEnabled = await AppDatabase.instance.isNudgeRemindersEnabled();
    if (!isEnabled) {
      return;
    }

    final reminders = <Map<String, dynamic>>[];
    for (final s in subjects) {
      int daysAhead = (s.weekday - now.weekday) % 7;
      if (daysAhead < 0) {
        daysAhead += 7;
      }
      var start = DateTime(
        now.year,
        now.month,
        now.day + daysAhead,
        s.startHour,
        s.startMinute,
      );

      var reminderTime = start.subtract(const Duration(minutes: 10));
      if (reminderTime.isBefore(now)) {
        start = start.add(const Duration(days: 7));
        reminderTime = start.subtract(const Duration(minutes: 10));
      }

      final location = '${s.building} ${s.room}'.trim();
      final locationText = location.isNotEmpty ? 'at $location' : 'soon';
      final reminderId = (s.id.hashCode & 0x3FFFFFFF) + 500000;
      reminders.add({
        'id': reminderId,
        'timeMillis': reminderTime.millisecondsSinceEpoch,
        'title': '${s.courseCode} • ${s.title}',
        'message': 'Starting in 10 minutes $locationText',
      });
    }

    if (reminders.isNotEmpty) {
      await _channel.invokeMethod('scheduleClassReminders', {
        'reminders': reminders,
      });
    }
  }

  Future<void> _scheduleUpcomingAlarms(
    List<TimetableSubject> subjects,
    DateTime now,
  ) async {
    final alarms = <Map<String, dynamic>>[];
    for (final s in subjects) {
      int daysAhead = (s.weekday - now.weekday) % 7;
      if (daysAhead < 0) {
        daysAhead += 7;
      }
      var start = DateTime(
        now.year,
        now.month,
        now.day + daysAhead,
        s.startHour,
        s.startMinute,
      );
      var end = DateTime(
        now.year,
        now.month,
        now.day + daysAhead,
        s.endHour,
        s.endMinute,
      );

      if (start.isBefore(now)) {
        start = start.add(const Duration(days: 7));
      }
      if (end.isBefore(now)) {
        end = end.add(const Duration(days: 7));
      }

      final baseId = (s.id.hashCode & 0x3FFFFFFF) * 2;
      alarms.add({
        'id': baseId,
        'timeMillis': start.millisecondsSinceEpoch,
        'enable': true,
        'title': '${s.courseCode} • ${s.title}',
      });
      alarms.add({
        'id': baseId + 1,
        'timeMillis': end.millisecondsSinceEpoch,
        'enable': false,
        'title': '${s.courseCode} • ${s.title}',
        'startMillis': start.millisecondsSinceEpoch,
        'endMillis': end.millisecondsSinceEpoch,
      });
    }

    if (alarms.isNotEmpty) {
      await _channel.invokeMethod('scheduleDndAlarms', {'alarms': alarms});
    }
  }

  void _onViewWeek() {
    setState(() {
      _currentIndex = 1;
    });
  }

  void _onOpenSettings() {
    setState(() {
      _currentIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<List<TimetableSubject>>(timetableProvider, (previous, next) {
      _syncDndState();
    });

    final screens = [
      HomeScreen(
        onViewWeek: _onViewWeek,
        onOpenSettings: _onOpenSettings,
      ),
      const TimetableScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: IndexedStack(index: _currentIndex, children: screens),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: _white),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72, // Increased height (default is ~56)
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: _blue,
              unselectedItemColor: Colors.grey,
              selectedFontSize: 12,
              unselectedFontSize: 12,
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
                const names = ['TodayScreen', 'TimetableScreen', 'SettingsScreen'];
                if (index >= 0 && index < names.length) {
                  AnalyticsService.instance.logScreenView(names[index]);
                }
              },
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.wb_sunny_outlined),
                  activeIcon: Icon(Icons.wb_sunny),
                  label: 'Today',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.calendar_month_outlined),
                  activeIcon: Icon(Icons.calendar_month),
                  label: 'Timetable',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.tune),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
