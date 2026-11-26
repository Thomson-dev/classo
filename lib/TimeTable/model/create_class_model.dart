import 'package:flutter/material.dart';
import '../../home/model/home.dart';

/// Available accent colours for timetable blocks.
const defaultClassColors = <Color>[
  Color(0xFFCFE0FA), // soft blue
  Color(0xFFB7E8CF), // sage green
  Color(0xFFFFB4A2), // peach
  Color(0xFFFFE29A), // warm honey
  Color(0xFFD8B4F8), // lilac purple
  Color(0xFFFF7F66), // coral blaze
  Color(0xFFA5D8FF), // sky blue
  Color(0xFF96F2D7), // mint crisp
  Color(0xFFE8D5B5), // earthy sand
  Color(0xFFFFC6D9), // rose blush
  Color(0xFFBAC8FF), // lavender blue
  Color(0xFFBBE5ED), // glacier ice
];

/// A draft model that holds form values to create timetable [ClassSession] objects.
class CreateClassDraft {
  String title;
  String courseCode;
  ClassType type;
  Set<int> weekdays;
  TimeOfDay startTime;
  TimeOfDay endTime;
  String building;
  String room;
  Color color;

  CreateClassDraft({
    this.title = '',
    this.courseCode = '',
    this.type = ClassType.lecture,
    int? weekday,
    Set<int>? weekdays,
    this.startTime = const TimeOfDay(hour: 9, minute: 0),
    this.endTime = const TimeOfDay(hour: 10, minute: 15),
    this.building = '',
    this.room = '',
    this.color = const Color(0xFFCFE0FA),
  }) : weekdays = weekdays ?? (weekday != null ? {weekday} : {DateTime.monday});

  /// Single weekday compatibility getter.
  int get weekday {
    if (weekdays.isEmpty) {
      return DateTime.monday;
    }
    return weekdays.first;
  }

  /// Single weekday compatibility setter.
  set weekday(int value) {
    weekdays = {value};
  }

  /// Validates required fields before creating.
  String? validate() {
    if (title.trim().isEmpty) {
      return 'Please enter a class title';
    }
    if (courseCode.trim().isEmpty) {
      return 'Please enter a course code (e.g., CS 201)';
    }
    if (weekdays.isEmpty) {
      return 'Please select at least one day';
    }
    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;
    if (endMinutes <= startMinutes) {
      return 'End time must be after start time';
    }
    return null;
  }

  /// Converts this draft model into [ClassSession] objects for all selected days.
  List<ClassSession> toClassSessions(DateTime mondayDate) {
    final sessions = <ClassSession>[];
    final sortedDays = weekdays.toList();
    sortedDays.sort();

    for (final dayInt in sortedDays) {
      final targetDay = mondayDate.add(Duration(days: dayInt - DateTime.monday));
      final start = DateTime(
        targetDay.year,
        targetDay.month,
        targetDay.day,
        startTime.hour,
        startTime.minute,
      );
      final end = DateTime(
        targetDay.year,
        targetDay.month,
        targetDay.day,
        endTime.hour,
        endTime.minute,
      );

      sessions.add(
        ClassSession(
          id: 'custom_${dayInt}_${DateTime.now().microsecondsSinceEpoch}',
          title: title.trim(),
          courseCode: courseCode.trim().toUpperCase(),
          type: type,
          start: start,
          end: end,
          building: building.trim().isEmpty ? 'Campus' : building.trim(),
          room: room.trim().isEmpty ? 'TBD' : room.trim(),
          colorValue: color.toARGB32(),
        ),
      );
    }
    return sessions;
  }

  /// Compatibility single-session converter.
  ClassSession toClassSession(DateTime mondayDate) {
    return toClassSessions(mondayDate).first;
  }
}

