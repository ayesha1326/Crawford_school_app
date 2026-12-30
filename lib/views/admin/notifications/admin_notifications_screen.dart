import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/notification_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/notifications/notifications_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({Key? key}) : super(key: key);

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  Future<void> _openComposer() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String targetRole = 'all';
    String category = 'General';
    String classKey = '';

    final classOptions = [
      '',
      for (final g in AppConstants.grades)
        for (final s in AppConstants.sections) '$g-$s',
    ];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: const Text('Send Notification'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Title'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: targetRole,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Audience *'),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Everyone')),
                      DropdownMenuItem(
                          value: 'student', child: Text('Students')),
                      DropdownMenuItem(value: 'parent', child: Text('Parents')),
                      DropdownMenuItem(
                          value: 'teacher', child: Text('Teachers')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDlgState(() => targetRole = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const ['General', 'Academic', 'Attendance', 'Results', 'Fees']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDlgState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: classKey,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Class Filter (Optional)'),
                    items: classOptions
                        .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c.isEmpty ? 'All Classes' : c),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDlgState(() => classKey = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bodyCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Message *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Message'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final user = SessionController.instance.user;
                final vm = this.context.read<NotificationsViewModel>();
                final ok = await vm.sendNotification(
                  AppNotificationModel(
                    title: titleCtrl.text.trim(),
                    body: bodyCtrl.text.trim(),
                    category: category,
                    targetRole: targetRole,
                    classKey: classKey,
                    createdByUid: user?.uid ?? '',
                    createdByName: user?.name ?? 'Admin',
                  ),
                );
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Notification dispatched.'
                        : (vm.errorMessage ?? 'Failed to send.')),
                    backgroundColor:
                        ok ? AppColors.successGreen : AppColors.primaryRed,
                  ),
                );
              },
              child: const Text('Send'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotificationsViewModel>();
    final uid = SessionController.instance.user?.uid ?? '';

    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Notifications Center',
        subtitle: 'Send targeted real-time notifications across portals',
        activeRoute: AppRoutes.adminNotifications,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.send_rounded),
          label: const Text('Send Notification'),
          onPressed: _openComposer,
        ),
        body: StreamBuilder<List<AppNotificationModel>>(
          stream: vm.watchNotifications(role: 'all', uid: uid),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ErrorStateView(error: snap.error!);
            }
            final list = snap.data ?? const [];
            if (list.isEmpty) {
              return EmptyStateView(
                icon: Icons.notifications_none_rounded,
                title: 'No Notifications Sent Yet',
                message:
                    'Send targeted notifications to students, parents, or teachers.',
                actionLabel: 'Send First Notification',
                onAction: _openComposer,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final n = list[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.accentRedLight,
                      child: Icon(Icons.notifications_active_rounded,
                          color: AppColors.primaryRed),
                    ),
                    title: Text(n.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${n.category} • Target: ${n.targetRole.toUpperCase()}${n.classKey.isNotEmpty ? " (${n.classKey})" : ""} • ${AppFormatters.formatDateTime(n.createdAt)}\n${n.body}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.primaryRed),
                      onPressed: () => vm.deleteNotification(n.id),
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
