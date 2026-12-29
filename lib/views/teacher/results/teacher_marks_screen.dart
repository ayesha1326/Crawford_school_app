import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/examination_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_settings_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/data/repositories/settings_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/viewmodels/results/results_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherMarksScreen extends StatefulWidget {
  const TeacherMarksScreen({Key? key}) : super(key: key);

  @override
  State<TeacherMarksScreen> createState() => _TeacherMarksScreenState();
}

class _TeacherMarksScreenState extends State<TeacherMarksScreen> {
  String? _selectedExamId;
  String? _selectedClassKey;
  String? _selectedSubject;
  String _searchQuery = '';
  bool _initializedArgs = false;

  // Controllers keyed by "${examId}_${studentId}_${subject}"
  final Map<String, TextEditingController> _marksCtrls = {};
  final Map<String, TextEditingController> _remarksCtrls = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedArgs) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is String && arg.isNotEmpty) {
        _selectedClassKey = arg;
      }
      _initializedArgs = true;
    }
  }

  @override
  void dispose() {
    for (final c in _marksCtrls.values) {
      c.dispose();
    }
    for (final c in _remarksCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _rowKey(String examId, String studentId, String subject) =>
      '${examId}_${studentId}_$subject';

  TextEditingController _marksCtrlFor(
    String key,
    StudentExamMark? existing,
  ) {
    return _marksCtrls.putIfAbsent(
      key,
      () => TextEditingController(
        text: existing != null ? existing.obtainedMarks.toStringAsFixed(0) : '',
      ),
    );
  }

  TextEditingController _remarksCtrlFor(
    String key,
    StudentExamMark? existing,
  ) {
    return _remarksCtrls.putIfAbsent(
      key,
      () => TextEditingController(text: existing?.remarks ?? ''),
    );
  }

  Future<void> _saveAllMarks({
    required ExaminationModel exam,
    required List<Student> students,
    required String subject,
    required double totalMarks,
    required double passingMarks,
    required Map<String, StudentExamMark> existingByStudent,
    required bool autoPublish,
  }) async {
    final user = SessionController.instance.user;
    final teacher = SessionController.instance.teacherProfile;
    final List<StudentExamMark> toSave = [];

    for (final st in students) {
      final k = _rowKey(exam.id, st.id, subject);
      final raw = _marksCtrls[k]?.text.trim() ?? '';
      if (raw.isEmpty) continue;
      final val = double.tryParse(raw);
      if (val == null || val < 0 || val > totalMarks) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Invalid marks for ${st.name} (Roll ${st.rollNumber}): must be 0 – ${totalMarks.toInt()}'),
            backgroundColor: AppColors.primaryRed,
          ),
        );
        return;
      }
      final existing = existingByStudent[st.id];
      final shouldPublish = autoPublish || exam.isPublished;

      toSave.add(StudentExamMark(
        id: existing?.id ?? '',
        examId: exam.id,
        examName: exam.name,
        academicSession: st.academicSession.isNotEmpty
            ? st.academicSession
            : exam.academicSession,
        studentId: st.id,
        studentUid: st.uid,
        studentName: st.name,
        rollNumber: st.rollNumber,
        grade: st.grade,
        section: st.section,
        classId: st.classId,
        sectionId: st.sectionId,
        subject: subject,
        subjectId: subject,
        totalMarks: totalMarks,
        passingMarks: passingMarks,
        obtainedMarks: val,
        remarks: _remarksCtrls[k]?.text.trim() ?? '',
        teacherUid: user?.uid ?? '',
        teacherId: teacher?.id ?? '',
        teacherName: user?.name ?? 'Teacher',
        isApproved: existing?.isApproved ?? false,
        isPublished: shouldPublish,
        publicationStatus: shouldPublish ? 'published' : 'draft',
      ));
    }

    if (toSave.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter marks for at least one student before saving.'),
          backgroundColor: AppColors.warningAmber,
        ),
      );
      return;
    }

    final vm = context.read<ResultsViewModel>();
    final ok = await vm.saveBatchMarks(toSave);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Saved marks for ${toSave.length} student(s) in ${exam.name} ($subject).'
            : (vm.errorMessage ?? 'Unable to save marks.')),
        backgroundColor: ok ? AppColors.successGreen : AppColors.primaryRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teacher = SessionController.instance.teacherProfile;
    final assignedClasses = teacher?.assignedClasses ?? const <String>[];
    final assignedSubjects = teacher?.assignedSubjects ?? const <String>[];
    final vm = context.watch<ResultsViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: ResponsivePortalScaffold(
        title: 'Upload & Manage Marks',
        subtitle: 'Roll-number-wise marks entry linked directly to student accounts',
        activeRoute: AppRoutes.teacherMarks,
        actions: [
          IconButton(
            icon: const Icon(Icons.assessment_outlined),
            tooltip: 'View Uploaded Results',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.teacherResults),
          ),
        ],
        body: assignedClasses.isEmpty
            ? const EmptyStateView(
                icon: Icons.meeting_room_outlined,
                title: 'No Assigned Classes',
                message:
                    'You can enter marks only for classes and subjects assigned to you.',
              )
            : StreamBuilder<SchoolSettingsModel>(
                stream: SettingsRepository.watchSettings(),
                builder: (context, setSnap) {
                  final settings = setSnap.data ?? const SchoolSettingsModel();
                  return StreamBuilder<List<ExaminationModel>>(
                    stream: ExamRepository.watchExaminations(),
                    builder: (context, exSnap) {
                      if (exSnap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (exSnap.hasError) {
                        return ErrorStateView(error: exSnap.error!);
                      }
                      final exams = exSnap.data ?? const [];
                      if (exams.isEmpty) {
                        return const EmptyStateView(
                          icon: Icons.grading_rounded,
                          title: 'No Examinations Available',
                          message:
                              'Examinations must be created by School Administration before marks can be uploaded.',
                        );
                      }

                      final selectedExam = exams.firstWhere(
                        (e) => e.id == _selectedExamId,
                        orElse: () => exams.first,
                      );
                      _selectedExamId ??= selectedExam.id;
                      _selectedClassKey ??= assignedClasses.first;

                      final examSubjectNames =
                          selectedExam.subjects.map((s) => s.subjectName).toList();
                      final effectiveSubjects = assignedSubjects.isNotEmpty
                          ? examSubjectNames
                              .where((s) => assignedSubjects.any(
                                  (a) => a.toLowerCase() == s.toLowerCase()))
                              .toList()
                          : examSubjectNames;

                      if (_selectedSubject == null ||
                          !effectiveSubjects.contains(_selectedSubject)) {
                        _selectedSubject = effectiveSubjects.isNotEmpty
                            ? effectiveSubjects.first
                            : null;
                      }

                      final subjectConfig = selectedExam.subjects.firstWhere(
                        (s) => s.subjectName == _selectedSubject,
                        orElse: () => const ExamSubjectConfig(
                          subjectName: '',
                          totalMarks: 100,
                          passingMarks: 40,
                        ),
                      );

                      return Column(
                        children: [
                          Container(
                            color: AppColors.cardWhite,
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  value: selectedExam.id,
                                  decoration: const InputDecoration(
                                      labelText: 'Examination'),
                                  items: exams
                                      .map((e) => DropdownMenuItem(
                                            value: e.id,
                                            child: Text(
                                                '${e.name} (${e.term})${e.isPublished ? " • Published" : ""}',
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _selectedExamId = v);
                                    }
                                  },
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        value: assignedClasses
                                                .contains(_selectedClassKey)
                                            ? _selectedClassKey
                                            : assignedClasses.first,
                                        decoration: const InputDecoration(
                                            labelText: 'Assigned Class'),
                                        items: assignedClasses
                                            .map((c) => DropdownMenuItem(
                                                value: c,
                                                child: Text(c,
                                                    overflow:
                                                        TextOverflow.ellipsis)))
                                            .toList(),
                                        onChanged: (v) {
                                          if (v != null) {
                                            setState(() => _selectedClassKey = v);
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        value: effectiveSubjects
                                                .contains(_selectedSubject)
                                            ? _selectedSubject
                                            : (effectiveSubjects.isNotEmpty
                                                ? effectiveSubjects.first
                                                : null),
                                        decoration: const InputDecoration(
                                            labelText: 'Assigned Subject'),
                                        items: effectiveSubjects
                                            .map((s) => DropdownMenuItem(
                                                value: s,
                                                child: Text(s,
                                                    overflow:
                                                        TextOverflow.ellipsis)))
                                            .toList(),
                                        onChanged: (v) {
                                          if (v != null) {
                                            setState(() => _selectedSubject = v);
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  onChanged: (v) =>
                                      setState(() => _searchQuery = v.trim()),
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Search student by name or roll number...',
                                    prefixIcon: Icon(Icons.search_rounded),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          Expanded(
                            child: _selectedSubject == null
                                ? EmptyStateView(
                                    icon: Icons.menu_book_outlined,
                                    title: 'No Matching Assigned Subjects',
                                    message: assignedSubjects.isEmpty
                                        ? 'No subjects are configured for this examination.'
                                        : 'This exam does not include your assigned subjects (${assignedSubjects.join(", ")}).',
                                  )
                                : StreamBuilder<List<Student>>(
                                    stream: StudentRepository
                                        .watchStudentsForClassKeys(
                                      [_selectedClassKey ?? assignedClasses.first],
                                    ),
                                    builder: (context, stuSnap) {
                                      if (stuSnap.hasError) {
                                        return ErrorStateView(
                                            error: stuSnap.error!);
                                      }
                                      if (stuSnap.connectionState ==
                                          ConnectionState.waiting) {
                                        return const Center(
                                            child: CircularProgressIndicator());
                                      }
                                      final allStudents = (stuSnap.data ?? const [])
                                          .where((s) => s.status == 'Active')
                                          .toList()
                                        ..sort((a, b) => a.rollNumber
                                            .compareTo(b.rollNumber));

                                      if (allStudents.isEmpty) {
                                        return const EmptyStateView(
                                          icon: Icons.school_outlined,
                                          title: 'No Students in Class',
                                          message:
                                              'No active students found for this class.',
                                        );
                                      }

                                      final q = _searchQuery.toLowerCase();
                                      final visibleStudents = q.isEmpty
                                          ? allStudents
                                          : allStudents
                                              .where((s) =>
                                                  s.name
                                                      .toLowerCase()
                                                      .contains(q) ||
                                                  s.rollNumber
                                                      .toLowerCase()
                                                      .contains(q))
                                              .toList();

                                      return StreamBuilder<List<StudentExamMark>>(
                                        stream: ExamRepository.watchMarks(
                                          examId: selectedExam.id,
                                          subject: _selectedSubject,
                                        ),
                                        builder: (context, mrkSnap) {
                                          if (mrkSnap.hasError) {
                                            return ErrorStateView(
                                                error: mrkSnap.error!);
                                          }
                                          if (mrkSnap.connectionState ==
                                              ConnectionState.waiting) {
                                            return const Center(
                                                child:
                                                    CircularProgressIndicator());
                                          }
                                          final marksByStudent =
                                              <String, StudentExamMark>{
                                            for (final m in (mrkSnap.data ??
                                                const <StudentExamMark>[]))
                                              m.studentId: m
                                          };

                                          return Column(
                                            children: [
                                              Container(
                                                color: AppColors.lightGrey,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 14,
                                                        vertical: 8),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        'Max: ${subjectConfig.totalMarks.toInt()} | Pass: ${subjectConfig.passingMarks.toInt()} • ${allStudents.length} Students',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      '${marksByStudent.length} Saved',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: AppColors
                                                            .successGreen,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Expanded(
                                                child: ListView.separated(
                                                  padding:
                                                      const EdgeInsets.all(14),
                                                  itemCount:
                                                      visibleStudents.length,
                                                  separatorBuilder: (_, __) =>
                                                      const SizedBox(height: 8),
                                                  itemBuilder:
                                                      (context, index) {
                                                    final st =
                                                        visibleStudents[index];
                                                    final existing =
                                                        marksByStudent[st.id];
                                                    final k = _rowKey(
                                                        selectedExam.id,
                                                        st.id,
                                                        _selectedSubject!);
                                                    final obtCtrl =
                                                        _marksCtrlFor(
                                                            k, existing);
                                                    final remCtrl =
                                                        _remarksCtrlFor(
                                                            k, existing);
                                                    final parsed = double
                                                        .tryParse(obtCtrl.text
                                                            .trim());
                                                    final pct = parsed != null &&
                                                            subjectConfig
                                                                    .totalMarks >
                                                                0
                                                        ? (parsed /
                                                                subjectConfig
                                                                    .totalMarks) *
                                                            100
                                                        : null;
                                                    final grade = pct != null
                                                        ? AppFormatters
                                                            .gradeLetter(pct)
                                                        : '—';

                                                    return Card(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .all(12),
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Row(
                                                              children: [
                                                                CircleAvatar(
                                                                  radius: 16,
                                                                  backgroundColor:
                                                                      AppColors
                                                                          .darkNavy,
                                                                  child: Text(
                                                                    st.rollNumber,
                                                                    style: const TextStyle(
                                                                        color: Colors
                                                                            .white,
                                                                        fontSize:
                                                                            11,
                                                                        fontWeight:
                                                                            FontWeight.w800),
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                    width: 10),
                                                                Expanded(
                                                                  child: Column(
                                                                    crossAxisAlignment:
                                                                        CrossAxisAlignment
                                                                            .start,
                                                                    children: [
                                                                      Text(
                                                                        st.name,
                                                                        style: const TextStyle(
                                                                            fontWeight:
                                                                                FontWeight.w700,
                                                                            fontSize:
                                                                                14),
                                                                      ),
                                                                      Text(
                                                                        'Roll ${st.rollNumber} • ${st.classDisplay}',
                                                                        style: const TextStyle(
                                                                            fontSize:
                                                                                11,
                                                                            color:
                                                                                AppColors.secondaryText),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                                Container(
                                                                  padding: const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          10,
                                                                      vertical:
                                                                          4),
                                                                  decoration:
                                                                      BoxDecoration(
                                                                    color: existing !=
                                                                            null
                                                                        ? AppColors
                                                                            .successLight
                                                                        : AppColors
                                                                            .lightGrey,
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            8),
                                                                  ),
                                                                  child: Text(
                                                                    pct != null
                                                                        ? '${pct.toStringAsFixed(0)}% ($grade)'
                                                                        : 'Pending',
                                                                    style:
                                                                        TextStyle(
                                                                      fontSize:
                                                                          11,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w800,
                                                                      color: existing !=
                                                                              null
                                                                          ? AppColors
                                                                              .successGreen
                                                                          : AppColors
                                                                              .secondaryText,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            const SizedBox(
                                                                height: 10),
                                                            Row(
                                                              children: [
                                                                Expanded(
                                                                  flex: 2,
                                                                  child:
                                                                      TextField(
                                                                    controller:
                                                                        obtCtrl,
                                                                    keyboardType:
                                                                        TextInputType
                                                                            .number,
                                                                    onChanged:
                                                                        (_) => setState(
                                                                            () {}),
                                                                    decoration:
                                                                        InputDecoration(
                                                                      labelText:
                                                                          'Marks / ${subjectConfig.totalMarks.toInt()}',
                                                                      isDense:
                                                                          true,
                                                                    ),
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                    width: 10),
                                                                Expanded(
                                                                  flex: 3,
                                                                  child:
                                                                      TextField(
                                                                    controller:
                                                                        remCtrl,
                                                                    decoration:
                                                                        const InputDecoration(
                                                                      labelText:
                                                                          'Remarks (optional)',
                                                                      isDense:
                                                                          true,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(14),
                                                color: AppColors.cardWhite,
                                                child: SizedBox(
                                                  width: double.infinity,
                                                  child: ElevatedButton.icon(
                                                    onPressed: vm.isSaving
                                                        ? null
                                                        : () => _saveAllMarks(
                                                              exam:
                                                                  selectedExam,
                                                              students:
                                                                  allStudents,
                                                              subject:
                                                                  _selectedSubject!,
                                                              totalMarks:
                                                                  subjectConfig
                                                                      .totalMarks,
                                                              passingMarks:
                                                                  subjectConfig
                                                                      .passingMarks,
                                                              existingByStudent:
                                                                  marksByStudent,
                                                              autoPublish: settings
                                                                  .autoPublishTeacherMarks,
                                                            ),
                                                    icon: vm.isSaving
                                                        ? const SizedBox(
                                                            width: 18,
                                                            height: 18,
                                                            child: CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                                color: Colors
                                                                    .white),
                                                          )
                                                        : const Icon(
                                                            Icons.save_rounded),
                                                    label: Text(vm.isSaving
                                                        ? 'Saving Marks...'
                                                        : 'Save & Sync Class Marks'),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
