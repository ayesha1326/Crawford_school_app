import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/class_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/data/repositories/class_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/data/repositories/teacher_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminClassesScreen extends StatefulWidget {
  const AdminClassesScreen({Key? key}) : super(key: key);

  @override
  State<AdminClassesScreen> createState() => _AdminClassesScreenState();
}

class _AdminClassesScreenState extends State<AdminClassesScreen> {
  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  Future<void> _openClassForm([SchoolClass? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    String grade = existing?.grade ?? 'Grade 1';
    String section = existing?.section ?? 'A';
    String teacherName = existing?.classTeacherName ?? '';
    String teacherId = existing?.classTeacherId ?? '';
    final roomCtrl = TextEditingController(text: existing?.roomNumber ?? '');
    final capCtrl = TextEditingController(
      text: (existing?.totalStudents ?? 35).toString(),
    );
    final subjectsCtrl = TextEditingController(
      text: existing?.subjects.join(', ') ?? '',
    );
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
                        isEditing ? 'Edit Class Section' : 'Create Class Section',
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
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
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: section,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Section *'),
                          items: AppConstants.sections
                              .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => section = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  StreamBuilder<List<Teacher>>(
                    stream: TeacherRepository.watchTeachers(),
                    builder: (context, tSnap) {
                      final teachers = tSnap.data ?? const [];
                      final valid = teachers.any((t) => t.id == teacherId);
                      return DropdownButtonFormField<String>(
                        value: valid ? teacherId : '',
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Class Incharge Teacher'),
                        items: [
                          const DropdownMenuItem(
                              value: '', child: Text('Unassigned')),
                          ...teachers.map((t) => DropdownMenuItem(
                                value: t.id,
                                child: Text('${t.name} (${t.subject})',
                                    overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setModalState(() {
                            teacherId = v;
                            if (v.isEmpty) {
                              teacherName = 'Unassigned';
                            } else {
                              teacherName = teachers
                                  .firstWhere((t) => t.id == v)
                                  .name;
                            }
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: roomCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Room No. *',
                            hintText: 'Room 101',
                          ),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Room number'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: capCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Capacity *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Capacity',
                            min: 1,
                            max: 200,
                            allowDecimal: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: subjectsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Subjects (comma separated) *',
                      hintText: 'English, Mathematics, Science, Urdu',
                    ),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Subjects'),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final subjects = subjectsCtrl.text
                                    .split(',')
                                    .map((s) => s.trim())
                                    .where((s) => s.isNotEmpty)
                                    .toList();
                                final model = SchoolClass(
                                  id: existing?.id ?? '',
                                  grade: grade,
                                  section: section,
                                  classTeacherId: teacherId,
                                  classTeacherName: teacherName.isEmpty
                                      ? 'Unassigned'
                                      : teacherName,
                                  roomNumber: roomCtrl.text.trim(),
                                  totalStudents: int.parse(capCtrl.text.trim()),
                                  subjects: subjects,
                                  academicSession: AppConstants.currentSession,
                                );
                                if (isEditing) {
                                  await ClassRepository.updateClass(model);
                                } else {
                                  await ClassRepository.createClass(model);
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? 'Class updated.'
                                        : 'Class section created.'),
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
                          : Text(isEditing ? 'Update Class' : 'Create Class'),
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

  Future<void> _confirmDelete(SchoolClass c) async {
    final ok = await showConfirmDeleteDialog(
      context,
      title: 'Delete Class Section',
      message: 'Delete ${c.displayName} (${c.roomNumber})?',
    );
    if (!ok) return;
    await ClassRepository.deleteClass(c);
  }

  void _showClassRosterSheet(SchoolClass c, List<Student> classStudents) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, controller) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${c.displayName} • Enrolled Students',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      Text(
                        'Incharge: ${c.classTeacherName} • ${classStudents.length} active student(s)',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.secondaryText),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: classStudents.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.school_outlined,
                        title: 'No Students Enrolled Here',
                        message:
                            'Add or assign students to this class & section in Student Management.',
                      )
                    : ListView.separated(
                        controller: controller,
                        itemCount: classStudents.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final st = classStudents[idx];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.accentNavyLight,
                                child: Text(
                                  st.rollNumber,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.darkNavy,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              title: Text(
                                '${st.name} (${st.effectiveStudentCode})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                              subtitle: Text(
                                '${st.studentEmail.isNotEmpty ? st.studentEmail : "No student email"} • ${st.isRegistered ? "Registered" : "Pending"}',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              trailing: Chip(
                                label: Text(st.status,
                                    style: const TextStyle(fontSize: 10)),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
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
        title: 'Classes & Sections',
        subtitle: 'Class sections, rooms, incharges & subjects',
        activeRoute: AppRoutes.adminClasses,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Class'),
                onPressed: () => _openClassForm(),
              )
            : null,
        body: StreamBuilder<List<SchoolClass>>(
          stream: ClassRepository.watchClasses(),
          builder: (context, classSnap) {
            if (classSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (classSnap.hasError) {
              return ErrorStateView(
                error: classSnap.error!,
                onRetry: () => setState(() {}),
              );
            }
            final classes = classSnap.data ?? const [];
            if (classes.isEmpty) {
              return EmptyStateView(
                icon: Icons.meeting_room_outlined,
                title: 'No Classes Created Yet',
                message: 'Create classes and sections to organize students and subjects.',
                actionLabel: _isAdmin ? 'Create First Class' : null,
                onAction: _isAdmin ? () => _openClassForm() : null,
              );
            }
            return StreamBuilder<List<Student>>(
              stream: StudentRepository.watchStudents(),
              builder: (context, stuSnap) {
                final students = stuSnap.data ?? const [];
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                  itemCount: classes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final c = classes[index];
                    final classStudents = students
                        .where((s) =>
                            (s.classId == c.id ||
                                (s.grade == c.grade &&
                                    s.section == c.section)) &&
                            s.status == 'Active')
                        .toList()
                      ..sort((a, b) => a.rollNumber.compareTo(b.rollNumber));
                    final enrolled = classStudents.length;
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _showClassRosterSheet(c, classStudents),
                        child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.darkNavy,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    c.displayName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Incharge: ${c.classTeacherName}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        '${c.roomNumber} • $enrolled / ${c.totalStudents} enrolled',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_isAdmin) ...[
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 20),
                                    onPressed: () => _openClassForm(c),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppColors.primaryRed, size: 20),
                                    onPressed: () => _confirmDelete(c),
                                  ),
                                ],
                              ],
                            ),
                            if (c.subjects.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: c.subjects
                                    .map((sub) => Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppColors.lightGrey,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            sub,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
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
