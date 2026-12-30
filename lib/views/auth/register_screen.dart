import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/core/constants/admin_security_config.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/app_user.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/viewmodels/auth/auth_view_model.dart';
import 'package:crawford_school_app/widgets/common/crawford_logo.dart';
import 'package:crawford_school_app/widgets/common/custom_button.dart';
import 'package:crawford_school_app/widgets/common/custom_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _accessCodeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Public registration displays Student, Parent, Teacher, Principal.
  // Admin Registration opens directly when navigated from the Admin Portal,
  // protected by the configurable Admin Registration Access Code & policy
  // (no dependency on any deleted/hardcoded Initial Admin account).
  static const List<PortalRole> _publicRoles = [
    PortalRole.student,
    PortalRole.parent,
    PortalRole.teacher,
    PortalRole.principal,
  ];

  PortalRole _selectedRole = PortalRole.student;
  bool _isAdminPortalMode = false;
  AdminRegistrationPolicy _adminPolicy = AdminRegistrationPolicy.defaults();
  bool _initializedArgs = false;
  bool _termsAgreed = false;
  bool _isLoading = false;
  String? _errorBanner;
  ProfileSaveIncompleteException? _pendingRecovery;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedArgs) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args == PortalRole.admin) {
        _isAdminPortalMode = true;
        _selectedRole = PortalRole.admin;
        _loadAdminPolicy();
      } else if (args is PortalRole && _publicRoles.contains(args)) {
        _selectedRole = args;
      }
      _initializedArgs = true;
    }
  }

  Future<void> _loadAdminPolicy() async {
    final policy = await AuthService.getAdminRegistrationPolicy();
    if (!mounted) return;
    setState(() {
      _adminPolicy = policy;
      _isAdminPortalMode = true;
      _selectedRole = PortalRole.admin;
      if (!policy.enabled) {
        _errorBanner =
            'An active School Administrator is already registered. Additional Admin accounts must be created inside the Admin Dashboard (Account Management -> Create Admin).';
      }
    });
  }

  String get _roleNoticeText {
    if (_isAdminPortalMode) {
      if (!_adminPolicy.enabled) {
        return 'Admin Registration Locked: An active School Administrator already exists. Additional Admin accounts must be created inside the Admin Dashboard (Account Management -> Create Admin).';
      }
      if (_adminPolicy.requireAccessCode) {
        return 'Protected Admin Registration: Enter your Full Name, Email, Phone Number, Password, and the configured Admin Registration Access Code.';
      }
      return 'Admin Portal Registration: Register with Full Name, Email, Phone Number, and Password to become an active School Administrator. Once registered, public Admin registration locks automatically.';
    }
    switch (_selectedRole) {
      case PortalRole.student:
        return 'Register with your Full Name, Email, and Password. If Administration already pre-registered your email, your school profile will link automatically.';
      case PortalRole.parent:
        return 'Register your Parent/Guardian account with Name, Email, and Password to access your linked children’s school records.';
      case PortalRole.teacher:
        return 'Register with Name, Email, and Password. Pre-authorized official teacher emails activate immediately; other requests remain Pending until Admin approves.';
      case PortalRole.principal:
        return 'Register with Name, Email, and Password. Pre-authorized official Principal emails activate immediately; other requests remain Pending until Admin approves.';
      case PortalRole.admin:
        return '';
    }
  }

  Future<void> _handleRegister({bool retryProfileOnly = false}) async {
    setState(() => _errorBanner = null);
    if (_isAdminPortalMode && !_adminPolicy.enabled) {
      setState(() {
        _errorBanner =
            'An active School Administrator is already registered. Additional Admin accounts must be created inside the Admin Dashboard (Account Management -> Create Admin).';
      });
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (!_termsAgreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept Crawford Grammar School policies.'),
          backgroundColor: AppColors.primaryRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      AuthViewModel? vm;
      try {
        vm = Provider.of<AuthViewModel>(context, listen: false);
      } catch (_) {}

      final AppUser profile;
      if (_isAdminPortalMode) {
        if (vm != null) {
          final registered = await vm.registerAdmin(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            phone: _phoneController.text.trim(),
            password: _passwordController.text,
            accessCode: _accessCodeController.text.trim(),
            retryExistingAuth: retryProfileOnly,
          );
          if (registered == null) {
            throw Exception(vm.errorMessage ?? 'Admin registration failed.');
          }
          profile = registered;
        } else {
          profile = await AuthService.registerAdmin(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            phone: _phoneController.text.trim(),
            password: _passwordController.text,
            accessCode: _accessCodeController.text.trim(),
            retryExistingAuth: retryProfileOnly,
          );
          await SessionController.instance.setAuthenticatedUser(profile);
        }
      } else if (vm != null) {
        final registered = await vm.registerUser(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          role: _selectedRole,
          retryExistingAuth: retryProfileOnly,
        );
        if (registered == null) {
          throw Exception(vm.errorMessage ?? 'Registration failed.');
        }
        profile = registered;
      } else {
        profile = await AuthService.registerWithEmailAndPassword(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          role: _selectedRole,
          retryExistingAuth: retryProfileOnly,
        );
        if (!profile.isPendingApproval) {
          await SessionController.instance.setAuthenticatedUser(profile);
        }
      }

      setState(() => _pendingRecovery = null);

      if (profile.isPendingApproval) {
        if (!mounted) return;
        _showPendingApprovalDialog(profile);
        return;
      }

      if (!mounted) return;
      _showActiveSuccessDialog(profile);
    } on ProfileSaveIncompleteException catch (e) {
      if (!mounted) return;
      setState(() {
        _pendingRecovery = e;
        _errorBanner = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = FirestoreErrorHandler.messageFromException(e);
      setState(() => _errorBanner = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.primaryRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showActiveSuccessDialog(AppUser profile) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.successLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.successGreen,
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${profile.role.shortLabel} Account Created!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Welcome, ${profile.name}! Your Firebase Authentication account and Firestore profile (${profile.role.firestoreValue}) have been saved.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            CustomButton(
              text: 'Open ${profile.role.displayName}',
              onPressed: () {
                Navigator.pop(ctx);
                AppRoutes.navigateToActivePortal(context);
              },
              type: ButtonType.primary,
            ),
          ],
        ),
      ),
    );
  }

  void _showPendingApprovalDialog(AppUser profile) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF8E1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hourglass_top_rounded,
                color: AppColors.warningAmber,
                size: 46,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pending Admin Approval',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your ${profile.role.shortLabel} account (${profile.email}) was created in Firebase Authentication and saved as Pending. Once School Administration approves your account in Staff & Approvals, sign in with your email and password.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            CustomButton(
              text: 'Go to Login',
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              },
              type: ButtonType.primary,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _accessCodeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.primaryText,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isAdminPortalMode ? 'Admin Registration' : 'Portal Registration',
          style: const TextStyle(
            color: AppColors.primaryText,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: CrawfordLogo(size: 40, showText: true, compact: true),
                ),
                const SizedBox(height: 14),
                if (_isAdminPortalMode) ...[
                  const Text(
                    'Registration Portal',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ChoiceChip(
                        avatar: const Icon(
                          Icons.admin_panel_settings_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: const Text('Admin'),
                        selected: true,
                        selectedColor: AppColors.primaryRed,
                        labelStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        onSelected: (_) {},
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  const Text(
                    'Select Registration Type',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _publicRoles.map((role) {
                      final selected = _selectedRole == role;
                      return ChoiceChip(
                        label: Text(role.shortLabel),
                        selected: selected,
                        selectedColor: AppColors.primaryRed,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppColors.darkNavy,
                        ),
                        onSelected: _isLoading
                            ? null
                            : (_) => setState(() {
                                  _selectedRole = role;
                                  _errorBanner = null;
                                  _pendingRecovery = null;
                                }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.accentNavyLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _isAdminPortalMode
                            ? Icons.admin_panel_settings_rounded
                            : Icons.verified_user_outlined,
                        size: 18,
                        color: AppColors.darkNavy,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _roleNoticeText,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.darkNavy,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_errorBanner != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _pendingRecovery != null
                          ? const Color(0xFFFFF8E1)
                          : AppColors.accentRedLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _pendingRecovery != null
                            ? AppColors.warningAmber
                            : AppColors.primaryRed.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              _pendingRecovery != null
                                  ? Icons.warning_amber_rounded
                                  : Icons.error_outline_rounded,
                              color: _pendingRecovery != null
                                  ? AppColors.warningAmber
                                  : AppColors.primaryRed,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorBanner!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primaryDarkRed,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_pendingRecovery != null) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.darkNavy,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _isLoading
                                  ? null
                                  : () => _handleRegister(
                                      retryProfileOnly: true),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Retry Save Profile'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name *',
                  hintText: 'e.g. Ayesha Khan',
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) => FormValidators.textLength(
                    v,
                    fieldName: 'Full Name',
                    minLength: 2,
                    maxLength: 70,
                  ),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _emailController,
                  label: 'Email Address *',
                  hintText: 'name@crawford.edu.pk',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: FormValidators.validateEmail,
                ),
                if (_isAdminPortalMode) ...[
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _phoneController,
                    label: 'Phone Number *',
                    hintText: '+92 300 1234567',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: FormValidators.validatePhone,
                  ),
                  if (_adminPolicy.requireAccessCode) ...[
                    const SizedBox(height: 14),
                    CustomTextField(
                      controller: _accessCodeController,
                      label: 'Admin Registration Access Code *',
                      hintText: 'Enter configured school admin code',
                      isPassword: true,
                      prefixIcon: Icons.vpn_key_outlined,
                      validator: (v) => FormValidators.requiredField(
                        v,
                        fieldName: 'Admin Registration Access Code',
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _passwordController,
                  label: 'Create Password *',
                  hintText: 'Minimum 6 characters',
                  isPassword: true,
                  prefixIcon: Icons.lock_outline_rounded,
                  validator: FormValidators.validatePassword,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _confirmPasswordController,
                  label: 'Confirm Password *',
                  hintText: 'Re-enter your password',
                  isPassword: true,
                  prefixIcon: Icons.lock_reset_rounded,
                  validator: (val) {
                    if (val != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Checkbox(
                      value: _termsAgreed,
                      activeColor: AppColors.primaryRed,
                      onChanged: (val) =>
                          setState(() => _termsAgreed = val ?? false),
                    ),
                    const Expanded(
                      child: Text(
                        'I accept Crawford Grammar School portal policies and agree to keep my login credentials confidential.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                CustomButton(
                  text: _isAdminPortalMode
                      ? 'Register Admin Account'
                      : 'Register Account',
                  onPressed: (_isLoading || (_isAdminPortalMode && !_adminPolicy.enabled))
                      ? () {}
                      : () => _handleRegister(retryProfileOnly: false),
                  type: ButtonType.primary,
                  isLoading: _isLoading,
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Already registered? ',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    InkWell(
                      onTap: _isLoading
                          ? null
                          : () => Navigator.pushReplacementNamed(
                                context,
                                AppRoutes.login,
                                arguments: _isAdminPortalMode
                                    ? PortalRole.admin
                                    : _selectedRole,
                              ),
                      child: const Text(
                        'Sign In',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryRed,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
