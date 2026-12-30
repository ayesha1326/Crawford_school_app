import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/password_generator.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_settings_model.dart';
import 'package:crawford_school_app/viewmodels/admin/admin_settings_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({Key? key}) : super(key: key);

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _schoolNameCtrl = TextEditingController();
  final _domainCtrl = TextEditingController();
  final _studentFmtCtrl = TextEditingController();
  final _teacherFmtCtrl = TextEditingController();
  final _parentFmtCtrl = TextEditingController();
  final _usernameFmtCtrl = TextEditingController();
  final _sessionCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _adminAccessCodeCtrl = TextEditingController();

  String _attendanceMode = 'daily';
  bool _allowStudentSubmission = true;
  bool _autoPublishTeacherMarks = true;
  bool _loadedOnce = false;
  bool _allowAdminRegistration = true;
  bool _requireAdminAccessCode = true;
  bool _securityLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAdminPolicy();
  }

  Future<void> _loadAdminPolicy() async {
    try {
      final policy = await context
          .read<AdminSettingsViewModel>()
          .loadAdminRegistrationPolicy();
      if (!mounted) return;
      setState(() {
        _allowAdminRegistration = policy.enabled;
        _requireAdminAccessCode = policy.requireAccessCode;
        _securityLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _securityLoaded = true);
    }
  }

  @override
  void dispose() {
    _schoolNameCtrl.dispose();
    _domainCtrl.dispose();
    _studentFmtCtrl.dispose();
    _teacherFmtCtrl.dispose();
    _parentFmtCtrl.dispose();
    _usernameFmtCtrl.dispose();
    _sessionCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _adminAccessCodeCtrl.dispose();
    super.dispose();
  }

  void _populate(SchoolSettingsModel s) {
    if (_loadedOnce) return;
    _schoolNameCtrl.text = s.schoolName;
    _domainCtrl.text = s.schoolDomain;
    _studentFmtCtrl.text = s.studentEmailFormat;
    _teacherFmtCtrl.text = s.teacherEmailFormat;
    _parentFmtCtrl.text = s.parentEmailFormat;
    _usernameFmtCtrl.text = s.usernameFormat;
    _sessionCtrl.text = s.currentSession;
    _phoneCtrl.text = s.schoolPhone;
    _emailCtrl.text = s.schoolEmail;
    _addressCtrl.text = s.schoolAddress;
    _attendanceMode = s.attendanceMode;
    _allowStudentSubmission = s.allowStudentAssignmentSubmission;
    _autoPublishTeacherMarks = s.autoPublishTeacherMarks;
    _loadedOnce = true;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminSettingsViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin],
      child: ResponsivePortalScaffold(
        title: 'School Settings',
        subtitle:
            'Institutional email formats, username templates & academic configuration',
        activeRoute: AppRoutes.adminSettings,
        body: StreamBuilder<SchoolSettingsModel>(
          stream: vm.settingsStream,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting &&
                !_loadedOnce) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ErrorStateView(error: snap.error!);
            }
            final data = snap.data ?? const SchoolSettingsModel();
            _populate(data);

            final previewStudentEmail =
                AccountCredentialGenerator.buildOfficialEmail(
              fullName: 'Amina Tariq',
              identifier: 'CGS-2026-001',
              domain: _domainCtrl.text,
              emailFormat: _studentFmtCtrl.text,
              usernameFormat: _usernameFmtCtrl.text,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Institutional Email & Username Policy',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Available placeholders: {first}, {last}, {id}, {username}, {domain}',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.secondaryText),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _domainCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'School Email Domain *',
                                hintText: 'crawford.edu.pk',
                              ),
                              validator: (v) => FormValidators.requiredField(v,
                                  fieldName: 'Domain'),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _usernameFmtCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Username Format *',
                                hintText: '{first}.{last}',
                              ),
                              validator: (v) => FormValidators.requiredField(v,
                                  fieldName: 'Username format'),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _studentFmtCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Student Email Format *',
                                hintText: '{username}@{domain}',
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _teacherFmtCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Teacher Email Format *',
                                hintText: '{username}@{domain}',
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _parentFmtCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Parent Email Format *',
                                hintText: '{username}.parent@{domain}',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.accentNavyLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Preview Student Email: $previewStudentEmail',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.darkNavy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Academic & School Configuration',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _schoolNameCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'School Name *'),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _sessionCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Current Academic Session *'),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              value: _attendanceMode,
                              decoration: const InputDecoration(
                                  labelText: 'Attendance Configuration'),
                              items: const [
                                DropdownMenuItem(
                                  value: 'daily',
                                  child: Text('Daily Class Register'),
                                ),
                                DropdownMenuItem(
                                  value: 'subject_period',
                                  child: Text('Subject / Period-wise Register'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _attendanceMode = v);
                                }
                              },
                            ),
                            const SizedBox(height: 8),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                  'Allow Student Assignment Submissions'),
                              value: _allowStudentSubmission,
                              onChanged: (v) =>
                                  setState(() => _allowStudentSubmission = v),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                  'Publish Teacher-Uploaded Marks Immediately'),
                              subtitle: const Text(
                                  'Allows saved marks to reflect immediately in Student & Parent portals'),
                              value: _autoPublishTeacherMarks,
                              onChanged: (v) =>
                                  setState(() => _autoPublishTeacherMarks = v),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _phoneCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'School Phone'),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _emailCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Admissions / Contact Email'),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _addressCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Campus Address'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: vm.isSaving
                            ? null
                            : () async {
                                if (!_formKey.currentState!.validate()) return;
                                final ok = await vm.saveSettings(
                                  SchoolSettingsModel(
                                    schoolName: _schoolNameCtrl.text.trim(),
                                    schoolDomain: _domainCtrl.text.trim(),
                                    studentEmailFormat:
                                        _studentFmtCtrl.text.trim(),
                                    teacherEmailFormat:
                                        _teacherFmtCtrl.text.trim(),
                                    parentEmailFormat:
                                        _parentFmtCtrl.text.trim(),
                                    usernameFormat:
                                        _usernameFmtCtrl.text.trim(),
                                    currentSession: _sessionCtrl.text.trim(),
                                    attendanceMode: _attendanceMode,
                                    allowStudentAssignmentSubmission:
                                        _allowStudentSubmission,
                                    autoPublishTeacherMarks:
                                        _autoPublishTeacherMarks,
                                    schoolPhone: _phoneCtrl.text.trim(),
                                    schoolEmail: _emailCtrl.text.trim(),
                                    schoolAddress: _addressCtrl.text.trim(),
                                  ),
                                );
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'School settings saved.'
                                        : (vm.errorMessage ??
                                            'Unable to save settings.')),
                                    backgroundColor: ok
                                        ? AppColors.successGreen
                                        : AppColors.primaryRed,
                                  ),
                                );
                              },
                        icon: const Icon(Icons.save_rounded),
                        label: Text(
                            vm.isSaving ? 'Saving...' : 'Save School Settings'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Admin Registration Security',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Control whether new Administrators can self-register from Admin Login -> Register and optionally enforce a custom school Admin Registration Access Code.',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.secondaryText),
                            ),
                            const SizedBox(height: 8),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                  'Allow Admin Portal Self-Registration'),
                              subtitle: const Text(
                                  'Turn OFF in production once Admin accounts are created; existing Admins can still add Admins inside Account Management.'),
                              value: _allowAdminRegistration,
                              onChanged: !_securityLoaded
                                  ? null
                                  : (v) => setState(
                                      () => _allowAdminRegistration = v),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                  'Require Admin Registration Access Code'),
                              value: _requireAdminAccessCode,
                              onChanged: !_securityLoaded
                                  ? null
                                  : (v) => setState(
                                      () => _requireAdminAccessCode = v),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _adminAccessCodeCtrl,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText:
                                    'Update Custom Admin Access Code (optional)',
                                hintText:
                                    'Leave blank to keep existing access code',
                                prefixIcon: Icon(Icons.vpn_key_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: (vm.isSaving || !_securityLoaded)
                                    ? null
                                    : () async {
                                        final newCode =
                                            _adminAccessCodeCtrl.text.trim();
                                        if (_allowAdminRegistration &&
                                            _requireAdminAccessCode &&
                                            newCode.isEmpty) {
                                          final existing = await vm
                                              .loadAdminRegistrationPolicy();
                                          if (!mounted) return;
                                          if (!existing.useCustomSecret) {
                                            ScaffoldMessenger.of(this.context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Please enter a custom Admin Access Code when enabling code-protected registration.',
                                                ),
                                                backgroundColor:
                                                    AppColors.primaryRed,
                                              ),
                                            );
                                            return;
                                          }
                                        }
                                        final ok = await vm
                                            .saveAdminRegistrationPolicy(
                                          enabled: _allowAdminRegistration,
                                          requireAccessCode:
                                              _requireAdminAccessCode,
                                          newAccessCode: newCode,
                                        );
                                        if (ok) {
                                          _adminAccessCodeCtrl.clear();
                                        }
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(this.context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(ok
                                                ? 'Admin registration security policy saved.'
                                                : (vm.errorMessage ??
                                                    'Unable to update Admin security policy.')),
                                            backgroundColor: ok
                                                ? AppColors.successGreen
                                                : AppColors.primaryRed,
                                          ),
                                        );
                                      },
                                icon: const Icon(Icons.security_rounded),
                                label: const Text('Save Admin Security Policy'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
