import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/admission_application.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/audit_log_model.dart';
import 'package:crawford_school_app/data/models/class_model.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/finance_model.dart';
import 'package:crawford_school_app/data/models/parent_model.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/models/section_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/subject_model.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';
import 'package:crawford_school_app/data/repositories/class_repository.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/data/repositories/parent_repository.dart';
import 'package:crawford_school_app/data/repositories/settings_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/data/repositories/teacher_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class AdminDashboardViewModel extends BaseViewModel {
  String _selectedGradeFilter = 'All';
  String get selectedGradeFilter => _selectedGradeFilter;

  void setGradeFilter(String grade) {
    _selectedGradeFilter = grade;
    notifyListeners();
  }

  Stream<List<Student>> get studentsStream => StudentRepository.watchStudents();
  Stream<List<Teacher>> get teachersStream => TeacherRepository.watchTeachers();
  Stream<List<ParentModel>> get parentsStream => ParentRepository.watchParents();
  Stream<List<SchoolClass>> get classesStream => ClassRepository.watchClasses();
  Stream<List<SectionModel>> get sectionsStream =>
      SettingsRepository.watchSections();
  Stream<List<SubjectModel>> get subjectsStream =>
      AcademicExtrasRepository.watchSubjects();
  Stream<List<AttendanceRecordModel>> get todayAttendanceStream =>
      AttendanceRepository.watchAttendanceByDate(
        dateKey: AppFormatters.toDateKey(DateTime.now()),
        targetType: 'student',
      );
  Stream<List<FeePaymentModel>> get paymentsStream =>
      FinanceRepository.watchPayments();
  Stream<List<FeeInvoiceModel>> get invoicesStream =>
      FinanceRepository.watchInvoices();
  Stream<List<ExpenseModel>> get expensesStream =>
      FinanceRepository.watchExpenses();
  Stream<List<AdmissionApplication>> get admissionsStream =>
      AcademicExtrasRepository.watchAdmissions();
  Stream<List<AuditLogModel>> get auditLogsStream =>
      AuditLogRepository.watchRecentLogs(limit: 8);
  Stream<List<SchoolEvent>> get eventsStream =>
      AcademicExtrasRepository.watchEvents();
  Stream<List<SchoolNotice>> get announcementsStream =>
      AcademicExtrasRepository.watchNotices();
}
