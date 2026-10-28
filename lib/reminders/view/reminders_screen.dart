import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../TimeTable/model/timetable_subject.dart';
import '../../TimeTable/provider/timetable_provider.dart';
import '../model/class_reminder.dart';
import 'widgets/add_reminder_modal.dart';
import 'widgets/reminder_filter_tab.dart';
import 'widgets/reminder_tile.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _muted = Color(0xFF6B7280);

String _formatDateHeader(DateTime d) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
}

String _weekdayName(int day) {
  const days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday',
  ];
  if (day >= 1 && day <= 7) {
    return days[day - 1];
  }
  return 'Day $day';
}

class _DayGroup {
  final String label;
  final String dateText;
  final List<ClassReminder> items;

  _DayGroup({
    required this.label,
    required this.dateText,
    required this.items,
  });
}

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() {
    return _RemindersScreenState();
    
  }
}

class _RemindersScreenState extends ConsumerState<RemindersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _showUpcoming = true;
  bool _nudgeEnabled = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChange);
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) {
      return;
    }
    setState(() {
      _showUpcoming = _tabController.index == 0;
    });
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openAddReminder(List<TimetableSubject> subjects) async {
    final reminder = await AddReminderModal.show(context, subjects);
    if (reminder == null || !mounted) {
      return;
    }

    try {
      const channel = MethodChannel('classo/dnd');
      await channel.invokeMethod('scheduleClassReminders', {
        'reminders': [
          {
            'id': reminder.id.hashCode & 0x7FFFFFFF,
            'timeMillis': reminder.reminderTime.millisecondsSinceEpoch,
            'title': '${reminder.courseCode} • ${reminder.title}',
            'message':
                'Starting in ${reminder.minutesBefore} minutes at ${reminder.location}',
          }
        ],
      });
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Reminder set for ${reminder.title} (${reminder.minutesBefore}m before)',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  List<ClassReminder> _sampleReminders() {
    final now = DateTime.now();
    return [
      ClassReminder(
        id: 'rem_1',
        title: 'Data Structures',
        courseCode: 'CS 201',
        type: 'lecture',
        location: 'Tech Hall 204',
        classTime: DateTime(now.year, now.month, now.day, 9, 30),
        minutesBefore: 10,
        colorValue: 0xFFCFE0FA,
      ),
      ClassReminder(
        id: 'rem_2',
        title: 'Design Studio',
        courseCode: 'DES 110',
        type: 'studio',
        location: 'Arts Building, Studio 3',
        classTime: DateTime(now.year, now.month, now.day, 11, 0),
        minutesBefore: 10,
        colorValue: 0xFFFF7F66,
      ),
      ClassReminder(
        id: 'rem_3',
        title: 'Applied Statistics',
        courseCode: 'STAT 210',
        type: 'lecture',
        location: 'Science Centre 108',
        classTime: DateTime(now.year, now.month, now.day, 14, 0),
        minutesBefore: 10,
        colorValue: 0xFFB7E8CF,
      ),
      ClassReminder(
        id: 'rem_4',
        title: 'Microeconomics',
        courseCode: 'ECON 101',
        type: 'lecture',
        location: 'Business Hall 112',
        classTime: DateTime(now.year, now.month, now.day + 1, 9, 0),
        minutesBefore: 10,
        colorValue: 0xFFFFE29A,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(timetableProvider);
    final text = Theme.of(context).textTheme;

    // Use timetable subjects if present, otherwise fallback to design sample
    final now = DateTime.now();
    final List<ClassReminder> reminders;

    if (subjects.isNotEmpty) {
      final generated = <ClassReminder>[];
      for (final s in subjects) {
        // Compute next occurrence of subject's weekday
        var daysUntil = s.weekday - now.weekday;
        if (daysUntil < 0) {
          daysUntil += 7;
        }
        final targetDate = now.add(Duration(days: daysUntil));
        final classTime = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          s.startHour,
          s.startMinute,
        );

        generated.add(
          ClassReminder(
            id: 'rem_${s.id}',
            subjectId: s.id,
            title: s.title,
            courseCode: s.courseCode,
            type: s.type,
            location: '${s.building} ${s.room}',
            classTime: classTime,
            minutesBefore: 10,
            colorValue: s.colorValue,
          ),
        );
      }
      generated.sort((a, b) {
        return a.classTime.compareTo(b.classTime);
      });
      reminders = generated;
    } else {
      reminders = _sampleReminders();
    }

    final filteredReminders = reminders.where((r) {
      if (_showUpcoming) {
        return r.isUpcoming(now);
      }
      return !r.isUpcoming(now);
    }).toList();

    final groups = <_DayGroup>[];
    for (final r in filteredReminders) {
      final rDay = DateTime(r.classTime.year, r.classTime.month, r.classTime.day);
      final today = DateTime(now.year, now.month, now.day);
      final daysDiff = rDay.difference(today).inDays;

      final String label;
      if (daysDiff == 0) {
        label = 'Today';
      } else if (daysDiff == 1) {
        label = 'Tomorrow';
      } else {
        label = _weekdayName(r.classTime.weekday);
      }

      final dateText = _formatDateHeader(r.classTime);
      final matches = groups.where((g) {
        return g.dateText == dateText;
      }).toList();

      if (matches.isNotEmpty) {
        matches.first.items.add(r);
      } else {
        groups.add(_DayGroup(label: label, dateText: dateText, items: [r]));
      }
    }

    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            // Top Title + Add Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('A little heads-up', style: text.headlineLarge),
                    const SizedBox(height: 4),
                    Text(
                      'Less last-minute. More on time.',
                      style: text.bodyLarge?.copyWith(color: _muted),
                    ),
                  ],
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.add, color: _dark),
                    onPressed: () {
                      _openAddReminder(subjects);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 35),

            // Upcoming / Past Segmented Pill Selector
            ReminderFilterTab(controller: _tabController),
            const SizedBox(height: 16),

            // Notifications Allowed Status Pill
            const Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: Color(0xFF2E7D32),
                  size: 18,
                ),
                SizedBox(width: 8),
                Text(
                  'Notifications allowed',
                  style: TextStyle(
                    color: Color(0xFF2E7D32),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Dynamic Day Sections
            for (final group in groups) ...[
              Padding(
                padding: const EdgeInsets.only(top: 20, bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      group.label,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _dark,
                      ),
                    ),
                    Text(
                      group.dateText,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _blue.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              for (final r in group.items) ReminderTile(reminder: r),
            ],
            if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    _showUpcoming ? 'No upcoming reminders' : 'No past reminders',
                    style: text.bodyMedium?.copyWith(color: _muted),
                  ),
                ),
              ),
            const SizedBox(height: 28),

            // Bottom "A nudge for every class" Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFE3EDFE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'A nudge for every class',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _dark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Default reminder: 10 minutes before',
                          style: text.bodySmall?.copyWith(color: _muted),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _nudgeEnabled,
                    activeTrackColor: _blue,
                    activeColor: Colors.white,
                    onChanged: (bool value) {
                      setState(() {
                        _nudgeEnabled = value;
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

