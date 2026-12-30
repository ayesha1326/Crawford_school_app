import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/app_user.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/admin_record_repository.dart';
import 'package:crawford_school_app/widgets/admin/create_admin_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminAccountsScreen extends StatefulWidget {
  const AdminAccountsScreen({Key? key}) : super(key: key);

  @override
  State<AdminAccountsScreen> createState() => _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends State<AdminAccountsScreen> {
  String _searchQuery = '';
  String _roleFilter = 'All';
  String _statusFilter = 'All';

  Future<void> _toggleStatus(AppUser account) async {
    final currentUid = SessionController.instance.user?.uid ?? '';
    if (account.uid == currentUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot deactivate your own active Admin session.'),
          backgroundColor: AppColors.primaryRed,
        ),
      );
      return;
    }

    try {
      await AdminRecordRepository.toggleUserAccountStatus(
        account,
        !account.isActive,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !account.isActive
                ? 'Activated ${account.name} (${account.email}).'
                : 'Deactivated ${account.name} (${account.email}).',
          ),
          backgroundColor: AppColors.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirestoreErrorHandler.messageFromException(e)),
          backgroundColor: AppColors.primaryRed,
        ),
      );
    }
  }

  Future<void> _sendPasswordReset(AppUser account) async {
    if (account.email.isEmpty) return;
    try {
      await AuthService.sendPasswordResetEmail(account.email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset email sent to ${account.email}.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirestoreErrorHandler.messageFromException(e)),
          backgroundColor: AppColors.primaryRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = SessionController.instance.role == PortalRole.admin;

    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        activeRoute: AppRoutes.adminAccounts,
        title: 'Account Management',
        subtitle:
            'Manage portal login accounts across Admin, Teacher, Student & Parent roles',
        actions: [
          if (isAdmin && AppResponsive.isDesktop(context))
            ElevatedButton.icon(
              onPressed: () => showCreateAdminAccountDialog(context),
              icon: const Icon(Icons.admin_panel_settings_rounded, size: 17),
              label: const Text('Create Admin'),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            )
          else if (isAdmin)
            IconButton(
              tooltip: 'Create Admin',
              onPressed: () => showCreateAdminAccountDialog(context),
              icon: const Icon(Icons.admin_panel_settings_rounded),
            ),
          if (isAdmin && AppResponsive.isDesktop(context))
            const SizedBox(width: 6),
          if (isAdmin && AppResponsive.isDesktop(context))
            TextButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.adminStaff),
              icon: const Icon(Icons.verified_user_outlined, size: 18),
              label: const Text('Pending Approvals'),
            )
          else if (isAdmin)
            IconButton(
              tooltip: 'Pending Approvals',
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.adminStaff),
              icon: const Icon(Icons.verified_user_outlined),
            ),
        ],
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.admin_panel_settings_rounded),
                label: const Text('New Admin'),
                onPressed: () => showCreateAdminAccountDialog(context),
              )
            : null,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search by name, email, role, or UID...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _roleFilter,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Role Filter'),
                          items: const [
                            DropdownMenuItem(value: 'All', child: Text('All Roles')),
                            DropdownMenuItem(value: 'admin', child: Text('Admin')),
                            DropdownMenuItem(
                                value: 'principal', child: Text('Principal')),
                            DropdownMenuItem(
                                value: 'teacher', child: Text('Teacher')),
                            DropdownMenuItem(
                                value: 'student', child: Text('Student')),
                            DropdownMenuItem(
                                value: 'parent', child: Text('Parent')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _roleFilter = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _statusFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Status Filter'),
                          items: const [
                            DropdownMenuItem(
                                value: 'All', child: Text('All Statuses')),
                            DropdownMenuItem(
                                value: 'active', child: Text('Active')),
                            DropdownMenuItem(
                                value: 'pending', child: Text('Pending')),
                            DropdownMenuItem(
                                value: 'inactive', child: Text('Inactive')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _statusFilter = v);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<AppUser>>(
                stream: AdminRecordRepository.watchAllUsers(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final all = snap.data ?? const [];
                  final q = _searchQuery.toLowerCase();
                  final filtered = all.where((u) {
                    if (_roleFilter != 'All' &&
                        u.role.firestoreValue != _roleFilter) {
                      return false;
                    }
                    if (_statusFilter != 'All') {
                      if (_statusFilter == 'active' &&
                          (!u.isActive || u.isPendingApproval)) {
                        return false;
                      }
                      if (_statusFilter == 'pending' && !u.isPendingApproval) {
                        return false;
                      }
                      if (_statusFilter == 'inactive' &&
                          (u.isActive || u.isPendingApproval)) {
                        return false;
                      }
                    }
                    if (q.isNotEmpty) {
                      return u.name.toLowerCase().contains(q) ||
                          u.email.toLowerCase().contains(q) ||
                          u.uid.toLowerCase().contains(q) ||
                          u.officialId.toLowerCase().contains(q);
                    }
                    return true;
                  }).toList();

                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.manage_accounts_outlined,
                      title: 'No Matching Accounts',
                      message:
                          'Try clearing search or changing role/status filters.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final u = filtered[index];
                      final statusText = u.isPendingApproval
                          ? 'PENDING'
                          : (u.isActive ? 'ACTIVE' : 'INACTIVE');
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: u.isActive
                                ? AppColors.darkNavy
                                : AppColors.mutedText,
                            child: Text(
                              u.name.isNotEmpty
                                  ? u.name[0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  u.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              Chip(
                                label: Text(u.role.shortLabel,
                                    style: const TextStyle(fontSize: 10)),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          subtitle: Text(
                            '${u.email} • $statusText${u.officialId.isNotEmpty ? " • ID: ${u.officialId}" : ""}\nUID: ${u.uid}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          isThreeLine: true,
                          trailing: isAdmin
                              ? PopupMenuButton<String>(
                                  onSelected: (val) {
                                    if (val == 'toggle') {
                                      _toggleStatus(u);
                                    } else if (val == 'reset') {
                                      _sendPasswordReset(u);
                                    } else if (val == 'approve') {
                                      AdminRecordRepository
                                          .approvePendingAccount(u);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    if (u.isPendingApproval)
                                      const PopupMenuItem(
                                        value: 'approve',
                                        child: Text('Approve Account'),
                                      ),
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Text(u.isActive
                                          ? 'Deactivate Account'
                                          : 'Activate Account'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'reset',
                                      child: Text('Send Password Reset Email'),
                                    ),
                                  ],
                                )
                              : null,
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
