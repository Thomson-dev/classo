class ClassReminder {
  final String id;
  final String? subjectId;
  final String title;
  final String courseCode;
  final String type;
  final String location;
  final DateTime classTime;
  final int minutesBefore;
  final int colorValue;
  final bool isEnabled;

  const ClassReminder({
    required this.id,
    this.subjectId,
    required this.title,
    required this.courseCode,
    required this.type,
    required this.location,
    required this.classTime,
    this.minutesBefore = 10,
    required this.colorValue,
    this.isEnabled = true,
  });

  /// The exact time the notification should fire
  DateTime get reminderTime {
    return classTime.subtract(Duration(minutes: minutesBefore));
  }

  /// Whether this reminder is still in the future
  bool isUpcoming(DateTime now) {
    return reminderTime.isAfter(now);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subject_id': subjectId,
      'title': title,
      'course_code': courseCode,
      'type': type,
      'location': location,
      'class_time': classTime.toIso8601String(),
      'minutes_before': minutesBefore,
      'color_value': colorValue,
      'is_enabled': isEnabled ? 1 : 0,
    };
  }

  factory ClassReminder.fromMap(Map<String, dynamic> map) {
    return ClassReminder(
      id: map['id'] as String,
      subjectId: map['subject_id'] as String?,
      title: map['title'] as String,
      courseCode: map['course_code'] as String,
      type: map['type'] as String,
      location: map['location'] as String,
      classTime: DateTime.parse(map['class_time'] as String),
      minutesBefore: map['minutes_before'] as int? ?? 10,
      colorValue: map['color_value'] as int,
      isEnabled: (map['is_enabled'] as int? ?? 1) == 1,
    );
  }
}

