import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/subject_model.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/teacher_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminSubjectsScreen extends StatefulWidget {
  const AdminSubjectsScreen({Key? key}) : super(key: key);

  @override
  State<AdminSubjectsScreen> createState() => _AdminSubjectsScreenState();
}

class _AdminSubjectsScreenState extends State<AdminSubjectsScreen> {
  String _gradeFilter = 'All';
  String _searchQuery = '';

  Future<void> _openSubjectForm([SubjectModel? existing]) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');
    final creditsCtrl = TextEditingController(
        text: (existing?.creditHours ?? 4).toString());
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final chaptersCtrl = TextEditingController(
        text: existing?.chapters.join(', ') ?? '');
    String grade = existing?.grade.isNotEmpty == true
        ? existing!.grade
        : 'Grade 1';
    String teacherName = existing?.teacherName ?? '';
    bool isSaving = false;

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
                    existing == null ? 'Add Subject' : 'Edit Subject',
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
                        flex: 2,
                        child: TextFormField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Subject Name *',
                              hintText: 'Mathematics'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Subject name'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: codeCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Code *', hintText: 'MTH-10'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Code'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: AppConstants.grades.contains(grade)
                              ? grade
                              : AppConstants.grades.first,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Class *'),
                          items: AppConstants.grades
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => grade = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: creditsCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Credit Hours'),
                          validator: (v) => FormValidators.validateNumericRange(
                              v,
                              fieldName: 'Credits',
                              min: 1,
                              max: 20,
                              allowDecimal: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  StreamBuilder<List<Teacher>>(
                    stream: TeacherRepository.watchTeachers(),
                    builder: (context, tSnap) {
                      final teachers = tSnap.data ?? const [];
                      final names = teachers.map((t) => t.name).toSet().toList();
                      final valid = names.contains(teacherName);
                      return DropdownButtonFormField<String>(
                        value: valid ? teacherName : '',
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Assigned Teacher'),
                        items: [
                          const DropdownMenuItem(
                              value: '', child: Text('Unassigned')),
                          ...names.map((n) => DropdownMenuItem(
                              value: n,
                              child: Text(n, overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => teacherName = v);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: roomCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Classroom / Lab'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Course Overview / Description'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: chaptersCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Syllabus Chapters (comma separated)',
                      hintText: 'Algebra, Geometry, Trigonometry',
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final chapters = chaptersCtrl.text
                                    .split(',')
                                    .map((c) => c.trim())
                                    .where((c) => c.isNotEmpty)
                                    .toList();
                                final model = SubjectModel(
                                  id: existing?.id ?? '',
                                  name: nameCtrl.text.trim(),
                                  code: codeCtrl.text.trim().toUpperCase(),
                                  grade: grade,
                                  teacherName: teacherName.isEmpty
                                      ? 'Faculty'
                                      : teacherName,
                                  room: roomCtrl.text.trim().isEmpty
                                      ? 'Classroom'
                                      : roomCtrl.text.trim(),
                                  creditHours:
                                      int.parse(creditsCtrl.text.trim()),
                                  description: descCtrl.text.trim(),
                                  chapters: chapters,
                                );
                                if (existing == null) {
                                  await AcademicExtrasRepository.createSubject(
                                      model);
                                } else {
                                  await AcademicExtrasRepository.updateSubject(
                                      model);
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Subject saved.'),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(FirestoreErrorHandler
                                        .messageFromException(e)),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                              } finally {
                                if (context.mounted) {
                                  setModalState(() => isSaving = false);
                                }
                              }
                            },
                      child:
                          Text(existing == null ? 'Add Subject' : 'Update Subject'),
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
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Subject Management',
        subtitle: 'Configure school subjects, teachers, and syllabus chapters',
        activeRoute: AppRoutes.adminSubjects,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Subject'),
          onPressed: () => _openSubjectForm(),
        ),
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
                        hintText: 'Search subject or code...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _gradeFilter,
                      decoration: const InputDecoration(labelText: 'Class'),
                      items: ['All', ...AppConstants.grades]
                          .map((g) => DropdownMenuItem(
                              value: g,
                              child: Text(g, style: const TextStyle(fontSize: 12))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _gradeFilter = v);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<SubjectModel>>(
                stream: AcademicExtrasRepository.watchSubjects(
                  grade: _gradeFilter == 'All' ? null : _gradeFilter,
                ),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final all = snap.data ?? const [];
                  final q = _searchQuery.toLowerCase();
                  final subjects = q.isEmpty
                      ? all
                      : all
                          .where((s) =>
                              s.name.toLowerCase().contains(q) ||
                              s.code.toLowerCase().contains(q) ||
                              s.teacherName.toLowerCase().contains(q))
                          .toList();

                  if (subjects.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.menu_book_rounded,
                      title: 'No Subjects Found',
                      message: 'Add subjects and assign them to classes.',
                      actionLabel: 'Add Subject',
                      onAction: () => _openSubjectForm(),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                    itemCount: subjects.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final s = subjects[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.accentNavyLight,
                            child: Text(
                              s.code.isEmpty
                                  ? 'SUB'
                                  : s.code.substring(
                                      0, s.code.length > 3 ? 3 : s.code.length),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.darkNavy,
                              ),
                            ),
                          ),
                          title: Text('${s.name} (${s.code})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${s.grade.isEmpty ? "All Classes" : s.grade} • Teacher: ${s.teacherName} • ${s.chapters.length} chapters',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _openSubjectForm(s),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColors.primaryRed),
                                onPressed: () async {
                                  final ok = await showConfirmDeleteDialog(
                                    context,
                                    title: 'Delete Subject',
                                    message: 'Delete ${s.name}?',
                                  );
                                  if (ok) {
                                    await AcademicExtrasRepository.deleteSubject(
                                        s.id);
                                  }
                                },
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
