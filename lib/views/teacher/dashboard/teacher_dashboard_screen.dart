import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/assignment_model.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/timetable_period.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/diary_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/data/repositories/timetable_repository.dart';
import 'package:crawford_school_app/viewmodels/teacher/teacher_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/section_heading.dart';
import 'package:crawford_school_app/widgets/common/stat_card.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherDashboardScreen extends StatelessWidget {
  const TeacherDashboardScreen({Key? key}) : super(key: key);

  String _weekdayName(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[(weekday - 1).clamp(0, 6)];
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: AnimatedBuilder(
        animation: SessionController.instance,
        builder: (context, _) {
          final session = SessionController.instance;
          final user = session.user;
          final teacher = session.teacherProfile;
          final vm = context.watch<TeacherViewModel>();
          final assignedClasses = teacher?.assignedClasses ?? const <String>[];
          final assignedSubjects =
              teacher?.assignedSubjects ?? const <String>[];
          final todayKey = AppFormatters.toDateKey(DateTime.now());
          final todayName = _weekdayName(DateTime.now().weekday);

          return ResponsivePortalScaffold(
            title: 'Teacher Portal',
            subtitle: teacher != null
                ? '${teacher.designation} • ${assignedSubjects.join(", ")}'
                : 'Faculty Workspace',
            activeRoute: AppRoutes.teacherDashboard,
            actions: [
              IconButton(
                icon: const Icon(Icons.campaign_outlined),
                tooltip: 'Announcements',
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.notices),
              ),
              IconButton(
                icon: const Icon(Icons.person_outline_rounded),
                tooltip: 'My Profile',
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.teacherProfile),
              ),
            ],
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Profile Card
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
                    child: Row(
                      children: [
                        UserAvatarWidget(
                          name: teacher?.name ?? user?.name ?? 'T',
                          photoUrl: teacher?.photoUrl ?? user?.photoUrl ?? '',
                          radius: 30,
                          backgroundColor: AppColors.primaryRed,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                teacher?.name ?? user?.name ?? 'Teacher',
                                style: const TextStyle(
                                  color: AppColors.pureWhite,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                teacher != null
                                    ? '${teacher.designation} • ${teacher.employeeId}'
                                    : (user?.email ?? ''),
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                              if (assignedSubjects.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Subjects: ${assignedSubjects.join(", ")}',
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 11.5),
                                  ),
                                ),
                              if (assignedClasses.isNotEmpty)
                                Text(
                                  'Classes: ${assignedClasses.join(", ")}',
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 11),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Live Assigned Students & Today's Attendance Summary
                  StreamBuilder<List<Student>>(
                    stream: StudentRepository.watchStudentsForClassKeys(
                        assignedClasses),
                    builder: (context, stuSnap) {
                      final students = (stuSnap.data ?? const [])
                          .where((s) => s.status == 'Active')
                          .toList();
                      return StreamBuilder<List<AttendanceRecordModel>>(
                        stream: AttendanceRepository.watchAttendanceByDate(
                          dateKey: todayKey,
                          targetType: 'student',
                        ),
                        builder: (context, attSnap) {
                          final studentIds =
                              students.map((s) => s.id).toSet();
                          final markedForAssigned = (attSnap.data ?? const [])
                              .where((a) => studentIds.contains(a.targetId))
                              .toList();
                          final markedClasses = markedForAssigned
                              .map((a) => a.classKey)
                              .toSet();
                          final pendingClasses = assignedClasses
                              .where((c) => !markedClasses.contains(c))
                              .length;
                          final presentCount = markedForAssigned
                              .where(
                                  (a) => a.status == AttendanceStatus.present)
                              .length;

                          return StreamBuilder<List<AssignmentModel>>(
                            stream: AcademicExtrasRepository.watchAssignments(
                              teacherUid: user?.uid ?? '',
                            ),
                            builder: (context, asgSnap) {
                              final assignments = asgSnap.data ?? const [];
                              return GridView(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: AppResponsive.gridColumns(
                                    context,
                                    mobile: 2,
                                    tablet: 3,
                                    desktop: 4,
                                  ),
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent:
                                      AppResponsive.isMobile(context)
                                          ? 148
                                          : 154,
                                ),
                                children: [
                                  StatCard(
                                    title: 'Assigned Classes',
                                    value: '${assignedClasses.length}',
                                    icon: Icons.meeting_room_rounded,
                                    iconColor: AppColors.primaryRed,
                                    subtitle: assignedClasses.isEmpty
                                        ? 'None assigned'
                                        : assignedClasses.join(', '),
                                    onTap: () => Navigator.pushNamed(
                                        context, AppRoutes.teacherClasses),
                                  ),
                                  StatCard(
                                    title: 'Total Students',
                                    value: '${students.length}',
                                    icon: Icons.groups_rounded,
                                    iconColor: AppColors.infoBlue,
                                    subtitle: 'In assigned classes',
                                    onTap: () => Navigator.pushNamed(
                                        context, AppRoutes.teacherStudents),
                                  ),
                                  StatCard(
                                    title: "Today's Attendance",
                                    value:
                                        '$presentCount/${students.length}',
                                    icon: Icons.how_to_reg_rounded,
                                    iconColor: AppColors.successGreen,
                                    subtitle: pendingClasses > 0
                                        ? '$pendingClasses class(es) pending'
                                        : 'All assigned classes marked',
                                    onTap: () => Navigator.pushNamed(
                                        context, AppRoutes.markAttendance),
                                  ),
                                  StatCard(
                                    title: 'Assignments',
                                    value: '${assignments.length}',
                                    icon: Icons.assignment_rounded,
                                    iconColor: AppColors.warningAmber,
                                    subtitle: 'Published tasks',
                                    onTap: () => Navigator.pushNamed(
                                        context, AppRoutes.createAssignment),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  const SectionHeading(title: 'Faculty Quick Actions'),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _quickButton(
                        context,
                        icon: Icons.meeting_room_rounded,
                        label: 'My Classes',
                        color: AppColors.darkNavy,
                        route: AppRoutes.teacherClasses,
                      ),
                      _quickButton(
                        context,
                        icon: Icons.how_to_reg_rounded,
                        label: 'Mark Attendance',
                        color: AppColors.successGreen,
                        route: AppRoutes.markAttendance,
                      ),
                      _quickButton(
                        context,
                        icon: Icons.grading_rounded,
                        label: 'Upload Marks',
                        color: AppColors.primaryRed,
                        route: AppRoutes.teacherMarks,
                      ),
                      _quickButton(
                        context,
                        icon: Icons.auto_stories_rounded,
                        label: 'Class Diary',
                        color: AppColors.infoBlue,
                        route: AppRoutes.teacherDiary,
                      ),
                      _quickButton(
                        context,
                        icon: Icons.edit_note_rounded,
                        label: 'Daily Homework',
                        color: AppColors.darkNavy,
                        route: AppRoutes.teacherHomework,
                      ),
                      _quickButton(
                        context,
                        icon: Icons.folder_copy_rounded,
                        label: 'Study Materials',
                        color: AppColors.warningAmber,
                        route: AppRoutes.teacherStudyMaterials,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Today's Timetable + Recent Diary + Announcements
                  _buildLowerSections(
                    context,
                    vm: vm,
                    uid: user?.uid ?? '',
                    todayName: todayName,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _quickButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required String route,
  }) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: () => Navigator.pushNamed(context, route),
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
    );
  }

  Widget _buildLowerSections(
    BuildContext context, {
    required TeacherViewModel vm,
    required String uid,
    required String todayName,
  }) {
    final timetableWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          title: "Today's Timetable ($todayName)",
          actionText: 'Full Schedule',
          onAction: () =>
              Navigator.pushNamed(context, AppRoutes.teacherTimetable),
        ),
        StreamBuilder<List<TimetablePeriod>>(
          stream: TimetableRepository.watchAllTimetables(
            teacherUid: uid,
            day: todayName,
          ),
          builder: (context, ttSnap) {
            if (ttSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final periods = ttSnap.data ?? const [];
            if (periods.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No teaching periods scheduled for today.',
                    style: TextStyle(
                        fontSize: 13, color: AppColors.secondaryText),
                  ),
                ),
              );
            }
            return Column(
              children: periods
                  .map((p) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.accentNavyLight,
                            child: Text('P${p.periodNumber}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.darkNavy,
                                    fontSize: 12)),
                          ),
                          title: Text('${p.subject} • ${p.grade}-${p.section}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle:
                              Text('${p.startTime} – ${p.endTime} • ${p.room}'),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 14),
        SectionHeading(
          title: 'Recent Class Diary Entries',
          actionText: 'Open Diary',
          onAction: () => Navigator.pushNamed(context, AppRoutes.teacherDiary),
        ),
        StreamBuilder<List<ClassDiaryModel>>(
          stream: DiaryRepository.watchDiary(teacherUid: uid),
          builder: (context, dSnap) {
            final diaries = (dSnap.data ?? const []).take(3).toList();
            if (diaries.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No class diary entries published yet.',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.secondaryText)),
                ),
              );
            }
            return Column(
              children: diaries
                  .map((d) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.auto_stories_rounded,
                              color: AppColors.primaryRed),
                          title: Text(
                              '${d.effectiveClassKey} • ${d.subject}: ${d.topicTaught}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13)),
                          subtitle: Text(AppFormatters.formatDate(d.date)),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );

    final announcementsWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(
          title: 'Recent Announcements',
          actionText: 'View All',
          onAction: () => Navigator.pushNamed(context, AppRoutes.notices),
        ),
        StreamBuilder<List<SchoolNotice>>(
          stream: AcademicExtrasRepository.watchNotices(roleFilter: 'teacher'),
          builder: (context, nSnap) {
            final notices = (nSnap.data ?? const []).take(4).toList();
            if (notices.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No announcements yet.',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.secondaryText)),
                ),
              );
            }
            return Column(
              children: notices
                  .map((n) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            Icons.campaign_rounded,
                            color: n.isHighPriority
                                ? AppColors.primaryRed
                                : AppColors.darkNavy,
                          ),
                          title: Text(n.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13)),
                          subtitle: Text(
                            '${n.date} • ${n.content}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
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
          timetableWidget,
          const SizedBox(height: 16),
          announcementsWidget,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: timetableWidget),
        const SizedBox(width: 16),
        Expanded(child: announcementsWidget),
      ],
    );
  }
}
