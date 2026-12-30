import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/data/models/parent_meeting_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/notification_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class ParentViewModel extends BaseViewModel {
  List<Student> get linkedChildren => SessionController.instance.linkedChildren;
  Student? get selectedChild => SessionController.instance.selectedChild;
  int get selectedChildIndex => SessionController.instance.selectedChildIndex;

  void selectChild(int index) {
    SessionController.instance.selectChild(index);
    notifyListeners();
  }

  Stream<List<ParentMeetingModel>> watchMeetings({String? parentUid}) =>
      NotificationRepository.watchMeetings(parentUid: parentUid);

  Future<bool> requestMeeting(ParentMeetingModel meeting) async {
    final res = await runAsync<bool>(
      () async {
        await NotificationRepository.requestMeeting(meeting);
        return true;
      },
      successText: 'Meeting request submitted successfully.',
    );
    return res ?? false;
  }
}
