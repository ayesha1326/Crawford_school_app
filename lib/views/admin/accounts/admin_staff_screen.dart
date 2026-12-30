import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/admin_record_model.dart';
import 'package:crawford_school_app/data/models/app_user.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/principal_model.dart';
import 'package:crawford_school_app/data/models/staff_model.dart';
import 'package:crawford_school_app/data/repositories/admin_record_repository.dart';
import 'package:crawford_school_app/data/repositories/principal_repository.dart';
import 'package:crawford_school_app/data/repositories/staff_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/widgets/admin/create_admin_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminStaffScreen extends StatefulWidget {
  const AdminStaffScreen({Key? key}) : super(key: key);

  @override
  State<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends State<AdminStaffScreen> {
  String _searchQuery = '';
  String _deptFilter = 'All';
  int _activeTab = 0; // 0 = Non-Teaching Staff, 1 = Principals

  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  static const List<String> _departments = [
    'Administration',
    'Accounts & Finance',
    'IT & Lab Support',
    'Library',
    'Transport',
    'Security',
    'Maintenance & Janitorial',
  ];

  Future<void> _openStaffForm([StaffModel? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final empCtrl = TextEditingController(text: existing?.employeeId ?? '');
    final desigCtrl = TextEditingController(text: existing?.designation ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final salaryCtrl = TextEditingController(
      text: existing != null ? existing.salary.toStringAsFixed(0) : '',
    );
    final joiningCtrl = TextEditingController(
      text: existing?.joiningDate ?? AppFormatters.toDateKey(DateTime.now()),
    );
    String department = existing?.department ?? _departments.first;
    String status = existing?.employmentStatus ?? 'Active';
    String photoUrl = existing?.photoUrl ?? '';
    bool isSaving = false;
    bool isUploading = false;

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
                        isEditing ? 'Edit Staff Record' : 'Add Non-Teaching Staff',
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
                        name: nameCtrl.text.isEmpty ? 'S' : nameCtrl.text,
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
                                      storageFolder: 'staff',
                                      fileNamePrefix:
                                          empCtrl.text.trim().isNotEmpty
                                              ? empCtrl.text.trim()
                                              : 'staff',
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
                                  ? 'Upload Staff Photo'
                                  : 'Change Photo')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Staff Name *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Staff Name',
                      minLength: 2,
                      maxLength: 70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: empCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Employee ID *',
                            hintText: 'STF-001',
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
                  DropdownButtonFormField<String>(
                    value: _departments.contains(department)
                        ? department
                        : _departments.first,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Department *'),
                    items: _departments
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => department = v);
                    },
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
                          controller: salaryCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Salary (PKR) *'),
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
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        const InputDecoration(labelText: 'Email (optional)'),
                    validator: (v) =>
                        FormValidators.validateEmail(v, required: false),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: joiningCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Joining Date *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Joining date'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: status,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Status *'),
                          items: ['Active', 'On Leave', 'Inactive']
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => status = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (isSaving || isUploading)
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final model = StaffModel(
                                  id: existing?.id ?? '',
                                  name: nameCtrl.text.trim(),
                                  employeeId: empCtrl.text.trim(),
                                  department: department,
                                  designation: desigCtrl.text.trim(),
                                  phone: phoneCtrl.text.trim(),
                                  email: emailCtrl.text.trim(),
                                  salary: double.parse(salaryCtrl.text.trim()),
                                  joiningDate: joiningCtrl.text.trim(),
                                  photoUrl: photoUrl,
                                  employmentStatus: status,
                                );
                                if (isEditing) {
                                  await StaffRepository.updateStaff(model);
                                } else {
                                  await StaffRepository.createStaff(model);
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? 'Staff record updated.'
                                        : 'Staff member added.'),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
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
                          : Text(isEditing ? 'Update Staff' : 'Save Staff'),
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

  Future<void> _confirmDelete(StaffModel staff) async {
    final ok = await showConfirmDeleteDialog(
      context,
      title: 'Delete Staff Record',
      message: 'Remove ${staff.name} (${staff.employeeId})?',
    );
    if (!ok) return;
    try {
      await StaffRepository.deleteStaff(staff);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Staff record deleted.'),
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

  Future<void> _openPrincipalForm([PrincipalModel? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final empCtrl = TextEditingController(text: existing?.employeeId ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final desigCtrl = TextEditingController(
        text: existing?.designation ?? 'School Principal');
    final passwordCtrl = TextEditingController();
    bool isActive = existing?.isActive ?? true;
    bool createLoginNow = false;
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
                        isEditing
                            ? 'Edit Principal Record'
                            : 'Add Official Principal Record',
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
                    controller: empCtrl,
                    enabled: !isEditing,
                    decoration: const InputDecoration(
                      labelText: 'Principal Employee ID *',
                      hintText: 'PRI-001',
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Employee ID',
                      minLength: 2,
                      maxLength: 30,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Principal Name',
                      minLength: 2,
                      maxLength: 70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    enabled: !isEditing,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Official Email *'),
                    validator: FormValidators.validateEmail,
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
                        child: TextFormField(
                          controller: desigCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Designation *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Designation'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Record Active',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                    value: isActive,
                    activeColor: AppColors.successGreen,
                    onChanged: (v) => setModalState(() => isActive = v),
                  ),
                  if (!isEditing) ...[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Create Firebase Login Now',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Leave OFF so the Principal creates their own password via Register using this email & Employee ID',
                        style: TextStyle(fontSize: 11),
                      ),
                      value: createLoginNow,
                      activeColor: AppColors.primaryRed,
                      onChanged: (v) =>
                          setModalState(() => createLoginNow = v),
                    ),
                    if (createLoginNow) ...[
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Initial Password *',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                        validator: (v) => createLoginNow
                            ? FormValidators.validatePassword(v)
                            : null,
                      ),
                    ],
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final model = PrincipalModel(
                                  id: existing?.id ?? '',
                                  uid: existing?.uid ?? '',
                                  authUid: existing?.authUid,
                                  employeeId: empCtrl.text.trim().toUpperCase(),
                                  name: nameCtrl.text.trim(),
                                  email: emailCtrl.text.trim().toLowerCase(),
                                  phone: phoneCtrl.text.trim(),
                                  designation: desigCtrl.text.trim(),
                                  registrationStatus:
                                      existing?.registrationStatus ?? 'pending',
                                  isActive: isActive,
                                );
                                if (isEditing) {
                                  await PrincipalRepository.updatePrincipal(
                                      model);
                                } else {
                                  await PrincipalRepository.createPrincipal(
                                    principal: model,
                                    accountPassword: createLoginNow
                                        ? passwordCtrl.text
                                        : null,
                                  );
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? 'Principal record updated.'
                                        : (createLoginNow
                                            ? 'Principal record & login created.'
                                            : 'Official Principal record saved. Principal can register via Register screen.')),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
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
                              ? 'Update Principal'
                              : 'Save Principal Record'),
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

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Staff & Account Control',
        subtitle: _isAdmin
            ? 'Manage support staff, principals, admins & approvals'
            : 'Read-only directory',
        activeRoute: AppRoutes.adminStaff,
        floatingActionButton: _isAdmin && _activeTab != 3
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.person_add_rounded),
                label: Text(_activeTab == 2
                    ? 'Create Admin'
                    : (_activeTab == 1 ? 'Add Principal' : 'Add Staff')),
                onPressed: () => _activeTab == 2
                    ? showCreateAdminAccountDialog(context)
                    : (_activeTab == 1
                        ? _openPrincipalForm()
                        : _openStaffForm()),
              )
            : null,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Support Staff'),
                          selected: _activeTab == 0,
                          selectedColor: AppColors.darkNavy,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _activeTab == 0
                                ? Colors.white
                                : AppColors.primaryText,
                          ),
                          onSelected: (_) => setState(() => _activeTab = 0),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Principals'),
                          selected: _activeTab == 1,
                          selectedColor: AppColors.darkNavy,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _activeTab == 1
                                ? Colors.white
                                : AppColors.primaryText,
                          ),
                          onSelected: (_) => setState(() => _activeTab = 1),
                        ),
                        if (_isAdmin) ...[
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Approvals'),
                            selected: _activeTab == 3,
                            selectedColor: AppColors.warningAmber,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _activeTab == 3
                                  ? Colors.white
                                  : AppColors.primaryText,
                            ),
                            onSelected: (_) => setState(() => _activeTab = 3),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Admins'),
                            selected: _activeTab == 2,
                            selectedColor: AppColors.primaryRed,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _activeTab == 2
                                  ? Colors.white
                                  : AppColors.primaryText,
                            ),
                            onSelected: (_) => setState(() => _activeTab = 2),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: InputDecoration(
                      hintText: _activeTab == 2
                          ? 'Search admins by name, Admin ID or email...'
                          : (_activeTab == 1
                              ? 'Search principals by name, Employee ID or email...'
                              : 'Search staff by name, ID or designation...'),
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                  ),
                  if (_activeTab == 0) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['All', ..._departments].map((dept) {
                          final sel = _deptFilter == dept;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(dept),
                              selected: sel,
                              selectedColor: AppColors.primaryRed,
                              labelStyle: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: sel ? Colors.white : AppColors.primaryText,
                              ),
                              onSelected: (_) =>
                                  setState(() => _deptFilter = dept),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _activeTab == 3
                  ? _buildApprovalsList()
                  : (_activeTab == 2
                      ? _buildAdminsList()
                      : (_activeTab == 1
                          ? _buildPrincipalsList()
                          : StreamBuilder<List<StaffModel>>(
                              stream: StaffRepository.watchStaff(),
                              builder: (context, snapshot) {
                                return _buildStaffListBody(snapshot);
                              },
                            ))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffListBody(AsyncSnapshot<List<StaffModel>> snapshot) {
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
                  final filtered = all.where((s) {
                    final mDept =
                        _deptFilter == 'All' || s.department == _deptFilter;
                    final mSearch = q.isEmpty ||
                        s.name.toLowerCase().contains(q) ||
                        s.employeeId.toLowerCase().contains(q) ||
                        s.designation.toLowerCase().contains(q);
                    return mDept && mSearch;
                  }).toList();

                  if (all.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.support_agent_rounded,
                      title: 'No Staff Added Yet',
                      message:
                          'Add administrative, accounts, IT, lab, transport, or security staff records.',
                      actionLabel: _isAdmin ? 'Add First Staff' : null,
                      onAction: _isAdmin ? () => _openStaffForm() : null,
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Staff',
                      message: 'Try another search query or department filter.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 84),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final st = filtered[index];
                      return Card(
                        child: ListTile(
                          leading: UserAvatarWidget(
                            name: st.name,
                            photoUrl: st.photoUrl,
                            radius: 22,
                          ),
                          title: Text(
                            '${st.name} (${st.employeeId})',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          subtitle: Text(
                            '${st.designation} • ${st.department}\n${st.phone} • ${AppFormatters.pkr(st.salary)}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          isThreeLine: true,
                          trailing: _isAdmin
                              ? PopupMenuButton<String>(
                                  onSelected: (val) async {
                                    if (val == 'edit') {
                                      _openStaffForm(st);
                                    } else if (val == 'toggle') {
                                      final next =
                                          st.employmentStatus == 'Active'
                                              ? 'Inactive'
                                              : 'Active';
                                      await StaffRepository.updateStaff(
                                          st.copyWith(employmentStatus: next));
                                    } else if (val == 'delete') {
                                      _confirmDelete(st);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(
                                        value: 'edit', child: Text('Edit')),
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Text(
                                          st.employmentStatus == 'Active'
                                              ? 'Deactivate'
                                              : 'Activate'),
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
                                  label: Text(st.employmentStatus,
                                      style: const TextStyle(fontSize: 10))),
                        ),
                      );
                    },
                  );
  }

  Widget _buildPrincipalsList() {
    return StreamBuilder<List<PrincipalModel>>(
      stream: PrincipalRepository.watchPrincipals(),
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
              p.employeeId.toLowerCase().contains(q) ||
              p.email.toLowerCase().contains(q);
        }).toList();

        if (all.isEmpty) {
          return EmptyStateView(
            icon: Icons.admin_panel_settings_outlined,
            title: 'No Principal Records Yet',
            message:
                'Add an official Principal record so they can register with their matching email and Employee ID.',
            actionLabel: _isAdmin ? 'Add Principal Record' : null,
            onAction: _isAdmin ? () => _openPrincipalForm() : null,
          );
        }
        if (filtered.isEmpty) {
          return const EmptyStateView(
            icon: Icons.search_off_rounded,
            title: 'No Matching Principals',
            message: 'Try another name, email, or Employee ID.',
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
                  photoUrl: p.photoUrl,
                  radius: 22,
                  backgroundColor:
                      p.isActive ? AppColors.darkNavy : AppColors.mutedText,
                ),
                title: Text(
                  '${p.name} (${p.employeeId})',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  '${p.email} • ${p.phone}\n${p.isRegistered ? "Registered" : "Pending Registration"} • ${p.isActive ? "Active" : "Inactive"}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                isThreeLine: true,
                trailing: _isAdmin
                    ? PopupMenuButton<String>(
                        onSelected: (val) async {
                          if (val == 'edit') {
                            _openPrincipalForm(p);
                          } else if (val == 'toggle') {
                            await PrincipalRepository.togglePrincipalStatus(
                                p, !p.isActive);
                          } else if (val == 'delete') {
                            final ok = await showConfirmDeleteDialog(
                              context,
                              title: 'Delete Principal Record',
                              message:
                                  'Delete ${p.name} (${p.employeeId}) and deactivate access?',
                            );
                            if (ok) {
                              await PrincipalRepository.deletePrincipal(p);
                            }
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                              value: 'edit', child: Text('Edit')),
                          PopupMenuItem(
                            value: 'toggle',
                            child: Text(p.isActive ? 'Deactivate' : 'Activate'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete',
                                style: TextStyle(color: AppColors.primaryRed)),
                          ),
                        ],
                      )
                    : Chip(
                        label: Text(p.isActive ? 'Active' : 'Inactive',
                            style: const TextStyle(fontSize: 10)),
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAdminsList() {
    return StreamBuilder<List<AdminRecordModel>>(
      stream: AdminRecordRepository.watchAdmins(),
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
        final filtered = all.where((a) {
          if (q.isEmpty) return true;
          return a.name.toLowerCase().contains(q) ||
              a.adminId.toLowerCase().contains(q) ||
              a.email.toLowerCase().contains(q);
        }).toList();

        if (filtered.isEmpty) {
          return const EmptyStateView(
            icon: Icons.security_rounded,
            title: 'No Admin Records',
            message: 'Authorize an additional Admin record here.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 84),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final a = filtered[index];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      a.isActive ? AppColors.primaryRed : AppColors.mutedText,
                  child: const Icon(Icons.admin_panel_settings,
                      color: Colors.white),
                ),
                title: Text(
                  '${a.name} (${a.adminId})${a.isSuperAdmin ? " ★" : ""}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                subtitle: Text(
                  '${a.email} • ${a.registrationStatus.toUpperCase()} • ${a.isActive ? "Active" : "Inactive"}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: a.uid == SessionController.instance.user?.uid
                    ? const Chip(
                        label: Text('You', style: TextStyle(fontSize: 10)))
                    : IconButton(
                        icon: Icon(
                          a.isActive
                              ? Icons.block_rounded
                              : Icons.check_circle_outline,
                          color: a.isActive
                              ? AppColors.primaryRed
                              : AppColors.successGreen,
                        ),
                        tooltip: a.isActive ? 'Deactivate' : 'Activate',
                        onPressed: () =>
                            AdminRecordRepository.toggleAdminStatus(
                                a, !a.isActive),
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildApprovalsList() {
    return StreamBuilder<List<AppUser>>(
      stream: AdminRecordRepository.watchPendingApprovals(),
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
        final pending = snapshot.data ?? const [];
        if (pending.isEmpty) {
          return const EmptyStateView(
            icon: Icons.verified_user_outlined,
            title: 'No Pending Account Approvals',
            message:
                'Self-registered Teacher or Principal accounts awaiting Admin verification will appear here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 84),
          itemCount: pending.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final u = pending[index];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.warningAmber,
                  child: const Icon(Icons.hourglass_top, color: Colors.white),
                ),
                title: Text(
                  '${u.name} (${u.role.shortLabel})',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  '${u.email}\nStatus: Pending Admin Approval',
                  style: const TextStyle(fontSize: 11.5),
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle_rounded,
                          color: AppColors.successGreen),
                      tooltip: 'Approve Account',
                      onPressed: () async {
                        try {
                          await AdminRecordRepository.approvePendingAccount(u);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Approved ${u.name} (${u.role.shortLabel}).'),
                              backgroundColor: AppColors.successGreen,
                            ),
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  FirestoreErrorHandler.messageFromException(e)),
                              backgroundColor: AppColors.primaryRed,
                            ),
                          );
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.cancel_rounded,
                          color: AppColors.primaryRed),
                      tooltip: 'Reject Account',
                      onPressed: () async {
                        await AdminRecordRepository.rejectPendingAccount(u);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
