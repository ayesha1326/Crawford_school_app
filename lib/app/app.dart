import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/app_theme.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';

// ViewModels
import 'package:crawford_school_app/viewmodels/admin/admin_dashboard_view_model.dart';
import 'package:crawford_school_app/viewmodels/admin/admin_settings_view_model.dart';
import 'package:crawford_school_app/viewmodels/assignments/assignments_view_model.dart';
import 'package:crawford_school_app/viewmodels/attendance/attendance_view_model.dart';
import 'package:crawford_school_app/viewmodels/auth/auth_view_model.dart';
import 'package:crawford_school_app/viewmodels/diary/diary_view_model.dart';
import 'package:crawford_school_app/viewmodels/fees/fees_view_model.dart';
import 'package:crawford_school_app/viewmodels/gallery/gallery_view_model.dart';
import 'package:crawford_school_app/viewmodels/notifications/notifications_view_model.dart';
import 'package:crawford_school_app/viewmodels/parent/parent_view_model.dart';
import 'package:crawford_school_app/viewmodels/results/results_view_model.dart';
import 'package:crawford_school_app/viewmodels/student/student_view_model.dart';
import 'package:crawford_school_app/viewmodels/teacher/teacher_view_model.dart';
import 'package:crawford_school_app/viewmodels/timetable/timetable_view_model.dart';

// Entry & Authentication
import 'package:crawford_school_app/views/splash/splash_screen.dart';
import 'package:crawford_school_app/views/public/onboarding_screen.dart';
import 'package:crawford_school_app/views/public/welcome_screen.dart';
import 'package:crawford_school_app/views/public/role_selection_screen.dart';
import 'package:crawford_school_app/views/auth/login_screen.dart';
import 'package:crawford_school_app/views/auth/register_screen.dart';
import 'package:crawford_school_app/views/auth/forgot_password_screen.dart';
import 'package:crawford_school_app/views/auth/change_password_screen.dart';

// Shared Authenticated
import 'package:crawford_school_app/views/shared/user_tasks_screen.dart';
import 'package:crawford_school_app/views/shared/notices_screen.dart';
import 'package:crawford_school_app/views/shared/notifications_screen.dart';
import 'package:crawford_school_app/views/shared/messages_chat_screen.dart';
import 'package:crawford_school_app/views/shared/settings_screen.dart';
import 'package:crawford_school_app/views/shared/events_screen.dart';
import 'package:crawford_school_app/views/shared/gallery_screen.dart';

// Student Portal
import 'package:crawford_school_app/views/student/dashboard/student_dashboard_screen.dart';
import 'package:crawford_school_app/views/student/profile/student_profile_screen.dart';
import 'package:crawford_school_app/views/student/profile/student_academics_screen.dart';
import 'package:crawford_school_app/views/student/attendance/student_attendance_screen.dart';
import 'package:crawford_school_app/views/student/timetable/student_timetable_screen.dart';
import 'package:crawford_school_app/views/student/diary/student_diary_screen.dart';
import 'package:crawford_school_app/views/student/homework/student_homework_screen.dart';
import 'package:crawford_school_app/views/student/assignments/student_assignments_screen.dart';
import 'package:crawford_school_app/views/student/profile/student_study_materials_screen.dart';
import 'package:crawford_school_app/views/student/fees/student_fees_screen.dart';
import 'package:crawford_school_app/views/student/fees/student_challan_detail_screen.dart';
import 'package:crawford_school_app/views/student/results/student_exams_screen.dart';
import 'package:crawford_school_app/views/student/profile/student_library_screen.dart';

// Parent Portal
import 'package:crawford_school_app/views/parent/dashboard/parent_dashboard_screen.dart';
import 'package:crawford_school_app/views/parent/children/parent_children_screen.dart';
import 'package:crawford_school_app/views/parent/children/parent_meetings_screen.dart';

// Teacher Portal
import 'package:crawford_school_app/views/teacher/dashboard/teacher_dashboard_screen.dart';
import 'package:crawford_school_app/views/teacher/profile/teacher_profile_screen.dart';
import 'package:crawford_school_app/views/teacher/classes/teacher_classes_screen.dart';
import 'package:crawford_school_app/views/teacher/students/teacher_students_screen.dart';
import 'package:crawford_school_app/views/teacher/attendance/mark_attendance_screen.dart';
import 'package:crawford_school_app/views/teacher/attendance/teacher_attendance_history_screen.dart';
import 'package:crawford_school_app/views/teacher/results/teacher_marks_screen.dart';
import 'package:crawford_school_app/views/teacher/results/teacher_results_screen.dart';
import 'package:crawford_school_app/views/teacher/diary/teacher_diary_screen.dart';
import 'package:crawford_school_app/views/teacher/homework/teacher_homework_screen.dart';
import 'package:crawford_school_app/views/teacher/assignments/create_assignment_screen.dart';
import 'package:crawford_school_app/views/teacher/materials/teacher_study_materials_screen.dart';
import 'package:crawford_school_app/views/teacher/classes/teacher_leaves_screen.dart';
import 'package:crawford_school_app/views/teacher/classes/teacher_meetings_screen.dart';

// Admin & Principal Portals
import 'package:crawford_school_app/views/admin/dashboard/admin_dashboard_screen.dart';
import 'package:crawford_school_app/views/admin/dashboard/principal_dashboard_screen.dart';
import 'package:crawford_school_app/views/admin/students/admin_admissions_screen.dart';
import 'package:crawford_school_app/views/admin/students/admin_students_screen.dart';
import 'package:crawford_school_app/views/admin/teachers/admin_teachers_screen.dart';
import 'package:crawford_school_app/views/admin/parents/admin_parents_screen.dart';
import 'package:crawford_school_app/views/admin/accounts/admin_accounts_screen.dart';
import 'package:crawford_school_app/views/admin/accounts/admin_staff_screen.dart';
import 'package:crawford_school_app/views/admin/classes/admin_classes_screen.dart';
import 'package:crawford_school_app/views/admin/sections/admin_sections_screen.dart';
import 'package:crawford_school_app/views/admin/subjects/admin_subjects_screen.dart';
import 'package:crawford_school_app/views/admin/sessions/admin_sessions_screen.dart';
import 'package:crawford_school_app/views/admin/attendance/admin_attendance_screen.dart';
import 'package:crawford_school_app/views/admin/results/admin_exams_screen.dart';
import 'package:crawford_school_app/views/admin/diary/admin_diary_screen.dart';
import 'package:crawford_school_app/views/admin/homework/admin_homework_screen.dart';
import 'package:crawford_school_app/views/admin/assignments/admin_assignments_screen.dart';
import 'package:crawford_school_app/views/admin/timetable/admin_timetable_screen.dart';
import 'package:crawford_school_app/views/admin/fees/admin_fees_screen.dart';
import 'package:crawford_school_app/views/admin/fees/admin_finances_screen.dart';
import 'package:crawford_school_app/views/admin/gallery/admin_gallery_screen.dart';
import 'package:crawford_school_app/views/admin/events/admin_events_screen.dart';
import 'package:crawford_school_app/views/admin/notifications/admin_notifications_screen.dart';
import 'package:crawford_school_app/views/admin/settings/admin_inventory_screen.dart';
import 'package:crawford_school_app/views/admin/subjects/admin_textbooks_screen.dart';
import 'package:crawford_school_app/views/admin/reports/admin_reports_screen.dart';
import 'package:crawford_school_app/views/admin/settings/admin_settings_screen.dart';
import 'package:crawford_school_app/views/admin/reports/admin_audit_logs_screen.dart';

// Public School Information & Admissions
import 'package:crawford_school_app/views/public/principals_message_screen.dart';
import 'package:crawford_school_app/views/public/admissions_landing_screen.dart';
import 'package:crawford_school_app/views/public/admission_apply_stepper_screen.dart';
import 'package:crawford_school_app/views/public/about_school_screen.dart';
import 'package:crawford_school_app/views/public/facilities_screen.dart';
import 'package:crawford_school_app/views/public/school_location_screen.dart';
import 'package:crawford_school_app/views/public/give_feedback_screen.dart';
import 'package:crawford_school_app/views/public/book_campus_visit_screen.dart';

class CrawfordSchoolApp extends StatefulWidget {
  const CrawfordSchoolApp({Key? key}) : super(key: key);

  @override
  State<CrawfordSchoolApp> createState() => _CrawfordSchoolAppState();
}

class _CrawfordSchoolAppState extends State<CrawfordSchoolApp> {
  @override
  Widget build(BuildContext context) {
    if (!FirebaseInitializer.isInitialized) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: _FirebaseInitErrorScreen(
          errorMessage: FirebaseInitializer.initError ??
              'Firebase failed to initialize.',
          onRetry: () async {
            await FirebaseInitializer.initialize();
            if (mounted) setState(() {});
          },
        ),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider(create: (_) => AdminDashboardViewModel()),
        ChangeNotifierProvider(create: (_) => AdminSettingsViewModel()),
        ChangeNotifierProvider(create: (_) => AttendanceViewModel()),
        ChangeNotifierProvider(create: (_) => ResultsViewModel()),
        ChangeNotifierProvider(create: (_) => DiaryViewModel()),
        ChangeNotifierProvider(create: (_) => AssignmentsViewModel()),
        ChangeNotifierProvider(create: (_) => TimetableViewModel()),
        ChangeNotifierProvider(create: (_) => GalleryViewModel()),
        ChangeNotifierProvider(create: (_) => NotificationsViewModel()),
        ChangeNotifierProvider(create: (_) => ParentViewModel()),
        ChangeNotifierProvider(create: (_) => TeacherViewModel()),
        ChangeNotifierProvider(create: (_) => StudentViewModel()),
        ChangeNotifierProvider(create: (_) => FeesViewModel()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.splash,
        routes: {
          // Entry & Auth
          AppRoutes.splash: (_) => const SplashScreen(),
          AppRoutes.onboarding: (_) => const OnboardingScreen(),
          AppRoutes.welcome: (_) => const WelcomeScreen(),
          AppRoutes.roleSelection: (_) => const RoleSelectionScreen(),
          AppRoutes.login: (_) => const LoginScreen(),
          AppRoutes.register: (_) => const RegisterScreen(),
          AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
          AppRoutes.changePassword: (_) => const ChangePasswordScreen(),

          // Shared Authenticated
          AppRoutes.userTasks: (_) => const UserTasksScreen(),
          AppRoutes.notices: (_) => const NoticesScreen(),
          AppRoutes.notifications: (_) => const NotificationsScreen(),
          AppRoutes.chat: (_) => const MessagesChatScreen(),
          AppRoutes.settings: (_) => const SettingsScreen(),
          AppRoutes.profile: (_) {
            final role = SessionController.instance.role;
            if (role == PortalRole.teacher) return const TeacherProfileScreen();
            if (role == PortalRole.student) return const StudentProfileScreen();
            if (role == PortalRole.parent) return const ParentChildrenScreen();
            return const SettingsScreen();
          },

          // Student Portal
          AppRoutes.studentDashboard: (_) => const StudentDashboardScreen(),
          AppRoutes.studentProfile: (_) => const StudentProfileScreen(),
          AppRoutes.studentAcademics: (_) => const StudentAcademicsScreen(),
          AppRoutes.studentAttendance: (_) => const StudentAttendanceScreen(),
          AppRoutes.studentTimetable: (_) => const StudentTimetableScreen(),
          AppRoutes.studentDiary: (_) => const StudentDiaryScreen(),
          AppRoutes.studentHomework: (_) => const StudentHomeworkScreen(),
          AppRoutes.studentAssignments: (_) => const StudentAssignmentsScreen(),
          AppRoutes.studentStudyMaterials: (_) =>
              const StudentStudyMaterialsScreen(),
          AppRoutes.studentFees: (_) => const StudentFeesScreen(),
          AppRoutes.studentChallanDetail: (_) =>
              const StudentChallanDetailScreen(),
          AppRoutes.studentExams: (_) => const StudentExamsScreen(),
          AppRoutes.studentLibrary: (_) => const StudentLibraryScreen(),

          // Parent Portal (strictly distinct Parent Dashboard & Child views)
          AppRoutes.parentDashboard: (_) => const ParentDashboardScreen(),
          AppRoutes.parentChildren: (_) => const ParentChildrenScreen(),
          AppRoutes.parentAttendance: (_) => const StudentAttendanceScreen(),
          AppRoutes.parentResults: (_) => const StudentExamsScreen(),
          AppRoutes.parentTimetable: (_) => const StudentTimetableScreen(),
          AppRoutes.parentDiary: (_) => const StudentDiaryScreen(),
          AppRoutes.parentHomework: (_) => const StudentHomeworkScreen(),
          AppRoutes.parentAssignments: (_) => const StudentAssignmentsScreen(),
          AppRoutes.parentFees: (_) => const StudentFeesScreen(),
          AppRoutes.parentMeetings: (_) => const ParentMeetingsScreen(),

          // Teacher Portal
          AppRoutes.teacherDashboard: (_) => const TeacherDashboardScreen(),
          AppRoutes.teacherProfile: (_) => const TeacherProfileScreen(),
          AppRoutes.teacherClasses: (_) => const TeacherClassesScreen(),
          AppRoutes.teacherStudents: (_) => const TeacherStudentsScreen(),
          AppRoutes.markAttendance: (_) => const MarkAttendanceScreen(),
          AppRoutes.teacherAttendanceHistory: (_) =>
              const TeacherAttendanceHistoryScreen(),
          AppRoutes.teacherMarks: (_) => const TeacherMarksScreen(),
          AppRoutes.teacherResults: (_) => const TeacherResultsScreen(),
          AppRoutes.teacherDiary: (_) => const TeacherDiaryScreen(),
          AppRoutes.teacherHomework: (_) => const TeacherHomeworkScreen(),
          AppRoutes.createAssignment: (_) => const CreateAssignmentScreen(),
          AppRoutes.teacherStudyMaterials: (_) =>
              const TeacherStudyMaterialsScreen(),
          AppRoutes.teacherTimetable: (_) => const StudentTimetableScreen(),
          AppRoutes.teacherLeaves: (_) => const TeacherLeavesScreen(),
          AppRoutes.teacherMeetings: (_) => const TeacherMeetingsScreen(),

          // Admin & Principal Portals
          AppRoutes.adminDashboard: (_) => const AdminDashboardScreen(),
          AppRoutes.principalDashboard: (_) => const PrincipalDashboardScreen(),
          AppRoutes.adminAdmissions: (_) => const AdminAdmissionsScreen(),
          AppRoutes.adminStudents: (_) => const AdminStudentsScreen(),
          AppRoutes.adminTeachers: (_) => const AdminTeachersScreen(),
          AppRoutes.adminParents: (_) => const AdminParentsScreen(),
          AppRoutes.adminStaff: (_) => const AdminStaffScreen(),
          AppRoutes.adminAccounts: (_) => const AdminAccountsScreen(),
          AppRoutes.adminClasses: (_) => const AdminClassesScreen(),
          AppRoutes.adminSections: (_) => const AdminSectionsScreen(),
          AppRoutes.adminSubjects: (_) => const AdminSubjectsScreen(),
          AppRoutes.adminSessions: (_) => const AdminSessionsScreen(),
          AppRoutes.adminAttendance: (_) => const AdminAttendanceScreen(),
          AppRoutes.adminExams: (_) => const AdminExamsScreen(),
          AppRoutes.adminDiary: (_) => const AdminDiaryScreen(),
          AppRoutes.adminHomework: (_) => const AdminHomeworkScreen(),
          AppRoutes.adminAssignments: (_) => const AdminAssignmentsScreen(),
          AppRoutes.adminTimetable: (_) => const AdminTimetableScreen(),
          AppRoutes.adminFees: (_) => const AdminFeesScreen(),
          AppRoutes.adminFinances: (_) => const AdminFinancesScreen(),
          AppRoutes.adminGallery: (_) => const AdminGalleryScreen(),
          AppRoutes.adminEvents: (_) => const AdminEventsScreen(),
          AppRoutes.adminNotifications: (_) => const AdminNotificationsScreen(),
          AppRoutes.adminInventory: (_) => const AdminInventoryScreen(),
          AppRoutes.adminTextbooks: (_) => const AdminTextbooksScreen(),
          AppRoutes.adminReports: (_) => const AdminReportsScreen(),
          AppRoutes.adminSettings: (_) => const AdminSettingsScreen(),
          AppRoutes.adminAuditLogs: (_) => const AdminAuditLogsScreen(),

          // Public School Information & Admissions
          AppRoutes.principalsMessage: (_) => const PrincipalsMessageScreen(),
          AppRoutes.admissionsLanding: (_) => const AdmissionsLandingScreen(),
          AppRoutes.admissionApplyForm: (_) =>
              const AdmissionApplyStepperScreen(),
          AppRoutes.aboutSchool: (_) => const AboutSchoolScreen(),
          AppRoutes.facilities: (_) => const FacilitiesScreen(),
          AppRoutes.events: (_) => const EventsScreen(),
          AppRoutes.gallery: (_) => const GalleryScreen(),
          AppRoutes.schoolLocation: (_) => const SchoolLocationScreen(),
          AppRoutes.giveFeedback: (_) => const GiveFeedbackScreen(),
          AppRoutes.bookCampusVisit: (_) => const BookCampusVisitScreen(),
        },
      ),
    );
  }
}

class _FirebaseInitErrorScreen extends StatelessWidget {
  final String errorMessage;
  final Future<void> Function() onRetry;

  const _FirebaseInitErrorScreen({
    required this.errorMessage,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Firebase Initialization Error')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 56, color: AppColors.primaryRed),
              const SizedBox(height: 16),
              const Text(
                'Unable to Initialize Firebase',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry Firebase Initialization'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
