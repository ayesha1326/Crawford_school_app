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
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/homework_model.dart';
import 'package:crawford_school_app/data/models/notification_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/timetable_period.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/diary_repository.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/data/repositories/homework_repository.dart';
import 'package:crawford_school_app/data/repositories/notification_repository.dart';
import 'package:crawford_school_app/data/repositories/timetable_repository.dart';
import 'package:crawford_school_app/viewmodels/parent/parent_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class ParentDashboardScreen extends StatelessWidget {
  const ParentDashboardScreen({Key? key}) : super(key: key);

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
    final parentName = session.user?.name.isNotEmpty == true
        ? session.user!.name
        : 'Parent Guardian';
    final parentEmail = session.user?.email ?? '';
    final uid = session.user?.uid ?? '';

    return RoleGuard(
      allowedRoles: const [
        PortalRole.parent,
        PortalRole.admin,
        PortalRole.principal,
      ],
      child: Consumer<ParentViewModel>(
        builder: (context, vm, _) {
          final children = vm.linkedChildren;
          final child = vm.selectedChild;

          return ResponsivePortalScaffold(
            activeRoute: AppRoutes.parentDashboard,
            title: 'Parent Portal',
            subtitle: 'Guardian: $parentName',
            actions: [
              StreamBuilder<List<AppNotificationModel>>(
                stream: NotificationRepository.watchNotifications(
                  role: 'parent',
                  uid: uid,
                  classKey: child?.classDisplay,
                ),
                builder: (context, snap) {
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
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildParentBanner(
                    context,
                    parentName,
                    parentEmail,
                    children,
                    vm,
                  ),
                  const SizedBox(height: 18),
                  if (child == null)
                    const EmptyStateView(
                      icon: Icons.family_restroom_outlined,
                      title: 'No Linked Children Found',
                      message:
                          'Please contact School Administration to link your child profile to your parent account.',
                    )
                  else ...[
                    _buildChildSummaryKpis(context, child, uid),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 900;
                        final leftColumn = Column(
                          children: [
                            _buildTimetableCard(context, child),
                            const SizedBox(height: 16),
                            _buildDiaryCard(context, child),
                            const SizedBox(height: 16),
                            _buildAnnouncementsCard(context),
                          ],
                        );
                        final rightColumn = Column(
                          children: [
                            _buildResultsCard(context, child),
                            const SizedBox(height: 16),
                            _buildHomeworkAssignmentsCard(context, child),
                            const SizedBox(height: 16),
                            _buildFeeStatusCard(context, child),
                          ],
                        );
                        if (!wide) {
                          return Column(
                            children: [
                              leftColumn,
                              const SizedBox(height: 16),
                              rightColumn,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: leftColumn),
                            const SizedBox(width: 16),
                            Expanded(child: rightColumn),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Parent Services & Child Modules',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppColors.darkNavy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildQuickLinks(context),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildParentBanner(
    BuildContext context,
    String parentName,
    String parentEmail,
    List<Student> children,
    ParentViewModel vm,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.darkNavy, Color(0xFF173142)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primaryRed,
                    child: Icon(Icons.family_restroom_rounded,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, $parentName',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (parentEmail.isNotEmpty)
                          Text(
                            parentEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12.5),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                    ),
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.parentChildren),
                    icon: const Icon(Icons.child_care_rounded, size: 18),
                    label: Text('My Children (${children.length})'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.parentMeetings),
                    icon: const Icon(Icons.people_outline_rounded, size: 18),
                    label: const Text('Book Teacher Meeting'),
                  ),
                ],
              ),
            ],
          ),
          if (children.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Viewing Linked Student:',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(children.length, (i) {
                  final c = children[i];
                  final selected = i == vm.selectedChildIndex;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${c.name} (${c.classDisplay})'),
                      selected: selected,
                      selectedColor: AppColors.primaryRed,
                      backgroundColor: Colors.white12,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : Colors.white70,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => vm.selectChild(i),
                    ),
                  );
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChildSummaryKpis(
    BuildContext context,
    Student child,
    String uid,
  ) {
    final cards = [
      StreamBuilder<List<AttendanceRecordModel>>(
        stream: AttendanceRepository.watchTargetAttendance(child.id),
        builder: (context, snap) {
          final records = snap.data ?? const [];
          final present = records
              .where((r) =>
                  r.status == AttendanceStatus.present ||
                  r.status == AttendanceStatus.late)
              .length;
          final pct =
              records.isEmpty ? 0.0 : (present / records.length) * 100;
          return _ParentStatCard(
            title: 'Attendance',
            value: '${pct.toStringAsFixed(1)}%',
            sub: '$present of ${records.length} days present',
            icon: Icons.how_to_reg_rounded,
            color: AppColors.successGreen,
            onTap: () =>
                Navigator.pushNamed(context, AppRoutes.parentAttendance),
          );
        },
      ),
      StreamBuilder<List<StudentExamMark>>(
        stream: ExamRepository.watchMarks(
          studentId: child.id,
          publishedOnly: true,
        ),
        builder: (context, snap) {
          final marks = snap.data ?? const [];
          double obt = 0, tot = 0;
          for (final m in marks) {
            obt += m.obtainedMarks;
            tot += m.totalMarks;
          }
          final pct = tot > 0 ? (obt / tot) * 100 : 0.0;
          return _ParentStatCard(
            title: 'Exam Average',
            value: marks.isEmpty ? 'N/A' : '${pct.toStringAsFixed(1)}%',
            sub: '${marks.length} published subjects',
            icon: Icons.assessment_rounded,
            color: AppColors.darkNavy,
            onTap: () => Navigator.pushNamed(context, AppRoutes.parentResults),
          );
        },
      ),
      StreamBuilder<List<FeeInvoiceModel>>(
        stream: FinanceRepository.watchInvoices(studentId: child.id),
        builder: (context, snap) {
          final invs = snap.data ?? const [];
          final due = invs.fold<double>(0, (s, i) => s + i.balanceAmount);
          return _ParentStatCard(
            title: 'Fee Balance',
            value: AppFormatters.pkr(due),
            sub: due <= 0 ? 'Cleared' : '${invs.length} invoices',
            icon: Icons.receipt_long_rounded,
            color: due > 0 ? AppColors.primaryRed : AppColors.successGreen,
            onTap: () => Navigator.pushNamed(context, AppRoutes.parentFees),
          );
        },
      ),
      StreamBuilder<List<ClassDiaryModel>>(
        stream: DiaryRepository.watchDiary(
          classKey: child.classDisplay,
          publishedOnly: true,
        ),
        builder: (context, snap) {
          final list = snap.data ?? const [];
          return _ParentStatCard(
            title: 'Class Diary',
            value: '${list.length} Entries',
            sub: list.isNotEmpty ? list.first.subject : 'No entries yet',
            icon: Icons.auto_stories_rounded,
            color: AppColors.warningAmber,
            onTap: () => Navigator.pushNamed(context, AppRoutes.parentDiary),
          );
        },
      ),
    ];

    final isDesktop = AppResponsive.isDesktop(context);
    if (isDesktop) {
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
    if (AppResponsive.isMobile(context)) {
      return Column(
        children: cards
            .map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: c,
                ))
            .toList(),
      );
    }
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 108,
      ),
      children: cards,
    );
  }

  Widget _buildTimetableCard(BuildContext context, Student child) {
    final today = _todayWeekday();
    return _ParentPanel(
      title: "${child.name}'s Timetable ($today)",
      icon: Icons.calendar_today_rounded,
      actionLabel: 'Full Week',
      onAction: () => Navigator.pushNamed(context, AppRoutes.parentTimetable),
      child: StreamBuilder<List<TimetablePeriod>>(
        stream: TimetableRepository.watchAllTimetables(
          grade: child.grade,
          section: child.section,
          day: today,
        ),
        builder: (context, snap) {
          final list = snap.data ?? const [];
          if (list.isEmpty) {
            return const Text('No periods scheduled for today.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 13));
          }
          return Column(
            children: list
                .take(5)
                .map(
                  (p) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor: AppColors.darkNavy,
                      child: Text('${p.periodNumber}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 11)),
                    ),
                    title: Text(p.subject,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${p.startTime} - ${p.endTime} • ${p.teacherName}'),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildResultsCard(BuildContext context, Student child) {
    return _ParentPanel(
      title: 'Subject-Wise Marks (${child.name})',
      icon: Icons.assessment_rounded,
      actionLabel: 'Report Card',
      onAction: () => Navigator.pushNamed(context, AppRoutes.parentResults),
      child: StreamBuilder<List<StudentExamMark>>(
        stream: ExamRepository.watchMarks(
          studentId: child.id,
          publishedOnly: true,
        ),
        builder: (context, snap) {
          final marks = snap.data ?? const [];
          if (marks.isEmpty) {
            return const Text('No published results yet.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 13));
          }
          return Column(
            children: marks
                .take(5)
                .map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${m.subject} (${m.examName})',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        Text(
                          '${m.obtainedMarks.toStringAsFixed(0)}/${m.totalMarks.toStringAsFixed(0)} (${m.gradeLetter})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildDiaryCard(BuildContext context, Student child) {
    return _ParentPanel(
      title: 'Recent Class Diary',
      icon: Icons.auto_stories_rounded,
      actionLabel: 'View Diary',
      onAction: () => Navigator.pushNamed(context, AppRoutes.parentDiary),
      child: StreamBuilder<List<ClassDiaryModel>>(
        stream: DiaryRepository.watchDiary(
          classKey: child.classDisplay,
          publishedOnly: true,
        ),
        builder: (context, snap) {
          final list = snap.data ?? const [];
          if (list.isEmpty) {
            return const Text('No class diary entries yet.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 13));
          }
          return Column(
            children: list
                .take(3)
                .map(
                  (d) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${d.subject}: ${d.topicTaught}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${d.dateKey} • ${d.homework}',
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildHomeworkAssignmentsCard(BuildContext context, Student child) {
    return _ParentPanel(
      title: 'Homework & Assignments',
      icon: Icons.assignment_rounded,
      actionLabel: 'View Homework',
      onAction: () => Navigator.pushNamed(context, AppRoutes.parentHomework),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StreamBuilder<List<HomeworkModel>>(
            stream: HomeworkRepository.watchHomework(
              grade: child.grade,
              section: child.section,
            ),
            builder: (context, snap) {
              final hw = snap.data ?? const [];
              if (hw.isEmpty) {
                return const Text('No daily homework posted.',
                    style: TextStyle(
                        color: AppColors.secondaryText, fontSize: 12.5));
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: hw
                    .take(2)
                    .map((h) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                              'HW • ${h.subject}: ${h.title} (Due ${h.dueDate})',
                              style: const TextStyle(fontSize: 12.5)),
                        ))
                    .toList(),
              );
            },
          ),
          const Divider(height: 16),
          StreamBuilder<List<AssignmentModel>>(
            stream: AcademicExtrasRepository.watchAssignments(
              grade: child.grade,
              section: child.section,
            ),
            builder: (context, snap) {
              final list = snap.data ?? const [];
              if (list.isEmpty) {
                return const Text('No assignments posted.',
                    style: TextStyle(
                        color: AppColors.secondaryText, fontSize: 12.5));
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: list
                    .take(2)
                    .map((a) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                              'Assignment • ${a.subject}: ${a.title} (Due ${a.dueDate})',
                              style: const TextStyle(fontSize: 12.5)),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFeeStatusCard(BuildContext context, Student child) {
    return _ParentPanel(
      title: 'Fee Status (Read-Only)',
      icon: Icons.receipt_long_rounded,
      actionLabel: 'Fee History',
      onAction: () => Navigator.pushNamed(context, AppRoutes.parentFees),
      child: StreamBuilder<List<FeeInvoiceModel>>(
        stream: FinanceRepository.watchInvoices(studentId: child.id),
        builder: (context, snap) {
          final invs = snap.data ?? const [];
          if (invs.isEmpty) {
            return const Text('No fee invoices generated yet.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 13));
          }
          return Column(
            children: invs
                .take(3)
                .map(
                  (inv) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${inv.billingPeriod} • ${inv.invoiceNumber}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        'Total: ${AppFormatters.pkr(inv.totalAmount)} • Balance: ${AppFormatters.pkr(inv.balanceAmount)}'),
                    trailing: Chip(
                      label: Text(inv.effectiveStatus.toUpperCase(),
                          style: const TextStyle(fontSize: 10)),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildAnnouncementsCard(BuildContext context) {
    return _ParentPanel(
      title: 'School Announcements',
      icon: Icons.campaign_rounded,
      actionLabel: 'All Notices',
      onAction: () => Navigator.pushNamed(context, AppRoutes.notices),
      child: StreamBuilder<List<SchoolNotice>>(
        stream: AcademicExtrasRepository.watchNotices(roleFilter: 'parent'),
        builder: (context, snap) {
          final notices = snap.data ?? const [];
          if (notices.isEmpty) {
            return const Text('No announcements yet.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 13));
          }
          return Column(
            children: notices
                .take(3)
                .map(
                  (n) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(n.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${n.date} • ${n.issuedBy}',
                        style: const TextStyle(fontSize: 12)),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildQuickLinks(BuildContext context) {
    final items = [
      ('My Children', Icons.family_restroom_rounded, AppRoutes.parentChildren),
      ('Attendance', Icons.event_available_rounded, AppRoutes.parentAttendance),
      ('Exam Results', Icons.assessment_rounded, AppRoutes.parentResults),
      ('Timetable', Icons.calendar_month_rounded, AppRoutes.parentTimetable),
      ('Class Diary', Icons.auto_stories_rounded, AppRoutes.parentDiary),
      ('Homework', Icons.edit_note_rounded, AppRoutes.parentHomework),
      ('Assignments', Icons.assignment_rounded, AppRoutes.parentAssignments),
      ('Fees & Receipts', Icons.receipt_long_rounded, AppRoutes.parentFees),
      ('Book Meeting', Icons.people_outline_rounded, AppRoutes.parentMeetings),
      ('School Gallery', Icons.photo_library_outlined, AppRoutes.gallery),
      ('Announcements', Icons.campaign_outlined, AppRoutes.notices),
      ('Change Password', Icons.lock_reset_rounded, AppRoutes.changePassword),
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
      itemBuilder: (context, i) {
        final item = items[i];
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
                        color: AppColors.darkNavy),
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

class _ParentStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ParentStatCard({
    required this.title,
    required this.value,
    required this.sub,
    required this.icon,
    required this.color,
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
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withOpacity(0.12),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.secondaryText)),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkNavy)),
                  Text(sub,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.secondaryText),
                      maxLines: 1,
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

class _ParentPanel extends StatelessWidget {
  final String title;
  final IconData icon;
  final String actionLabel;
  final VoidCallback onAction;
  final Widget child;

  const _ParentPanel({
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
                      color: AppColors.darkNavy),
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
