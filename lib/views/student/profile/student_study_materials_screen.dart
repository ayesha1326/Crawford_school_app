import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/study_material_model.dart';
import 'package:crawford_school_app/data/repositories/study_material_repository.dart';
import 'package:crawford_school_app/widgets/common/attachment_preview_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentStudyMaterialsScreen extends StatelessWidget {
  const StudentStudyMaterialsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final child = SessionController.instance.selectedChild;

    return RoleGuard(
      allowedRoles: const [PortalRole.student, PortalRole.parent],
      child: ResponsivePortalScaffold(
        title: 'Study Materials',
        subtitle: child != null
            ? '${child.classDisplay} • Notes, PDFs & Worksheets'
            : 'Class resources',
        activeRoute: AppRoutes.studentStudyMaterials,
        body: child == null
            ? const EmptyStateView(
                icon: Icons.folder_copy_outlined,
                title: 'No Student Profile Linked',
                message: 'Study materials for your class will appear here.',
              )
            : StreamBuilder<List<StudyMaterialModel>>(
                stream: StudyMaterialRepository.watchStudyMaterials(
                    grade: child.grade),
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
                      icon: Icons.folder_copy_outlined,
                      title: 'No Study Materials Yet',
                      message:
                          'Notes, worksheets, PDFs, and reference images uploaded by teachers will appear here.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final m = items[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.accentNavyLight,
                            child: Icon(
                              m.materialType == 'PDF'
                                  ? Icons.picture_as_pdf_rounded
                                  : m.materialType == 'Image'
                                      ? Icons.image_rounded
                                      : Icons.description_rounded,
                              color: AppColors.darkNavy,
                            ),
                          ),
                          title: Text('${m.title} (${m.materialType})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${m.subject} • By ${m.teacherName}${m.description.isNotEmpty ? "\n${m.description}" : ""}${m.fileName.isNotEmpty ? "\nFile: ${m.fileName}" : ""}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: m.fileUrl.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.open_in_new_rounded,
                                      color: AppColors.primaryRed),
                                  tooltip: 'Open Attachment',
                                  onPressed: () => showAttachmentPreviewDialog(
                                    context,
                                    title: m.title,
                                    url: m.fileUrl,
                                    fileName: m.fileName,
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
