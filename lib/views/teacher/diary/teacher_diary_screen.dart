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
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/diary/diary_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherDiaryScreen extends StatefulWidget {
  const TeacherDiaryScreen({Key? key}) : super(key: key);

  @override
  State<TeacherDiaryScreen> createState() => _TeacherDiaryScreenState();
}

class _TeacherDiaryScreenState extends State<TeacherDiaryScreen> {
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

  Future<void> _openDiaryForm([ClassDiaryModel? existing]) async {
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

    String selectedClassKey = existing?.effectiveClassKey ??
        (_preselectedClassKey != null &&
                classOptions.contains(_preselectedClassKey)
            ? _preselectedClassKey!
            : classOptions.first);
    String subject = existing?.subject ??
        (assignedSubjects.isNotEmpty ? assignedSubjects.first : '');
    DateTime selectedDate = existing?.date ?? DateTime.now();
    final subjectCtrl = TextEditingController(text: subject);
    final topicCtrl = TextEditingController(text: existing?.topicTaught ?? '');
    final detailsCtrl =
        TextEditingController(text: existing?.lessonDetails ?? '');
    final hwCtrl = TextEditingController(text: existing?.homework ?? '');
    final remarksCtrl =
        TextEditingController(text: existing?.teacherRemarks ?? '');
    final List<String> attachmentUrls =
        List<String>.from(existing?.attachmentUrls ?? const []);
    final List<String> attachmentNames =
        List<String>.from(existing?.attachmentNames ?? const []);
    bool isPublished = existing?.isPublished ?? true;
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
                    existing == null ? 'Publish Class Diary' : 'Edit Class Diary',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: classOptions.contains(selectedClassKey)
                              ? selectedClassKey
                              : classOptions.first,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Class & Section *'),
                          items: classOptions
                              .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() => selectedClassKey = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final p = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (p != null) {
                              setModalState(() => selectedDate = p);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_rounded, size: 16),
                          label: Text(
                            AppFormatters.formatDate(selectedDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (assignedSubjects.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: assignedSubjects.contains(subject)
                          ? subject
                          : assignedSubjects.first,
                      decoration: const InputDecoration(labelText: 'Subject *'),
                      items: assignedSubjects
                          .map((s) =>
                              DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() {
                            subject = v;
                            subjectCtrl.text = v;
                          });
                        }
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
                    controller: topicCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Topic Taught *'),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Topic taught'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: detailsCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Lesson Details *'),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Lesson details'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: hwCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Homework (optional)'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: remarksCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Teacher Remarks (optional)'),
                  ),
                  const SizedBox(height: 10),
                  Consumer<DiaryViewModel>(
                    builder: (_, vm, __) => OutlinedButton.icon(
                      onPressed: vm.isSaving
                          ? null
                          : () async {
                              final picked =
                                  await StorageService.pickDocumentOrImage();
                              if (picked == null) return;
                              final uploaded = await vm.uploadAttachment(
                                  picked, selectedClassKey);
                              if (uploaded != null) {
                                setModalState(() {
                                  attachmentUrls.add(uploaded.url);
                                  attachmentNames.add(uploaded.fileName);
                                });
                              }
                            },
                      icon: const Icon(Icons.attach_file_rounded),
                      label: Text(attachmentNames.isEmpty
                          ? 'Attach Worksheet / Image / PDF'
                          : '${attachmentNames.length} file(s) attached'),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Publish to Students & Parents'),
                    value: isPublished,
                    activeColor: AppColors.successGreen,
                    onChanged: (v) => setModalState(() => isPublished = v),
                  ),
                  const SizedBox(height: 14),
                  Consumer<DiaryViewModel>(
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
                                final subjName = assignedSubjects.isNotEmpty
                                    ? subject
                                    : subjectCtrl.text.trim();

                                final ok = await vm.saveDiary(
                                  ClassDiaryModel(
                                    id: existing?.id ?? '',
                                    grade: g,
                                    section: sec,
                                    classKey: selectedClassKey,
                                    subject: subjName,
                                    dateKey:
                                        AppFormatters.toDateKey(selectedDate),
                                    date: selectedDate,
                                    topicTaught: topicCtrl.text.trim(),
                                    lessonDetails: detailsCtrl.text.trim(),
                                    homework: hwCtrl.text.trim(),
                                    teacherRemarks: remarksCtrl.text.trim(),
                                    attachmentUrls: attachmentUrls,
                                    attachmentNames: attachmentNames,
                                    teacherUid: user?.uid ?? '',
                                    teacherId: teacher?.id ?? '',
                                    teacherName: user?.name ?? 'Teacher',
                                    isPublished: isPublished,
                                  ),
                                );
                                if (!mounted) return;
                                if (ok) Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'Class diary published.'
                                        : (vm.errorMessage ??
                                            'Unable to save diary.')),
                                    backgroundColor: ok
                                        ? AppColors.successGreen
                                        : AppColors.primaryRed,
                                  ),
                                );
                              },
                        child: Text(
                            vm.isSaving ? 'Publishing...' : 'Publish Diary'),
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
    final vm = context.watch<DiaryViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: ResponsivePortalScaffold(
        title: 'Class Diary',
        subtitle: 'Record daily lessons, topics taught & class homework',
        activeRoute: AppRoutes.teacherDiary,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Diary Entry'),
          onPressed: () => _openDiaryForm(),
        ),
        body: StreamBuilder<List<ClassDiaryModel>>(
          stream: vm.watchDiary(teacherUid: user?.uid ?? ''),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ErrorStateView(error: snap.error!);
            }
            final entries = snap.data ?? const [];
            if (entries.isEmpty) {
              return EmptyStateView(
                icon: Icons.auto_stories_outlined,
                title: 'No Class Diary Entries Yet',
                message:
                    'Publish daily class diary entries so students and parents stay updated.',
                actionLabel: 'Publish First Diary',
                onAction: () => _openDiaryForm(),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
              itemCount: entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final d = entries[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.darkNavy,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${d.effectiveClassKey} • ${d.subject}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(AppFormatters.formatDate(d.date),
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.secondaryText)),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _openDiaryForm(d),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: AppColors.primaryRed, size: 20),
                              onPressed: () => vm.deleteDiary(d.id),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(d.topicTaught,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text(d.lessonDetails,
                            style: const TextStyle(fontSize: 12.5)),
                        if (d.homework.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('Homework: ${d.homework}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryRed)),
                        ],
                        if (d.attachmentNames.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('Attachments: ${d.attachmentNames.join(", ")}',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.infoBlue)),
                        ],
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
