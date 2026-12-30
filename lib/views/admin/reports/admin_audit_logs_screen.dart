import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/audit_log_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminAuditLogsScreen extends StatelessWidget {
  const AdminAuditLogsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Administrative Activity',
        subtitle: 'Real-time institutional audit trail',
        activeRoute: AppRoutes.adminAuditLogs,
        body: StreamBuilder<List<AuditLogModel>>(
          stream: AuditLogRepository.watchRecentLogs(limit: 100),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ErrorStateView(error: snapshot.error!);
            }
            final logs = snapshot.data ?? const [];
            if (logs.isEmpty) {
              return const EmptyStateView(
                icon: Icons.history_rounded,
                title: 'No Administrative Activity Yet',
                message:
                    'Actions taken across student, staff, exam, finance, and inventory modules will appear here.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final log = logs[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.accentNavyLight,
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.darkNavy,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      '${log.module}: ${log.action}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      '${log.details}\nBy ${log.actorName} (${log.actorRole}) • ${AppFormatters.formatDateTime(log.createdAt)}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    isThreeLine: true,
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
