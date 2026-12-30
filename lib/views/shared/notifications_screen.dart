import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/notification_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/notifications/notifications_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final user = session.user;
    final uid = user?.uid ?? '';
    final roleStr = user?.role.firestoreValue ?? 'student';
    final classKey = session.selectedChild?.classDisplay;

    return RoleGuard(
      allowedRoles: PortalRole.values,
      child: Consumer<NotificationsViewModel>(
        builder: (context, vm, _) {
          return ResponsivePortalScaffold(
            activeRoute: AppRoutes.notifications,
            title: 'Notifications',
            subtitle: 'Role-targeted alerts & academic updates',
            actions: [
              if (AppResponsive.isDesktop(context)) ...[
                FilterChip(
                  label: const Text('Unread Only'),
                  selected: _unreadOnly,
                  onSelected: (v) => setState(() => _unreadOnly = v),
                ),
                const SizedBox(width: 12),
              ] else
                IconButton(
                  tooltip: _unreadOnly ? 'Show All' : 'Unread Only',
                  icon: Icon(
                    _unreadOnly
                        ? Icons.mark_email_unread_rounded
                        : Icons.mark_email_read_outlined,
                    color: _unreadOnly ? AppColors.primaryRed : Colors.white,
                  ),
                  onPressed: () => setState(() => _unreadOnly = !_unreadOnly),
                ),
            ],
            body: StreamBuilder<List<AppNotificationModel>>(
              stream: vm.watchNotifications(
                role: roleStr,
                uid: uid,
                classKey: classKey,
              ),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return ErrorStateView(error: snap.error!);
                }
                var list = snap.data ?? const [];
                if (_unreadOnly) {
                  list = list.where((n) => !n.isReadBy(uid)).toList();
                }
                if (list.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.notifications_none_rounded,
                    title: _unreadOnly
                        ? 'All Caught Up'
                        : 'No Notifications Yet',
                    message:
                        'Official notifications for attendance, results, homework, and announcements appear here.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final n = list[index];
                    final isRead = n.isReadBy(uid);
                    return Card(
                      color: isRead
                          ? AppColors.cardWhite
                          : AppColors.accentRedLight,
                      child: ListTile(
                        onTap: () {
                          if (!isRead) vm.markAsRead(n.id, uid);
                        },
                        leading: CircleAvatar(
                          backgroundColor: isRead
                              ? AppColors.lightGrey
                              : AppColors.primaryRed,
                          child: Icon(
                            isRead
                                ? Icons.notifications_outlined
                                : Icons.notifications_active_rounded,
                            color: isRead
                                ? AppColors.secondaryText
                                : Colors.white,
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                n.title,
                                style: TextStyle(
                                  fontWeight: isRead
                                      ? FontWeight.w600
                                      : FontWeight.w800,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(n.category,
                                  style: const TextStyle(fontSize: 10)),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${n.body}\n${n.createdAt != null ? AppFormatters.formatDate(n.createdAt!) : ''} ${n.createdByName.isNotEmpty ? '• ${n.createdByName}' : ''}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        isThreeLine: true,
                      ),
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
