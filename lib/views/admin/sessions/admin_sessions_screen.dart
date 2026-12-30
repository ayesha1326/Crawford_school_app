import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/academic_session_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/admin/admin_settings_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminSessionsScreen extends StatefulWidget {
  const AdminSessionsScreen({Key? key}) : super(key: key);

  @override
  State<AdminSessionsScreen> createState() => _AdminSessionsScreenState();
}

class _AdminSessionsScreenState extends State<AdminSessionsScreen> {
  Future<void> _openForm([AcademicSessionModel? existing]) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl =
        TextEditingController(text: existing?.name ?? '2026-2027');
    final startCtrl =
        TextEditingController(text: existing?.startDate ?? '2026-08-01');
    final endCtrl =
        TextEditingController(text: existing?.endDate ?? '2027-05-31');
    bool isCurrent = existing?.isCurrent ?? false;
    bool isActive = existing?.isActive ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text(existing == null
              ? 'Add Academic Session'
              : 'Edit Academic Session'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Session Name *', hintText: '2026-2027'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Session'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: startCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Start Date', hintText: 'YYYY-MM-DD'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: endCtrl,
                    decoration: const InputDecoration(
                        labelText: 'End Date', hintText: 'YYYY-MM-DD'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Set as Current Active Session'),
                    value: isCurrent,
                    activeColor: AppColors.primaryRed,
                    onChanged: (v) => setDlgState(() => isCurrent = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Session Open'),
                    value: isActive,
                    onChanged: (v) => setDlgState(() => isActive = v),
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
                final vm = this.context.read<AdminSettingsViewModel>();
                final ok = await vm.saveSession(
                  AcademicSessionModel(
                    id: existing?.id ?? '',
                    name: nameCtrl.text.trim(),
                    startDate: startCtrl.text.trim(),
                    endDate: endCtrl.text.trim(),
                    isCurrent: isCurrent,
                    isActive: isActive,
                  ),
                );
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Academic session saved.'
                        : (vm.errorMessage ?? 'Error saving session.')),
                    backgroundColor:
                        ok ? AppColors.successGreen : AppColors.primaryRed,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminSettingsViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin],
      child: ResponsivePortalScaffold(
        title: 'Academic Sessions',
        subtitle: 'Configure school years and the active academic session',
        activeRoute: AppRoutes.adminSessions,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Session'),
          onPressed: () => _openForm(),
        ),
        body: StreamBuilder<List<AcademicSessionModel>>(
          stream: vm.sessionsStream,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ErrorStateView(error: snap.error!);
            }
            final sessions = snap.data ?? const [];
            if (sessions.isEmpty) {
              return EmptyStateView(
                icon: Icons.date_range_rounded,
                title: 'No Academic Sessions Added',
                message:
                    'Create academic sessions (e.g. 2026-2027) and mark the current active session.',
                actionLabel: 'Add Academic Session',
                onAction: () => _openForm(),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
              itemCount: sessions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final s = sessions[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: s.isCurrent
                          ? AppColors.primaryRed
                          : AppColors.accentNavyLight,
                      child: Icon(
                        Icons.calendar_today_rounded,
                        color: s.isCurrent ? Colors.white : AppColors.darkNavy,
                        size: 18,
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(s.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        if (s.isCurrent) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.successLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'CURRENT',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.successGreen,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      '${s.startDate.isEmpty ? "—" : s.startDate} to ${s.endDate.isEmpty ? "—" : s.endDate}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openForm(s),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.primaryRed),
                          onPressed: () async {
                            final ok = await showConfirmDeleteDialog(
                              context,
                              title: 'Delete Academic Session',
                              message: 'Remove session ${s.name}?',
                            );
                            if (ok) await vm.deleteSession(s.id);
                          },
                        ),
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
