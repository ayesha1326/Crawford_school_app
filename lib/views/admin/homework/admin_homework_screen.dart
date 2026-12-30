import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/homework_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/assignments/assignments_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminHomeworkScreen extends StatefulWidget {
  const AdminHomeworkScreen({Key? key}) : super(key: key);

  @override
  State<AdminHomeworkScreen> createState() => _AdminHomeworkScreenState();
}

class _AdminHomeworkScreenState extends State<AdminHomeworkScreen> {
  String _gradeFilter = 'All';
  String _sectionFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AssignmentsViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Homework Management',
        subtitle: 'View and monitor daily homework across all classes',
        activeRoute: AppRoutes.adminHomework,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _gradeFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Class'),
                      items: ['All', ...AppConstants.grades]
                          .map((g) => DropdownMenuItem(
                              value: g,
                              child: Text(g, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _gradeFilter = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _sectionFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Section'),
                      items: ['All', ...AppConstants.sections]
                          .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _sectionFilter = v);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<HomeworkModel>>(
                stream: vm.watchHomework(
                  grade: _gradeFilter,
                  section: _sectionFilter,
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
                      icon: Icons.edit_note_rounded,
                      title: 'No Homework Records',
                      message:
                          'Homework posted by faculty will appear here.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final hw = items[index];
                      return Card(
                        child: ListTile(
                          title: Text('${hw.title} (${hw.classKey})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${hw.subject} • Due: ${hw.dueDate} • By ${hw.teacherName}\n${hw.description}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.primaryRed),
                            onPressed: () => vm.deleteHomework(hw.id),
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
