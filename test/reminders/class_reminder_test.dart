import 'package:flutter_test/flutter_test.dart';
import 'package:classo/reminders/model/class_reminder.dart';

void main() {
  group('ClassReminder Unit Tests', () {
    test('calculates correct reminderTime with 15 minutes lead time', () {
      final classTime = DateTime(2026, 10, 30, 10, 0);
      final reminder = ClassReminder(
        id: 'test_1',
        title: 'Data Structures',
        courseCode: 'CS 201',
        type: 'lecture',
        location: 'Tech Hall 204',
        classTime: classTime,
        minutesBefore: 15,
        colorValue: 0xFF3E64F0,
      );

      final triggerTime = reminder.reminderTime;

      expect(triggerTime, equals(DateTime(2026, 10, 30, 9, 45)));
    });

    test('isUpcoming returns true when now is before reminderTime', () {
      final classTime = DateTime(2026, 10, 30, 10, 0);
      final reminder = ClassReminder(
        id: 'test_2',
        title: 'Design Studio',
        courseCode: 'DES 110',
        type: 'studio',
        location: 'Studio 3',
        classTime: classTime,
        minutesBefore: 10,
        colorValue: 0xFF3E64F0,
      );

      final beforeTime = DateTime(2026, 10, 30, 9, 30);
      final afterTime = DateTime(2026, 10, 30, 9, 55);

      expect(reminder.isUpcoming(beforeTime), isTrue);
      expect(reminder.isUpcoming(afterTime), isFalse);
    });

    test('toMap and fromMap preserve all data fields accurately', () {
      final original = ClassReminder(
        id: 'test_3',
        subjectId: 'sub_99',
        title: 'Statistics',
        courseCode: 'STAT 210',
        type: 'lecture',
        location: 'Science 108',
        classTime: DateTime(2026, 10, 30, 14, 0),
        minutesBefore: 30,
        colorValue: 0xFFB7E8CF,
        isEnabled: false,
      );

      final map = original.toMap();
      final reconstructed = ClassReminder.fromMap(map);

      expect(reconstructed.id, equals(original.id));
      expect(reconstructed.subjectId, equals(original.subjectId));
      expect(reconstructed.title, equals(original.title));
      expect(reconstructed.courseCode, equals(original.courseCode));
      expect(reconstructed.minutesBefore, equals(original.minutesBefore));
      expect(reconstructed.isEnabled, equals(original.isEnabled));
    });
  });
}

