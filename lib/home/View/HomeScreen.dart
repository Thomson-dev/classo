import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../TimeTable/model/timetable_subject.dart';
import '../../TimeTable/provider/timetable_provider.dart';
import '../../TimeTable/view/class_details_screen.dart';
import '../model/home.dart';
import 'widget/Header.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _lightBlue = Color(0xFFCFE0FA);
const _yellow = Color(0xFFFFE29A);
const _dark = Color(0xFF1B2540);

// Simple file-level helpers accessible across all widgets in this file
String _time(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  final period = t.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

String _dateLabel(DateTime d) {
  const days = [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ];
  const months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
}

ClassSession _toSession(TimetableSubject s, DateTime date) {
  ClassType classType;
  try {
    classType = ClassType.values.byName(s.type.toLowerCase());
  } catch (_) {
    classType = ClassType.lecture;
  }
  return ClassSession(
    id: s.id,
    title: s.title,
    courseCode: s.courseCode,
    type: classType,
    start: DateTime(date.year, date.month, date.day, s.startHour, s.startMinute),
    end: DateTime(date.year, date.month, date.day, s.endHour, s.endMinute),
    building: s.building,
    room: s.room,
    colorValue: s.colorValue,
  );
}

class HomeScreen extends ConsumerWidget {
  final VoidCallback? onViewWeek;
  final VoidCallback? onOpenSettings;

  const HomeScreen({
    super.key,
    this.onViewWeek,
    this.onOpenSettings,
  });

  void _openDetails(BuildContext context, List<TimetableSubject> subjects, String sessionId) {
    final subject = subjects.firstWhere(
      (item) {
        return item.id == sessionId;
      },
      orElse: () {
        return subjects.first;
      },
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (BuildContext routeContext) {
          return ClassDetailsScreen(subject: subject);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final subjects = ref.watch(timetableProvider);

    final todaySubjects = subjects.where((s) {
      return s.weekday == now.weekday;
    }).toList();
    todaySubjects.sort((a, b) {
      final aMin = a.startHour * 60 + a.startMinute;
      final bMin = b.startHour * 60 + b.startMinute;
      return aMin.compareTo(bMin);
    });

    final todaySessions = todaySubjects.map((s) {
      return _toSession(s, now);
    }).toList();

    final day = DaySchedule(
      date: now,
      student: const Student(id: '1', name: 'Jamie Lee'),
      sessions: todaySessions,
    );

    final next = day.nextClass(now);
    final rest = day.restOfDay(now);
    final breaks = day.breaks.where((b) {
      return b.start.isAfter(now);
    }).toList();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            Header(student: day.student),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_dateLabel(day.date), style: text.labelLarge),
                      const SizedBox(height: 4),
                      Text(
                        day.greeting,
                        style: text.headlineLarge?.copyWith(fontSize: 25),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        todaySessions.isEmpty
                            ? 'No classes today. Enjoy your day!'
                            : day.summary,
                        style: text.bodyLarge,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Image.asset(
                  'assets/Campus notebook doodle.png',
                  width: 88,
                  height: 100,
                  fit: BoxFit.contain,
                ),
              ],
            ),
            if (todaySessions.isEmpty) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.wb_sunny_outlined, size: 44, color: _blue),
                    const SizedBox(height: 12),
                    Text(
                      'No classes scheduled today',
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'You have a free day! Check your full timetable to plan ahead.',
                      textAlign: TextAlign.center,
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: onViewWeek,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _blue,
                        side: const BorderSide(color: _blue),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('View Timetable'),
                    ),
                  ],
                ),
              ),
            ] else ...[
              if (next != null) ...[
                const SizedBox(height: 20),
                _UpNextCard(
                  session: next,
                  now: now,
                  onTap: () {
                    _openDetails(context, subjects, next.id);
                  },
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('The rest of your day', style: text.titleLarge),
                  TextButton(
                    onPressed: onViewWeek,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'View week →',
                      style: text.labelMedium?.copyWith(fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final s in rest)
                _SessionRow(
                  session: s,
                  onTap: () {
                    _openDetails(context, subjects, s.id);
                  },
                ),
              if (breaks.isNotEmpty) _BreakRow(freeBreak: breaks.first),
            ],
            const SizedBox(height: 16),
            _DndBanner(onTap: onOpenSettings),
          ],
        ),
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  final ClassSession session;
  final DateTime now;
  final VoidCallback? onTap;

  const _UpNextCard({
    required this.session,
    required this.now,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final mins = session.minutesUntilStart(now);
    final countdown = mins > 0 ? 'In $mins min' : 'Ongoing';

    return Card(
      color: _lightBlue,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('UP NEXT', style: text.labelLarge),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      countdown,
                      style: text.labelMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(session.title, style: text.headlineMedium),
              const SizedBox(height: 6),
              Text(
                '${_time(session.start)} – ${_time(session.end)}',
                style: text.titleMedium,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: _dark,
                  ),
                  const SizedBox(width: 4),
                  Text(session.location, style: text.bodyMedium),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${session.courseCode} / ${_typeName(session.type)}',
                    style: text.bodyMedium,
                  ),
                  IconButton.filled(
                    onPressed: onTap,
                    icon: const Icon(Icons.north_east, size: 18),
                    style: IconButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _typeName(ClassType t) {
  return t.name[0].toUpperCase() + t.name.substring(1);
}

class _SessionRow extends StatelessWidget {
  final ClassSession session;
  final VoidCallback? onTap;

  const _SessionRow({
    required this.session,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_time(session.start), style: text.titleMedium),
                        Text(_time(session.end), style: text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: Color(session.colorValue),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(session.title, style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text(session.location, style: text.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BreakRow extends StatelessWidget {
  final FreeBreak freeBreak;
  const _BreakRow({required this.freeBreak});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.coffee_outlined, color: _blue),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('A little breathing room', style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '${_time(freeBreak.start)} – ${_time(freeBreak.end)} · Time for lunch & a reset',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DndBanner extends StatelessWidget {
  final VoidCallback? onTap;

  const _DndBanner({this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      color: _yellow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.nightlight_outlined, color: _dark),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quiet classes, one step away',
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'DND is off. Allow access in Settings.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward, color: _dark),
            ],
          ),
        ),
      ),
    );
  }
}
