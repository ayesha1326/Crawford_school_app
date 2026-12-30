import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/section_model.dart';
import 'package:crawford_school_app/viewmodels/admin/admin_settings_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminSectionsScreen extends StatefulWidget {
  const AdminSectionsScreen({Key? key}) : super(key: key);

  @override
  State<AdminSectionsScreen> createState() => _AdminSectionsScreenState();
}

class _AdminSectionsScreenState extends State<AdminSectionsScreen> {
  String _gradeFilter = 'All';

  Future<void> _openForm([SectionModel? existing]) async {
    final formKey = GlobalKey<FormState>();
    String grade = existing?.grade ?? 'Grade 1';
    final nameCtrl = TextEditingController(text: existing?.name ?? 'A');
    final roomCtrl = TextEditingController(text: existing?.roomNumber ?? '');
    final capCtrl =
        TextEditingController(text: (existing?.capacity ?? 35).toString());
    bool isActive = existing?.isActive ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text(existing == null ? 'Add Section' : 'Edit Section'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: grade,
                    decoration: const InputDecoration(labelText: 'Class *'),
                    items: AppConstants.grades
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDlgState(() => grade = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Section Name *', hintText: 'e.g. A, B, C'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Section'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: roomCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Room Number', hintText: 'Room 102'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: capCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Capacity *'),
                    validator: (v) => FormValidators.validateNumericRange(v,
                        fieldName: 'Capacity',
                        min: 1,
                        max: 200,
                        allowDecimal: false),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active'),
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
                final ok = await vm.saveSection(
                  SectionModel(
                    id: existing?.id ?? '',
                    name: nameCtrl.text.trim().toUpperCase(),
                    grade: grade,
                    roomNumber: roomCtrl.text.trim(),
                    capacity: int.parse(capCtrl.text.trim()),
                    isActive: isActive,
                  ),
                );
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Section saved.'
                        : (vm.errorMessage ?? 'Failed to save section.')),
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
        title: 'Section Management',
        subtitle: 'Manage sections, rooms, and capacities across classes',
        activeRoute: AppRoutes.adminSections,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Section'),
          onPressed: () => _openForm(),
        ),
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<String>(
                value: _gradeFilter,
                decoration: const InputDecoration(labelText: 'Filter by Class'),
                items: ['All', ...AppConstants.grades]
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _gradeFilter = v);
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<SectionModel>>(
                stream: vm.watchSections(grade: _gradeFilter),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final sections = snap.data ?? const [];
                  if (sections.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.grid_view_rounded,
                      title: 'No Sections Created Yet',
                      message:
                          'Add sections (e.g. A, B, C) for each class to organize enrollments.',
                      actionLabel: 'Add Section',
                      onAction: () => _openForm(),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                    itemCount: sections.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final s = sections[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.darkNavy,
                            child: Text(
                              s.name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                          title: Text(s.classKey,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            'Room: ${s.roomNumber.isEmpty ? "—" : s.roomNumber} • Capacity: ${s.capacity} • ${s.isActive ? "Active" : "Inactive"}',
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
                                    title: 'Delete Section',
                                    message: 'Delete section ${s.classKey}?',
                                  );
                                  if (ok) await vm.deleteSection(s.id);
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
          ],
        ),
      ),
    );
  }
}
