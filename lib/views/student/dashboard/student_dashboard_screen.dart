import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/assignment_model.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/models/class_model.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/examination_model.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/homework_model.dart';
import 'package:crawford_school_app/data/models/notification_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/timetable_period.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/class_repository.dart';
import 'package:crawford_school_app/data/repositories/diary_repository.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/data/repositories/homework_repository.dart';
import 'package:crawford_school_app/data/repositories/notification_repository.dart';
import 'package:crawford_school_app/data/repositories/timetable_repository.dart';
import 'package:crawford_school_app/views/student/attendance/student_attendance_screen.dart';
import 'package:crawford_school_app/views/student/fees/student_fees_screen.dart';
import 'package:crawford_school_app/views/student/results/student_exams_screen.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({Key? key}) : super(key: key);

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  int _mobileTab = 0;

  String _todayWeekday() {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[DateTime.now().weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final student = session.studentProfile;
    final isDesktop = AppResponsive.isDesktop(context);

    Widget body;
    if (student == null) {
      body = const EmptyStateView(
        icon: Icons.school_outlined,
        title: 'Student Profile Not Linked',
        message:
            'Ask School Administration to link your student account record.',
      );
    } else if (!isDesktop && _mobileTab == 1) {
      body = const StudentAttendanceScreen(embedded: true);
    } else if (!isDesktop && _mobileTab == 2) {
      body = const StudentExamsScreen(embedded: true);
    } else if (!isDesktop && _mobileTab == 3) {
      body = const StudentFeesScreen(embedded: true);
    } else {
      body = _buildOverview(context, student);
    }

    return RoleGuard(
      allowedRoles: const [
        PortalRole.student,
        PortalRole.admin,
        PortalRole.principal,
      ],
      child: ResponsivePortalScaffold(
        activeRoute: AppRoutes.studentDashboard,
        title: student != null ? 'Welcome, ${student.name}' : 'Student Portal',
        subtitle: student != null
            ? '${student.classDisplay} • Roll ${student.rollNumber} • Session ${student.academicSession}'
            : 'Crawford Grammar School',
        actions: [
          if (student != null)
            StreamBuilder<List<AppNotificationModel>>(
              stream: NotificationRepository.watchNotifications(
                role: 'student',
                uid: session.user?.uid ?? '',
                classKey: student.classDisplay,
              ),
              builder: (context, snap) {
                final uid = session.user?.uid ?? '';
                final unread = (snap.data ?? const [])
                    .where((n) => !n.isReadBy(uid))
                    .length;
                return IconButton(
                  tooltip: 'Notifications',
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.notifications),
                  icon: Badge(
                    isLabelVisible: unread > 0,
                    label: Text('$unread'),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                );
              },
            ),
        ],
        bottomNavigationBar: isDesktop
            ? null
            : BottomNavigationBar(
                currentIndex: _mobileTab,
                type: BottomNavigationBarType.fixed,
                selectedItemColor: AppColors.primaryRed,
                unselectedItemColor: AppColors.secondaryText,
                onTap: (idx) => setState(() => _mobileTab = idx),
                items: const [
                  BottomNavigationBarItem(
                      icon: Icon(Icons.dashboard_rounded), label: 'Home'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.event_available_rounded),
                      label: 'Attendance'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.assessment_rounded), label: 'Results'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.receipt_long_rounded), label: 'Fees'),
                ],
              ),
        body: body,
      ),
    );
  }

  Widget _buildOverview(BuildContext context, Student student) {
    final today = _todayWeekday();
    final uid = SessionController.instance.user?.uid ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIdentityBanner(context, student),
          const SizedBox(height: 18),
          _buildKpiRow(context, student, uid),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 900;
              final timetableCard = _buildTodayTimetableCard(student, today);
              final resultsCard = _buildLatestResultsCard(student);
              final diaryCard = _buildLatestDiaryCard(student);
              final tasksCard = _buildHomeworkAndAssignmentsCard(student);
              final examsCard = _buildUpcomingExamsCard(student);
              final noticesEventsCard = _buildAnnouncementsAndEventsCard();

              if (!twoCols) {
                return Column(
                  children: [
                    timetableCard,
                    const SizedBox(height: 16),
                    resultsCard,
                    const SizedBox(height: 16),
                    diaryCard,
                    const SizedBox(height: 16),
                    tasksCard,
                    const SizedBox(height: 16),
                    examsCard,
                    const SizedBox(height: 16),
                    noticesEventsCard,
                  ],
                );
              }

              return Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: timetableCard),
                      const SizedBox(width: 16),
                      Expanded(child: resultsCard),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: diaryCard),
                      const SizedBox(width: 16),
                      Expanded(child: tasksCard),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: examsCard),
                      const SizedBox(width: 16),
                      Expanded(child: noticesEventsCard),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          const Text(
            'Student Portal Modules',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.darkNavy,
            ),
          ),
          const SizedBox(height: 12),
          _buildQuickLinksGrid(context),
        ],
      ),
    );
  }

  Widget _buildIdentityBanner(BuildContext context, Student student) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.darkNavy, Color(0xFF1A3444)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: StreamBuilder<List<SchoolClass>>(
        stream: ClassRepository.watchClasses(),
        builder: (context, classSnap) {
          final classes = classSnap.data ?? const [];
          final matched = classes
              .where((c) =>
                  c.grade == student.grade && c.section == student.section)
              .toList();
          final classTeacher = matched.isNotEmpty &&
                  matched.first.classTeacherName.isNotEmpty
              ? matched.first.classTeacherName
              : 'Assigned by Administration';

          return Wrap(
            spacing: 18,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.primaryRed,
                    backgroundImage: student.photoUrl.isNotEmpty
                        ? NetworkImage(student.photoUrl)
                        : null,
                    child: student.photoUrl.isEmpty
                        ? Text(
                            student.name.isNotEmpty
                                ? student.name[0].toUpperCase()
                                : 'S',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${student.classDisplay} • Roll No: ${student.rollNumber}${student.username.isNotEmpty ? " • Username: ${student.username}" : ""} • Adm: ${student.admissionNumber}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Session: ${student.academicSession} • Class Teacher: $classTeacher',
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.studentProfile),
                icon: const Icon(Icons.person_outline, size: 18),
                label: const Text('My Profile'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildKpiRow(BuildContext context, Student student, String uid) {
    final cols = AppResponsive.isDesktop(context)
        ? 4
        : (AppResponsive.isTablet(context) ? 2 : 1);

    final cards = [
      // Attendance
      StreamBuilder<List<AttendanceRecordModel>>(
        stream: AttendanceRepository.watchTargetAttendance(student.id),
        builder: (context, snap) {
          final list = snap.data ?? const [];
          final present = list
              .where((r) =>
                  r.status == AttendanceStatus.present ||
                  r.status == AttendanceStatus.late)
              .length;
          final absent =
              list.where((r) => r.status == AttendanceStatus.absent).length;
          final leave =
              list.where((r) => r.status == AttendanceStatus.leave).length;
          final pct = list.isEmpty ? 0.0 : (present / list.length) * 100;
          return _KpiCard(
            title: 'Attendance Rate',
            value: '${pct.toStringAsFixed(1)}%',
            subtitle: 'P: $present • A: $absent • L: $leave',
            icon: Icons.how_to_reg_rounded,
            accent: AppColors.successGreen,
            onTap: () =>
                Navigator.pushNamed(context, AppRoutes.studentAttendance),
          );
        },
      ),
      // Latest Result
      StreamBuilder<List<StudentExamMark>>(
        stream: ExamRepository.watchMarks(
          studentId: student.id,
          publishedOnly: true,
        ),
        builder: (context, snap) {
          final marks = snap.data ?? const [];
          double obt = 0;
          double tot = 0;
          for (final m in marks) {
            obt += m.obtainedMarks;
            tot += m.totalMarks;
          }
          final pct = tot > 0 ? (obt / tot) * 100 : 0.0;
          return _KpiCard(
            title: 'Academic Results',
            value: marks.isEmpty ? 'N/A' : '${pct.toStringAsFixed(1)}%',
            subtitle: marks.isEmpty
                ? 'No published results yet'
                : '${marks.length} subject entries',
            icon: Icons.assessment_rounded,
            accent: AppColors.darkNavy,
            onTap: () => Navigator.pushNamed(context, AppRoutes.studentExams),
          );
        },
      ),
      // Fees
      StreamBuilder<List<FeeInvoiceModel>>(
        stream: FinanceRepository.watchInvoices(studentId: student.id),
        builder: (context, snap) {
          final invs = snap.data ?? const [];
          final due = invs.fold<double>(0, (s, i) => s + i.balanceAmount);
          return _KpiCard(
            title: 'Fee Balance',
            value: AppFormatters.pkr(due),
            subtitle: due <= 0 ? 'All dues cleared' : 'Outstanding balance',
            icon: Icons.receipt_long_rounded,
            accent: due > 0 ? AppColors.primaryRed : AppColors.successGreen,
            onTap: () => Navigator.pushNamed(context, AppRoutes.studentFees),
          );
        },
      ),
      // Notifications
      StreamBuilder<List<AppNotificationModel>>(
        stream: NotificationRepository.watchNotifications(
          role: 'student',
          uid: uid,
          classKey: student.classDisplay,
        ),
        builder: (context, snap) {
          final list = snap.data ?? const [];
          final unread = list.where((n) => !n.isReadBy(uid)).length;
          return _KpiCard(
            title: 'Notifications',
            value: '$unread Unread',
            subtitle: '${list.length} total alerts',
            icon: Icons.notifications_active_outlined,
            accent: AppColors.warningAmber,
            onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
          );
        },
      ),
    ];

    if (cols == 1) {
      return Column(
        children: cards
            .map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: c,
                ))
            .toList(),
      );
    }
    if (cols == 2) {
      return Column(
        children: [
          Row(children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 12),
            Expanded(child: cards[3]),
          ]),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 12),
        Expanded(child: cards[1]),
        const SizedBox(width: 12),
        Expanded(child: cards[2]),
        const SizedBox(width: 12),
        Expanded(child: cards[3]),
      ],
    );
  }

  Widget _buildTodayTimetableCard(Student student, String today) {
    return _SectionCard(
      title: "Today's Timetable ($today)",
      icon: Icons.calendar_today_rounded,
      actionLabel: 'Full Week',
      onAction: () => Navigator.pushNamed(context, AppRoutes.studentTimetable),
      child: StreamBuilder<List<TimetablePeriod>>(
        stream: TimetableRepository.watchAllTimetables(
          grade: student.grade,
          section: student.section,
          day: today,
        ),
        builder: (context, snap) {
          final periods = snap.data ?? const [];
          if (snap.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (periods.isEmpty) {
            return const Text(
              'No periods scheduled for today.',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
            );
          }
          return Column(
            children: periods
                .take(6)
                .map(
                  (p) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.darkNavy,
                      child: Text(
                        '${p.periodNumber}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    title: Text(p.subject,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${p.startTime} - ${p.endTime} • ${p.teacherName}${p.room.isNotEmpty ? ' • Room ${p.room}' : ''}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildLatestResultsCard(Student student) {
    return _SectionCard(
      title: 'Subject-Wise Marks Summary',
      icon: Icons.grading_rounded,
      actionLabel: 'All Results',
      onAction: () => Navigator.pushNamed(context, AppRoutes.studentExams),
      child: StreamBuilder<List<StudentExamMark>>(
        stream: ExamRepository.watchMarks(
          studentId: student.id,
          publishedOnly: true,
        ),
        builder: (context, snap) {
          final marks = snap.data ?? const [];
          if (snap.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (marks.isEmpty) {
            return const Text(
              'Published examination results will appear here.',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
            );
          }
          return Column(
            children: marks.take(5).map((m) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.subject,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text(m.examName,
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.secondaryText)),
                        ],
                      ),
                    ),
                    Text(
                      '${m.obtainedMarks.toStringAsFixed(0)} / ${m.totalMarks.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      label: Text(m.gradeLetter,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w800)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildLatestDiaryCard(Student student) {
    return _SectionCard(
      title: 'Latest Class Diary',
      icon: Icons.auto_stories_rounded,
      actionLabel: 'Open Diary',
      onAction: () => Navigator.pushNamed(context, AppRoutes.studentDiary),
      child: StreamBuilder<List<ClassDiaryModel>>(
        stream: DiaryRepository.watchDiary(
          classKey: student.classDisplay,
          publishedOnly: true,
        ),
        builder: (context, snap) {
          final entries = snap.data ?? const [];
          if (entries.isEmpty) {
            return const Text(
              'No class diary entries published yet.',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
            );
          }
          return Column(
            children: entries
                .take(4)
                .map(
                  (d) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${d.subject}: ${d.topicTaught}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${d.dateKey} • ${d.homework.isNotEmpty ? 'HW: ${d.homework}' : d.lessonDetails}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildHomeworkAndAssignmentsCard(Student student) {
    return _SectionCard(
      title: 'Upcoming Homework & Assignments',
      icon: Icons.edit_note_rounded,
      actionLabel: 'Assignments',
      onAction: () =>
          Navigator.pushNamed(context, AppRoutes.studentAssignments),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StreamBuilder<List<HomeworkModel>>(
            stream: HomeworkRepository.watchHomework(
              grade: student.grade,
              section: student.section,
            ),
            builder: (context, snap) {
              final hw = snap.data ?? const [];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Daily Homework (${hw.length})',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: AppColors.darkNavy),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(
                            context, AppRoutes.studentHomework),
                        child: const Text('View All'),
                      ),
                    ],
                  ),
                  if (hw.isEmpty)
                    const Text('No pending homework.',
                        style: TextStyle(
                            color: AppColors.secondaryText, fontSize: 12))
                  else
                    ...hw.take(2).map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${item.subject}: ${item.title} (Due ${item.dueDate})',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ),
                ],
              );
            },
          ),
          const Divider(height: 18),
          StreamBuilder<List<AssignmentModel>>(
            stream: AcademicExtrasRepository.watchAssignments(
              grade: student.grade,
              section: student.section,
            ),
            builder: (context, snap) {
              final list = snap.data ?? const [];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Assignments (${list.length})',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.darkNavy),
                  ),
                  const SizedBox(height: 4),
                  if (list.isEmpty)
                    const Text('No active assignments.',
                        style: TextStyle(
                            color: AppColors.secondaryText, fontSize: 12))
                  else
                    ...list.take(2).map(
                          (a) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${a.subject}: ${a.title} (Due ${a.dueDate})',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingExamsCard(Student student) {
    return _SectionCard(
      title: 'Upcoming Examinations',
      icon: Icons.event_note_rounded,
      actionLabel: 'Exam History',
      onAction: () => Navigator.pushNamed(context, AppRoutes.studentExams),
      child: StreamBuilder<List<ExaminationModel>>(
        stream: ExamRepository.watchExaminations(),
        builder: (context, snap) {
          final exams = (snap.data ?? const []).where((e) {
            return e.assignedGrades.isEmpty ||
                e.assignedGrades.contains(student.grade);
          }).toList();
          if (exams.isEmpty) {
            return const Text(
              'No upcoming examinations scheduled.',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
            );
          }
          return Column(
            children: exams
                .take(4)
                .map(
                  (e) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(e.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${e.term} • ${e.academicSession}${e.examDate.isNotEmpty ? ' • Date: ${e.examDate}' : ''}'),
                    trailing: Chip(
                      label: Text(
                        e.isPublished ? 'Published' : 'Scheduled',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildAnnouncementsAndEventsCard() {
    return _SectionCard(
      title: 'Announcements & School Events',
      icon: Icons.campaign_rounded,
      actionLabel: 'All Notices',
      onAction: () => Navigator.pushNamed(context, AppRoutes.notices),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StreamBuilder<List<SchoolNotice>>(
            stream: AcademicExtrasRepository.watchNotices(roleFilter: 'student'),
            builder: (context, snap) {
              final notices = snap.data ?? const [];
              if (notices.isEmpty) {
                return const Text('No recent announcements.',
                    style: TextStyle(
                        color: AppColors.secondaryText, fontSize: 12.5));
              }
              return Column(
                children: notices
                    .take(2)
                    .map(
                      (n) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.campaign_outlined,
                                size: 16, color: AppColors.primaryRed),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${n.title} (${n.date})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 12.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const Divider(height: 16),
          StreamBuilder<List<SchoolEvent>>(
            stream: AcademicExtrasRepository.watchEvents(),
            builder: (context, snap) {
              final events = (snap.data ?? const [])
                  .where((e) => e.isPublished)
                  .toList();
              if (events.isEmpty) {
                return const Text('No upcoming events.',
                    style: TextStyle(
                        color: AppColors.secondaryText, fontSize: 12.5));
              }
              return Column(
                children: events
                    .take(2)
                    .map(
                      (ev) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.event_rounded,
                                size: 16, color: AppColors.darkNavy),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${ev.title} • ${ev.date} (${ev.location})',
                                style: const TextStyle(fontSize: 12.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQuickLinksGrid(BuildContext context) {
    final items = [
      ('My Profile', Icons.person_outline_rounded, AppRoutes.studentProfile),
      ('Subjects', Icons.menu_book_outlined, AppRoutes.studentAcademics),
      ('Attendance', Icons.event_available_rounded, AppRoutes.studentAttendance),
      ('Results', Icons.assessment_rounded, AppRoutes.studentExams),
      ('Timetable', Icons.calendar_month_rounded, AppRoutes.studentTimetable),
      ('Class Diary', Icons.auto_stories_rounded, AppRoutes.studentDiary),
      ('Homework', Icons.edit_note_rounded, AppRoutes.studentHomework),
      ('Assignments', Icons.assignment_rounded, AppRoutes.studentAssignments),
      ('Study Material', Icons.folder_copy_rounded, AppRoutes.studentStudyMaterials),
      ('My Fees', Icons.receipt_long_rounded, AppRoutes.studentFees),
      ('Library', Icons.local_library_outlined, AppRoutes.studentLibrary),
      ('Gallery', Icons.photo_library_outlined, AppRoutes.gallery),
      ('Events', Icons.event_outlined, AppRoutes.events),
      ('Announcements', Icons.campaign_outlined, AppRoutes.notices),
      ('Notifications', Icons.notifications_outlined, AppRoutes.notifications),
      ('Password', Icons.lock_reset_rounded, AppRoutes.changePassword),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: AppResponsive.isDesktop(context)
            ? 4
            : (AppResponsive.isTablet(context) ? 3 : 2),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 74,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return InkWell(
          onTap: () => Navigator.pushNamed(context, item.$3),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderGrey),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.accentRedLight,
                  child: Icon(item.$2, color: AppColors.primaryRed, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.$1,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.darkNavy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderGrey),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.secondaryText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String actionLabel;
  final VoidCallback onAction;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.actionLabel,
    required this.onAction,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primaryRed),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: AppColors.darkNavy,
                  ),
                ),
              ),
              TextButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
          const Divider(height: 16),
          child,
        ],
      ),
    );
  }
}
