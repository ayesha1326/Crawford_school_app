import 'package:crawford_school_app/data/models/timetable_period.dart';
import 'package:crawford_school_app/data/repositories/timetable_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class TimetableViewModel extends BaseViewModel {
  Stream<List<TimetablePeriod>> watchTimetables({
    String? grade,
    String? section,
    String? teacherUid,
    String? day,
  }) =>
      TimetableRepository.watchAllTimetables(
        grade: grade,
        section: section,
        teacherUid: teacherUid,
        day: day,
      );

  Future<bool> savePeriod(TimetablePeriod period) async {
    final res = await runAsync<bool>(
      () async {
        await TimetableRepository.savePeriod(period);
        return true;
      },
      successText: 'Timetable period saved.',
    );
    return res ?? false;
  }

  Future<bool> deletePeriod(String id) async {
    final res = await runAsync<bool>(
      () async {
        await TimetableRepository.deletePeriod(id);
        return true;
      },
      successText: 'Timetable period deleted.',
    );
    return res ?? false;
  }
}
