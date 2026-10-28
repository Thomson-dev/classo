

import 'package:classo/home/model/home.dart';

/// A course shown in the legend under the week grid (CS 201, DES 110...).
class Course {
  final String code;
  final int colorValue;

  const Course({required this.code, required this.colorValue});
}

/// Data for the "Your week" timetable screen.
/// Reuses [ClassSession] for the blocks in the grid.
class WeekSchedule {
  final String semester; // Autumn semester
  final int weekNumber; // 7
  final DateTime monday; // first day shown (Mon 19)
  final List<ClassSession> sessions;
  final List<Course> courses;

  /// Hours shown on the left of the grid (09 to 16).
  final int startHour;
  final int endHour;

  const WeekSchedule({
    required this.semester,
    required this.weekNumber,
    required this.monday,
    required this.sessions,
    required this.courses,
    this.startHour = 9,
    this.endHour = 16,
  });

  WeekSchedule copyWith({
    String? semester,
    int? weekNumber,
    DateTime? monday,
    List<ClassSession>? sessions,
    List<Course>? courses,
    int? startHour,
    int? endHour,
  }) {
    return WeekSchedule(
      semester: semester ?? this.semester,
      weekNumber: weekNumber ?? this.weekNumber,
      monday: monday ?? this.monday,
      sessions: sessions ?? this.sessions,
      courses: courses ?? this.courses,
      startHour: startHour ?? this.startHour,
      endHour: endHour ?? this.endHour,
    );
  }

  /// "Autumn semester / Week 7"
  String get subtitle {
    return '$semester / Week $weekNumber';
  }

  /// Mon to Fri
  List<DateTime> get days {
    return List.generate(
      5,
      (i) {
        return DateTime(monday.year, monday.month, monday.day + i);
      },
    );
  }

  /// "19 – 23 October"
  String get rangeLabel {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    final friday = days.last;
    return '${monday.day} – ${friday.day} ${months[friday.month - 1]}';
  }

  bool isToday(DateTime day, DateTime now) {
    return day.year == now.year && day.month == now.month && day.day == now.day;
  }

  /// Sessions on one day, earliest first.
  List<ClassSession> sessionsOn(DateTime day) {
    final list = sessions
        .where((s) {
          return s.start.year == day.year &&
              s.start.month == day.month &&
              s.start.day == day.day;
        })
        .toList();
    list.sort((a, b) {
      return a.start.compareTo(b.start);
    });
    return list;
  }

  /// Where a block starts in the grid, as hours from the top (9:30 -> 0.5).
  double topOffsetHours(ClassSession s) {
    return s.start.hour + s.start.minute / 60 - startHour;
  }

  /// How tall a block is, in hours (09:30-10:45 -> 1.25).
  double heightHours(ClassSession s) {
    return s.duration.inMinutes / 60;
  }

  /// Shift the entire week schedule by [weeks].
  WeekSchedule shiftedBy(int weeks) {
    if (weeks == 0) {
      return this;
    }
    final shiftDuration = Duration(days: weeks * 7);
    return WeekSchedule(
      semester: semester,
      weekNumber: weekNumber + weeks,
      monday: monday.add(shiftDuration),
      courses: courses,
      sessions: sessions.map((s) {
        return s.shifted(shiftDuration);
      }).toList(),
      startHour: startHour,
      endHour: endHour,
    );
  }
}









/// Sample data matching the screenshot (week of 19 Oct 2026).
WeekSchedule sampleWeek() {
  const blue = 0xFFCFE0FA;
  const coral = 0xFFFF7F66;
  const green = 0xFFB7E8CF;
  const yellow = 0xFFFFE29A;

  ClassSession make(
    String id,
    String title,
    String code,
    ClassType type,
    int day, // 19..23
    int sh, int sm, int eh, int em,
    String building,
    String room,
    int color,
  ) {
    return ClassSession(
      id: id,
      title: title,
      courseCode: code,
      type: type,
      start: DateTime(2026, 10, day, sh, sm),
      end: DateTime(2026, 10, day, eh, em),
      building: building,
      room: room,
      colorValue: color,
    );
  }

  return WeekSchedule(
    semester: 'Autumn semester',
    weekNumber: 7,
    monday: DateTime(2026, 10, 19),
    courses: const [
      Course(code: 'CS 201', colorValue: blue),
      Course(code: 'DES 110', colorValue: coral),
      Course(code: 'STAT 210', colorValue: green),
      Course(code: 'ECON 101', colorValue: yellow),
    ],
    sessions: [
      // Monday
      make('m1', 'Data Structures', 'CS 201', ClassType.lecture, 19, 9, 30, 10, 45, 'Tech Hall', 'T204', blue),
      // Tuesday
      make('t1', 'Econ', 'ECON 101', ClassType.lecture, 20, 9, 0, 10, 0, 'Business School', 'B112', yellow),
      make('t2', 'Design Studio', 'DES 110', ClassType.studio, 20, 11, 0, 12, 30, 'Arts Building', 'Studio 3', coral),
      // Wednesday
      make('w1', 'Data Structures', 'CS 201', ClassType.lecture, 21, 9, 30, 10, 45, 'Tech Hall', 'T204', blue),
      make('w2', 'Design Studio', 'DES 110', ClassType.studio, 21, 11, 0, 12, 30, 'Arts Building', 'Studio 3', coral),
      make('w3', 'Applied Stats', 'STAT 210', ClassType.lecture, 21, 14, 0, 15, 0, 'Science Centre', 'S108', green),
      // Thursday
      make('th1', 'Econ', 'ECON 101', ClassType.lecture, 22, 9, 0, 10, 0, 'Business School', 'B112', yellow),
      make('th2', 'DS Lab', 'CS 201', ClassType.lab, 22, 13, 0, 14, 30, 'Tech Hall', 'T206', blue),
      // Friday
      make('f1', 'Applied Stats', 'STAT 210', ClassType.lecture, 23, 14, 0, 15, 0, 'Science Centre', 'S108', green),
    ],
  );
}

/// The weekly timetable for the week that contains [date].
/// (The sample week repeats every week for now.)
WeekSchedule weekFor(DateTime date) {
  final base = sampleWeek();
  final dateMonday =
      DateTime(date.year, date.month, date.day - (date.weekday - 1));
  final weeks = (dateMonday.difference(base.monday).inDays / 7).round();
  return base.shiftedBy(weeks);
}

/// Today's schedule, built from the weekly timetable.
DaySchedule dayFor(DateTime now) {
  return DaySchedule(
    date: now,
    student: const Student(id: '1', name: 'Jamie Lee'),
    sessions: weekFor(now).sessionsOn(now),
  );
}