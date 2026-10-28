import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/timetable_subject.dart';
import '../provider/timetable_provider.dart';
import 'widgets/create_class_modal.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);

class ClassDetailsScreen extends ConsumerWidget {
  final TimetableSubject subject;

  const ClassDetailsScreen({super.key, required this.subject});

  String _two(int n) {
    return n.toString().padLeft(2, '0');
  }

  String _time(int h, int m) {
    return '${_two(h)}:${_two(m)}';
  }

  String _dayName(int day) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    if (day >= 1 && day <= 7) {
      return days[day - 1];
    }
    return 'Day $day';
  }

  String _monthName(DateTime d) {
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
    return months[d.month - 1];
  }

  int get _durationMinutes {
    final startTotal = subject.startHour * 60 + subject.startMinute;
    final endTotal = subject.endHour * 60 + subject.endMinute;
    return endTotal - startTotal;
  }

  /// Calculates the next upcoming calendar date for this weekly class.
  DateTime _nextDate(DateTime now) {
    var daysUntil = subject.weekday - now.weekday;
    if (daysUntil < 0) {
      daysUntil += 7;
    }
    return now.add(Duration(days: daysUntil));
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          icon: Icon(Icons.delete_outline, color: colors.error),
          title: const Text('Delete class?'),
          content: Text(
            '${subject.courseCode} will be removed from your timetable. '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    // Grab these before the await so we never use `context` across an async gap.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await ref.read(timetableProvider.notifier).deleteSubject(subject.id);
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not delete class. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final nextDate = _nextDate(now);
    final isToday = now.weekday == subject.weekday;

    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _cream,
        elevation: 0,
        centerTitle: true,
        leading: const BackButton(),
        title: const Text(
          'Class details',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert)),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          children: [
            // 1. Top Hero Card
            _HeaderCard(subject: subject),
            const SizedBox(height: 24),

            // 2. Schedule Row
            _infoRow(
              icon: Icons.access_time,
              title:
                  '${_dayName(subject.weekday)}, ${_time(subject.startHour, subject.startMinute)} – ${_time(subject.endHour, subject.endMinute)}',
              subtitle: 'Weekly ${subject.type} · $_durationMinutes minutes',
            ),
            const SizedBox(height: 18),

            // 3. Location Row
            _infoRow(
              icon: Icons.location_on_outlined,
              title: '${subject.building} · ${subject.room}',
              subtitle: 'Campus location',
            ),
            const SizedBox(height: 24),

            // 4. Divider line
            const Divider(height: 1, color: Colors.black12),
            const SizedBox(height: 24),

            // 5. "Next session" Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Next session',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _dark,
                  ),
                ),
                Text(
                  isToday ? 'Today' : _dayName(subject.weekday),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 6. Next session Date Card
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE29A),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _monthName(nextDate),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _dark,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        '${nextDate.day}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: _dark,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_dayName(subject.weekday)} · ${_time(subject.startHour, subject.startMinute)} – ${_time(subject.endHour, subject.endMinute)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 7. Class reminder row
            Row(
              children: [
                const Icon(
                  Icons.notifications_none_outlined,
                  size: 22,
                  color: _blue,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Class reminder',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '10 minutes before · ${_time(subject.startHour, (subject.startMinute - 10) < 0 ? 0 : subject.startMinute - 10)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black45,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 16),

            // 8. DND scheduled card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(Icons.nightlight_outlined, color: _blue, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DND scheduled · ${_time(subject.startHour, subject.startMinute)} – ${_time(subject.endHour, subject.endMinute)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _dark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Not active · Android access needed',
                          style: TextStyle(fontSize: 12, color: Colors.black45),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // 9. Edit Class Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final updated = await CreateClassModal.show(
                    context,
                    DateTime.now(),
                    initialSubject: subject,
                  );
                  if (updated == true && context.mounted) {
                    ref.read(timetableProvider.notifier).loadSubjects();
                    Navigator.of(context).pop();
                  }
                },
                icon: const Icon(Icons.edit_outlined, size: 20),
                label: const Text(
                  'Edit class',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 10. Delete Class Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () {
                  _confirmDelete(context, ref);
                },
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: Colors.red,
                ),
                label: const Text(
                  'Delete class',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.red,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: _blue),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _dark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 13, color: Colors.black45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final TimetableSubject subject;

  const _HeaderCard({required this.subject});

  @override
  Widget build(BuildContext context) {
    final cardColor = Color(0xFF3563E9).withValues(alpha: 0.22);
    final typeLabel = subject.type.isNotEmpty
        ? subject.type[0].toUpperCase() + subject.type.substring(1)
        : 'Lecture';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(40),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subject.courseCode,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _blue,
                ),
              ),
              const Text(
                '01\n10',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.1,
                  fontWeight: FontWeight.bold,
                  color: _blue,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            subject.title,
            style: const TextStyle(
              fontSize: 34,
              height: 1.1,
              fontWeight: FontWeight.w800,
              color: _dark,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$typeLabel · Weekly · 2026',
            style: const TextStyle(fontSize: 12, color: _dark),
          ),
        ],
      ),
    );
  }
}
