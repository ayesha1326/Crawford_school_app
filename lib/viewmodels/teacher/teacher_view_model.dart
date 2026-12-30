import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/data/models/class_model.dart';
import 'package:crawford_school_app/data/models/leave_request_model.dart';
import 'package:crawford_school_app/data/models/parent_meeting_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/class_repository.dart';
import 'package:crawford_school_app/data/repositories/notification_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class TeacherViewModel extends BaseViewModel {
  Teacher? get teacherProfile => SessionController.instance.teacherProfile;
  List<String> get assignedClasses =>
      teacherProfile?.assignedClasses ?? const <String>[];
  List<String> get assignedSubjects =>
      teacherProfile?.assignedSubjects ?? const <String>[];

  Stream<List<Student>> watchAssignedStudents() =>
      StudentRepository.watchStudentsForClassKeys(assignedClasses);

  Stream<List<SchoolClass>> watchAllClasses() => ClassRepository.watchClasses();

  Stream<List<TeacherLeaveRequest>> watchMyLeaveRequests(String teacherUid) =>
      AcademicExtrasRepository.watchLeaveRequests(teacherUid: teacherUid);

  Stream<List<ParentMeetingModel>> watchParentMeetings(String teacherUid) =>
      NotificationRepository.watchMeetings(teacherUid: teacherUid);

  Future<bool> submitLeaveRequest(TeacherLeaveRequest req) async {
    final res = await runAsync<bool>(
      () async {
        await AcademicExtrasRepository.createLeaveRequest(req);
        return true;
      },
      successText: 'Leave request submitted.',
    );
    return res ?? false;
  }

  Future<bool> respondToMeeting({
    required String meetingId,
    required String status,
    String remarks = '',
  }) async {
    final res = await runAsync<bool>(
      () async {
        await NotificationRepository.updateMeetingStatus(
          id: meetingId,
          status: status,
          remarks: remarks,
        );
        return true;
      },
      successText: 'Meeting status updated to $status.',
    );
    return res ?? false;
  }
}
