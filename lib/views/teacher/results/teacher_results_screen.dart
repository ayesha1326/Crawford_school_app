import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherResultsScreen extends StatefulWidget {
  const TeacherResultsScreen({Key? key}) : super(key: key);

  @override
  State<TeacherResultsScreen> createState() => _TeacherResultsScreenState();
}

class _TeacherResultsScreenState extends State<TeacherResultsScreen> {
  String _searchQuery = '';
  String _classFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final user = SessionController.instance.user;
    final teacher = SessionController.instance.teacherProfile;
    final assignedClasses = teacher?.assignedClasses ?? const <String>[];

    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: ResponsivePortalScaffold(
        title: 'Examination Results',
        subtitle: 'Previously uploaded student marks and grades',
        activeRoute: AppRoutes.teacherResults,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v.trim()),
                      decoration: const InputDecoration(
                        hintText: 'Search by student, roll no, or subject...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  if (assignedClasses.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _classFilter,
                        decoration: const InputDecoration(labelText: 'Class'),
                        items: ['All', ...assignedClasses]
                            .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c,
                                    style: const TextStyle(fontSize: 12))))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _classFilter = v);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<StudentExamMark>>(
                stream: ExamRepository.watchMarks(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final q = _searchQuery.toLowerCase();
                  final marks = (snap.data ?? const []).where((m) {
                    final mine = m.teacherUid == (user?.uid ?? '') ||
                        assignedClasses.contains('${m.grade}-${m.section}');
                    if (!mine) return false;
                    if (_classFilter != 'All' &&
                        '${m.grade}-${m.section}' != _classFilter) {
                      return false;
                    }
                    if (q.isNotEmpty &&
                        !m.studentName.toLowerCase().contains(q) &&
                        !m.rollNumber.toLowerCase().contains(q) &&
                        !m.subject.toLowerCase().contains(q) &&
                        !m.examName.toLowerCase().contains(q)) {
                      return false;
                    }
                    return true;
                  }).toList();

                  if (marks.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.assessment_outlined,
                      title: 'No Uploaded Results Found',
                      message:
                          'Upload marks in Upload Marks to view class results here.',
                      actionLabel: 'Upload Marks',
                      onAction: () =>
                          Navigator.pushNamed(context, AppRoutes.teacherMarks),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: marks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final m = marks[index];
                      return Card(
                        child: ListTile(
                          title: Text(
                            '${m.studentName} (Roll ${m.rollNumber}) • ${m.subject}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${m.examName} • ${m.grade}-${m.section} • ${m.obtainedMarks.toStringAsFixed(0)}/${m.totalMarks.toStringAsFixed(0)} (${m.percentage.toStringAsFixed(1)}%)${m.remarks.isNotEmpty ? "\nRemarks: ${m.remarks}" : ""}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: m.remarks.isNotEmpty,
                          trailing: Chip(
                            label: Text(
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
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
