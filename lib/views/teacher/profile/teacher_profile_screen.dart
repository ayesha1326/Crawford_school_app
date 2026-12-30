import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherProfileScreen extends StatelessWidget {
  const TeacherProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: AnimatedBuilder(
        animation: SessionController.instance,
        builder: (context, _) {
          final user = SessionController.instance.user;
          final t = SessionController.instance.teacherProfile;

          return ResponsivePortalScaffold(
            title: 'My Faculty Profile',
            subtitle: t?.designation ?? 'Teacher Account',
            activeRoute: AppRoutes.teacherProfile,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          UserAvatarWidget(
                            name: t?.name ?? user?.name ?? 'Teacher',
                            photoUrl: t?.photoUrl ?? user?.photoUrl ?? '',
                            radius: 44,
                            backgroundColor: AppColors.primaryRed,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            t?.name ?? user?.name ?? 'Teacher',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t != null
                                ? '${t.designation} • ${t.employeeId}'
                                : (user?.email ?? ''),
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.secondaryText),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Column(
                      children: [
                        _row('Email', t?.email ?? user?.email ?? '—'),
                        const Divider(height: 1),
                        _row('Phone', t?.phone ?? user?.phone ?? '—'),
                        const Divider(height: 1),
                        _row('Qualification', t?.qualification ?? '—'),
                        const Divider(height: 1),
                        _row(
                          'Assigned Subjects',
                          (t?.assignedSubjects.isNotEmpty ?? false)
                              ? t!.assignedSubjects.join(', ')
                              : (t?.subject ?? '—'),
                        ),
                        const Divider(height: 1),
                        _row(
                          'Assigned Classes',
                          (t?.assignedClasses.isNotEmpty ?? false)
                              ? t!.assignedClasses.join(', ')
                              : 'None assigned yet',
                        ),
                        const Divider(height: 1),
                        _row('Joining Date', t?.joiningDate ?? '—'),
                        const Divider(height: 1),
                        _row('Status', t?.employmentStatus ?? 'Active'),
                        if (t != null && t.responsibilities.isNotEmpty) ...[
                          const Divider(height: 1),
                          _row('Responsibilities', t.responsibilities),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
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
