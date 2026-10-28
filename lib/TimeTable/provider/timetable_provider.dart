import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../model/timetable_subject.dart';

class TimetableNotifier extends Notifier<List<TimetableSubject>> {
  @override
  List<TimetableSubject> build() {
    loadSubjects();
    return const [];
  }

  /// 1. Load all subjects from SQLite
  Future<void> loadSubjects() async {
    final rawMaps = await AppDatabase.instance.getSubjects();
    final subjects = <TimetableSubject>[];
    for (final map in rawMaps) {
      subjects.add(TimetableSubject.fromMap(map));
    }
    state = subjects;
  }

  /// 2. Add a subject to SQLite and update state
  Future<void> addSubject(TimetableSubject subject) async {
    await AppDatabase.instance.insertSubject(subject.toMap());
    await loadSubjects();
  }

  /// 3. Delete a subject by id and update state
  Future<void> deleteSubject(String id) async {
    await AppDatabase.instance.deleteSubject(id);
    await loadSubjects();
  }
}

final timetableProvider =
    NotifierProvider<TimetableNotifier, List<TimetableSubject>>(() {
  return TimetableNotifier();
});

