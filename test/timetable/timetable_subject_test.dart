import 'package:flutter_test/flutter_test.dart';
import 'package:classo/TimeTable/model/timetable_subject.dart';

void main() {
  group('TimetableSubject Unit Tests', () {
    test('toMap and fromMap serialize and deserialize accurately', () {
      const original = TimetableSubject(
        id: 'sub_101',
        title: 'Computer Architecture',
        courseCode: 'CS 305',
        type: 'lecture',
        weekday: 2,
        startHour: 10,
        startMinute: 30,
        endHour: 12,
        endMinute: 0,
        building: 'Engineering Block',
        room: 'Lab 4',
        colorValue: 0xFF2D7FF9,
      );

      final map = original.toMap();
      final restored = TimetableSubject.fromMap(map);

      expect(restored.id, equals(original.id));
      expect(restored.title, equals(original.title));
      expect(restored.courseCode, equals(original.courseCode));
      expect(restored.type, equals(original.type));
      expect(restored.weekday, equals(original.weekday));
      expect(restored.startHour, equals(original.startHour));
      expect(restored.startMinute, equals(original.startMinute));
      expect(restored.endHour, equals(original.endHour));
      expect(restored.endMinute, equals(original.endMinute));
      expect(restored.building, equals(original.building));
      expect(restored.room, equals(original.room));
      expect(restored.colorValue, equals(original.colorValue));
    });

    test('retains exact start and end minute boundaries', () {
      const subject = TimetableSubject(
        id: 'sub_102',
        title: 'Software Engineering',
        courseCode: 'CS 401',
        type: 'studio',
        weekday: 5,
        startHour: 14,
        startMinute: 0,
        endHour: 15,
        endMinute: 30,
        building: 'Main Hall',
        room: 'Room 12',
        colorValue: 0xFFFF7A00,
      );

      final durationInMinutes =
          (subject.endHour * 60 + subject.endMinute) -
          (subject.startHour * 60 + subject.startMinute);

      expect(durationInMinutes, equals(90));
    });
  });
}

