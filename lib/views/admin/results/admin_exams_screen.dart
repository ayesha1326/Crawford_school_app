import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/examination_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminExamsScreen extends StatefulWidget {
  const AdminExamsScreen({Key? key}) : super(key: key);

  @override
  State<AdminExamsScreen> createState() => _AdminExamsScreenState();
}

class _AdminExamsScreenState extends State<AdminExamsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedExamFilter = 'All';
  String _gradeFilter = 'All';
  String _sectionFilter = 'All';
  String _subjectFilter = 'All';
  String _sessionFilter = 'All';
  String _resultSearchQuery = '';

  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openCreateExamDialog([ExaminationModel? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final termCtrl = TextEditingController(text: existing?.term ?? 'Term 1');
    final dateCtrl = TextEditingController(
      text: existing?.examDate ?? AppFormatters.toDateKey(DateTime.now()),
    );
    final subjectsCtrl = TextEditingController(
      text: existing != null
          ? existing.subjects.map((s) => s.subjectName).join(', ')
          : 'English, Mathematics, Science, Urdu',
    );
    final totalMarksCtrl = TextEditingController(
      text: existing != null && existing.subjects.isNotEmpty
          ? existing.subjects.first.totalMarks.toStringAsFixed(0)
          : '100',
    );
    final passMarksCtrl = TextEditingController(
      text: existing != null && existing.subjects.isNotEmpty
          ? existing.subjects.first.passingMarks.toStringAsFixed(0)
          : '40',
    );
    final Set<String> grades =
        Set<String>.from(existing?.assignedGrades ?? const ['Grade 10']);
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Edit Examination' : 'Create Examination',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Examination Name *',
                      hintText: 'e.g. Mid-Term Examination 2026',
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Examination Name',
                      minLength: 2,
                      maxLength: 70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: termCtrl,
                          decoration: const InputDecoration(labelText: 'Term *'),
                          validator: (v) =>
                              FormValidators.requiredField(v, fieldName: 'Term'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: dateCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Start Date *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Start Date'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: totalMarksCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Total Marks *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Total marks',
                            min: 5,
                            max: 500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: passMarksCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Passing Marks *'),
                          validator: (v) {
                            final tot =
                                double.tryParse(totalMarksCtrl.text.trim()) ??
                                    100;
                            return FormValidators.validateNumericRange(
                              v,
                              fieldName: 'Passing marks',
                              min: 1,
                              max: tot,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: subjectsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Subjects (comma separated) *',
                    ),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Subjects'),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Assign to Classes *',
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: AppConstants.grades.map((g) {
                      final sel = grades.contains(g);
                      return FilterChip(
                        label: Text(g, style: const TextStyle(fontSize: 11)),
                        selected: sel,
                        selectedColor: AppColors.accentRedLight,
                        onSelected: (v) {
                          setModalState(() {
                            if (v) {
                              grades.add(g);
                            } else {
                              grades.remove(g);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              if (grades.isEmpty) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Select at least one class.'),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                                return;
                              }
                              setModalState(() => isSaving = true);
                              try {
                                final tot =
                                    double.parse(totalMarksCtrl.text.trim());
                                final pass =
                                    double.parse(passMarksCtrl.text.trim());
                                final subs = subjectsCtrl.text
                                    .split(',')
                                    .map((s) => s.trim())
                                    .where((s) => s.isNotEmpty)
                                    .map((s) => ExamSubjectConfig(
                                          subjectName: s,
                                          totalMarks: tot,
                                          passingMarks: pass,
                                        ))
                                    .toList();
                                final model = ExaminationModel(
                                  id: existing?.id ?? '',
                                  name: nameCtrl.text.trim(),
                                  term: termCtrl.text.trim(),
                                  academicSession: AppConstants.currentSession,
                                  assignedGrades: grades.toList(),
                                  subjects: subs,
                                  examDate: dateCtrl.text.trim(),
                                  isPublished: existing?.isPublished ?? false,
                                  isApproved: existing?.isApproved ?? false,
                                  createdBy:
                                      SessionController.instance.user?.uid ??
                                          '',
                                );
                                if (isEditing) {
                                  await ExamRepository.updateExamination(model);
                                } else {
                                  await ExamRepository.createExamination(model);
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? 'Examination updated.'
                                        : 'Examination created.'),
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
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.2, color: Colors.white),
                            )
                          : Text(isEditing
                              ? 'Update Examination'
                              : 'Create Examination'),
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

  Future<void> _openEditMarkDialog(StudentExamMark mark) async {
    final formKey = GlobalKey<FormState>();
    final obtCtrl =
        TextEditingController(text: mark.obtainedMarks.toStringAsFixed(0));
    final remarksCtrl = TextEditingController(text: mark.remarks);
    bool isApproved = mark.isApproved;
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text('Review Marks: ${mark.studentName}'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${mark.examName} • ${mark.subject} (Max ${mark.totalMarks.toStringAsFixed(0)})',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondaryText),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: obtCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Obtained Marks *'),
                  validator: (v) =>
                      FormValidators.validateObtainedMarks(v, mark.totalMarks),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: remarksCtrl,
                  decoration: const InputDecoration(labelText: 'Remarks'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Approved'),
                  value: isApproved,
                  onChanged: (v) => setDlgState(() => isApproved = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDlgState(() => isSaving = true);
                      try {
                        await ExamRepository.saveMark(mark.copyWith(
                          obtainedMarks: double.parse(obtCtrl.text.trim()),
                          remarks: remarksCtrl.text.trim(),
                          isApproved: isApproved,
                        ));
                        if (!mounted) return;
                        Navigator.pop(ctx);
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                                FirestoreErrorHandler.messageFromException(e)),
                            backgroundColor: AppColors.primaryRed,
                          ),
                        );
                      } finally {
                        if (context.mounted) {
                          setDlgState(() => isSaving = false);
                        }
                      }
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Examinations & Results',
        subtitle: 'Manage exams, review marks & publish report cards',
        activeRoute: AppRoutes.adminExams,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('New Exam'),
                onPressed: () => _openCreateExamDialog(),
              )
            : null,
        bottomTabBar: TabBar(
          controller: _tabController,
          isScrollable: AppResponsive.isMobile(context),
          labelColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          unselectedLabelColor: AppResponsive.isDesktop(context)
              ? AppColors.secondaryText
              : Colors.white70,
          indicatorColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          tabs: const [
            Tab(text: 'Examinations'),
            Tab(text: 'Uploaded Marks'),
          ],
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildExamsTab(),
            _buildMarksTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildExamsTab() {
    return StreamBuilder<List<ExaminationModel>>(
      stream: ExamRepository.watchExaminations(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorStateView(error: snapshot.error!);
        }
        final exams = snapshot.data ?? const [];
        if (exams.isEmpty) {
          return EmptyStateView(
            icon: Icons.grading_rounded,
            title: 'No Examinations Created Yet',
            message:
                'Create examinations to define subjects, total marks, and publish results.',
            actionLabel: _isAdmin ? 'Create First Exam' : null,
            onAction: _isAdmin ? () => _openCreateExamDialog() : null,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
          itemCount: exams.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final exam = exams[index];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            exam.name,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: exam.isPublished
                                ? AppColors.successLight
                                : AppColors.warningLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            exam.isPublished ? 'PUBLISHED' : 'DRAFT',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: exam.isPublished
                                  ? AppColors.successGreen
                                  : AppColors.warningAmber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${exam.term} • Date: ${exam.examDate} • Classes: ${exam.assignedGrades.join(", ")}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Subjects: ${exam.subjects.map((s) => "${s.subjectName} (${s.totalMarks.toInt()})").join(", ")}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    if (_isAdmin) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: const Text('Edit'),
                            onPressed: () => _openCreateExamDialog(exam),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.delete_outline,
                                size: 17, color: AppColors.primaryRed),
                            label: const Text('Delete',
                                style: TextStyle(color: AppColors.primaryRed)),
                            onPressed: () async {
                              final ok = await showConfirmDeleteDialog(
                                context,
                                title: 'Delete Examination',
                                message:
                                    'Delete "${exam.name}" and all its uploaded marks?',
                              );
                              if (ok) {
                                await ExamRepository.deleteExamination(exam);
                              }
                            },
                          ),
                          const SizedBox(width: 6),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: exam.isPublished
                                  ? AppColors.darkNavy
                                  : AppColors.successGreen,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                            ),
                            onPressed: () =>
                                ExamRepository.togglePublishExamination(
                                    exam, !exam.isPublished),
                            child: Text(
                              exam.isPublished ? 'Unpublish' : 'Publish Results',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMarksTab() {
    return Column(
      children: [
        StreamBuilder<List<ExaminationModel>>(
          stream: ExamRepository.watchExaminations(),
          builder: (context, exSnap) {
            final exams = exSnap.data ?? const [];
            final subjects = <String>{
              'All',
              for (final e in exams) ...e.subjects.map((s) => s.subjectName),
            }.toList();
            if (!subjects.contains(_subjectFilter)) _subjectFilter = 'All';

            final sessions = <String>{
              'All',
              AppConstants.currentSession,
              ...exams.map((e) => e.academicSession).where((s) => s.isNotEmpty),
            }.toList();
            if (!sessions.contains(_sessionFilter)) _sessionFilter = 'All';

            return Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) =>
                        setState(() => _resultSearchQuery = v.trim()),
                    decoration: const InputDecoration(
                      hintText:
                          'Search by student name, roll no., or teacher...',
                      prefixIcon: Icon(Icons.search_rounded),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final examDropdown = DropdownButtonFormField<String>(
                        value: exams.any((e) => e.id == _selectedExamFilter)
                            ? _selectedExamFilter
                            : 'All',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Examination',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        items: [
                          const DropdownMenuItem(
                              value: 'All', child: Text('All Exams')),
                          ...exams.map((e) => DropdownMenuItem(
                                value: e.id,
                                child: Text(e.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12)),
                              )),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedExamFilter = v);
                          }
                        },
                      );
                      final gradeDropdown = DropdownButtonFormField<String>(
                        value: _gradeFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Class',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        items: ['All', ...AppConstants.grades]
                            .map((g) => DropdownMenuItem(
                                value: g,
                                child: Text(g,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12))))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _gradeFilter = v);
                        },
                      );
                      final sectionDropdown = DropdownButtonFormField<String>(
                        value: _sectionFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Section',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        items: ['All', ...AppConstants.sections]
                            .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(s,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12))))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _sectionFilter = v);
                        },
                      );

                      if (constraints.maxWidth < 400) {
                        return Column(
                          children: [
                            examDropdown,
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(child: gradeDropdown),
                                const SizedBox(width: 8),
                                Expanded(child: sectionDropdown),
                              ],
                            ),
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: examDropdown),
                          const SizedBox(width: 8),
                          Expanded(child: gradeDropdown),
                          const SizedBox(width: 8),
                          Expanded(child: sectionDropdown),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _subjectFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Subject',
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                          ),
                          items: subjects
                              .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _subjectFilter = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _sessionFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Session',
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                          ),
                          items: sessions
                              .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s,
                                      style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _sessionFilter = v);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<List<StudentExamMark>>(
            stream: ExamRepository.watchMarks(
              examId: _selectedExamFilter == 'All' ? null : _selectedExamFilter,
              grade: _gradeFilter,
              section: _sectionFilter,
              subject: _subjectFilter,
              academicSession: _sessionFilter,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ErrorStateView(error: snapshot.error!);
              }
              final q = _resultSearchQuery.toLowerCase();
              final marks = (snapshot.data ?? const []).where((m) {
                if (q.isEmpty) return true;
                return m.studentName.toLowerCase().contains(q) ||
                    m.rollNumber.toLowerCase().contains(q) ||
                    m.teacherName.toLowerCase().contains(q) ||
                    m.subject.toLowerCase().contains(q);
              }).toList();
              if (marks.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.assessment_outlined,
                  title: 'No Matching Results Found',
                  message:
                      'Try clearing filters or wait for teachers to upload marks.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: marks.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final m = marks[index];
                  return Card(
                    child: ListTile(
                      onTap: _isAdmin ? () => _openEditMarkDialog(m) : null,
                      title: Text(
                        '${m.studentName} • ${m.subject}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${m.examName} (${m.academicSession}) • ${m.grade}-${m.section} (Roll ${m.rollNumber})\nMarks: ${m.obtainedMarks.toStringAsFixed(1)} / ${m.totalMarks.toStringAsFixed(0)} (${m.percentage.toStringAsFixed(1)}%) • By ${m.teacherName.isEmpty ? "Teacher" : m.teacherName} • ${m.isPublished ? "Published" : (m.isApproved ? "Approved" : "Pending Review")}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      isThreeLine: true,
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: m.isPassed
                              ? AppColors.successLight
                              : AppColors.accentRedLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          m.gradeLetter,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: m.isPassed
                                ? AppColors.successGreen
                                : AppColors.primaryRed,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
