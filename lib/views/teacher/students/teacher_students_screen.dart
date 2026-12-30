import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherStudentsScreen extends StatefulWidget {
  const TeacherStudentsScreen({Key? key}) : super(key: key);

  @override
  State<TeacherStudentsScreen> createState() => _TeacherStudentsScreenState();
}

class _TeacherStudentsScreenState extends State<TeacherStudentsScreen> {
  String _searchQuery = '';
  String _classFilter = 'All';

  void _showStudentAcademicSheet(Student student) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    UserAvatarWidget(
                      name: student.name,
                      photoUrl: student.photoUrl,
                      radius: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(student.name,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800)),
                          Text(
                            '${student.classDisplay} • Roll ${student.rollNumber} • Adm ${student.admissionNumber}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.secondaryText),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
              ),
              const TabBar(
                isScrollable: true,
                labelColor: AppColors.primaryRed,
                unselectedLabelColor: AppColors.secondaryText,
                indicatorColor: AppColors.primaryRed,
                tabs: [
                  Tab(text: 'Attendance'),
                  Tab(text: 'Exam Marks'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    StreamBuilder<List<AttendanceRecordModel>>(
                      stream: AttendanceRepository.watchTargetAttendance(
                          student.id),
                      builder: (context, snap) {
                        final list = snap.data ?? const [];
                        if (list.isEmpty) {
                          return const EmptyStateView(
                            icon: Icons.event_available_outlined,
                            title: 'No Attendance Records',
                            message: 'Attendance history will appear here.',
                          );
                        }
                        return ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(14),
                          itemCount: list.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final r = list[i];
                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text(AppFormatters.formatDate(r.date)),
                                trailing: Chip(label: Text(r.status.label)),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    StreamBuilder<List<StudentExamMark>>(
                      stream: ExamRepository.watchMarks(studentId: student.id),
                      builder: (context, snap) {
                        final marks = snap.data ?? const [];
                        if (marks.isEmpty) {
                          return const EmptyStateView(
                            icon: Icons.grading_outlined,
                            title: 'No Marks Recorded',
                            message: 'Subject marks will appear here.',
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: marks.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final m = marks[i];
                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text('${m.subject} (${m.examName})'),
                                subtitle: Text(
                                    '${m.obtainedMarks}/${m.totalMarks} (${m.percentage.toStringAsFixed(1)}%)'),
                                trailing: Text(m.gradeLetter,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryRed)),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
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
    final teacher = SessionController.instance.teacherProfile;
    final assignedClasses = teacher?.assignedClasses ?? const <String>[];

    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: ResponsivePortalScaffold(
        title: 'My Assigned Students',
        subtitle: 'Class-wise roster of students in your assigned classes',
        activeRoute: AppRoutes.teacherStudents,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search by student name or roll number...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  if (assignedClasses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['All', ...assignedClasses].map((ck) {
                          final sel = _classFilter == ck;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(ck),
                              selected: sel,
                              selectedColor: AppColors.primaryRed,
                              labelStyle: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: sel ? Colors.white : AppColors.primaryText,
                              ),
                              onSelected: (_) =>
                                  setState(() => _classFilter = ck),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<Student>>(
                stream: StudentRepository.watchStudentsForClassKeys(
                    assignedClasses),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(error: snapshot.error!);
                  }
                  final all = (snapshot.data ?? const [])
                      .where((s) => s.status == 'Active')
                      .toList();
                  final q = _searchQuery.toLowerCase();
                  final filtered = all.where((s) {
                    final mClass = _classFilter == 'All' ||
                        s.classDisplay == _classFilter;
                    final mSearch = q.isEmpty ||
                        s.name.toLowerCase().contains(q) ||
                        s.rollNumber.toLowerCase().contains(q) ||
                        s.admissionNumber.toLowerCase().contains(q);
                    return mClass && mSearch;
                  }).toList()
                    ..sort((a, b) => a.rollNumber.compareTo(b.rollNumber));

                  if (assignedClasses.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.meeting_room_outlined,
                      title: 'No Assigned Classes',
                      message:
                          'Ask School Administration to assign classes to your teacher profile.',
                    );
                  }
                  if (all.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.school_outlined,
                      title: 'No Students Enrolled Yet',
                      message:
                          'No students have been added to your assigned classes yet.',
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Students',
                      message: 'Try another name, roll number, or class filter.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final s = filtered[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _showStudentAcademicSheet(s),
                          leading: UserAvatarWidget(
                            name: s.name,
                            photoUrl: s.photoUrl,
                            radius: 22,
                          ),
                          title: Text(s.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${s.classDisplay} • Roll ${s.rollNumber} • Adm ${s.admissionNumber}\nGuardian: ${s.parentName}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right_rounded),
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
