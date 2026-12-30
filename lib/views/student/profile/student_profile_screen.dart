import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/class_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/class_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentProfileScreen extends StatelessWidget {
  const StudentProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.student, PortalRole.parent],
      child: AnimatedBuilder(
        animation: SessionController.instance,
        builder: (context, _) {
          final student = SessionController.instance.selectedChild;
          final isParent = SessionController.instance.role == PortalRole.parent;

          return ResponsivePortalScaffold(
            title: isParent ? 'Child Profile' : 'My Profile & Academics',
            subtitle: student?.classDisplay ?? 'Student Profile',
            activeRoute: isParent
                ? AppRoutes.parentChildren
                : AppRoutes.studentProfile,
            body: student == null
                ? const EmptyStateView(
                    icon: Icons.person_outline_rounded,
                    title: 'No Student Profile Linked',
                    message: 'Student details will appear here once linked.',
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                UserAvatarWidget(
                                  name: student.name,
                                  photoUrl: student.photoUrl,
                                  radius: 44,
                                  backgroundColor: AppColors.primaryRed,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  student.name,
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${student.classDisplay} • Roll No: ${student.rollNumber} • Adm: ${student.admissionNumber}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.secondaryText),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        StreamBuilder<List<SchoolClass>>(
                          stream: ClassRepository.watchClasses(),
                          builder: (context, clsSnap) {
                            final matchedClass = (clsSnap.data ?? const [])
                                .where((c) =>
                                    c.displayName == student.classDisplay)
                                .cast<SchoolClass?>()
                                .firstOrNull;
                            return Card(
                              child: Column(
                                children: [
                                  _row('Full Name', student.name),
                                  const Divider(height: 1),
                                  _row('Student Code',
                                      student.effectiveStudentCode),
                                  const Divider(height: 1),
                                  _row('Admission Number',
                                      student.admissionNumber),
                                  const Divider(height: 1),
                                  _row('Roll Number', student.rollNumber),
                                  const Divider(height: 1),
                                  _row('Class & Section', student.classDisplay),
                                  const Divider(height: 1),
                                  _row('Academic Session',
                                      student.academicSession),
                                  const Divider(height: 1),
                                  _row(
                                      'Class Teacher',
                                      matchedClass?.classTeacherName ??
                                          'Assigned by Administration'),
                                  const Divider(height: 1),
                                  _row('Admission Date',
                                      student.admissionDate),
                                  const Divider(height: 1),
                                  _row('Date of Birth', student.dateOfBirth),
                                  const Divider(height: 1),
                                  _row('Gender', student.gender),
                                  const Divider(height: 1),
                                  _row('Blood Group', student.bloodGroup),
                                  const Divider(height: 1),
                                  _row('Student Email', student.studentEmail),
                                  const Divider(height: 1),
                                  _row(
                                      'Monthly Fee',
                                      AppFormatters.pkr(student.monthlyFee)),
                                  const Divider(height: 1),
                                  _row('Guardian Name', student.parentName),
                                  const Divider(height: 1),
                                  _row('Guardian Phone', student.parentPhone),
                                  const Divider(height: 1),
                                  _row('Emergency Contact',
                                      student.emergencyContact),
                                  const Divider(height: 1),
                                  _row('Home Address', student.address),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        if (!isParent)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.pushNamed(
                                  context, AppRoutes.changePassword),
                              icon: const Icon(Icons.lock_reset_rounded),
                              label: const Text('Change Password'),
                            ),
                          ),
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.secondaryText)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryText),
            ),
          ),
        ],
      ),
    );
  }
}
