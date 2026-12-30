import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/password_generator.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/parent_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/parent_repository.dart';
import 'package:crawford_school_app/data/repositories/settings_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/admin/credentials_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminParentsScreen extends StatefulWidget {
  const AdminParentsScreen({Key? key}) : super(key: key);

  @override
  State<AdminParentsScreen> createState() => _AdminParentsScreenState();
}

class _AdminParentsScreenState extends State<AdminParentsScreen> {
  String _searchQuery = '';
  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  Future<void> _openParentForm([ParentModel? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController(text: existing?.parentCode ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final cnicCtrl = TextEditingController(text: existing?.cnic ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final passwordCtrl = TextEditingController();
    String relationship = existing?.relationship ?? 'Father';
    bool isActive = existing?.isActive ?? true;
    bool createLoginAccount = false;
    final Set<String> selectedChildIds =
        Set<String>.from(existing?.linkedStudentIds ?? const []);
    bool isSaving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 18,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Edit Parent Account' : 'Register Parent Account',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: codeCtrl,
                    enabled: !isEditing,
                    decoration: const InputDecoration(
                      labelText: 'Parent ID (auto-generated if blank)',
                      hintText: 'e.g. PAR-101',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Parent / Guardian Name *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Parent Name',
                      minLength: 2,
                      maxLength: 70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: emailCtrl,
                          enabled: !isEditing,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                              labelText: 'Email Address *'),
                          validator: FormValidators.validateEmail,
                        ),
                      ),
                      if (!isEditing) ...[
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () async {
                            final settings =
                                await SettingsRepository.getSettings();
                            final email =
                                AccountCredentialGenerator.buildOfficialEmail(
                              fullName: nameCtrl.text,
                              identifier: codeCtrl.text,
                              domain: settings.schoolDomain,
                              emailFormat: settings.parentEmailFormat,
                              usernameFormat: settings.usernameFormat,
                            );
                            setModalState(() => emailCtrl.text = email);
                          },
                          icon: const Icon(Icons.auto_fix_high_rounded,
                              size: 16),
                          label: const Text('Auto'),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'Phone *'),
                          validator: FormValidators.validatePhone,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: relationship,
                          decoration: const InputDecoration(labelText: 'Relationship *'),
                          items: ['Father', 'Mother', 'Guardian']
                              .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => relationship = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: cnicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'CNIC (optional)',
                      hintText: '42101-1234567-1',
                    ),
                    validator: (v) => FormValidators.validateCnic(v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Home Address *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Address',
                      minLength: 4,
                      maxLength: 180,
                    ),
                  ),
                  if (!isEditing) ...[
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Create Firebase Login Account Now',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Leave OFF so the Parent sets their own password via Register using this email',
                        style: TextStyle(fontSize: 11),
                      ),
                      value: createLoginAccount,
                      activeColor: AppColors.primaryRed,
                      onChanged: (v) => setModalState(() {
                        createLoginAccount = v;
                        if (v && passwordCtrl.text.isEmpty) {
                          passwordCtrl.text = AccountCredentialGenerator
                              .generateSecurePassword();
                        }
                      }),
                    ),
                    if (createLoginAccount) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: passwordCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Initial Parent Password *',
                                prefixIcon: Icon(Icons.lock_outline_rounded),
                              ),
                              validator: (v) => createLoginAccount
                                  ? FormValidators.validatePassword(v)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => setModalState(() {
                              passwordCtrl.text = AccountCredentialGenerator
                                  .generateSecurePassword();
                            }),
                            child: const Text('Generate'),
                          ),
                        ],
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Account Active',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    value: isActive,
                    activeColor: AppColors.successGreen,
                    onChanged: (v) => setModalState(() => isActive = v),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Link Children (Students)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  StreamBuilder<List<Student>>(
                    stream: StudentRepository.watchStudents(),
                    builder: (context, sSnap) {
                      final students = sSnap.data ?? const [];
                      if (students.isEmpty) {
                        return const Text(
                          'No students added yet. You can link children after adding students.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.secondaryText),
                        );
                      }
                      return Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: students.map((s) {
                          final sel = selectedChildIds.contains(s.id);
                          return FilterChip(
                            label: Text(
                              '${s.name} (${s.classDisplay})',
                              style: const TextStyle(fontSize: 11),
                            ),
                            selected: sel,
                            selectedColor: AppColors.accentRedLight,
                            checkmarkColor: AppColors.primaryRed,
                            onSelected: (val) {
                              setModalState(() {
                                if (val) {
                                  selectedChildIds.add(s.id);
                                } else {
                                  selectedChildIds.remove(s.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final model = ParentModel(
                                  id: existing?.id ?? '',
                                  uid: existing?.uid ?? '',
                                  authUid: existing?.authUid,
                                  parentCode: codeCtrl.text.trim().toUpperCase(),
                                  name: nameCtrl.text.trim(),
                                  email: emailCtrl.text.trim().toLowerCase(),
                                  phone: phoneCtrl.text.trim(),
                                  cnic: cnicCtrl.text.trim(),
                                  address: addressCtrl.text.trim(),
                                  relationship: relationship,
                                  linkedStudentIds: selectedChildIds.toList(),
                                  registrationStatus:
                                      existing?.registrationStatus ?? 'pending',
                                  isActive: isActive,
                                );
                                if (isEditing) {
                                  await ParentRepository.updateParent(
                                    model,
                                    previousStudentIds:
                                        existing.linkedStudentIds,
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text('Parent profile updated.'),
                                      backgroundColor: AppColors.successGreen,
                                    ),
                                  );
                                } else {
                                  await ParentRepository.createParent(
                                    parent: model,
                                    accountPassword: createLoginAccount
                                        ? passwordCtrl.text
                                        : null,
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(ctx);
                                  if (createLoginAccount) {
                                    await showGeneratedCredentialsDialog(
                                      this.context,
                                      roleLabel: 'Parent',
                                      fullName: model.name,
                                      email: model.email,
                                      password: passwordCtrl.text,
                                    );
                                  } else {
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Official parent record saved. Parent can register with ${model.email}.'),
                                        backgroundColor: AppColors.successGreen,
                                      ),
                                    );
                                  }
                                }
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(FirestoreErrorHandler
                                        .messageFromException(e)),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                              } finally {
                                if (context.mounted) {
                                  setModalState(() => isSaving = false);
                                }
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isEditing
                              ? 'Update Parent'
                              : 'Create Parent Account'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(ParentModel parent) async {
    final ok = await showConfirmDeleteDialog(
      context,
      title: 'Delete Parent Account',
      message:
          'Delete ${parent.name} (${parent.email}) and unlink their children?',
    );
    if (!ok) return;
    try {
      await ParentRepository.deleteParent(parent);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Parent account deleted.'),
          backgroundColor: AppColors.darkNavy,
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
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Parent Management',
        subtitle: _isAdmin
            ? 'Register parents & link children'
            : 'Read-only parent directory',
        activeRoute: AppRoutes.adminParents,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.family_restroom_rounded),
                label: const Text('Add Parent'),
                onPressed: () => _openParentForm(),
              )
            : null,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search parents by name, email or phone...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<ParentModel>>(
                stream: ParentRepository.watchParents(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(
                      error: snapshot.error!,
                      onRetry: () => setState(() {}),
                    );
                  }
                  final all = snapshot.data ?? const [];
                  final q = _searchQuery.toLowerCase();
                  final filtered = all.where((p) {
                    if (q.isEmpty) return true;
                    return p.name.toLowerCase().contains(q) ||
                        p.email.toLowerCase().contains(q) ||
                        p.phone.toLowerCase().contains(q);
                  }).toList();

                  if (all.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.family_restroom_outlined,
                      title: 'No Parents Registered Yet',
                      message:
                          'Register parent accounts and link them with their enrolled children.',
                      actionLabel: _isAdmin ? 'Register Parent' : null,
                      onAction: _isAdmin ? () => _openParentForm() : null,
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Parents',
                      message: 'Try a different search keyword.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 84),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = filtered[index];
                      return Card(
                        child: ListTile(
                          leading: UserAvatarWidget(
                            name: p.name,
                            radius: 22,
                            backgroundColor: p.isActive
                                ? AppColors.darkNavy
                                : AppColors.mutedText,
                          ),
                          title: Text(
                            p.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          subtitle: Text(
                            '${p.relationship} • ${p.email}\n${p.phone} • ${p.linkedStudentIds.length} linked child(ren)',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          isThreeLine: true,
                          trailing: _isAdmin
                              ? PopupMenuButton<String>(
                                  onSelected: (val) async {
                                    if (val == 'edit') {
                                      _openParentForm(p);
                                    } else if (val == 'reset_pw') {
                                      await AuthService.sendPasswordResetEmail(
                                          p.email);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Password reset email sent to ${p.email}.'),
                                          backgroundColor:
                                              AppColors.successGreen,
                                        ),
                                      );
                                    } else if (val == 'toggle') {
                                      await ParentRepository.toggleParentStatus(
                                          p, !p.isActive);
                                    } else if (val == 'delete') {
                                      _confirmDelete(p);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit & Link Children')),
                                    const PopupMenuItem(
                                        value: 'reset_pw',
                                        child: Text('Send Password Reset')),
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Text(p.isActive
                                          ? 'Deactivate Account'
                                          : 'Activate Account'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete',
                                          style: TextStyle(
                                              color: AppColors.primaryRed)),
                                    ),
                                  ],
                                )
                              : Chip(
                                  label: Text(
                                    p.isActive ? 'Active' : 'Inactive',
                                    style: const TextStyle(fontSize: 10),
                                  ),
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
