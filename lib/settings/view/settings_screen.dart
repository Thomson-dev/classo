import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../TimeTable/model/timetable_subject.dart';
import '../../TimeTable/provider/timetable_provider.dart';
import '../model/app_settings.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _muted = Color(0xFF6B7280);

String _formatTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  final period = t.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() {
    return _SettingsScreenState();
  }
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('classo/dnd');
  var _settings = const AppSettings();
  bool _isSystemDndActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkDndPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDndPermission();
    }
  }

  Future<void> _checkDndPermission() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      final isGranted = await _channel.invokeMethod<bool>('isDndGranted');
      final isActive = await _channel.invokeMethod<bool>('isDndActive');
      if (mounted) {
        setState(() {
          if (isGranted != null) {
            _settings = _settings.copyWith(hasDndPermission: isGranted);
          }
          if (isActive != null) {
            _isSystemDndActive = isActive;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleSystemDnd(bool enable) async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      final success = await _channel.invokeMethod<bool>(
        'setDndMode',
        {'enable': enable},
      );
      if (mounted && success == true) {
        setState(() {
          _isSystemDndActive = enable;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enable
                  ? 'Do Not Disturb turned ON (phone silenced)'
                  : 'Do Not Disturb turned OFF (sound restored)',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _openDndSettings() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('DND control is supported on Android devices.'),
        ),
      );
      return;
    }
    try {
      await _channel.invokeMethod('openDndSettings');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open Android settings.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final platformName = isAndroid ? 'Android' : 'iOS';

    final subjects = ref.watch(timetableProvider);
    final now = DateTime.now();

    // 1. Check if any class is currently ongoing today
    TimetableSubject? ongoingSubject;
    DateTime? ongoingEnd;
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
        if (now.isAfter(start) && now.isBefore(end)) {
          ongoingSubject = s;
          ongoingEnd = end;
          break;
        }
      }
    }

    // 2. Find the earliest upcoming class
    DateTime? nextStart;
    DateTime? nextEnd;
    if (ongoingSubject == null && subjects.isNotEmpty) {
      final upcoming = <Map<String, dynamic>>[];
      for (final s in subjects) {
        var daysUntil = s.weekday - now.weekday;
        if (daysUntil < 0) {
          daysUntil += 7;
        }
        final classDay = now.add(Duration(days: daysUntil));
        final start = DateTime(
          classDay.year,
          classDay.month,
          classDay.day,
          s.startHour,
          s.startMinute,
        );
        final end = DateTime(
          classDay.year,
          classDay.month,
          classDay.day,
          s.endHour,
          s.endMinute,
        );
        if (start.isAfter(now)) {
          upcoming.add({'start': start, 'end': end});
        }
      }
      if (upcoming.isNotEmpty) {
        upcoming.sort((a, b) {
          return (a['start'] as DateTime).compareTo(b['start'] as DateTime);
        });
        nextStart = upcoming.first['start'] as DateTime;
        nextEnd = upcoming.first['end'] as DateTime;
      }
    }

    // 3. Determine status text
    final bool isDndActive =
        ongoingSubject != null && _settings.scheduleDndForClasses;
    final String statusTitle;
    final String statusSubtitle;

    if (isDndActive) {
      statusTitle = 'Do Not Disturb is on';
      statusSubtitle =
          'Active until ${_formatTime(ongoingEnd!)} (${ongoingSubject.courseCode})';
    } else if (!_settings.scheduleDndForClasses) {
      statusTitle = 'Do Not Disturb disabled';
      statusSubtitle = 'Class-time focus is paused';
    } else if (nextStart != null && nextEnd != null) {
      statusTitle = 'Do Not Disturb is off';
      statusSubtitle =
          'Next class window: ${_formatTime(nextStart)} – ${_formatTime(nextEnd)}';
    } else {
      statusTitle = 'Do Not Disturb is off';
      statusSubtitle = 'No upcoming classes scheduled';
    }

    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            // 1. Header: Title + Subtitle + Profile Avatar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your settings', style: text.headlineLarge),
                      const SizedBox(height: 4),
                      Text(
                        'Make room to focus. We\'ll handle the quiet.',
                        style: text.bodyLarge?.copyWith(color: _muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black12),
                  ),
                  child: const Icon(Icons.person_outline, color: _dark),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 2. Status Banner (DND Status)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDndActive ? _blue : const Color(0xFFE3EDFE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.nightlight_outlined,
                      color: _blue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusTitle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isDndActive ? Colors.white : _dark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          statusSubtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDndActive ? Colors.white70 : _muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 3. Section Label: CLASS-TIME FOCUS
            const Text(
              'CLASS-TIME FOCUS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: _blue,
              ),
            ),
            const SizedBox(height: 12),

            // 4. Schedule DND for classes Switch Row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Schedule DND for classes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _settings.hasDndPermission
                            ? 'Active during class hours'
                            : 'Enabled in Classo · waiting for access',
                        style: text.bodySmall?.copyWith(color: _muted),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _settings.scheduleDndForClasses,
                  activeTrackColor: _blue,
                  activeColor: Colors.white,
                  onChanged: (bool value) {
                    setState(() {
                      _settings =
                          _settings.copyWith(scheduleDndForClasses: value);
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 5. When / Timing Info Rows
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('When', style: text.bodyMedium?.copyWith(color: _muted)),
                Text(
                  _settings.dndWhen,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _dark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Timing', style: text.bodyMedium?.copyWith(color: _muted)),
                Text(
                  _settings.dndTiming,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _dark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // 6. DND Permission Card (Yellow warning if not granted, green badge if granted)
            if (!_settings.hasDndPermission) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE79A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.shield_outlined, color: _dark, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'DND access not allowed',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _dark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Allow Do Not Disturb access in $platformName settings. Until then, Classo can\'t start or end DND for your classes.',
                      style: text.bodySmall?.copyWith(
                        color: _dark.withValues(alpha: 0.8),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _openDndSettings,
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: Text(
                          'Open $platformName settings',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ] else ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: _isSystemDndActive
                              ? _blue
                              : const Color(0xFF2E7D32),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _isSystemDndActive
                              ? 'Phone silenced (DND on)'
                              : 'DND access granted',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _isSystemDndActive
                                ? _blue
                                : const Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () {
                        _toggleSystemDnd(!_isSystemDndActive);
                      },
                      child: Text(
                        _isSystemDndActive ? 'Turn off' : 'Test silence',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // 7. Footer Info Note
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 16, color: _muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Alarms, calls and other exceptions follow your $platformName Do Not Disturb preferences.',
                    style: text.bodySmall?.copyWith(color: _muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(color: Colors.black12, height: 1),
            const SizedBox(height: 16),

            // 8. Notifications Row
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_none_outlined,
                      color: _dark,
                      size: 22,
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                    ),
                    Text(
                      _settings.notificationsAllowed ? 'Allowed' : 'Off',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _muted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.grey,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // 9. Appearance Row
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.palette_outlined,
                      color: _dark,
                      size: 22,
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text(
                        'Appearance',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                    ),
                    Text(
                      _settings.appearance,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _muted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.grey,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

