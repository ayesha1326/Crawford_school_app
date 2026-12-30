import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/assignment_model.dart';
import 'package:crawford_school_app/data/models/assignment_submission_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/assignments/assignments_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminAssignmentsScreen extends StatefulWidget {
  const AdminAssignmentsScreen({Key? key}) : super(key: key);

  @override
  State<AdminAssignmentsScreen> createState() => _AdminAssignmentsScreenState();
}

class _AdminAssignmentsScreenState extends State<AdminAssignmentsScreen> {
  String _gradeFilter = 'All';

  void _showSubmissions(AssignmentModel assignment) {
    final vm = context.read<AssignmentsViewModel>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Submissions: ${assignment.title}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<AssignmentSubmissionModel>>(
                stream: vm.watchSubmissions(assignmentId: assignment.id),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final subs = snap.data ?? const [];
                  if (subs.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.assignment_late_outlined,
                      title: 'No Submissions Yet',
                      message:
                          'Student assignment submissions will appear here.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: subs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final s = subs[i];
                      return Card(
                        child: ListTile(
                          title: Text('${s.studentName} (Roll ${s.rollNumber})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${s.notes}${s.attachmentName.isNotEmpty ? "\nFile: ${s.attachmentName}" : ""}'),
                          trailing: Chip(label: Text(s.status.toUpperCase())),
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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AssignmentsViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Assignment Management',
        subtitle: 'Monitor assignments and student submissions across classes',
        activeRoute: AppRoutes.adminAssignments,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<String>(
                value: _gradeFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Filter by Class'),
                items: ['All', ...AppConstants.grades]
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _gradeFilter = v);
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<AssignmentModel>>(
                stream: vm.watchAssignments(
                  grade: _gradeFilter == 'All' ? null : _gradeFilter,
                ),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final items = snap.data ?? const [];
                  if (items.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.assignment_outlined,
                      title: 'No Assignments Created Yet',
                      message:
                          'Assignments published by teachers will appear here.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final a = items[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _showSubmissions(a),
                          title: Text('${a.title} (${a.classKey})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${a.subject} • Due: ${a.dueDate} • Marks: ${a.totalMarks} • Teacher: ${a.teacherName}\n${a.instructions}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'View Submissions',
                                icon: const Icon(Icons.fact_check_outlined,
                                    color: AppColors.darkNavy),
                                onPressed: () => _showSubmissions(a),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColors.primaryRed),
                                onPressed: () => vm.deleteAssignment(a.id),
                              ),
                            ],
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
