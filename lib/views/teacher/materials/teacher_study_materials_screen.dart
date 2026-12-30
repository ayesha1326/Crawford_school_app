import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/study_material_model.dart';
import 'package:crawford_school_app/viewmodels/assignments/assignments_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherStudyMaterialsScreen extends StatefulWidget {
  const TeacherStudyMaterialsScreen({Key? key}) : super(key: key);

  @override
  State<TeacherStudyMaterialsScreen> createState() =>
      _TeacherStudyMaterialsScreenState();
}

class _TeacherStudyMaterialsScreenState
    extends State<TeacherStudyMaterialsScreen> {
  Future<void> _openUploadModal() async {
    final teacher = SessionController.instance.teacherProfile;
    final user = SessionController.instance.user;
    final assignedSubjects = teacher?.assignedSubjects ?? const <String>[];

    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final subjectCtrl = TextEditingController(
        text: assignedSubjects.isNotEmpty ? assignedSubjects.first : '');
    String grade = AppConstants.grades.first;
    String materialType = 'PDF';
    String subject = assignedSubjects.isNotEmpty ? assignedSubjects.first : '';
    String fileUrl = '';
    String fileName = '';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 18,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Upload Study Material',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Title'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: materialType,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Type *'),
                          items: const ['PDF', 'Notes', 'Worksheet', 'Image']
                              .map((t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(t,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() => materialType = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: grade,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Class *'),
                          items: AppConstants.grades
                              .map((g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(g,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => grade = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (assignedSubjects.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: subject,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Subject *'),
                      items: assignedSubjects
                          .map((s) =>
                              DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => subject = v);
                      },
                    )
                  else
                    TextFormField(
                      controller: subjectCtrl,
                      decoration: const InputDecoration(labelText: 'Subject *'),
                      validator: (v) => FormValidators.requiredField(v,
                          fieldName: 'Subject'),
                    ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 12),
                  Consumer<AssignmentsViewModel>(
                    builder: (_, vm, __) => OutlinedButton.icon(
                      onPressed: vm.isSaving
                          ? null
                          : () async {
                              final picked =
                                  await StorageService.pickDocumentOrImage();
                              if (picked == null) return;
                              final uploaded = await vm.uploadFile(
                                  picked, 'study_materials', grade);
                              if (uploaded != null) {
                                setModalState(() {
                                  fileUrl = uploaded.url;
                                  fileName = uploaded.fileName;
                                });
                              }
                            },
                      icon: const Icon(Icons.upload_file_rounded),
                      label: Text(fileName.isEmpty
                          ? 'Select PDF / Worksheet / Image *'
                          : 'Uploaded: $fileName'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Consumer<AssignmentsViewModel>(
                    builder: (_, vm, __) => SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: vm.isSaving
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                final subj = assignedSubjects.isNotEmpty
                                    ? subject
                                    : subjectCtrl.text.trim();
                                final ok = await vm.saveStudyMaterial(
                                  StudyMaterialModel(
                                    title: titleCtrl.text.trim(),
                                    description: descCtrl.text.trim(),
                                    materialType: materialType,
                                    subject: subj,
                                    grade: grade,
                                    fileUrl: fileUrl,
                                    fileName: fileName,
                                    teacherUid: user?.uid ?? '',
                                    teacherName: user?.name ?? 'Teacher',
                                  ),
                                );
                                if (!mounted) return;
                                if (ok) Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'Study material published.'
                                        : (vm.errorMessage ?? 'Save failed.')),
                                    backgroundColor: ok
                                        ? AppColors.successGreen
                                        : AppColors.primaryRed,
                                  ),
                                );
                              },
                        child: Text(
                            vm.isSaving ? 'Uploading...' : 'Publish Material'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = SessionController.instance.user;
    final vm = context.watch<AssignmentsViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: ResponsivePortalScaffold(
        title: 'Study Materials',
        subtitle: 'Upload PDFs, notes, worksheets & images for students',
        activeRoute: AppRoutes.teacherStudyMaterials,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.upload_file_rounded),
          label: const Text('Upload Material'),
          onPressed: _openUploadModal,
        ),
        body: StreamBuilder<List<StudyMaterialModel>>(
          stream: vm.watchStudyMaterials(teacherUid: user?.uid ?? ''),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ErrorStateView(error: snap.error!);
            }
            final list = snap.data ?? const [];
            if (list.isEmpty) {
              return EmptyStateView(
                icon: Icons.folder_copy_outlined,
                title: 'No Study Materials Uploaded',
                message:
                    'Upload PDF notes, worksheets, or reference images for your classes.',
                actionLabel: 'Upload First Material',
                onAction: _openUploadModal,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final m = list[index];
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
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${m.grade} • ${m.subject}${m.fileName.isNotEmpty ? "\nFile: ${m.fileName}" : ""}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: m.fileName.isNotEmpty,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.primaryRed),
                      onPressed: () => vm.deleteStudyMaterial(m.id),
                    ),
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
