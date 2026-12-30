import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/assignment_model.dart';
import 'package:crawford_school_app/data/models/assignment_submission_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/assignments/assignments_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class CreateAssignmentScreen extends StatefulWidget {
  const CreateAssignmentScreen({Key? key}) : super(key: key);

  @override
  State<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends State<CreateAssignmentScreen> {
  String? _preselectedClassKey;
  bool _initializedArgs = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedArgs) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is String && arg.isNotEmpty) {
        _preselectedClassKey = arg;
      }
      _initializedArgs = true;
    }
  }

  Future<void> _openForm([AssignmentModel? existing]) async {
    final teacher = SessionController.instance.teacherProfile;
    final user = SessionController.instance.user;
    final assignedClasses = teacher?.assignedClasses ?? const <String>[];
    final assignedSubjects = teacher?.assignedSubjects ?? const <String>[];

    final classOptions = assignedClasses.isNotEmpty
        ? assignedClasses
        : [
            for (final g in AppConstants.grades)
              for (final s in AppConstants.sections) '$g-$s'
          ];

    String selectedClassKey = existing?.classKey ??
        (_preselectedClassKey != null &&
                classOptions.contains(_preselectedClassKey)
            ? _preselectedClassKey!
            : classOptions.first);
    String subject = existing?.subject ??
        (assignedSubjects.isNotEmpty ? assignedSubjects.first : '');

    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subjectCtrl = TextEditingController(text: subject);
    final dueCtrl = TextEditingController(
      text: existing?.dueDate ??
          AppFormatters.toDateKey(DateTime.now().add(const Duration(days: 3))),
    );
    final marksCtrl =
        TextEditingController(text: (existing?.totalMarks ?? 20).toString());
    final instCtrl = TextEditingController(text: existing?.instructions ?? '');
    String attachmentUrl = existing?.attachmentUrl ?? '';
    String attachmentName = existing?.attachmentName ?? '';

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
                  Text(
                    existing == null
                        ? 'Publish Assignment'
                        : 'Edit Assignment',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkNavy),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: classOptions.contains(selectedClassKey)
                        ? selectedClassKey
                        : classOptions.first,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Class & Section *'),
                    items: classOptions
                        .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedClassKey = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  if (assignedSubjects.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: assignedSubjects.contains(subject)
                          ? subject
                          : assignedSubjects.first,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Subject *'),
                      items: assignedSubjects
                          .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s, overflow: TextOverflow.ellipsis)))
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
                    controller: titleCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Assignment Title *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Title',
                      minLength: 2,
                      maxLength: 80,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: dueCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Due Date *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Due date'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: marksCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Total Marks *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Total marks',
                            min: 1,
                            max: 500,
                            allowDecimal: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: instCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Instructions *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Instructions',
                      minLength: 4,
                      maxLength: 500,
                    ),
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
                              final res = await vm.uploadFile(
                                  picked, 'assignments', selectedClassKey);
                              if (res != null) {
                                setModalState(() {
                                  attachmentUrl = res.url;
                                  attachmentName = res.fileName;
                                });
                              }
                            },
                      icon: const Icon(Icons.attach_file_rounded),
                      label: Text(attachmentName.isEmpty
                          ? 'Attach File / Worksheet (Optional)'
                          : 'Attached: $attachmentName'),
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
                                final parts = selectedClassKey.split('-');
                                final g = parts.first;
                                final sec =
                                    parts.length > 1 ? parts.last : 'A';
                                final subj = assignedSubjects.isNotEmpty
                                    ? subject
                                    : subjectCtrl.text.trim();
                                final ok = await vm.saveAssignment(
                                  AssignmentModel(
                                    id: existing?.id ?? '',
                                    title: titleCtrl.text.trim(),
                                    subject: subj,
                                    grade: g,
                                    section: sec,
                                    assignedDate: existing?.assignedDate ??
                                        AppFormatters.toDateKey(DateTime.now()),
                                    dueDate: dueCtrl.text.trim(),
                                    totalMarks:
                                        int.parse(marksCtrl.text.trim()),
                                    instructions: instCtrl.text.trim(),
                                    attachmentUrl: attachmentUrl,
                                    attachmentName: attachmentName,
                                    teacherUid: user?.uid ?? '',
                                    teacherName: user?.name ?? 'Teacher',
                                  ),
                                );
                                if (!mounted) return;
                                if (ok) Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'Assignment published.'
                                        : (vm.errorMessage ?? 'Save failed.')),
                                    backgroundColor: ok
                                        ? AppColors.successGreen
                                        : AppColors.primaryRed,
                                  ),
                                );
                              },
                        child: Text(vm.isSaving
                            ? 'Publishing...'
                            : (existing == null
                                ? 'Publish Assignment'
                                : 'Update Assignment')),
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

  void _openSubmissionsSheet(AssignmentModel assignment) {
    final vm = context.read<AssignmentsViewModel>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Submissions • ${assignment.title}',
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
                          'Student submissions will appear here once submitted.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: subs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final s = subs[idx];
                      return Card(
                        child: ListTile(
                          title: Text('${s.studentName} (Roll ${s.rollNumber})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${s.notes}${s.attachmentName.isNotEmpty ? "\nAttachment: ${s.attachmentName}" : ""}${s.obtainedMarks != null ? "\nScore: ${s.obtainedMarks}/${assignment.totalMarks}" : ""}'),
                          isThreeLine: true,
                          trailing: ElevatedButton(
                            onPressed: () => _gradeSubmission(assignment, s),
                            child: Text(
                                s.status == 'graded' ? 'Graded' : 'Grade'),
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

  Future<void> _gradeSubmission(
    AssignmentModel assignment,
    AssignmentSubmissionModel submission,
  ) async {
    final marksCtrl = TextEditingController(
      text: submission.obtainedMarks?.toStringAsFixed(0) ?? '',
    );
    final fbCtrl = TextEditingController(text: submission.teacherFeedback);
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Grade: ${submission.studentName}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: marksCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: 'Marks (0 – ${assignment.totalMarks}) *'),
                validator: (v) => FormValidators.validateObtainedMarks(
                    v, assignment.totalMarks.toDouble()),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: fbCtrl,
                decoration: const InputDecoration(labelText: 'Feedback'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final vm = context.read<AssignmentsViewModel>();
              await vm.gradeSubmission(
                submissionId: submission.id,
                obtainedMarks: double.parse(marksCtrl.text.trim()),
                feedback: fbCtrl.text.trim(),
              );
              if (!mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text('Save Grade'),
          ),
        ],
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
        title: 'Assignments',
        subtitle: 'Create assignments, attach files & review student submissions',
        activeRoute: AppRoutes.createAssignment,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Assignment'),
          onPressed: () => _openForm(),
        ),
        body: StreamBuilder<List<AssignmentModel>>(
          stream: vm.watchAssignments(teacherUid: user?.uid ?? ''),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ErrorStateView(error: snapshot.error!);
            }
            final list = snapshot.data ?? const [];
            if (list.isEmpty) {
              return EmptyStateView(
                icon: Icons.assignment_outlined,
                title: 'No Assignments Created Yet',
                message: 'Create assignments for your assigned classes.',
                actionLabel: 'Create First Assignment',
                onAction: () => _openForm(),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final a = list[index];
                return Card(
                  child: ListTile(
                    onTap: () => _openSubmissionsSheet(a),
                    title: Text('${a.title} (${a.classKey})',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${a.subject} • Due: ${a.dueDate} • Marks: ${a.totalMarks}\n${a.instructions}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Submissions',
                          icon: const Icon(Icons.fact_check_outlined,
                              color: AppColors.darkNavy),
                          onPressed: () => _openSubmissionsSheet(a),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openForm(a),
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
    );
  }
}
