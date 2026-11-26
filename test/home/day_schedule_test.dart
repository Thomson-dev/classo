import 'package:flutter_test/flutter_test.dart';
import 'package:classo/home/model/home.dart';

void main() {
  group('DaySchedule Unit Tests', () {
    test('greeting returns correct time-of-day salutation', () {
      final morning = DaySchedule(
        date: DateTime(2026, 10, 30, 9, 0),
        student: const Student(id: '1', name: 'Scholar'),
        sessions: const [],
      );
      final afternoon = DaySchedule(
        date: DateTime(2026, 10, 30, 14, 0),
        student: const Student(id: '1', name: 'Scholar'),
        sessions: const [],
      );
      final evening = DaySchedule(
        date: DateTime(2026, 10, 30, 19, 0),
        student: const Student(id: '1', name: 'Scholar'),
        sessions: const [],
      );

      expect(morning.greeting, equals('Morning, Scholar.'));
      expect(afternoon.greeting, equals('Afternoon, Scholar.'));
      expect(evening.greeting, equals('Evening, Scholar.'));
    });

    test('summary formats singular and plural class counts properly', () {
      final session = ClassSession(
        id: 'c1',
        title: 'Math',
        courseCode: 'MTH 101',
        type: ClassType.lecture,
        start: DateTime(2026, 10, 30, 10, 0),
        end: DateTime(2026, 10, 30, 11, 0),
        building: 'Hall A',
        room: '101',
        colorValue: 0xFF000000,
      );

      final singleClassSchedule = DaySchedule(
        date: DateTime(2026, 10, 30, 8, 0),
        student: const Student(id: '1', name: 'Scholar'),
        sessions: [session],
      );

      final multiClassSchedule = DaySchedule(
        date: DateTime(2026, 10, 30, 8, 0),
        student: const Student(id: '1', name: 'Scholar'),
        sessions: [session, session, session],
      );

      expect(singleClassSchedule.summary, equals("1 class. You've got this."));
      expect(multiClassSchedule.summary, equals("3 classes. You've got this."));
    });

    test('nextClass returns the earliest upcoming session', () {
      final pastSession = ClassSession(
        id: 'c1',
        title: 'History',
        courseCode: 'HIS 101',
        type: ClassType.lecture,
        start: DateTime(2026, 10, 30, 8, 0),
        end: DateTime(2026, 10, 30, 9, 0),
        building: 'Hall B',
        room: '201',
        colorValue: 0xFF000000,
      );

      final upcomingSession = ClassSession(
        id: 'c2',
        title: 'Physics',
        courseCode: 'PHY 101',
        type: ClassType.lab,
        start: DateTime(2026, 10, 30, 11, 0),
        end: DateTime(2026, 10, 30, 13, 0),
        building: 'Lab C',
        room: '301',
        colorValue: 0xFF000000,
      );

      final schedule = DaySchedule(
        date: DateTime(2026, 10, 30, 8, 0),
        student: const Student(id: '1', name: 'Scholar'),
        sessions: [pastSession, upcomingSession],
      );

      final now = DateTime(2026, 10, 30, 9, 30);
      final next = schedule.nextClass(now);

      expect(next?.id, equals('c2'));
      expect(next?.title, equals('Physics'));
    });
  });
}

