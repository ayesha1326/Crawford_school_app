import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/viewmodels/auth/auth_view_model.dart';
import 'package:crawford_school_app/widgets/common/crawford_logo.dart';
import 'package:crawford_school_app/widgets/common/custom_button.dart';
import 'package:crawford_school_app/widgets/common/custom_text_field.dart';
import 'package:crawford_school_app/widgets/common/wave_painter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  PortalRole? _expectedPortal;
  bool _initializedArgs = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedArgs) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is PortalRole) {
        _expectedPortal = args;
      }
      _initializedArgs = true;
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      AuthViewModel? vm;
      try {
        vm = Provider.of<AuthViewModel>(context, listen: false);
      } catch (_) {}
      if (vm != null) {
        final signed = await vm.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          expectedRole: _expectedPortal,
        );
        if (signed == null) {
          throw Exception(vm.errorMessage ?? 'Unable to sign in.');
        }
      } else {
        final user = await AuthService.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          expectedRole: _expectedPortal,
        );
        await SessionController.instance.setAuthenticatedUser(user);
      }
      if (!mounted) return;
      AppRoutes.navigateToActivePortal(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = FirestoreErrorHandler.messageFromException(e);
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: WaveBackground(
        showTopWave: true,
        showBottomWave: true,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppColors.primaryText,
                        ),
                        onPressed: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            Navigator.pushReplacementNamed(
                                context, AppRoutes.welcome);
                          }
                        },
                      ),
                      Flexible(
                        child: InkWell(
                          onTap: () => Navigator.pushReplacementNamed(
                            context,
                            AppRoutes.roleSelection,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentRedLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_user_outlined,
                                  size: 14,
                                  color: AppColors.primaryRed,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    _expectedPortal != null
                                        ? _expectedPortal!.displayName
                                        : 'Auto-Role Login',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryRed,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const CrawfordLogo(size: 52, showText: true),
                  const SizedBox(height: 20),
                  const Text(
                    'Sign In to Crawford Portal',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _expectedPortal != null
                        ? 'Verifying credentials for ${_expectedPortal!.displayName}'
                        : 'Your dashboard opens automatically based on your registered role',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_errorMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accentRedLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppColors.primaryRed.withOpacity(0.4)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.primaryRed,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryDarkRed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  CustomTextField(
                    controller: _emailController,
                    label: 'Registered Email',
                    hintText: _expectedPortal == PortalRole.student
                        ? 'student@gmail.com'
                        : 'name@crawford.edu.pk',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: FormValidators.validateEmail,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _passwordController,
                    label: 'Password',
                    hintText: 'Enter your password',
                    isPassword: true,
                    prefixIcon: Icons.lock_outline_rounded,
                    validator: FormValidators.validatePassword,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.pushNamed(
                                context,
                                AppRoutes.forgotPassword,
                                arguments: _expectedPortal,
                              ),
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryRed,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  CustomButton(
                    text: 'Sign In',
                    onPressed: _isLoading ? () {} : _handleLogin,
                    type: ButtonType.primary,
                    isLoading: _isLoading,
                  ),
                  const SizedBox(height: 16),
                  if (_expectedPortal == PortalRole.admin) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.register,
                                  arguments: PortalRole.admin,
                                ),
                        icon: const Icon(Icons.admin_panel_settings_rounded,
                            color: AppColors.darkNavy),
                        label: const Text(
                          'Register New Admin Account',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkNavy,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_expectedPortal != null)
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => setState(() {
                                _expectedPortal = null;
                                _errorMessage = null;
                              }),
                      child: const Text(
                        'Sign in without portal filter (Auto-detect role)',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.darkNavy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'First time activating your account? ',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      InkWell(
                        onTap: _isLoading
                            ? null
                            : () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.register,
                                  arguments: _expectedPortal,
                                ),
                        child: const Text(
                          'Register',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderGrey),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 18,
                          color: AppColors.darkNavy,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Every portal registration is verified against official School Administration records. Your dashboard opens automatically according to your assigned role.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.secondaryText,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
