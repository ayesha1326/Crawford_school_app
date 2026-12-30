import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/homework_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/homework_repository.dart';
import 'package:crawford_school_app/widgets/common/attachment_preview_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentHomeworkScreen extends StatelessWidget {
  const StudentHomeworkScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final child = session.selectedChild;
    final isParent = session.role == PortalRole.parent;

    return RoleGuard(
      allowedRoles: const [PortalRole.student, PortalRole.parent],
      child: ResponsivePortalScaffold(
        title: child == null ? 'Daily Homework' : '${child.name} • Homework',
        subtitle: child?.classDisplay ?? 'Class homework tasks',
        activeRoute:
            isParent ? AppRoutes.parentHomework : AppRoutes.studentHomework,
        body: child == null
            ? const EmptyStateView(
                icon: Icons.edit_note_rounded,
                title: 'No Student Profile Linked',
                message: 'Daily homework will appear here once linked.',
              )
            : StreamBuilder<List<HomeworkModel>>(
                stream: HomeworkRepository.watchHomework(
                  grade: child.grade,
                  section: child.section,
                ),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final list = snap.data ?? const [];
                  if (list.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.edit_note_rounded,
                      title: 'No Daily Homework Posted Yet',
                      message:
                          'Homework assigned by class teachers will appear here.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final hw = list[index];
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.accentRedLight,
                            child: Icon(Icons.edit_note_rounded,
                                color: AppColors.primaryRed),
                          ),
                          title: Text(hw.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${hw.subject} • Assigned: ${hw.assignedDate} • Due: ${hw.dueDate}\nTeacher: ${hw.teacherName}\n${hw.description}${hw.attachmentName.isNotEmpty ? "\nAttachment: ${hw.attachmentName}" : ""}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: hw.attachmentUrl.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.attach_file_rounded,
                                      color: AppColors.primaryRed),
                                  tooltip: 'View Attachment',
                                  onPressed: () => showAttachmentPreviewDialog(
                                    context,
                                    title: hw.title,
                                    url: hw.attachmentUrl,
                                    fileName: hw.attachmentName,
                                  ),
                                )
                              : null,
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
