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
import 'package:crawford_school_app/data/models/homework_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/assignments/assignments_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherHomeworkScreen extends StatefulWidget {
  const TeacherHomeworkScreen({Key? key}) : super(key: key);

  @override
  State<TeacherHomeworkScreen> createState() => _TeacherHomeworkScreenState();
}

class _TeacherHomeworkScreenState extends State<TeacherHomeworkScreen> {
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

  Future<void> _openHomeworkForm([HomeworkModel? existing]) async {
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
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subjectCtrl = TextEditingController(text: subject);
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final dueCtrl = TextEditingController(
      text: existing?.dueDate ??
          AppFormatters.toDateKey(DateTime.now().add(const Duration(days: 1))),
    );
    String attachmentUrl = existing?.attachmentUrl ?? '';
    String attachmentName = existing?.attachmentName ?? '';
    final formKey = GlobalKey<FormState>();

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
                    existing == null ? 'Assign Daily Homework' : 'Edit Homework',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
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
                        const InputDecoration(labelText: 'Homework Title *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Title'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: dueCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Due Date *', hintText: 'YYYY-MM-DD'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Due date'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Description *'),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Description'),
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
                                  picked, 'homework', selectedClassKey);
                              if (res != null) {
                                setModalState(() {
                                  attachmentUrl = res.url;
                                  attachmentName = res.fileName;
                                });
                              }
                            },
                      icon: const Icon(Icons.attach_file_rounded),
                      label: Text(attachmentName.isEmpty
                          ? 'Attach Worksheet / File (Optional)'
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

                                final ok = await vm.saveHomework(
                                  HomeworkModel(
                                    id: existing?.id ?? '',
                                    title: titleCtrl.text.trim(),
                                    description: descCtrl.text.trim(),
                                    subject: subj,
                                    grade: g,
                                    section: sec,
                                    assignedDate: existing?.assignedDate ??
                                        AppFormatters.toDateKey(DateTime.now()),
                                    dueDate: dueCtrl.text.trim(),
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
                                        ? 'Homework published.'
                                        : (vm.errorMessage ?? 'Save failed.')),
                                    backgroundColor: ok
                                        ? AppColors.successGreen
                                        : AppColors.primaryRed,
                                  ),
                                );
                              },
                        child: Text(
                            vm.isSaving ? 'Saving...' : 'Publish Homework'),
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
        title: 'Daily Homework',
        subtitle: 'Create & manage daily class homework tasks',
        activeRoute: AppRoutes.teacherHomework,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Assign Homework'),
          onPressed: () => _openHomeworkForm(),
        ),
        body: StreamBuilder<List<HomeworkModel>>(
          stream: vm.watchHomework(teacherUid: user?.uid ?? ''),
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
                icon: Icons.edit_note_rounded,
                title: 'No Daily Homework Posted',
                message: 'Assign daily homework for your assigned classes.',
                actionLabel: 'Assign Homework',
                onAction: () => _openHomeworkForm(),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final hw = list[index];
                return Card(
                  child: ListTile(
                    title: Text('${hw.title} (${hw.classKey})',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${hw.subject} • Due: ${hw.dueDate}\n${hw.description}${hw.attachmentName.isNotEmpty ? "\nAttachment: ${hw.attachmentName}" : ""}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openHomeworkForm(hw),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.primaryRed),
                          onPressed: () => vm.deleteHomework(hw.id),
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
