import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../home/model/home.dart';
import '../../../shared/analytics_service.dart';
import '../../model/timetable_subject.dart';
import '../../model/create_class_model.dart';

const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _cream = Color(0xFFFFF6EC);

/// Modal bottom sheet that lets users create, add, and edit timetable classes.
class CreateClassModal extends StatefulWidget {
  final DateTime monday;
  final TimetableSubject? initialSubject;

  const CreateClassModal({
    super.key,
    required this.monday,
    this.initialSubject,
  });

  /// Static helper to display this modal bottom sheet.
  static Future<bool?> show(
    BuildContext context,
    DateTime monday, {
    TimetableSubject? initialSubject,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext modalContext) {
        return CreateClassModal(
          monday: monday,
          initialSubject: initialSubject,
        );
      },
    );
  }

  @override
  State<CreateClassModal> createState() {
    return _CreateClassModalState();
  }
}

class _CreateClassModalState extends State<CreateClassModal> {
  final _titleController = TextEditingController();
  final _courseCodeController = TextEditingController();
  final _buildingController = TextEditingController();
  final _roomController = TextEditingController();

  final _draft = CreateClassDraft();
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final s = widget.initialSubject;
    if (s != null) {
      _titleController.text = s.title;
      _courseCodeController.text = s.courseCode;
      _buildingController.text = s.building;
      _roomController.text = s.room;
      _draft.startTime = TimeOfDay(hour: s.startHour, minute: s.startMinute);
      _draft.endTime = TimeOfDay(hour: s.endHour, minute: s.endMinute);
      _draft.weekdays = {s.weekday};
      _draft.color = Color(s.colorValue);
    } else {
      _draft.weekdays = {DateTime.now().weekday};
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _courseCodeController.dispose();
    _buildingController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStartTime}) async {
    final initial = isStartTime ? _draft.startTime : _draft.endTime;
    final now = DateTime.now();
    var selectedDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      initial.hour,
      initial.minute,
    );

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext bottomSheetContext) {
        return SafeArea(
          child: SizedBox(
            height: 280,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isStartTime ? 'Start Time' : 'End Time',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(bottomSheetContext).pop();
                        },
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime: selectedDateTime,
                    use24hFormat: false,
                    minuteInterval: 5,
                    onDateTimeChanged: (DateTime newDateTime) {
                      selectedDateTime = newDateTime;
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    setState(() {
      final pickedTime = TimeOfDay(
        hour: selectedDateTime.hour,
        minute: selectedDateTime.minute,
      );
      if (isStartTime) {
        _draft.startTime = pickedTime;
      } else {
        _draft.endTime = pickedTime;
      }
    });
  }


  Future<void> _submit() async {
    _draft.title = _titleController.text;
    _draft.courseCode = _courseCodeController.text;
    _draft.building = _buildingController.text;
    _draft.room = _roomController.text;

    final error = _draft.validate();
    if (error != null) {
      setState(() {
        _errorMessage = error;
      });
      return;
    }

    // If editing, delete previous record before inserting updated one
    if (widget.initialSubject != null) {
      await AppDatabase.instance.deleteSubject(widget.initialSubject!.id);
    }

    // Save one subject per selected day into SQLite
    for (final weekday in _draft.weekdays) {
      final subject = TimetableSubject(
        id: 'subj_${_draft.courseCode}_$weekday',
        title: _draft.title.trim(),
        courseCode: _draft.courseCode.trim().toUpperCase(),
        type: _draft.type.name,
        weekday: weekday,
        startHour: _draft.startTime.hour,
        startMinute: _draft.startTime.minute,
        endHour: _draft.endTime.hour,
        endMinute: _draft.endTime.minute,
        building: _draft.building.trim().isEmpty ? 'Campus' : _draft.building.trim(),
        room: _draft.room.trim().isEmpty ? 'TBD' : _draft.room.trim(),
        colorValue: _draft.color.toARGB32(),
      );

      await AppDatabase.instance.insertSubject(subject.toMap());
      await AnalyticsService.instance.logClassAdded(
        courseCode: subject.courseCode,
        title: subject.title,
      );
    }

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }


  String _formatTime(TimeOfDay t) {
    final period = t.period == DayPeriod.pm ? 'PM' : 'AM';
    final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final hour = h12.toString().padLeft(2, '0');
    final minute = t.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final screenHeight = mediaQuery.size.height;
    final topPadding = mediaQuery.padding.top;
    final maxAllowedHeight = screenHeight - topPadding - bottomInset - 16;
    final days = <Map<String, dynamic>>[
      {'name': 'Mon', 'day': DateTime.monday},
      {'name': 'Tue', 'day': DateTime.tuesday},
      {'name': 'Wed', 'day': DateTime.wednesday},
      {'name': 'Thu', 'day': DateTime.thursday},
      {'name': 'Fri', 'day': DateTime.friday},
      {'name': 'Sat', 'day': DateTime.saturday},
      {'name': 'Sun', 'day': DateTime.sunday},
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: maxAllowedHeight > 220 ? maxAllowedHeight : 220,
        ),
        decoration: const BoxDecoration(
          color: _cream,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fixed top header section: drag handle and title bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.initialSubject != null ? 'Edit Class' : 'Add Class',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _dark,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.close, color: _dark),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.black12),

            // Scrollable form fields section
            Flexible(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red.shade900, fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Course Code & Title
                    Row(
                      children: [
                        SizedBox(
                          width: 125,
                          child: TextField(
                            controller: _courseCodeController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: 'Code',
                              hintText: 'CS 201',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _titleController,
                            decoration: InputDecoration(
                              labelText: 'Class Title',
                              hintText: 'Algorithms',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Class Type
                    const Text(
                      'TYPE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: _blue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ClassType.values.map((ClassType t) {
                        final isSelected = _draft.type == t;
                        final label = t.name[0].toUpperCase() + t.name.substring(1);
                        return ChoiceChip(
                          label: Text(label),
                          selected: isSelected,
                          selectedColor: _blue,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : _dark,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (bool selected) {
                            if (selected) {
                              setState(() {
                                _draft.type = t;
                              });
                            }
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Day of Week
                    const Text(
                      'DAYS (SELECT MULTIPLE TO REPEAT ONCE)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: _blue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: days.map((item) {
                          final dayInt = item['day'] as int;
                          final isSelected = _draft.weekdays.contains(dayInt);
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                setState(() {
                                  if (_draft.weekdays.contains(dayInt)) {
                                    if (_draft.weekdays.length > 1) {
                                      _draft.weekdays.remove(dayInt);
                                    }
                                  } else {
                                    _draft.weekdays.add(dayInt);
                                  }
                                });
                              },
                              child: Container(
                                constraints: const BoxConstraints(minWidth: 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected ? _blue : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    item['name'] as String,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : _dark,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Times
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'START TIME',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: _blue,
                                ),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () {
                                  _pickTime(isStartTime: true);
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.schedule, size: 18, color: _dark),
                                      const SizedBox(width: 8),
                                      Text(
                                        _formatTime(_draft.startTime),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'END TIME',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: _blue,
                                ),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () {
                                  _pickTime(isStartTime: false);
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.schedule, size: 18, color: _dark),
                                      const SizedBox(width: 8),
                                      Text(
                                        _formatTime(_draft.endTime),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Building & Room
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _buildingController,
                            decoration: InputDecoration(
                              labelText: 'Building',
                              hintText: 'Tech Hall',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _roomController,
                            decoration: InputDecoration(
                              labelText: 'Room',
                              hintText: 'Room 204',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Color selection
                    const Text(
                      'CARD COLOUR',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: _blue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: defaultClassColors.map((Color c) {
                        final isSelected = _draft.color.toARGB32() == c.toARGB32();
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _draft.color = c;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            width: 40,
                            height: 40,
                            padding: EdgeInsets.all(isSelected ? 3 : 0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? _blue : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: isSelected ? 2 : 1,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: c.withValues(alpha: 0.6),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check,
                                      size: 16,
                                      color: _dark,
                                    )
                                  : null,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          widget.initialSubject != null
                              ? 'Save Changes'
                              : 'Add to Timetable',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

