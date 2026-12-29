import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/examination_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentExamsScreen extends StatefulWidget {
  final bool embedded;
  const StudentExamsScreen({Key? key, this.embedded = false}) : super(key: key);

  @override
  State<StudentExamsScreen> createState() => _StudentExamsScreenState();
}

class _StudentExamsScreenState extends State<StudentExamsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedExam = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final child = session.selectedChild;
    final isParent = session.role == PortalRole.parent;

    final body = child == null
        ? const EmptyStateView(
            icon: Icons.assessment_outlined,
            title: 'No Student Profile Selected',
            message: 'Examination results will appear here.',
          )
        : TabBarView(
            controller: _tabController,
            children: [
              _buildResultsTab(child.id, child.name, child.rollNumber,
                  child.classDisplay),
              _buildSubjectAndHistoryTab(child.id),
              _buildUpcomingExamsTab(child.grade),
            ],
          );

    if (widget.embedded) {
      return RoleGuard(
        allowedRoles: const [PortalRole.student, PortalRole.parent],
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(child == null
                ? 'Examination Results'
                : '${child.name} • Results'),
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: AppColors.primaryRed,
              tabs: const [
                Tab(text: 'Report Card'),
                Tab(text: 'Subjects & History'),
                Tab(text: 'Upcoming Exams'),
              ],
            ),
          ),
          body: body,
        ),
      );
    }

    return RoleGuard(
      allowedRoles: const [PortalRole.student, PortalRole.parent],
      child: ResponsivePortalScaffold(
        title: child == null
            ? 'Examination Results'
            : '${child.name} • Results',
        subtitle: child != null
            ? '${child.classDisplay} • Roll No: ${child.rollNumber}'
            : 'Report Cards & Subject Marks',
        activeRoute:
            isParent ? AppRoutes.parentResults : AppRoutes.studentExams,
        bottomTabBar: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          unselectedLabelColor: AppResponsive.isDesktop(context)
              ? AppColors.secondaryText
              : Colors.white70,
          indicatorColor: AppColors.primaryRed,
          tabs: const [
            Tab(text: 'Report Card'),
            Tab(text: 'Subjects & History'),
            Tab(text: 'Upcoming Exams'),
          ],
        ),
        body: body,
      ),
    );
  }

  Widget _buildResultsTab(
    String studentId,
    String studentName,
    String rollNumber,
    String classDisplay,
  ) {
    return StreamBuilder<List<StudentExamMark>>(
      stream: ExamRepository.watchMarks(
        studentId: studentId,
        publishedOnly: true,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorStateView(error: snapshot.error!);
        }
        final allMarks = snapshot.data ?? const [];
        if (allMarks.isEmpty) {
          return const EmptyStateView(
            icon: Icons.assessment_outlined,
            title: 'No Published Results Yet',
            message:
                'Examination marks and report cards uploaded by teachers will appear here.',
          );
        }

        final examNames = {
          'All',
          ...allMarks.map((m) => m.examName).where((e) => e.isNotEmpty),
        }.toList();
        if (!examNames.contains(_selectedExam)) {
          _selectedExam = 'All';
        }
        final marks = _selectedExam == 'All'
            ? allMarks
            : allMarks.where((m) => m.examName == _selectedExam).toList();

        final totalMax = marks.fold<double>(0, (s, m) => s + m.totalMarks);
        final totalObt = marks.fold<double>(0, (s, m) => s + m.obtainedMarks);
        final overallPct = totalMax > 0 ? (totalObt / totalMax) * 100 : 0.0;
        final passedAll = marks.every((m) => m.isPassed);

        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              value: _selectedExam,
              decoration:
                  const InputDecoration(labelText: 'Filter by Examination'),
              items: examNames
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedExam = v);
              },
            ),
            const SizedBox(height: 12),
            // Official Report Card Summary
            Card(
              color: AppColors.darkNavy,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('OFFICIAL REPORT CARD SUMMARY',
                                  style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8)),
                              const SizedBox(height: 4),
                              Text(studentName,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                              Text('$classDisplay • Roll No: $rollNumber',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: passedAll
                                ? AppColors.successGreen
                                : AppColors.primaryRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            passedAll ? 'PASSED' : 'NEEDS IMPROVEMENT',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24, height: 22),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      runSpacing: 10,
                      spacing: 16,
                      children: [
                        _summaryMetric('Total Marks',
                            '${totalObt.toStringAsFixed(1)} / ${totalMax.toStringAsFixed(0)}'),
                        _summaryMetric(
                            'Percentage', '${overallPct.toStringAsFixed(1)}%'),
                        _summaryMetric('Overall Grade',
                            AppFormatters.gradeLetter(overallPct)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ...marks.map((m) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('${m.subject} (${m.examName})',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text(
                      'Obtained: ${m.obtainedMarks.toStringAsFixed(1)} / ${m.totalMarks.toStringAsFixed(0)} (${m.percentage.toStringAsFixed(1)}%) • ${m.isPassed ? "Pass" : "Fail"}${m.remarks.isNotEmpty ? "\nRemarks: ${m.remarks}" : ""}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: m.remarks.isNotEmpty,
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: m.isPassed
                            ? AppColors.successLight
                            : AppColors.accentRedLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        m.gradeLetter,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: m.isPassed
                              ? AppColors.successGreen
                              : AppColors.primaryRed,
                        ),
                      ),
                    ),
                  ),
                )),
          ],
        );
      },
    );
  }

  Widget _buildSubjectAndHistoryTab(String studentId) {
    return StreamBuilder<List<StudentExamMark>>(
      stream: ExamRepository.watchMarks(
        studentId: studentId,
        publishedOnly: true,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorStateView(error: snapshot.error!);
        }
        final allMarks = snapshot.data ?? const [];
        if (allMarks.isEmpty) {
          return const EmptyStateView(
            icon: Icons.bar_chart_rounded,
            title: 'No Examination History Yet',
            message:
                'Subject-wise performance and past exam records will appear once results are published.',
          );
        }

        // Subject-wise aggregation
        final bySubject = <String, List<StudentExamMark>>{};
        for (final m in allMarks) {
          bySubject.putIfAbsent(m.subject, () => []).add(m);
        }

        // Exam-wise aggregation
        final byExam = <String, List<StudentExamMark>>{};
        for (final m in allMarks) {
          byExam.putIfAbsent(m.examName, () => []).add(m);
        }

        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Text(
              'Subject-Wise Performance Summary',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.darkNavy,
              ),
            ),
            const SizedBox(height: 8),
            ...bySubject.entries.map((entry) {
              final list = entry.value;
              final obt =
                  list.fold<double>(0, (s, item) => s + item.obtainedMarks);
              final tot = list.fold<double>(0, (s, item) => s + item.totalMarks);
              final pct = tot > 0 ? (obt / tot) * 100 : 0.0;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: (pct / 100).clamp(0.0, 1.0),
                        backgroundColor: AppColors.lightGrey,
                        color: pct >= 50
                            ? AppColors.successGreen
                            : AppColors.primaryRed,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${obt.toStringAsFixed(1)} / ${tot.toStringAsFixed(0)} across ${list.length} exam(s)',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ],
                  ),
                  trailing: Chip(
                    label: Text(
                      '${pct.toStringAsFixed(1)}% (${AppFormatters.gradeLetter(pct)})',
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            const Text(
              'Previous Examination History',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.darkNavy,
              ),
            ),
            const SizedBox(height: 8),
            ...byExam.entries.map((entry) {
              final list = entry.value;
              final obt =
                  list.fold<double>(0, (s, item) => s + item.obtainedMarks);
              final tot = list.fold<double>(0, (s, item) => s + item.totalMarks);
              final pct = tot > 0 ? (obt / tot) * 100 : 0.0;
              final session = list.first.academicSession;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  title: Text(entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    'Session $session • Total: ${obt.toStringAsFixed(1)}/${tot.toStringAsFixed(0)} (${pct.toStringAsFixed(1)}%) • Grade ${AppFormatters.gradeLetter(pct)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  children: list
                      .map((m) => ListTile(
                            dense: true,
                            title: Text(m.subject,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: m.remarks.isNotEmpty
                                ? Text('Remarks: ${m.remarks}')
                                : null,
                            trailing: Text(
                              '${m.obtainedMarks.toStringAsFixed(1)}/${m.totalMarks.toStringAsFixed(0)} (${m.gradeLetter})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ))
                      .toList(),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildUpcomingExamsTab(String grade) {
    return StreamBuilder<List<ExaminationModel>>(
      stream: ExamRepository.watchExaminations(publishedOnly: false),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) return ErrorStateView(error: snap.error!);
        final exams = (snap.data ?? const [])
            .where((e) =>
                e.assignedGrades.isEmpty || e.assignedGrades.contains(grade))
            .toList();
        if (exams.isEmpty) {
          return const EmptyStateView(
            icon: Icons.event_note_outlined,
            title: 'No Examinations Scheduled',
            message: 'Upcoming examination schedules will appear here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: exams.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final e = exams[index];
            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.accentRedLight,
                  child:
                      Icon(Icons.grading_rounded, color: AppColors.primaryRed),
                ),
                title: Text(e.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    '${e.term} • Date: ${e.examDate}\nSubjects: ${e.subjects.map((s) => s.subjectName).join(", ")}'),
                isThreeLine: true,
                trailing: Chip(
                  label: Text(e.isPublished ? 'PUBLISHED' : 'UPCOMING',
                      style: const TextStyle(fontSize: 10)),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _summaryMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15)),
      ],
    );
  }
}
