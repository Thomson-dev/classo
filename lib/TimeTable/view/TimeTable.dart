import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/timetable_subject.dart';
import '../provider/timetable_provider.dart';
import 'class_details_screen.dart';
import 'widgets/create_class_modal.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _muted = Color(0xFF6B7280);

const _labelWidth = 36.0; // hour labels column
const _hourHeight = 56.0; // height of one hour in the grid
const _dayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI'];

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() {
    return _TimetableScreenState();
  }
}
DateTime _findMonday(DateTime d) {
  return DateTime(d.year, d.month, d.day - (d.weekday - 1));
}

String _rangeLabel(DateTime monday) {
  final friday = monday.add(const Duration(days: 4));
  const months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
  ];
  return '${monday.day} ${months[monday.month - 1]} – ${friday.day} ${months[friday.month - 1]}';
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  late DateTime _currentMonday;

  @override
  void initState() {
    super.initState();
    _currentMonday = _findMonday(DateTime.now());
  }

  Future<void> _openAddClassModal(DateTime monday) async {
    final created = await CreateClassModal.show(context, monday);
    if (created == true) {
      await ref.read(timetableProvider.notifier).loadSubjects();
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(timetableProvider);
    final now = DateTime.now();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          children: [
            // Title + add button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Your week', style: text.headlineLarge),
                InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () {
                    _openAddClassModal(_currentMonday);
                  },
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black12),
                    ),
                    child: const Icon(Icons.add, color: _dark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${subjects.length} subject${subjects.length == 1 ? '' : 's'} scheduled',
              style: text.bodyLarge,
            ),
            const SizedBox(height: 20),

            // Week range + Today button
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      _currentMonday = _currentMonday.subtract(const Duration(days: 7));
                    });
                  },
                  icon: const Icon(Icons.chevron_left, color: _dark),
                ),
                Text(_rangeLabel(_currentMonday), style: text.titleMedium),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _currentMonday = _currentMonday.add(const Duration(days: 7));
                    });
                  },
                  icon: const Icon(Icons.chevron_right, color: _dark),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _currentMonday = _findMonday(DateTime.now());
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _blue,
                    side: const BorderSide(color: _blue),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text('Today', style: text.labelMedium),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _DayHeader(monday: _currentMonday, now: now),
            const SizedBox(height: 8),
            _Grid(
              monday: _currentMonday,
              now: now,
              subjects: subjects,
            ),
            const SizedBox(height: 16),

            // Legend
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final s in subjects)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Color(s.colorValue),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(s.courseCode, style: text.bodySmall),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // DND note
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.nightlight_outlined, color: _blue, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Class-time DND is scheduled, not active.\n'
                    'Android access is needed in Settings.',
                    style: text.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// MON 19 | TUE 20 | WED 21 (highlighted) ...
class _DayHeader extends StatelessWidget {
  final DateTime monday;
  final DateTime now;
  const _DayHeader({required this.monday, required this.now});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        const SizedBox(width: _labelWidth),
        for (var i = 0; i < 5; i++)
          Expanded(
            child: Builder(
              builder: (BuildContext context) {
                final day = monday.add(Duration(days: i));
                final isToday = day.year == now.year &&
                    day.month == now.month &&
                    day.day == now.day;
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: isToday
                      ? BoxDecoration(
                          color: _blue,
                          borderRadius: BorderRadius.circular(24),
                        )
                      : null,
                  child: Column(
                    children: [
                      Text(
                        _dayNames[i],
                        style: text.bodySmall?.copyWith(
                          color: isToday ? Colors.white : _muted,
                        ),
                      ),
                      Text(
                        '${day.day}',
                        style: text.titleLarge?.copyWith(
                          color: isToday ? Colors.white : _dark,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// The hour lines, today's white column, class blocks and the "now" line.
class _Grid extends StatelessWidget {
  final DateTime monday;
  final DateTime now;
  final List<TimetableSubject> subjects;

  const _Grid({
    required this.monday,
    required this.now,
    required this.subjects,
  });

  static const int _startHour = 7;
  static const int _endHour = 21;

  double _calculateBlockTop(TimetableSubject s) {
    final startDecimal = s.startHour + (s.startMinute / 60.0);
    final calculated = (startDecimal - _startHour) * _hourHeight + 1;
    if (calculated < 0) {
      return 0.0;
    }
    return calculated;
  }

  double _calculateBlockHeight(TimetableSubject s) {
    final startDecimal = s.startHour + (s.startMinute / 60.0);
    final endDecimal = s.endHour + (s.endMinute / 60.0);
    final rawHeight = (endDecimal - startDecimal) * _hourHeight - 2;
    if (rawHeight < 36.0) {
      return 36.0;
    }
    return rawHeight;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final totalHours = _endHour - _startHour;

    for (final s in subjects) {
      debugPrint('Grid Subject: ${s.courseCode} | Day: ${s.weekday} | ${s.startHour}:${s.startMinute} - ${s.endHour}:${s.endMinute}');
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final colWidth = (constraints.maxWidth - _labelWidth) / 5;

        // Check which column (0-4) is today, if today falls in this week
        int? todayColIndex;
        for (var i = 0; i < 5; i++) {
          final day = monday.add(Duration(days: i));
          if (day.year == now.year && day.month == now.month && day.day == now.day) {
            todayColIndex = i;
            break;
          }
        }

        return SizedBox(
          height: totalHours * _hourHeight,
          child: Stack(
            children: [
              // Today's column soft background
              if (todayColIndex != null)
                Positioned(
                  left: _labelWidth + todayColIndex * colWidth,
                  top: 0,
                  bottom: 0,
                  width: colWidth,
                  child: Container(color: Colors.white.withValues(alpha: 0.6)),
                ),

              // Hour lines + labels
              for (var h = 0; h <= totalHours; h++) ...[
                Positioned(
                  left: _labelWidth,
                  right: 0,
                  top: h * _hourHeight,
                  child: const Divider(height: 1, color: Colors.black12),
                ),
                Positioned(
                  left: 0,
                  top: h * _hourHeight - 7,
                  child: Text(
                    (_startHour + h).toString().padLeft(2, '0'),
                    style: text.bodySmall?.copyWith(color: _muted),
                  ),
                ),
              ],

              // Class blocks placed by day column and time slot
              for (final s in subjects) ...[
                if (s.weekday >= 1 && s.weekday <= 5)
                  Positioned(
                    left: _labelWidth + (s.weekday - 1) * colWidth + 2,
                    top: _calculateBlockTop(s),
                    width: colWidth - 4,
                    height: _calculateBlockHeight(s),
                    child: _Block(
                      subject: s,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (BuildContext routeContext) {
                              return ClassDetailsScreen(subject: s);
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],

              // Live "Now" line across today's column
              if (todayColIndex != null && now.hour >= _startHour && now.hour < _endHour)
                Positioned(
                  left: _labelWidth + todayColIndex * colWidth,
                  width: colWidth,
                  top: ((now.hour + now.minute / 60.0) - _startHour) * _hourHeight,
                  child: Container(
                    height: 2,
                    color: _blue,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Professional card block for a timetable class
class _Block extends StatelessWidget {
  final TimetableSubject subject;
  final VoidCallback? onTap;

  const _Block({
    required this.subject,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = Color(subject.colorValue);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: 0.20),
          borderRadius: BorderRadius.circular(8),
          border: Border(
            left: BorderSide(color: baseColor, width: 3.5),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final showRoom = constraints.maxHeight >= 34;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  subject.courseCode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: _dark,
                    height: 1.1,
                  ),
                ),
                if (showRoom)
                  Text(
                    subject.room,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w600,
                      color: _dark.withValues(alpha: 0.75),
                      height: 1.0,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}