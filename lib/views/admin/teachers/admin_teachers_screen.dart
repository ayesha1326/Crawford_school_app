import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/password_generator.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/data/repositories/teacher_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/widgets/admin/credentials_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminTeachersScreen extends StatefulWidget {
  const AdminTeachersScreen({Key? key}) : super(key: key);

  @override
  State<AdminTeachersScreen> createState() => _AdminTeachersScreenState();
}

class _AdminTeachersScreenState extends State<AdminTeachersScreen> {
  String _searchQuery = '';
  String _statusFilter = 'All';

  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  Future<void> _openTeacherForm([Teacher? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final empIdCtrl = TextEditingController(text: existing?.employeeId ?? '');
    final desigCtrl =
        TextEditingController(text: existing?.designation ?? 'Teacher');
    final qualCtrl =
        TextEditingController(text: existing?.qualification ?? '');
    final subjectCtrl = TextEditingController(
      text: existing != null
          ? (existing.assignedSubjects.isNotEmpty
              ? existing.assignedSubjects.join(', ')
              : existing.subject)
          : '',
    );
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final joiningCtrl = TextEditingController(
      text: existing?.joiningDate ?? AppFormatters.toDateKey(DateTime.now()),
    );
    final salaryCtrl = TextEditingController(
      text: existing != null ? existing.salary.toStringAsFixed(0) : '',
    );
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final respCtrl =
        TextEditingController(text: existing?.responsibilities ?? '');
    final passwordCtrl = TextEditingController();

    bool createLoginAccount = false;
    String status = existing?.employmentStatus ?? 'Active';
    String photoUrl = existing?.photoUrl ?? '';
    final Set<String> selectedClasses =
        Set<String>.from(existing?.assignedClasses ?? const []);
    bool isSaving = false;
    bool isUploading = false;

    final availableClassKeys = <String>[
      for (final g in AppConstants.grades)
        for (final s in AppConstants.sections) '$g-$s',
    ];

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
                        isEditing ? 'Edit Teacher Profile' : 'Add New Teacher',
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
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      UserAvatarWidget(
                        name: nameCtrl.text.isEmpty ? 'T' : nameCtrl.text,
                        photoUrl: photoUrl,
                        radius: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: (isSaving || isUploading)
                              ? null
                              : () async {
                                  final picked =
                                      await StorageService.pickImage();
                                  if (picked == null) return;
                                  setModalState(() => isUploading = true);
                                  try {
                                    final res =
                                        await StorageService.uploadImageFile(
                                      file: picked,
                                      storageFolder: 'teachers',
                                      fileNamePrefix:
                                          empIdCtrl.text.trim().isNotEmpty
                                              ? empIdCtrl.text.trim()
                                              : 'teacher',
                                    );
                                    setModalState(() => photoUrl = res.url);
                                  } catch (e) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(FirestoreErrorHandler
                                            .messageFromException(e)),
                                        backgroundColor: AppColors.primaryRed,
                                      ),
                                    );
                                  } finally {
                                    if (context.mounted) {
                                      setModalState(() => isUploading = false);
                                    }
                                  }
                                },
                          icon: isUploading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.photo_camera_outlined,
                                  size: 18),
                          label: Text(isUploading
                              ? 'Uploading...'
                              : (photoUrl.isEmpty
                                  ? 'Upload Teacher Photo'
                                  : 'Change Photo')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Teacher Full Name *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Teacher Name',
                      minLength: 2,
                      maxLength: 70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: empIdCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Employee ID *',
                            hintText: 'TCH-001',
                          ),
                          validator: (v) => FormValidators.textLength(
                            v,
                            fieldName: 'Employee ID',
                            minLength: 2,
                            maxLength: 25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: desigCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Designation *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Designation'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: subjectCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Assigned Subjects *',
                            hintText: 'e.g. Science, Physics',
                          ),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Assigned subjects'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: salaryCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Monthly Salary (PKR) *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Salary',
                            min: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: qualCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Qualification *'),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Qualification'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    enabled: !isEditing || existing.uid.isEmpty,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: "Teacher's Real Email Address *",
                      hintText: 'teacher.name@gmail.com',
                      helperText:
                          'Teachers log in and recover passwords using this real email address',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: FormValidators.validateEmail,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration:
                              const InputDecoration(labelText: 'Phone *'),
                          validator: FormValidators.validatePhone,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: joiningCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Joining Date *',
                            hintText: 'YYYY-MM-DD',
                          ),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Joining date'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Address'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: respCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Assigned Responsibilities (optional)'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: status,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Employment Status *'),
                    items: ['Active', 'On Leave', 'Inactive']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => status = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Assigned Classes & Sections *',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: availableClassKeys.map((ck) {
                      final sel = selectedClasses.contains(ck);
                      return FilterChip(
                        label: Text(ck, style: const TextStyle(fontSize: 11)),
                        selected: sel,
                        selectedColor: AppColors.accentRedLight,
                        checkmarkColor: AppColors.primaryRed,
                        onSelected: (v) {
                          setModalState(() {
                            if (v) {
                              selectedClasses.add(ck);
                            } else {
                              selectedClasses.remove(ck);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  if (!isEditing) ...[
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Create Firebase Login Account',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Creates teacher credentials securely without signing you out',
                        style: TextStyle(fontSize: 11),
                      ),
                      value: createLoginAccount,
                      activeColor: AppColors.primaryRed,
                      onChanged: (v) => setModalState(() {
                        createLoginAccount = v;
                        if (v && passwordCtrl.text.isEmpty) {
                          passwordCtrl.text =
                              AccountCredentialGenerator.generateSecurePassword();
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
                                labelText: 'Initial Login Password *',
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
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (isSaving || isUploading)
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              if (selectedClasses.isEmpty) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Assign at least one class/section to the teacher.'),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                                return;
                              }
                              setModalState(() => isSaving = true);
                              try {
                                final parsedSubjects = subjectCtrl.text
                                    .split(',')
                                    .map((s) => s.trim())
                                    .where((s) => s.isNotEmpty)
                                    .toList();
                                final model = Teacher(
                                  id: existing?.id ?? '',
                                  uid: existing?.uid ?? '',
                                  authUid: existing?.authUid,
                                  employeeId: empIdCtrl.text.trim().toUpperCase(),
                                  name: nameCtrl.text.trim(),
                                  designation: desigCtrl.text.trim(),
                                  qualification: qualCtrl.text.trim(),
                                  subject: parsedSubjects.isNotEmpty
                                      ? parsedSubjects.first
                                      : subjectCtrl.text.trim(),
                                  assignedSubjects: parsedSubjects,
                                  assignedClasses:
                                      selectedClasses.toList()..sort(),
                                  email: emailCtrl.text.trim().toLowerCase(),
                                  phone: phoneCtrl.text.trim(),
                                  photoUrl: photoUrl,
                                  joiningDate: joiningCtrl.text.trim(),
                                  salary: double.parse(salaryCtrl.text.trim()),
                                  address: addressCtrl.text.trim(),
                                  employmentStatus: status,
                                  registrationStatus:
                                      existing?.registrationStatus ?? 'pending',
                                  responsibilities: respCtrl.text.trim(),
                                );
                                if (isEditing) {
                                  await TeacherRepository.updateTeacher(model);
                                  if (!mounted) return;
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text('Teacher profile updated.'),
                                      backgroundColor: AppColors.successGreen,
                                    ),
                                  );
                                } else {
                                  await TeacherRepository.createTeacher(
                                    teacher: model,
                                    accountPassword: createLoginAccount
                                        ? passwordCtrl.text
                                        : null,
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(ctx);
                                  if (createLoginAccount) {
                                    await showGeneratedCredentialsDialog(
                                      this.context,
                                      roleLabel: 'Teacher',
                                      fullName: model.name,
                                      email: model.email,
                                      password: passwordCtrl.text,
                                    );
                                  } else {
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Teacher record created successfully.'),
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
                          : Text(isEditing ? 'Update Teacher' : 'Save Teacher'),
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

  Future<void> _confirmDelete(Teacher teacher) async {
    final ok = await showConfirmDeleteDialog(
      context,
      title: 'Remove Teacher',
      message:
          'Remove ${teacher.name} (${teacher.employeeId}) from faculty records and deactivate any linked login?',
      confirmLabel: 'Remove',
    );
    if (!ok) return;
    try {
      await TeacherRepository.deleteTeacher(teacher);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${teacher.name} removed.'),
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
        title: 'Teacher Management',
        subtitle: _isAdmin
            ? 'Manage faculty profiles, assignments & accounts'
            : 'Read-only faculty directory',
        activeRoute: AppRoutes.adminTeachers,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('Add Teacher'),
                onPressed: () => _openTeacherForm(),
              )
            : null,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search by name, employee ID or subject...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['All', 'Active', 'On Leave', 'Inactive']
                          .map((st) {
                        final sel = _statusFilter == st;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(st),
                            selected: sel,
                            selectedColor: AppColors.primaryRed,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: sel ? Colors.white : AppColors.primaryText,
                            ),
                            onSelected: (_) =>
                                setState(() => _statusFilter = st),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<Teacher>>(
                stream: TeacherRepository.watchTeachers(),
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
                  final filtered = all.where((t) {
                    final matchesStatus = _statusFilter == 'All' ||
                        t.employmentStatus == _statusFilter;
                    final matchesSearch = q.isEmpty ||
                        t.name.toLowerCase().contains(q) ||
                        t.employeeId.toLowerCase().contains(q) ||
                        t.subject.toLowerCase().contains(q);
                    return matchesStatus && matchesSearch;
                  }).toList();

                  if (all.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.badge_outlined,
                      title: 'No Teachers Added Yet',
                      message:
                          'Add teachers to assign classes, subjects, and faculty portal logins.',
                      actionLabel: _isAdmin ? 'Add First Teacher' : null,
                      onAction: _isAdmin ? () => _openTeacherForm() : null,
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Teachers',
                      message: 'Try a different search term or status filter.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 84),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final t = filtered[index];
                      return Card(
                        child: ListTile(
                          leading: UserAvatarWidget(
                            name: t.name,
                            photoUrl: t.photoUrl,
                            radius: 22,
                          ),
                          title: Text(
                            '${t.name} (${t.employeeId})',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          subtitle: Text(
                            '${t.designation} • ${t.subject}\nClasses: ${t.assignedClasses.join(", ")} • ${AppFormatters.pkr(t.salary)}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          isThreeLine: true,
                          trailing: _isAdmin
                              ? PopupMenuButton<String>(
                                  onSelected: (val) async {
                                    if (val == 'edit') {
                                      _openTeacherForm(t);
                                    } else if (val == 'reset_pw') {
                                      await AuthService.sendPasswordResetEmail(
                                          t.email);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Password reset email sent to ${t.email}.'),
                                          backgroundColor:
                                              AppColors.successGreen,
                                        ),
                                      );
                                    } else if (val == 'toggle') {
                                      final next = t.employmentStatus == 'Active'
                                          ? 'Inactive'
                                          : 'Active';
                                      await TeacherRepository
                                          .setTeacherActiveStatus(t, next);
                                    } else if (val == 'delete') {
                                      _confirmDelete(t);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(
                                        value: 'edit', child: Text('Edit')),
                                    const PopupMenuItem(
                                        value: 'reset_pw',
                                        child: Text('Send Password Reset')),
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Text(
                                          t.employmentStatus == 'Active'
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
                                    t.employmentStatus,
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
