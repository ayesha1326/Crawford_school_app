import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/class_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/class_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherClassesScreen extends StatelessWidget {
  const TeacherClassesScreen({Key? key}) : super(key: key);

  void _openClassDetail(
    BuildContext context, {
    required String classKey,
    required List<Student> students,
    required List<String> assignedSubjects,
    SchoolClass? classMeta,
  }) {
    final activeStudents = students
        .where((s) => s.status == 'Active')
        .toList()
      ..sort((a, b) => a.rollNumber.compareTo(b.rollNumber));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          classKey,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkNavy,
                          ),
                        ),
                        Text(
                          'Subjects: ${assignedSubjects.join(", ")} • ${activeStudents.length} student(s)${classMeta != null ? " • Incharge: ${classMeta.classTeacherName}" : ""}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.successGreen,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8)),
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pushNamed(context, AppRoutes.markAttendance,
                          arguments: classKey);
                    },
                    icon: const Icon(Icons.how_to_reg_rounded, size: 16),
                    label: const Text('Attendance',
                        style: TextStyle(fontSize: 12)),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryRed,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8)),
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pushNamed(context, AppRoutes.teacherMarks,
                          arguments: classKey);
                    },
                    icon: const Icon(Icons.grading_rounded, size: 16),
                    label:
                        const Text('Marks', style: TextStyle(fontSize: 12)),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pushNamed(context, AppRoutes.teacherDiary,
                          arguments: classKey);
                    },
                    icon: const Icon(Icons.auto_stories_rounded, size: 16),
                    label: const Text('Class Diary',
                        style: TextStyle(fontSize: 12)),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pushNamed(context, AppRoutes.teacherHomework,
                          arguments: classKey);
                    },
                    icon: const Icon(Icons.edit_note_rounded, size: 16),
                    label: const Text('Homework',
                        style: TextStyle(fontSize: 12)),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pushNamed(context, AppRoutes.createAssignment,
                          arguments: classKey);
                    },
                    icon: const Icon(Icons.assignment_rounded, size: 16),
                    label: const Text('Assignments',
                        style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const Divider(height: 20),
              Expanded(
                child: activeStudents.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.school_outlined,
                        title: 'No Students Enrolled',
                        message:
                            'No active students are enrolled in this class yet.',
                      )
                    : ListView.separated(
                        controller: scrollCtrl,
                        itemCount: activeStudents.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final st = activeStudents[idx];
                          return Card(
                            child: ListTile(
                              leading: UserAvatarWidget(
                                name: st.name,
                                photoUrl: st.photoUrl,
                                radius: 22,
                              ),
                              title: Text(
                                st.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              subtitle: Text(
                                'Roll No: ${st.rollNumber} • Adm: ${st.admissionNumber}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Chip(
                                label: Text(st.classDisplay,
                                    style: const TextStyle(fontSize: 11)),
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
      allowedRoles: const [PortalRole.teacher],
      child: AnimatedBuilder(
        animation: SessionController.instance,
        builder: (context, _) {
          final teacher = SessionController.instance.teacherProfile;
          final assignedClasses = teacher?.assignedClasses ?? const <String>[];
          final assignedSubjects =
              teacher?.assignedSubjects ?? const <String>[];

          return ResponsivePortalScaffold(
            title: 'My Assigned Classes',
            subtitle: 'Classes, sections, subjects & enrolled students',
            activeRoute: AppRoutes.teacherClasses,
            body: assignedClasses.isEmpty
                ? const EmptyStateView(
                    icon: Icons.meeting_room_outlined,
                    title: 'No Classes Assigned Yet',
                    message:
                        'Ask School Administration to assign classes and subjects to your profile.',
                  )
                : StreamBuilder<List<SchoolClass>>(
                    stream: ClassRepository.watchClasses(),
                    builder: (context, clsSnap) {
                      final classDocs = clsSnap.data ?? const [];
                      return StreamBuilder<List<Student>>(
                        stream: StudentRepository.watchStudentsForClassKeys(
                            assignedClasses),
                        builder: (context, stuSnap) {
                          if (stuSnap.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          if (stuSnap.hasError) {
                            return ErrorStateView(error: stuSnap.error!);
                          }
                          final allStudents = stuSnap.data ?? const [];

                          final classKeysToShow =
                              assignedClasses.contains('All Grades')
                                  ? classDocs.map((c) => c.displayName).toList()
                                  : assignedClasses;

                          if (classKeysToShow.isEmpty) {
                            return const EmptyStateView(
                              icon: Icons.meeting_room_outlined,
                              title: 'No Classes Configured',
                              message:
                                  'Classes configured by Administration will appear here.',
                            );
                          }

                          return GridView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: classKeysToShow.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: AppResponsive.gridColumns(
                                context,
                                mobile: 1,
                                tablet: 2,
                                desktop: 3,
                              ),
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              mainAxisExtent:
                                  AppResponsive.isMobile(context) ? 156 : 168,
                            ),
                            itemBuilder: (context, index) {
                              final ck = classKeysToShow[index];
                              final parts = ck.split('-');
                              final gradeName = parts.first;
                              final sectionName =
                                  parts.length > 1 ? parts.last : 'A';
                              final classStudents = allStudents
                                  .where((s) =>
                                      s.classDisplay == ck &&
                                      s.status == 'Active')
                                  .toList();
                              final meta = classDocs
                                  .where((c) => c.displayName == ck)
                                  .cast<SchoolClass?>()
                                  .firstOrNull;

                              return Card(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => _openClassDetail(
                                    context,
                                    classKey: ck,
                                    students: classStudents,
                                    assignedSubjects: assignedSubjects,
                                    classMeta: meta,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: AppColors.darkNavy,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  '$gradeName • Sec $sectionName',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Chip(
                                              label: Text(
                                                '${classStudents.length} Students',
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Subjects: ${assignedSubjects.isEmpty ? (meta?.subjects.join(", ") ?? "Assigned") : assignedSubjects.join(", ")}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              meta != null
                                                  ? 'Class Teacher: ${meta.classTeacherName} • ${meta.roomNumber}'
                                                  : 'Tap to open roster & actions',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.secondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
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
          );
        },
      ),
    );
  }
}
