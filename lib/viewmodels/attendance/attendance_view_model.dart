import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class AttendanceViewModel extends BaseViewModel {
  Stream<List<AttendanceRecordModel>> watchByDate({
    required String dateKey,
    String? targetType,
    String? grade,
    String? section,
  }) =>
      AttendanceRepository.watchAttendanceByDate(
        dateKey: dateKey,
        targetType: targetType,
        grade: grade,
        section: section,
      );

  Stream<List<AttendanceRecordModel>> watchStudentAttendance(String studentId) =>
      AttendanceRepository.watchTargetAttendance(studentId);

  Stream<List<AttendanceRecordModel>> watchClassHistory(
          String grade, String section) =>
      AttendanceRepository.watchClassAttendanceHistory(
          grade: grade, section: section);

  Stream<List<AttendanceRecordModel>> watchAllStudentAttendance() =>
      AttendanceRepository.watchAllStudentAttendance();

  Future<bool> saveBatchAttendance(List<AttendanceRecordModel> records) async {
    final res = await runAsync<bool>(
      () async {
        await AttendanceRepository.saveBatchAttendance(records);
        return true;
      },
      successText: 'Saved ${records.length} attendance record(s).',
    );
    return res ?? false;
  }
}
