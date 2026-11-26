import 'package:flutter/material.dart';

import '../../model/class_reminder.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _muted = Color(0xFF6B7280);

class EditReminderModal extends StatefulWidget {
  final ClassReminder reminder;

  const EditReminderModal({
    super.key,
    required this.reminder,
  });

  static Future<ClassReminder?> show(
    BuildContext context,
    ClassReminder reminder,
  ) {
    return showModalBottomSheet<ClassReminder>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext modalContext) {
        return EditReminderModal(reminder: reminder);
      },
    );
  }

  @override
  State<EditReminderModal> createState() {
    return _EditReminderModalState();
  }
}

class _EditReminderModalState extends State<EditReminderModal> {
  late bool _isEnabled;
  late int _minutesBefore;
  final _minutesOptions = [5, 10, 15, 30, 60];

  @override
  void initState() {
    super.initState();
    _isEnabled = widget.reminder.isEnabled;
    _minutesBefore = widget.reminder.minutesBefore;
  }

  String _formatTime(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  void _onSave() {
    final updated = ClassReminder(
      id: widget.reminder.id,
      subjectId: widget.reminder.subjectId,
      title: widget.reminder.title,
      courseCode: widget.reminder.courseCode,
      type: widget.reminder.type,
      location: widget.reminder.location,
      classTime: widget.reminder.classTime,
      minutesBefore: _minutesBefore,
      colorValue: widget.reminder.colorValue,
      isEnabled: _isEnabled,
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reminder;
    final baseColor = Color(r.colorValue);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black12),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: baseColor.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.notifications_active_outlined,
                    color: _dark,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _dark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${r.courseCode} · ${_formatTime(r.classTime)} · ${r.location}',
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Toggle: Alert before this class
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Alert before this class',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _dark,
                  ),
                ),
                Switch(
                  value: _isEnabled,
                  activeColor: _blue,
                  onChanged: (bool value) {
                    setState(() {
                      _isEnabled = value;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Warning Time selector (enabled only if switch is ON)
          if (_isEnabled) ...[
            const Text(
              'Remind me',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _dark,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: _minutesOptions.map((int mins) {
                final isSelected = _minutesBefore == mins;
                final label =
                    mins == 60 ? '1 hour before' : '$mins mins before';
                return ChoiceChip(
                  label: Text(label),
                  selected: isSelected,
                  selectedColor: _blue,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : _dark,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  onSelected: (bool selected) {
                    if (selected) {
                      setState(() {
                        _minutesBefore = mins;
                      });
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
          ] else
            const SizedBox(height: 12),

          // Save Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              onPressed: _onSave,
              child: const Text(
                'Save Preferences',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

