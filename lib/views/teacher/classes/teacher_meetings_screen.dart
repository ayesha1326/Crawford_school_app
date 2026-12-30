import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/parent_meeting_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/teacher/teacher_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherMeetingsScreen extends StatelessWidget {
  const TeacherMeetingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final user = SessionController.instance.user;
    final vm = context.watch<TeacherViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: ResponsivePortalScaffold(
        title: 'Parent Meeting Requests',
        subtitle: 'Review and confirm scheduled parent-teacher meetings',
        activeRoute: AppRoutes.teacherMeetings,
        body: StreamBuilder<List<ParentMeetingModel>>(
          stream: vm.watchParentMeetings(user?.uid ?? ''),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ErrorStateView(error: snap.error!);
            }
            final meetings = snap.data ?? const [];
            if (meetings.isEmpty) {
              return const EmptyStateView(
                icon: Icons.people_outline_rounded,
                title: 'No Parent Meeting Requests',
                message: 'Meeting requests from parents will appear here.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: meetings.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final m = meetings[index];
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
                                '${m.parentName}${m.studentName.isNotEmpty ? " (Parent of ${m.studentName})" : ""}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                            ),
                            Chip(label: Text(m.status.toUpperCase())),
                          ],
                        ),
                        Text(
                          '${m.meetingDate} • ${m.slot}\nAgenda: ${m.agenda}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        if (m.status == 'pending') ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => vm.respondToMeeting(
                                  meetingId: m.id,
                                  status: 'declined',
                                ),
                                child: const Text('Decline',
                                    style: TextStyle(color: AppColors.primaryRed)),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.successGreen),
                                onPressed: () => vm.respondToMeeting(
                                  meetingId: m.id,
                                  status: 'approved',
                                ),
                                child: const Text('Approve'),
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
        ),
      ),
    );
  }
}
