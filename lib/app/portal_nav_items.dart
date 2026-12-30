import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';

class PortalNavItem {
  final String title;
  final IconData icon;
  final String route;

  const PortalNavItem({
    required this.title,
    required this.icon,
    required this.route,
  });
}

/// Single source of truth for sidebar & drawer navigation across all portals.
class PortalNavItems {
  PortalNavItems._();

  static List<PortalNavItem> forRole(PortalRole? role) {
    switch (role) {
      case PortalRole.admin:
        return const [
          PortalNavItem(
              title: 'Dashboard',
              icon: Icons.dashboard_rounded,
              route: AppRoutes.adminDashboard),
          PortalNavItem(
              title: 'Student Management',
              icon: Icons.school_rounded,
              route: AppRoutes.adminStudents),
          PortalNavItem(
              title: 'Teacher Management',
              icon: Icons.badge_rounded,
              route: AppRoutes.adminTeachers),
          PortalNavItem(
              title: 'Parent Management',
              icon: Icons.family_restroom_rounded,
              route: AppRoutes.adminParents),
          PortalNavItem(
              title: 'Class Management',
              icon: Icons.meeting_room_rounded,
              route: AppRoutes.adminClasses),
          PortalNavItem(
              title: 'Section Management',
              icon: Icons.grid_view_rounded,
              route: AppRoutes.adminSections),
          PortalNavItem(
              title: 'Subject Management',
              icon: Icons.menu_book_rounded,
              route: AppRoutes.adminSubjects),
          PortalNavItem(
              title: 'Academic Sessions',
              icon: Icons.date_range_rounded,
              route: AppRoutes.adminSessions),
          PortalNavItem(
              title: 'Attendance Management',
              icon: Icons.how_to_reg_rounded,
              route: AppRoutes.adminAttendance),
          PortalNavItem(
              title: 'Exams & Results',
              icon: Icons.grading_rounded,
              route: AppRoutes.adminExams),
          PortalNavItem(
              title: 'Class Diary Management',
              icon: Icons.auto_stories_rounded,
              route: AppRoutes.adminDiary),
          PortalNavItem(
              title: 'Homework Management',
              icon: Icons.edit_note_rounded,
              route: AppRoutes.adminHomework),
          PortalNavItem(
              title: 'Assignment Management',
              icon: Icons.assignment_turned_in_rounded,
              route: AppRoutes.adminAssignments),
          PortalNavItem(
              title: 'Timetable Management',
              icon: Icons.calendar_month_rounded,
              route: AppRoutes.adminTimetable),
          PortalNavItem(
              title: 'Fee Management',
              icon: Icons.receipt_long_rounded,
              route: AppRoutes.adminFees),
          PortalNavItem(
              title: 'Finances & Expenses',
              icon: Icons.account_balance_wallet_rounded,
              route: AppRoutes.adminFinances),
          PortalNavItem(
              title: 'School Gallery',
              icon: Icons.photo_library_rounded,
              route: AppRoutes.adminGallery),
          PortalNavItem(
              title: 'School Events',
              icon: Icons.event_rounded,
              route: AppRoutes.adminEvents),
          PortalNavItem(
              title: 'Announcements',
              icon: Icons.campaign_rounded,
              route: AppRoutes.notices),
          PortalNavItem(
              title: 'Notifications',
              icon: Icons.notifications_active_rounded,
              route: AppRoutes.adminNotifications),
          PortalNavItem(
              title: 'Admission Management',
              icon: Icons.fact_check_rounded,
              route: AppRoutes.adminAdmissions),
          PortalNavItem(
              title: 'Reports',
              icon: Icons.bar_chart_rounded,
              route: AppRoutes.adminReports),
          PortalNavItem(
              title: 'School Settings',
              icon: Icons.tune_rounded,
              route: AppRoutes.adminSettings),
          PortalNavItem(
              title: 'Account Management',
              icon: Icons.manage_accounts_rounded,
              route: AppRoutes.adminAccounts),
          PortalNavItem(
              title: 'Staff & Approvals',
              icon: Icons.admin_panel_settings_rounded,
              route: AppRoutes.adminStaff),
          PortalNavItem(
              title: 'Inventory & Assets',
              icon: Icons.inventory_2_rounded,
              route: AppRoutes.adminInventory),
          PortalNavItem(
              title: 'Textbook Stock',
              icon: Icons.library_books_rounded,
              route: AppRoutes.adminTextbooks),
          PortalNavItem(
              title: 'Audit Logs',
              icon: Icons.history_rounded,
              route: AppRoutes.adminAuditLogs),
          PortalNavItem(
              title: 'Profile & Password',
              icon: Icons.person_outline_rounded,
              route: AppRoutes.settings),
        ];

      case PortalRole.principal:
        return const [
          PortalNavItem(
              title: 'Dashboard',
              icon: Icons.dashboard_rounded,
              route: AppRoutes.principalDashboard),
          PortalNavItem(
              title: 'Students Directory',
              icon: Icons.groups_rounded,
              route: AppRoutes.adminStudents),
          PortalNavItem(
              title: 'Teachers Directory',
              icon: Icons.badge_rounded,
              route: AppRoutes.adminTeachers),
          PortalNavItem(
              title: 'Staff Directory',
              icon: Icons.support_agent_rounded,
              route: AppRoutes.adminStaff),
          PortalNavItem(
              title: 'Attendance Reports',
              icon: Icons.how_to_reg_rounded,
              route: AppRoutes.adminAttendance),
          PortalNavItem(
              title: 'Exams & Performance',
              icon: Icons.grading_rounded,
              route: AppRoutes.adminExams),
          PortalNavItem(
              title: 'Reports & Analytics',
              icon: Icons.bar_chart_rounded,
              route: AppRoutes.adminReports),
          PortalNavItem(
              title: 'Fee Reports',
              icon: Icons.paid_rounded,
              route: AppRoutes.adminFees),
          PortalNavItem(
              title: 'Announcements',
              icon: Icons.campaign_rounded,
              route: AppRoutes.notices),
          PortalNavItem(
              title: 'Audit Logs',
              icon: Icons.history_rounded,
              route: AppRoutes.adminAuditLogs),
          PortalNavItem(
              title: 'Settings',
              icon: Icons.settings_outlined,
              route: AppRoutes.settings),
        ];

      case PortalRole.teacher:
        return const [
          PortalNavItem(
              title: 'Dashboard',
              icon: Icons.dashboard_rounded,
              route: AppRoutes.teacherDashboard),
          PortalNavItem(
              title: 'My Profile',
              icon: Icons.person_outline_rounded,
              route: AppRoutes.teacherProfile),
          PortalNavItem(
              title: 'My Classes',
              icon: Icons.meeting_room_rounded,
              route: AppRoutes.teacherClasses),
          PortalNavItem(
              title: 'My Students',
              icon: Icons.groups_rounded,
              route: AppRoutes.teacherStudents),
          PortalNavItem(
              title: 'Mark Attendance',
              icon: Icons.how_to_reg_rounded,
              route: AppRoutes.markAttendance),
          PortalNavItem(
              title: 'Attendance History',
              icon: Icons.history_edu_rounded,
              route: AppRoutes.teacherAttendanceHistory),
          PortalNavItem(
              title: 'Upload Marks',
              icon: Icons.grading_rounded,
              route: AppRoutes.teacherMarks),
          PortalNavItem(
              title: 'Examination Results',
              icon: Icons.assessment_rounded,
              route: AppRoutes.teacherResults),
          PortalNavItem(
              title: 'Class Diary',
              icon: Icons.auto_stories_rounded,
              route: AppRoutes.teacherDiary),
          PortalNavItem(
              title: 'Daily Homework',
              icon: Icons.edit_note_rounded,
              route: AppRoutes.teacherHomework),
          PortalNavItem(
              title: 'Assignments',
              icon: Icons.assignment_rounded,
              route: AppRoutes.createAssignment),
          PortalNavItem(
              title: 'Study Materials',
              icon: Icons.folder_copy_rounded,
              route: AppRoutes.teacherStudyMaterials),
          PortalNavItem(
              title: 'My Timetable',
              icon: Icons.calendar_month_rounded,
              route: AppRoutes.teacherTimetable),
          PortalNavItem(
              title: 'Parent Meetings',
              icon: Icons.people_outline_rounded,
              route: AppRoutes.teacherMeetings),
          PortalNavItem(
              title: 'Leave Requests',
              icon: Icons.event_note_rounded,
              route: AppRoutes.teacherLeaves),
          PortalNavItem(
              title: 'Announcements',
              icon: Icons.campaign_rounded,
              route: AppRoutes.notices),
          PortalNavItem(
              title: 'Notifications',
              icon: Icons.notifications_outlined,
              route: AppRoutes.notifications),
          PortalNavItem(
              title: 'Change Password',
              icon: Icons.lock_reset_rounded,
              route: AppRoutes.changePassword),
        ];

      case PortalRole.student:
        return const [
          PortalNavItem(
              title: 'Dashboard',
              icon: Icons.dashboard_rounded,
              route: AppRoutes.studentDashboard),
          PortalNavItem(
              title: 'My Profile & Academics',
              icon: Icons.person_outline_rounded,
              route: AppRoutes.studentProfile),
          PortalNavItem(
              title: 'Subjects & Syllabus',
              icon: Icons.menu_book_outlined,
              route: AppRoutes.studentAcademics),
          PortalNavItem(
              title: 'My Attendance',
              icon: Icons.event_available_rounded,
              route: AppRoutes.studentAttendance),
          PortalNavItem(
              title: 'My Results & Cards',
              icon: Icons.assessment_rounded,
              route: AppRoutes.studentExams),
          PortalNavItem(
              title: 'My Timetable',
              icon: Icons.calendar_month_rounded,
              route: AppRoutes.studentTimetable),
          PortalNavItem(
              title: 'Class Diary',
              icon: Icons.auto_stories_rounded,
              route: AppRoutes.studentDiary),
          PortalNavItem(
              title: 'Daily Homework',
              icon: Icons.edit_note_rounded,
              route: AppRoutes.studentHomework),
          PortalNavItem(
              title: 'Assignments',
              icon: Icons.assignment_rounded,
              route: AppRoutes.studentAssignments),
          PortalNavItem(
              title: 'Study Materials',
              icon: Icons.folder_copy_rounded,
              route: AppRoutes.studentStudyMaterials),
          PortalNavItem(
              title: 'My Fees & History',
              icon: Icons.receipt_long_rounded,
              route: AppRoutes.studentFees),
          PortalNavItem(
              title: 'School Library',
              icon: Icons.local_library_outlined,
              route: AppRoutes.studentLibrary),
          PortalNavItem(
              title: 'School Gallery',
              icon: Icons.photo_library_outlined,
              route: AppRoutes.gallery),
          PortalNavItem(
              title: 'Announcements',
              icon: Icons.campaign_outlined,
              route: AppRoutes.notices),
          PortalNavItem(
              title: 'Events',
              icon: Icons.event_outlined,
              route: AppRoutes.events),
          PortalNavItem(
              title: 'Notifications',
              icon: Icons.notifications_outlined,
              route: AppRoutes.notifications),
          PortalNavItem(
              title: 'Change Password',
              icon: Icons.lock_reset_rounded,
              route: AppRoutes.changePassword),
        ];

      case PortalRole.parent:
        return const [
          PortalNavItem(
              title: 'Dashboard',
              icon: Icons.dashboard_rounded,
              route: AppRoutes.parentDashboard),
          PortalNavItem(
              title: 'My Children',
              icon: Icons.family_restroom_rounded,
              route: AppRoutes.parentChildren),
          PortalNavItem(
              title: 'Attendance',
              icon: Icons.event_available_rounded,
              route: AppRoutes.parentAttendance),
          PortalNavItem(
              title: 'Examination Results',
              icon: Icons.assessment_rounded,
              route: AppRoutes.parentResults),
          PortalNavItem(
              title: 'Timetable',
              icon: Icons.calendar_month_rounded,
              route: AppRoutes.parentTimetable),
          PortalNavItem(
              title: 'Class Diary',
              icon: Icons.auto_stories_rounded,
              route: AppRoutes.parentDiary),
          PortalNavItem(
              title: 'Homework',
              icon: Icons.edit_note_rounded,
              route: AppRoutes.parentHomework),
          PortalNavItem(
              title: 'Assignments',
              icon: Icons.assignment_rounded,
              route: AppRoutes.parentAssignments),
          PortalNavItem(
              title: 'Fees & History',
              icon: Icons.receipt_long_rounded,
              route: AppRoutes.parentFees),
          PortalNavItem(
              title: 'Book Teacher Meeting',
              icon: Icons.people_outline_rounded,
              route: AppRoutes.parentMeetings),
          PortalNavItem(
              title: 'School Gallery',
              icon: Icons.photo_library_outlined,
              route: AppRoutes.gallery),
          PortalNavItem(
              title: 'Announcements',
              icon: Icons.campaign_outlined,
              route: AppRoutes.notices),
          PortalNavItem(
              title: 'Notifications',
              icon: Icons.notifications_outlined,
              route: AppRoutes.notifications),
          PortalNavItem(
              title: 'Change Password',
              icon: Icons.lock_reset_rounded,
              route: AppRoutes.changePassword),
        ];

      case null:
        return const [];
    }
  }
}
