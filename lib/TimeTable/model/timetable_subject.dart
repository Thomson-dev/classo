class TimetableSubject {
  final String id;
  final String title;
  final String courseCode;
  final String type;
  final int weekday; // 1 = Monday, 2 = Tuesday, ..., 5 = Friday
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final String building;
  final String room;
  final int colorValue;

  const TimetableSubject({
    required this.id,
    required this.title,
    required this.courseCode,
    required this.type,
    required this.weekday,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    required this.building,
    required this.room,
    required this.colorValue,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'course_code': courseCode,
      'type': type,
      'weekday': weekday,
      'start_hour': startHour,
      'start_minute': startMinute,
      'end_hour': endHour,
      'end_minute': endMinute,
      'building': building,
      'room': room,
      'color_value': colorValue,
    };
  }

  factory TimetableSubject.fromMap(Map<String, dynamic> map) {
    return TimetableSubject(
      id: map['id'] as String,
      title: map['title'] as String,
      courseCode: map['course_code'] as String,
      type: map['type'] as String,
      weekday: map['weekday'] as int,
      startHour: map['start_hour'] as int,
      startMinute: map['start_minute'] as int,
      endHour: map['end_hour'] as int,
      endMinute: map['end_minute'] as int,
      building: map['building'] as String,
      room: map['room'] as String,
      colorValue: map['color_value'] as int,
    );
  }
}

