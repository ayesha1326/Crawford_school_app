import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/crawford_logo.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushNotifications = true;
  bool _emailAlerts = true;
  bool _feeReminders = true;

  void _showAboutAppDialog() {
    showAboutDialog(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion: 'Version 2.0.0 (Firebase Production)',
      applicationIcon: const CrawfordLogo(size: 36, showText: false),
      children: const [
        Text(
          'Crawford Grammar School Official Management Portal for Administration, Principal, Faculty, and Parents.',
          style: TextStyle(fontSize: 13),
        ),
      ],
    );
  }

  Future<void> _sendResetEmail() async {
    final email = SessionController.instance.user?.email ?? '';
    if (email.isEmpty) {
      Navigator.pushNamed(context, AppRoutes.forgotPassword);
      return;
    }
    try {
      await AuthService.sendPasswordResetEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset email sent to $email.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to send reset email: $e'),
          backgroundColor: AppColors.primaryRed,
        ),
      );
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text(
          'Are you sure you want to end your current session and sign out?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.primaryRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await SessionController.instance.signOut();
              if (!mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.welcome,
                (route) => false,
              );
            },
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final user = session.user;

    final body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderGrey),
            ),
            child: Row(
              children: [
                UserAvatarWidget(
                  name: session.displayName,
                  photoUrl: user?.photoUrl ?? '',
                  radius: 26,
                  backgroundColor: AppColors.primaryRed,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.displayName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? 'Not signed in',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.secondaryText),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.accentNavyLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              user?.role.displayName ?? 'Guest',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.darkNavy,
                              ),
                            ),
                          ),
                          if (AuthService.currentFirebaseUser != null)
                            InkWell(
                              onTap: AuthService.currentFirebaseUser!.emailVerified
                                  ? null
                                  : () async {
                                      try {
                                        await AuthService.sendVerificationEmail();
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Verification email sent! Please check your inbox.'),
                                            backgroundColor:
                                                AppColors.successGreen,
                                          ),
                                        );
                                      } catch (e) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('$e'),
                                            backgroundColor:
                                                AppColors.primaryRed,
                                          ),
                                        );
                                      }
                                    },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AuthService
                                          .currentFirebaseUser!.emailVerified
                                      ? AppColors.successLight
                                      : AppColors.accentRedLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  AuthService.currentFirebaseUser!.emailVerified
                                      ? 'Email Verified'
                                      : 'Verify Email (Tap)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AuthService
                                            .currentFirebaseUser!.emailVerified
                                        ? AppColors.successGreen
                                        : AppColors.primaryRed,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('Notifications & Preferences'),
          _buildSwitchTile(
            'Push Notifications',
            'Receive school circulars & announcements',
            _pushNotifications,
            (v) => setState(() => _pushNotifications = v),
          ),
          _buildSwitchTile(
            'Email Bulletins',
            'Academic updates and circulars',
            _emailAlerts,
            (v) => setState(() => _emailAlerts = v),
          ),
          _buildSwitchTile(
            'Fee Invoice Reminders',
            'Due date notifications in PKR',
            _feeReminders,
            (v) => setState(() => _feeReminders = v),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('Account Security'),
          _buildNavTile(
            Icons.password_rounded,
            'Change Password',
            () => Navigator.pushNamed(context, AppRoutes.changePassword),
          ),
          _buildNavTile(
            Icons.lock_reset_rounded,
            'Send Password Reset Email',
            _sendResetEmail,
          ),
          _buildNavTile(
            Icons.checklist_rtl_rounded,
            'My Tasks & Reminders',
            () => Navigator.pushNamed(context, AppRoutes.userTasks),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader('School & Support'),
          _buildNavTile(
            Icons.tour_outlined,
            'Book a Campus Visit',
            () => Navigator.pushNamed(context, AppRoutes.bookCampusVisit),
          ),
          _buildNavTile(
            Icons.rate_review_outlined,
            'Give School Feedback',
            () => Navigator.pushNamed(context, AppRoutes.giveFeedback),
          ),
          _buildNavTile(
            Icons.info_outline_rounded,
            'About Application',
            _showAboutAppDialog,
          ),
          const SizedBox(height: 20),
          ListTile(
            tileColor: AppColors.accentRedLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.primaryRed),
            ),
            leading:
                const Icon(Icons.logout_rounded, color: AppColors.primaryRed),
            title: const Text(
              'Sign Out of Portal',
              style: TextStyle(
                color: AppColors.primaryRed,
                fontWeight: FontWeight.w700,
              ),
            ),
            onTap: _showLogoutDialog,
          ),
          const SizedBox(height: 24),
        ],
      );

    if (session.isAuthenticated) {
      return ResponsivePortalScaffold(
        activeRoute: AppRoutes.settings,
        title: 'Settings & Account',
        body: body,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settings & Account')),
      body: body,
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.secondaryText,
        ),
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    bool val,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.cardWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderGrey),
        ),
        clipBehavior: Clip.antiAlias,
        child: SwitchListTile(
          title: Text(title,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.secondaryText)),
          value: val,
          activeColor: AppColors.primaryRed,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildNavTile(IconData icon, String title, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.cardWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderGrey),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(icon, color: AppColors.darkNavy, size: 20),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: AppColors.secondaryText),
          onTap: onTap,
        ),
      ),
    );
  }
}
