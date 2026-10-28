import 'package:flutter/material.dart';

import '../../model/class_reminder.dart';

const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _muted = Color(0xFF6B7280);

class ReminderTile extends StatelessWidget {
  final ClassReminder reminder;
  final VoidCallback? onTap;

  const ReminderTile({
    super.key,
    required this.reminder,
    this.onTap,
  });

  String _formatTime(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final baseColor = Color(reminder.colorValue);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Bell Squircle Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: baseColor.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.notifications_none_outlined,
                color: _dark,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),

            // Class details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reminder.title,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _dark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_formatTime(reminder.classTime)} ${reminder.type} · ${reminder.location}',
                    style: text.bodySmall?.copyWith(color: _muted),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${reminder.courseCode} · ${reminder.minutesBefore} min before',
                    style: text.bodySmall?.copyWith(color: _muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Trigger time (right-aligned in blue)
            Text(
              _formatTime(reminder.reminderTime),
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: _blue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

