import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/timetable_subject.dart';
import '../provider/timetable_provider.dart';
import 'class_details_screen.dart';
import 'widgets/create_class_modal.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _muted = Color(0xFF6B7280);

const _labelWidth = 48.0; // hour labels column
const _colWidth = 72.0; // comfortable width per day column
const _hourHeight = 56.0; // height of one hour in the grid
const _startHour = 7;
const _endHour = 21;
const _dayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

String _formatHour12(int hour24) {
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final h12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  return '$h12 $period';
}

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
  final sunday = monday.add(const Duration(days: 6));
  const months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
  ];
  return '${monday.day} ${months[monday.month - 1]} – ${sunday.day} ${months[sunday.month - 1]}';
}

class _TimetableScreenState extends ConsumerState<TimetableScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('classo/dnd');
  late DateTime _currentMonday;
  bool _isDndGranted = false;
  bool _isDndActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentMonday = _findMonday(DateTime.now());
    _checkDndStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDndStatus();
    }
  }

  Future<void> _checkDndStatus() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      final isGranted = await _channel.invokeMethod<bool>('isDndGranted');
      final isActive = await _channel.invokeMethod<bool>('isDndActive');
      if (mounted) {
        setState(() {
          _isDndGranted = isGranted ?? false;
          _isDndActive = isActive ?? false;
        });
      }
    } catch (_) {}
  }

  Future<void> _handleDndTap() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    if (!_isDndGranted) {
      try {
        await _channel.invokeMethod('openDndSettings');
      } catch (_) {}
    }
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
            // Title
            Text('Your week', style: text.headlineLarge),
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

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fixed Hour Column (left side)
                Column(
                  children: [
                    const SizedBox(height: 54), // Spacing matching day header height
                    for (var h = 0; h <= (_endHour - _startHour); h++)
                      SizedBox(
                        height: _hourHeight,
                        width: _labelWidth,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Text(
                            _formatHour12(_startHour + h),
                            style: text.bodySmall?.copyWith(
                              color: _muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                // Horizontally Scrollable 7-Day Header & Timetable Grid
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DayHeader(monday: _currentMonday, now: now),
                        const SizedBox(height: 8),
                        _Grid(
                          monday: _currentMonday,
                          now: now,
                          subjects: subjects,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
            Builder(
              builder: (BuildContext context) {
                final Color iconColor;
                final IconData iconData;
                final String noteTitle;
                final String noteSubtitle;

                if (!_isDndGranted) {
                  iconColor = const Color(0xFFE65100); // Amber orange
                  iconData = Icons.nightlight_outlined;
                  noteTitle = 'DND permission needed';
                  noteSubtitle = 'Tap to allow Classo to silence your phone during classes.';
                } else if (_isDndActive) {
                  iconColor = const Color(0xFF2E7D32); // Emerald green
                  iconData = Icons.nightlight;
                  noteTitle = 'Class-time DND is active now';
                  noteSubtitle = 'Your phone is silenced while class is in session.';
                } else {
                  iconColor = _blue;
                  iconData = Icons.nightlight_outlined;
                  noteTitle = 'Class-time DND is scheduled';
                  noteSubtitle = 'Phone will automatically silence when your classes start.';
                }

                return InkWell(
                  onTap: _handleDndTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: iconColor.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(iconData, color: iconColor, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                noteTitle,
                                style: text.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: _dark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                noteSubtitle,
                                style: text.bodySmall?.copyWith(
                                  color: _dark.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!_isDndGranted)
                          Padding(
                            padding: const EdgeInsets.only(top: 2, left: 4),
                            child: Icon(
                              Icons.arrow_forward_ios,
                              size: 14,
                              color: iconColor,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _blue,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        elevation: 4,
        onPressed: () {
          _openAddClassModal(_currentMonday);
        },
        child: const Icon(Icons.add, size: 28),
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
        for (var i = 0; i < 7; i++)
          SizedBox(
            width: _colWidth,
            child: Builder(
              builder: (BuildContext context) {
                final day = monday.add(Duration(days: i));
                final isToday = day.year == now.year &&
                    day.month == now.month &&
                    day.day == now.day;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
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
    final gridWidth = _colWidth * 7;

    for (final s in subjects) {
      debugPrint('Grid Subject: ${s.courseCode} | Day: ${s.weekday} | ${s.startHour}:${s.startMinute} - ${s.endHour}:${s.endMinute}');
    }

    int? todayColIndex;
    for (var i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));
      if (day.year == now.year && day.month == now.month && day.day == now.day) {
        todayColIndex = i;
        break;
      }
    }

    return SizedBox(
      height: totalHours * _hourHeight,
      width: gridWidth,
      child: Stack(
        children: [
          // Today's column soft background
          if (todayColIndex != null)
            Positioned(
              left: todayColIndex * _colWidth,
              top: 0,
              bottom: 0,
              width: _colWidth,
              child: Container(color: Colors.white.withValues(alpha: 0.6)),
            ),

          // Hour lines across all 7 columns
          for (var h = 0; h <= totalHours; h++)
            Positioned(
              left: 0,
              right: 0,
              top: h * _hourHeight,
              child: const Divider(height: 1, color: Colors.black12),
            ),

          // Vertical column divider lines
          for (var c = 1; c < 7; c++)
            Positioned(
              left: c * _colWidth,
              top: 0,
              bottom: 0,
              width: 1,
              child: Container(color: Colors.black12.withValues(alpha: 0.05)),
            ),

          // Class blocks placed by day column and time slot
          for (final s in subjects) ...[
            if (s.weekday >= 1 && s.weekday <= 7)
              Positioned(
                left: (s.weekday - 1) * _colWidth + 2,
                top: _calculateBlockTop(s),
                width: _colWidth - 4,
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
              left: todayColIndex * _colWidth,
              width: _colWidth,
              top: ((now.hour + now.minute / 60.0) - _startHour) * _hourHeight,
              child: Container(
                height: 2,
                color: _blue,
              ),
            ),
        ],
      ),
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