import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/admission_application.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/audit_log_model.dart';
import 'package:crawford_school_app/data/models/class_model.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/parent_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/models/section_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/subject_model.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/viewmodels/admin/admin_dashboard_view_model.dart';
import 'package:crawford_school_app/widgets/admin/create_admin_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/section_heading.dart';
import 'package:crawford_school_app/widgets/common/simple_charts.dart';
import 'package:crawford_school_app/widgets/common/stat_card.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final user = SessionController.instance.user;
    final vm = context.watch<AdminDashboardViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin],
      child: ResponsivePortalScaffold(
        title: 'Crawford Administration',
        subtitle: 'School Control Center • ${AppConstants.currentSession}',
        activeRoute: AppRoutes.adminDashboard,
        actions: [
          IconButton(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            tooltip: 'Create Additional Admin',
            onPressed: () => showCreateAdminAccountDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.campaign_outlined),
            tooltip: 'Announcements',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.notices),
          ),
          IconButton(
            icon: const Icon(Icons.checklist_rtl_rounded),
            tooltip: 'My Tasks',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.userTasks),
          ),
        ],
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Executive Banner + Grade Filter
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.darkNavy, Color(0xFF1E3848)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        UserAvatarWidget(
                          name: user?.name ?? 'Admin',
                          photoUrl: user?.photoUrl ?? '',
                          radius: 26,
                          backgroundColor: AppColors.primaryRed,
                        ),
                        const SizedBox(width: 14),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Admin Control Center',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 11),
                              ),
                              Text(
                                user?.name ?? 'School Administrator',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.pureWhite,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                user?.email ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      width: AppResponsive.isMobile(context)
                          ? double.infinity
                          : 200,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: vm.selectedGradeFilter,
                        dropdownColor: AppColors.darkNavy,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.1),
                          labelText: 'Filter by Class',
                          labelStyle: const TextStyle(
                              color: Colors.white70, fontSize: 11.5),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: 0.25)),
                          ),
                        ),
                        items: ['All', ...AppConstants.grades]
                            .map((g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(g),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) vm.setGradeFilter(v);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Live Multi-Stream School Metrics
              StreamBuilder<List<Student>>(
                stream: vm.studentsStream,
                builder: (context, stuSnap) {
                  return StreamBuilder<List<Teacher>>(
                    stream: vm.teachersStream,
                    builder: (context, tchSnap) {
                      return StreamBuilder<List<ParentModel>>(
                        stream: vm.parentsStream,
                        builder: (context, parSnap) {
                          return StreamBuilder<List<SchoolClass>>(
                            stream: vm.classesStream,
                            builder: (context, clsSnap) {
                              return StreamBuilder<List<SectionModel>>(
                                stream: vm.sectionsStream,
                                builder: (context, secSnap) {
                                  return StreamBuilder<List<SubjectModel>>(
                                    stream: vm.subjectsStream,
                                    builder: (context, subSnap) {
                                      return StreamBuilder<
                                          List<AttendanceRecordModel>>(
                                        stream: vm.todayAttendanceStream,
                                        builder: (context, attSnap) {
                                          return StreamBuilder<
                                              List<FeePaymentModel>>(
                                            stream: vm.paymentsStream,
                                            builder: (context, paySnap) {
                                              return StreamBuilder<
                                                  List<FeeInvoiceModel>>(
                                                stream: vm.invoicesStream,
                                                builder: (context, invSnap) {
                                                  final err = stuSnap.error ??
                                                      tchSnap.error ??
                                                      parSnap.error ??
                                                      clsSnap.error ??
                                                      attSnap.error ??
                                                      paySnap.error ??
                                                      invSnap.error;
                                                  if (err != null) {
                                                    return ErrorStateView(
                                                        error: err);
                                                  }
                                                  if ((stuSnap.connectionState ==
                                                              ConnectionState
                                                                  .waiting &&
                                                          !stuSnap.hasData) ||
                                                      (tchSnap.connectionState ==
                                                              ConnectionState
                                                                  .waiting &&
                                                          !tchSnap.hasData)) {
                                                    return const Center(
                                                      child: Padding(
                                                        padding:
                                                            EdgeInsets.all(24),
                                                        child:
                                                            CircularProgressIndicator(),
                                                      ),
                                                    );
                                                  }

                                                  final gradeFilter =
                                                      vm.selectedGradeFilter;
                                                  final allStudents =
                                                      stuSnap.data ?? const [];
                                                  final students = gradeFilter ==
                                                          'All'
                                                      ? allStudents
                                                      : allStudents
                                                          .where((s) =>
                                                              s.grade ==
                                                              gradeFilter)
                                                          .toList();
                                                  final teachers =
                                                      tchSnap.data ?? const [];
                                                  final parents =
                                                      parSnap.data ?? const [];
                                                  final classes =
                                                      clsSnap.data ?? const [];
                                                  final sections =
                                                      secSnap.data ?? const [];
                                                  final subjects =
                                                      subSnap.data ?? const [];

                                                  final allTodayAtt =
                                                      attSnap.data ?? const [];
                                                  final todayAtt =
                                                      gradeFilter == 'All'
                                                          ? allTodayAtt
                                                          : allTodayAtt
                                                              .where((a) =>
                                                                  a.grade ==
                                                                  gradeFilter)
                                                              .toList();
                                                  final presentToday = todayAtt
                                                      .where((a) =>
                                                          a.status ==
                                                          AttendanceStatus
                                                              .present)
                                                      .length;
                                                  final absentToday = todayAtt
                                                      .where((a) =>
                                                          a.status ==
                                                          AttendanceStatus
                                                              .absent)
                                                      .length;
                                                  final leaveToday = todayAtt
                                                      .where((a) =>
                                                          a.status ==
                                                              AttendanceStatus
                                                                  .leave ||
                                                          a.status ==
                                                              AttendanceStatus
                                                                  .late)
                                                      .length;
                                                  final attPct = todayAtt
                                                          .isEmpty
                                                      ? 0.0
                                                      : (presentToday /
                                                              todayAtt.length) *
                                                          100;

                                                  final payments =
                                                      paySnap.data ?? const [];
                                                  final invoices =
                                                      invSnap.data ?? const [];
                                                  final collected = payments
                                                      .fold<double>(
                                                          0,
                                                          (s, p) =>
                                                              s + p.amount);
                                                  final outstanding = invoices
                                                      .fold<double>(
                                                          0,
                                                          (s, i) =>
                                                              s +
                                                              i.balanceAmount);

                                                  final cols = AppResponsive
                                                      .gridColumns(
                                                    context,
                                                    mobile: 2,
                                                    tablet: 3,
                                                    desktop: 4,
                                                  );

                                                  return Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      GridView(
                                                        shrinkWrap: true,
                                                        physics:
                                                            const NeverScrollableScrollPhysics(),
                                                        gridDelegate:
                                                            SliverGridDelegateWithFixedCrossAxisCount(
                                                          crossAxisCount: cols,
                                                          crossAxisSpacing: 12,
                                                          mainAxisSpacing: 12,
                                                          mainAxisExtent:
                                                              AppResponsive
                                                                      .isMobile(
                                                                          context)
                                                                  ? 148
                                                                  : 154,
                                                        ),
                                                        children: [
                                                          StatCard(
                                                            title: 'Students',
                                                            value:
                                                                '${students.length}',
                                                            icon: Icons
                                                                .school_rounded,
                                                            iconColor: AppColors
                                                                .primaryRed,
                                                            subtitle:
                                                                '${students.where((s) => s.status == "Active").length} Active',
                                                            onTap: () => Navigator
                                                                .pushNamed(
                                                                    context,
                                                                    AppRoutes
                                                                        .adminStudents),
                                                          ),
                                                          StatCard(
                                                            title: 'Teachers',
                                                            value:
                                                                '${teachers.length}',
                                                            icon: Icons
                                                                .badge_rounded,
                                                            iconColor: AppColors
                                                                .infoBlue,
                                                            subtitle:
                                                                '${teachers.where((t) => t.employmentStatus == "Active").length} Active',
                                                            onTap: () => Navigator
                                                                .pushNamed(
                                                                    context,
                                                                    AppRoutes
                                                                        .adminTeachers),
                                                          ),
                                                          StatCard(
                                                            title: 'Parents',
                                                            value:
                                                                '${parents.length}',
                                                            icon: Icons
                                                                .family_restroom_rounded,
                                                            iconColor: AppColors
                                                                .darkNavy,
                                                            subtitle:
                                                                '${parents.where((p) => p.isActive).length} Active',
                                                            onTap: () => Navigator
                                                                .pushNamed(
                                                                    context,
                                                                    AppRoutes
                                                                        .adminParents),
                                                          ),
                                                          StatCard(
                                                            title:
                                                                "Today's Attendance",
                                                            value: todayAtt
                                                                    .isEmpty
                                                                ? '0%'
                                                                : '${attPct.toStringAsFixed(0)}%',
                                                            icon: Icons
                                                                .how_to_reg_rounded,
                                                            iconColor: AppColors
                                                                .successGreen,
                                                            subtitle:
                                                                '$presentToday/${todayAtt.length} Present',
                                                            onTap: () => Navigator
                                                                .pushNamed(
                                                                    context,
                                                                    AppRoutes
                                                                        .adminAttendance),
                                                          ),
                                                          StatCard(
                                                            title: 'Classes',
                                                            value:
                                                                '${classes.length}',
                                                            icon: Icons
                                                                .meeting_room_rounded,
                                                            iconColor: AppColors
                                                                .darkNavy,
                                                            subtitle:
                                                                '${sections.length} Sections',
                                                            onTap: () => Navigator
                                                                .pushNamed(
                                                                    context,
                                                                    AppRoutes
                                                                        .adminClasses),
                                                          ),
                                                          StatCard(
                                                            title: 'Subjects',
                                                            value:
                                                                '${subjects.length}',
                                                            icon: Icons
                                                                .menu_book_rounded,
                                                            iconColor: AppColors
                                                                .warningAmber,
                                                            subtitle:
                                                                'Configured curriculum',
                                                            onTap: () => Navigator
                                                                .pushNamed(
                                                                    context,
                                                                    AppRoutes
                                                                        .adminSubjects),
                                                          ),
                                                          StatCard(
                                                            title:
                                                                'Fee Collection',
                                                            value: AppFormatters
                                                                .pkrCompact(
                                                                    collected),
                                                            icon: Icons
                                                                .account_balance_wallet_rounded,
                                                            iconColor: AppColors
                                                                .successGreen,
                                                            subtitle:
                                                                '${payments.length} receipts',
                                                            onTap: () => Navigator
                                                                .pushNamed(
                                                                    context,
                                                                    AppRoutes
                                                                        .adminFees),
                                                          ),
                                                          StatCard(
                                                            title:
                                                                'Outstanding Fees',
                                                            value: AppFormatters
                                                                .pkrCompact(
                                                                    outstanding),
                                                            icon: Icons
                                                                .pending_actions_rounded,
                                                            iconColor: AppColors
                                                                .primaryRed,
                                                            subtitle:
                                                                '${invoices.where((i) => !i.isPaid).length} unpaid vouchers',
                                                            onTap: () => Navigator
                                                                .pushNamed(
                                                                    context,
                                                                    AppRoutes
                                                                        .adminFees),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(
                                                          height: 18),
                                                      // Live Charts Row
                                                      _buildChartsRow(
                                                        context,
                                                        presentToday:
                                                            presentToday,
                                                        absentToday:
                                                            absentToday,
                                                        leaveToday: leaveToday,
                                                        attPct: attPct,
                                                        collected: collected,
                                                        outstanding:
                                                            outstanding,
                                                      ),
                                                    ],
                                                  );
                                                },
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 22),

              const SectionHeading(title: 'Complete School Modules'),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: AppResponsive.gridColumns(
                    context,
                    mobile: 2,
                    tablet: 3,
                    desktop: 4,
                  ),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: AppResponsive.isMobile(context) ? 76 : 74,
                ),
                children: [
                  _moduleTile(context, 'Students', 'Enrollments & Logins',
                      Icons.groups_rounded, AppColors.darkNavy, AppRoutes.adminStudents),
                  _moduleTile(context, 'Teachers', 'Faculty & Classes',
                      Icons.badge_rounded, AppColors.primaryRed, AppRoutes.adminTeachers),
                  _moduleTile(context, 'Parents', 'Accounts & Children',
                      Icons.family_restroom_rounded, AppColors.darkNavy, AppRoutes.adminParents),
                  _moduleTile(context, 'Classes & Sections', 'Rooms & Incharges',
                      Icons.meeting_room_rounded, AppColors.infoBlue, AppRoutes.adminClasses),
                  _moduleTile(context, 'Subjects', 'Curriculum & Syllabus',
                      Icons.menu_book_rounded, AppColors.warningAmber, AppRoutes.adminSubjects),
                  _moduleTile(context, 'Timetable', 'Conflict-Free Schedule',
                      Icons.calendar_month_rounded, AppColors.darkNavy, AppRoutes.adminTimetable),
                  _moduleTile(context, 'Attendance', 'Daily & Monthly',
                      Icons.how_to_reg_rounded, AppColors.successGreen, AppRoutes.adminAttendance),
                  _moduleTile(context, 'Exams & Results', 'Marks & Publishing',
                      Icons.grading_rounded, AppColors.primaryRed, AppRoutes.adminExams),
                  _moduleTile(context, 'Class Diary', 'Daily Teacher Logs',
                      Icons.auto_stories_rounded, AppColors.infoBlue, AppRoutes.adminDiary),
                  _moduleTile(context, 'Homework', 'Daily Tasks',
                      Icons.edit_note_rounded, AppColors.darkNavy, AppRoutes.adminHomework),
                  _moduleTile(context, 'Assignments', 'Submissions & Marks',
                      Icons.assignment_turned_in_rounded, AppColors.successGreen, AppRoutes.adminAssignments),
                  _moduleTile(context, 'Fees & Finance', 'Invoices & Expenses',
                      Icons.receipt_long_rounded, AppColors.successGreen, AppRoutes.adminFees),
                  _moduleTile(context, 'Gallery & Events', 'Photos & Campus Life',
                      Icons.photo_library_rounded, AppColors.primaryRed, AppRoutes.adminGallery),
                  _moduleTile(context, 'Reports', 'Attendance, Marks, Fees',
                      Icons.bar_chart_rounded, AppColors.darkNavy, AppRoutes.adminReports),
                  _moduleTile(context, 'School Settings', 'Emails & Sessions',
                      Icons.tune_rounded, AppColors.infoBlue, AppRoutes.adminSettings),
                  _moduleTile(context, 'Accounts & Staff', 'Approvals & Staff',
                      Icons.admin_panel_settings_rounded, AppColors.darkNavy, AppRoutes.adminStaff),
                ],
              ),
              const SizedBox(height: 22),

              // Live Feeds Row (Admissions, Announcements, Events, Activity)
              _buildLiveFeeds(context, vm),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartsRow(
    BuildContext context, {
    required int presentToday,
    required int absentToday,
    required int leaveToday,
    required double attPct,
    required double collected,
    required double outstanding,
  }) {
    final totalFees = collected + outstanding;
    final feePct = totalFees > 0 ? (collected / totalFees) * 100 : 0.0;

    final cards = [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              AttendanceDonutChart(
                present: presentToday,
                absent: absentToday,
                leave: leaveToday,
                size: 86,
                strokeWidth: 12,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Today's Attendance",
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${attPct.toStringAsFixed(1)}% Present Rate',
                      style: const TextStyle(
                        color: AppColors.successGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Present: $presentToday  •  Absent: $absentToday  •  Leave/Late: $leaveToday',
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.secondaryText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              PercentageRingChart(
                percentage: feePct,
                size: 86,
                strokeWidth: 10,
                progressColor: AppColors.primaryRed,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Fee Recovery Ratio',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Collected: ${AppFormatters.pkrCompact(collected)}',
                      style: const TextStyle(
                        color: AppColors.successGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Outstanding: ${AppFormatters.pkrCompact(outstanding)}',
                      style: const TextStyle(
                        color: AppColors.primaryRed,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ];

    if (AppResponsive.isMobile(context)) {
      return Column(
        children: [
          cards[0],
          const SizedBox(height: 10),
          cards[1],
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 12),
        Expanded(child: cards[1]),
      ],
    );
  }

  Widget _buildLiveFeeds(BuildContext context, AdminDashboardViewModel vm) {
    final admissionsCard = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          title: 'Recent Admissions',
          actionText: 'View All',
          onAction: () =>
              Navigator.pushNamed(context, AppRoutes.adminAdmissions),
        ),
        StreamBuilder<List<AdmissionApplication>>(
          stream: vm.admissionsStream,
          builder: (context, snap) {
            final apps = (snap.data ?? const []).take(4).toList();
            if (apps.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('No admission applications yet.',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.secondaryText)),
                ),
              );
            }
            return Column(
              children: apps
                  .map((a) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          dense: true,
                          title: Text(a.studentFullName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle:
                              Text('${a.applyingGrade} • ${a.submissionDate}'),
                          trailing: Chip(
                            label: Text(a.status.name.toUpperCase(),
                                style: const TextStyle(fontSize: 10)),
                          ),
                          onTap: () => Navigator.pushNamed(
                              context, AppRoutes.adminAdmissions),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );

    final eventsAndNoticesCard = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          title: 'Upcoming Events & Announcements',
          actionText: 'Manage',
          onAction: () => Navigator.pushNamed(context, AppRoutes.adminEvents),
        ),
        StreamBuilder<List<SchoolEvent>>(
          stream: vm.eventsStream,
          builder: (context, eSnap) {
            final events = (eSnap.data ?? const []).take(2).toList();
            return StreamBuilder<List<SchoolNotice>>(
              stream: vm.announcementsStream,
              builder: (context, nSnap) {
                final notices = (nSnap.data ?? const []).take(2).toList();
                if (events.isEmpty && notices.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'No upcoming events or announcements yet.',
                        style: TextStyle(
                            fontSize: 12.5, color: AppColors.secondaryText),
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    ...events.map((e) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            dense: true,
                            leading: const Icon(Icons.event_rounded,
                                color: AppColors.primaryRed),
                            title: Text(e.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text('${e.date} • ${e.location}'),
                          ),
                        )),
                    ...notices.map((n) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            dense: true,
                            leading: const Icon(Icons.campaign_rounded,
                                color: AppColors.darkNavy),
                            title: Text(n.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle:
                                Text('${n.category} • ${n.date}'),
                          ),
                        )),
                  ],
                );
              },
            );
          },
        ),
        const SizedBox(height: 12),
        SectionHeading(
          title: 'Recent Activities',
          actionText: 'Audit Logs',
          onAction: () =>
              Navigator.pushNamed(context, AppRoutes.adminAuditLogs),
        ),
        StreamBuilder<List<AuditLogModel>>(
          stream: vm.auditLogsStream,
          builder: (context, logSnap) {
            final logs = (logSnap.data ?? const []).take(4).toList();
            if (logs.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('No recent activity recorded yet.',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.secondaryText)),
                ),
              );
            }
            return Column(
              children: logs
                  .map((l) => Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          leading: const Icon(Icons.history_rounded,
                              size: 18, color: AppColors.darkNavy),
                          title: Text(l.details,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w600)),
                          subtitle: Text('${l.module} • ${l.actorName}',
                              style: const TextStyle(fontSize: 11)),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );

    if (AppResponsive.isMobile(context)) {
      return Column(
        children: [
          admissionsCard,
          const SizedBox(height: 16),
          eventsAndNoticesCard,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: admissionsCard),
        const SizedBox(width: 16),
        Expanded(child: eventsAndNoticesCard),
      ],
    );
  }

  Widget _moduleTile(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    String route,
  ) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderGrey),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12),
                      overflow: TextOverflow.ellipsis),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.secondaryText),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
