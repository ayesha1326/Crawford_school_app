import 'package:flutter/material.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';

class AppRoutes {
  AppRoutes._();

  // Entry & Authentication
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String welcome = '/welcome';
  static const String roleSelection = '/role-selection';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String changePassword = '/change-password';

  // Shared Authenticated Tools
  static const String userTasks = '/user-tasks';
  static const String notices = '/notices';
  static const String notifications = '/notifications';
  static const String chat = '/chat';
  static const String settings = '/settings';
  static const String profile = '/my-profile';

  // Student Portal
  static const String studentDashboard = '/student-dashboard';
  static const String studentProfile = '/student-profile';
  static const String studentAcademics = '/student-academics';
  static const String studentAttendance = '/student-attendance';
  static const String studentTimetable = '/student-timetable';
  static const String studentDiary = '/student-diary';
  static const String studentHomework = '/student-homework';
  static const String studentAssignments = '/student-assignments';
  static const String studentStudyMaterials = '/student-study-materials';
  static const String studentFees = '/student-fees';
  static const String studentChallanDetail = '/student-challan-detail';
  static const String studentExams = '/student-exams';
  static const String studentLibrary = '/student-library';

  // Parent Portal
  static const String parentDashboard = '/parent-dashboard';
  static const String parentChildren = '/parent-children';
  static const String parentAttendance = '/parent-attendance';
  static const String parentResults = '/parent-results';
  static const String parentTimetable = '/parent-timetable';
  static const String parentDiary = '/parent-diary';
  static const String parentHomework = '/parent-homework';
  static const String parentAssignments = '/parent-assignments';
  static const String parentFees = '/parent-fees';
  static const String parentMeetings = '/parent-meetings';

  // Teacher Portal
  static const String teacherDashboard = '/teacher-dashboard';
  static const String teacherProfile = '/teacher-profile';
  static const String teacherClasses = '/teacher-classes';
  static const String teacherStudents = '/teacher-students';
  static const String markAttendance = '/mark-attendance';
  static const String teacherAttendanceHistory = '/teacher-attendance-history';
  static const String teacherMarks = '/teacher-marks';
  static const String teacherResults = '/teacher-results';
  static const String teacherDiary = '/teacher-diary';
  static const String teacherHomework = '/teacher-homework';
  static const String createAssignment = '/create-assignment';
  static const String teacherStudyMaterials = '/teacher-study-materials';
  static const String teacherTimetable = '/teacher-timetable';
  static const String teacherLeaves = '/teacher-leaves';
  static const String teacherMeetings = '/teacher-meetings';

  // Admin Portal
  static const String adminDashboard = '/admin-dashboard';
  static const String adminAdmissions = '/admin-admissions';
  static const String adminStudents = '/admin-students';
  static const String adminTeachers = '/admin-teachers';
  static const String adminParents = '/admin-parents';
  static const String adminStaff = '/admin-staff';
  static const String adminAccounts = '/admin-accounts';
  static const String adminClasses = '/admin-classes';
  static const String adminSections = '/admin-sections';
  static const String adminSubjects = '/admin-subjects';
  static const String adminSessions = '/admin-sessions';
  static const String adminAttendance = '/admin-attendance';
  static const String adminExams = '/admin-exams';
  static const String adminDiary = '/admin-diary';
  static const String adminHomework = '/admin-homework';
  static const String adminAssignments = '/admin-assignments';
  static const String adminTimetable = '/admin-timetable';
  static const String adminFees = '/admin-fees';
  static const String adminFinances = '/admin-finances';
  static const String adminGallery = '/admin-gallery';
  static const String adminEvents = '/admin-events';
  static const String adminNotifications = '/admin-notifications';
  static const String adminInventory = '/admin-inventory';
  static const String adminTextbooks = '/admin-textbooks';
  static const String adminReports = '/admin-reports';
  static const String adminSettings = '/admin-settings';
  static const String adminAuditLogs = '/admin-audit-logs';

  // Principal Portal
  static const String principalDashboard = '/principal-dashboard';
  static const String principalsMessage = '/principals-message';

  // Public School Information & Admissions
  static const String admissionsLanding = '/admissions-landing';
  static const String admissionApplyForm = '/admission-apply-form';
  static const String aboutSchool = '/about-school';
  static const String facilities = '/facilities';
  static const String events = '/events';
  static const String gallery = '/gallery';
  static const String schoolLocation = '/school-location';
  static const String giveFeedback = '/give-feedback';
  static const String bookCampusVisit = '/book-campus-visit';

  /// Routes the user strictly according to their authenticated Firestore role.
  static void navigateToActivePortal(BuildContext context) {
    final role = SessionController.instance.role;
    if (role == null) {
      Navigator.pushNamedAndRemoveUntil(context, login, (r) => false);
      return;
    }

    final String target;
    switch (role) {
      case PortalRole.student:
        target = studentDashboard;
        break;
      case PortalRole.parent:
        target = parentDashboard;
        break;
      case PortalRole.teacher:
        target = teacherDashboard;
        break;
      case PortalRole.principal:
        target = principalDashboard;
        break;
      case PortalRole.admin:
        target = adminDashboard;
        break;
    }

    Navigator.pushNamedAndRemoveUntil(context, target, (r) => false);
  }
}
