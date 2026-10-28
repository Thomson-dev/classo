/// Data models for the Classo "Today" screen.
library;

class Student {
  final String id;
  final String name;

  const Student({required this.id, required this.name});

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] as String,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }

  String get firstName {
    return name.split(' ').first;
  }

  /// "Jamie Lee" -> "JL"
  String get initials {
    return name
        .split(' ')
        .where((p) {
          return p.isNotEmpty;
        })
        .take(2)
        .map((p) {
          return p[0].toUpperCase();
        })
        .join();
  }
}

enum ClassType { lecture, studio, tutorial, lab, online }

class ClassSession {
  final String id;
  final String title; // Data Structures
  final String courseCode; // CS 201
  final ClassType type;
  final DateTime start;
  final DateTime end;
  final String building; // Tech Hall
  final String room; // Room 204
  final int colorValue; // accent bar colour, e.g. 0xFFE57360

  const ClassSession({
    required this.id,
    required this.title,
    required this.courseCode,
    required this.type,
    required this.start,
    required this.end,
    required this.building,
    required this.room,
    required this.colorValue,
  });

  factory ClassSession.fromJson(Map<String, dynamic> json) {
    return ClassSession(
      id: json['id'] as String,
      title: json['title'] as String,
      courseCode: (json['courseCode'] ?? json['course_code']) as String,
      type: ClassType.values.byName(json['type'] as String),
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
      building: json['building'] as String,
      room: json['room'] as String,
      colorValue: (json['colorValue'] ?? json['color_value']) as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'courseCode': courseCode,
      'type': type.name,
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
      'building': building,
      'room': room,
      'colorValue': colorValue,
    };
  }

  /// Same class, moved by [by] (used to repeat a week's classes weekly).
  ClassSession shifted(Duration by) {
    return ClassSession(
      id: id,
      title: title,
      courseCode: courseCode,
      type: type,
      start: start.add(by),
      end: end.add(by),
      building: building,
      room: room,
      colorValue: colorValue,
    );
  }

  String get location {
    return '$building · $room';
  }

  Duration get duration {
    return end.difference(start);
  }

  int minutesUntilStart(DateTime now) {
    return start.difference(now).inMinutes;
  }

  bool isUpcoming(DateTime now) {
    return start.isAfter(now);
  }
}

/// A free gap between two classes ("A little breathing room").
class FreeBreak {
  final DateTime start;
  final DateTime end;

  const FreeBreak({required this.start, required this.end});
}

class DaySchedule {
  final DateTime date;
  final Student student;
  final List<ClassSession> sessions;

  const DaySchedule({
    required this.date,
    required this.student,
    required this.sessions,
  });

  factory DaySchedule.fromJson(Map<String, dynamic> json) {
    return DaySchedule(
      date: DateTime.parse(json['date'] as String),
      student: Student.fromJson(json['student'] as Map<String, dynamic>),
      sessions: (json['sessions'] as List).map((s) {
        return ClassSession.fromJson(s as Map<String, dynamic>);
      }).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'student': student.toJson(),
      'sessions': sessions.map((s) {
        return s.toJson();
      }).toList(),
    };
  }

  List<ClassSession> get _sorted {
    final list = [...sessions];
    list.sort((a, b) {
      return a.start.compareTo(b.start);
    });
    return list;
  }

  String get greeting {
    final h = date.hour;
    final part = h < 12 ? 'Morning' : (h < 18 ? 'Afternoon' : 'Evening');
    return '$part, ${student.firstName}.';
  }

  /// "3 classes. You've got this."
  String get summary {
    return '${sessions.length} class${sessions.length == 1 ? '' : 'es'}. You\'ve got this.';
  }

  /// The next class that hasn't started yet.
  ClassSession? nextClass(DateTime now) {
    for (final s in _sorted) {
      if (s.isUpcoming(now)) {
        return s;
      }
    }
    return null;
  }

  /// Everything after the "up next" class.
  List<ClassSession> restOfDay(DateTime now) {
    final next = nextClass(now);
    if (next == null) {
      return [];
    }
    return _sorted.where((s) {
      return s.start.isAfter(next.start);
    }).toList();
  }

  /// Gaps between consecutive classes.
  List<FreeBreak> get breaks {
    final list = _sorted;
    final result = <FreeBreak>[];
    for (var i = 0; i < list.length - 1; i++) {
      if (list[i + 1].start.isAfter(list[i].end)) {
        result.add(FreeBreak(start: list[i].end, end: list[i + 1].start));
      }
    }
    return result;
  }
}

/// Sample data matching the screenshot.
DaySchedule sampleDay() {
  final d = DateTime(2026, 10, 21);
  DateTime at(int h, int m) {
    return DateTime(d.year, d.month, d.day, h, m);
  }

  return DaySchedule(
    date: at(8, 0),
    student: const Student(id: '1', name: 'Jamie Lee'),
    sessions: [
      ClassSession(
        id: 'cs201',
        title: 'Data Structures',
        courseCode: 'CS 201',
        type: ClassType.lecture,
        start: at(9, 30),
        end: at(10, 45),
        building: 'Tech Hall',
        room: 'Room 204',
        colorValue: 0xFF4F7CF5,
      ),
      ClassSession(
        id: 'ds',
        title: 'Design Studio',
        courseCode: 'DES 110',
        type: ClassType.studio,
        start: at(11, 0),
        end: at(12, 30),
        building: 'Arts Building',
        room: 'Studio 3',
        colorValue: 0xFFE57360,
      ),
      ClassSession(
        id: 'stats',
        title: 'Applied Statistics',
        courseCode: 'STA 130',
        type: ClassType.lecture,
        start: at(14, 0),
        end: at(15, 0),
        building: 'Science Centre',
        room: 'Room 108',
        colorValue: 0xFF8FCB9B,
      ),
    ],
  );
}
