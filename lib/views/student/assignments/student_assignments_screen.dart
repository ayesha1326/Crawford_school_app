import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/assignment_model.dart';
import 'package:crawford_school_app/data/models/assignment_submission_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_settings_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/settings_repository.dart';
import 'package:crawford_school_app/viewmodels/assignments/assignments_view_model.dart';
import 'package:crawford_school_app/widgets/common/attachment_preview_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentAssignmentsScreen extends StatefulWidget {
  const StudentAssignmentsScreen({Key? key}) : super(key: key);

  @override
  State<StudentAssignmentsScreen> createState() =>
      _StudentAssignmentsScreenState();
}

class _StudentAssignmentsScreenState extends State<StudentAssignmentsScreen> {
  Future<void> _openSubmitDialog(
    AssignmentModel assignment,
    Student student,
    AssignmentSubmissionModel? existing,
  ) async {
    final formKey = GlobalKey<FormState>();
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String attachmentUrl = existing?.attachmentUrl ?? '';
    String attachmentName = existing?.attachmentName ?? '';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text('Submit: ${assignment.title}'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${assignment.subject} • Due: ${assignment.dueDate}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.secondaryText)),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                        labelText: 'Submission Notes / Answer *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Notes'),
                  ),
                  const SizedBox(height: 10),
                  Consumer<AssignmentsViewModel>(
                    builder: (_, vm, __) => OutlinedButton.icon(
                      onPressed: vm.isSaving
                          ? null
                          : () async {
                              final picked =
                                  await StorageService.pickDocumentOrImage();
                              if (picked == null) return;
                              final uploaded = await vm.uploadFile(
                                  picked, 'assignments', student.id);
                              if (uploaded != null) {
                                setDlgState(() {
                                  attachmentUrl = uploaded.url;
                                  attachmentName = uploaded.fileName;
                                });
                              }
                            },
                      icon: const Icon(Icons.attach_file_rounded),
                      label: Flexible(
                        child: Text(
                          attachmentName.isEmpty
                              ? 'Attach File (Optional)'
                              : 'Attached: $attachmentName',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            Consumer<AssignmentsViewModel>(
              builder: (_, vm, __) => ElevatedButton(
                onPressed: vm.isSaving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        final ok = await vm.submitAssignment(
                          AssignmentSubmissionModel(
                            id: existing?.id ?? '',
                            assignmentId: assignment.id,
                            assignmentTitle: assignment.title,
                            studentId: student.id,
                            studentUid: student.uid,
                            studentName: student.name,
                            rollNumber: student.rollNumber,
                            grade: student.grade,
                            section: student.section,
                            notes: notesCtrl.text.trim(),
                            attachmentUrl: attachmentUrl,
                            attachmentName: attachmentName,
                          ),
                        );
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? 'Assignment submitted!'
                                : (vm.errorMessage ?? 'Submission failed.')),
                            backgroundColor: ok
                                ? AppColors.successGreen
                                : AppColors.primaryRed,
                          ),
                        );
                      },
                child: Text(vm.isSaving ? 'Submitting...' : 'Submit'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final child = session.selectedChild;
    final isStudent = session.role == PortalRole.student;
    final isParent = session.role == PortalRole.parent;
    final vm = context.watch<AssignmentsViewModel>();

    return RoleGuard(
      allowedRoles: const [
        PortalRole.student,
        PortalRole.parent,
        PortalRole.admin,
        PortalRole.principal,
      ],
      child: ResponsivePortalScaffold(
        title: child == null
            ? 'Assignments'
            : '${child.name} • Assignments',
        subtitle: child?.classDisplay ?? 'Class assignments & submissions',
        activeRoute: isParent
            ? AppRoutes.parentAssignments
            : AppRoutes.studentAssignments,
        body: child == null
            ? const EmptyStateView(
                icon: Icons.assignment_outlined,
                title: 'No Linked Student Selected',
                message: 'Assignments for your class will appear here.',
              )
            : StreamBuilder<SchoolSettingsModel>(
                stream: SettingsRepository.watchSettings(),
                builder: (context, setSnap) {
                  final allowSubmission =
                      (setSnap.data?.allowStudentAssignmentSubmission ??
                              true) &&
                          isStudent;
                  return StreamBuilder<List<AssignmentModel>>(
                    stream: AcademicExtrasRepository.watchAssignments(
                      grade: child.grade,
                      section: child.section,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return ErrorStateView(error: snapshot.error!);
                      }
                      final list = snapshot.data ?? const [];
                      if (list.isEmpty) {
                        return const EmptyStateView(
                          icon: Icons.assignment_outlined,
                          title: 'No Assignments Posted Yet',
                          message:
                              'Assignments posted by class teachers will appear here.',
                        );
                      }
                      return StreamBuilder<List<AssignmentSubmissionModel>>(
                        stream: vm.watchSubmissions(studentId: child.id),
                        builder: (context, subSnap) {
                          final subsByAssignment = {
                            for (final s in (subSnap.data ?? const []))
                              s.assignmentId: s
                          };
                          return ListView.separated(
                            padding: const EdgeInsets.all(14),
                            itemCount: list.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final a = list[index];
                              final sub = subsByAssignment[a.id];
                              return Card(
                                child: ListTile(
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(a.title,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                      ),
                                      if (a.attachmentUrl.isNotEmpty)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.attach_file_rounded,
                                            size: 19,
                                            color: AppColors.infoBlue,
                                          ),
                                          tooltip: 'View Attachment',
                                          onPressed: () =>
                                              showAttachmentPreviewDialog(
                                            context,
                                            title: a.title,
                                            url: a.attachmentUrl,
                                            fileName: a.attachmentName,
                                          ),
                                        ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    '${a.subject} • Assigned: ${a.assignedDate} • Due: ${a.dueDate} • Marks: ${a.totalMarks}\nTeacher: ${a.teacherName}\n${a.instructions}${sub != null ? "\nStatus: ${sub.status.toUpperCase()}${sub.obtainedMarks != null ? " (${sub.obtainedMarks}/${a.totalMarks})" : ""}" : ""}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  isThreeLine: true,
                                  trailing: allowSubmission
                                      ? ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: sub != null
                                                ? AppColors.successGreen
                                                : AppColors.primaryRed,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 8),
                                          ),
                                          onPressed: () => _openSubmitDialog(
                                              a, child, sub),
                                          child: Text(
                                            sub != null ? 'Submitted' : 'Submit',
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                        )
                                      : Chip(
                                          label: Text(
                                            sub != null
                                                ? sub.status.toUpperCase()
                                                : 'PENDING',
                                            style:
                                                const TextStyle(fontSize: 10),
                                          ),
                                        ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
