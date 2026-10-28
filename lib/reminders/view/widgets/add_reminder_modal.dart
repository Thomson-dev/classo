import 'package:flutter/material.dart';

import '../../../TimeTable/model/timetable_subject.dart';
import '../../model/class_reminder.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _muted = Color(0xFF6B7280);

class AddReminderModal extends StatefulWidget {
  final List<TimetableSubject> subjects;

  const AddReminderModal({
    super.key,
    required this.subjects,
  });

  static Future<ClassReminder?> show(
    BuildContext context,
    List<TimetableSubject> subjects,
  ) {
    return showModalBottomSheet<ClassReminder>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext modalContext) {
        return AddReminderModal(subjects: subjects);
      },
    );
  }

  @override
  State<AddReminderModal> createState() {
    return _AddReminderModalState();
  }
}

class _AddReminderModalState extends State<AddReminderModal> {
  TimetableSubject? _selectedSubject;
  final _customTitleController = TextEditingController();
  int _selectedMinutesBefore = 10;
  final _minutesOptions = [5, 10, 15, 30, 60];

  @override
  void initState() {
    super.initState();
    if (widget.subjects.isNotEmpty) {
      _selectedSubject = widget.subjects.first;
    }
  }

  @override
  void dispose() {
    _customTitleController.dispose();
    super.dispose();
  }

  void _onSave() {
    final now = DateTime.now();
    final subject = _selectedSubject;

    final String title;
    final String courseCode;
    final String location;
    final int colorValue;
    final DateTime classTime;
    final String? subjectId;

    if (subject != null) {
      title = subject.title;
      courseCode = subject.courseCode;
      location = '${subject.building} ${subject.room}'.trim();
      colorValue = subject.colorValue;
      subjectId = subject.id;

      var daysAhead = (subject.weekday - now.weekday) % 7;
      if (daysAhead < 0) {
        daysAhead += 7;
      }
      var target = DateTime(
        now.year,
        now.month,
        now.day + daysAhead,
        subject.startHour,
        subject.startMinute,
      );
      if (target.isBefore(now)) {
        target = target.add(const Duration(days: 7));
      }
      classTime = target;
    } else {
      final input = _customTitleController.text.trim();
      if (input.isEmpty) {
        return;
      }
      title = input;
      courseCode = 'REM';
      location = 'Campus';
      colorValue = 0xFF3E64F0;
      subjectId = null;
      classTime = now.add(Duration(minutes: _selectedMinutesBefore + 5));
    }

    final reminder = ClassReminder(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      subjectId: subjectId,
      title: title,
      courseCode: courseCode,
      type: 'reminder',
      location: location,
      classTime: classTime,
      minutesBefore: _selectedMinutesBefore,
      colorValue: colorValue,
    );

    Navigator.of(context).pop(reminder);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            const Text(
              'Add a Reminder',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _dark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pick a class and when you want to be alerted.',
              style: TextStyle(fontSize: 13, color: _muted),
            ),
            const SizedBox(height: 20),
            if (widget.subjects.isNotEmpty) ...[
              const Text(
                'Class',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _dark,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<TimetableSubject>(
                    isExpanded: true,
                    value: _selectedSubject,
                    items: widget.subjects.map((TimetableSubject s) {
                      return DropdownMenuItem<TimetableSubject>(
                        value: s,
                        child: Text(
                          '${s.courseCode} • ${s.title}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _dark,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (TimetableSubject? value) {
                      setState(() {
                        _selectedSubject = value;
                      });
                    },
                  ),
                ),
              ),
            ] else ...[
              const Text(
                'Reminder Title',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _dark,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _customTitleController,
                decoration: InputDecoration(
                  hintText: 'e.g. Study Group / Library return',
                  fillColor: Colors.white,
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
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
                final isSelected = _selectedMinutesBefore == mins;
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
                        _selectedMinutesBefore = mins;
                      });
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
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
                  'Set Reminder',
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
      ),
    );
  }
}

