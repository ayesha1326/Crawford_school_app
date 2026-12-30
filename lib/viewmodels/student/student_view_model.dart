import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class StudentViewModel extends BaseViewModel {
  Student? get studentProfile => SessionController.instance.studentProfile;
}
