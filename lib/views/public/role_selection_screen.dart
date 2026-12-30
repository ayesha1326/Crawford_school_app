import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/widgets/common/crawford_logo.dart';
import 'package:crawford_school_app/widgets/common/custom_button.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({Key? key}) : super(key: key);

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  PortalRole _selectedRole = PortalRole.student;

  final List<Map<String, dynamic>> _roles = [
    {
      'role': PortalRole.student,
      'title': 'Student Portal',
      'subtitle':
          'Timetable, homework, attendance register, published exam results, fee vouchers & profile.',
      'icon': Icons.school_rounded,
      'badge': 'Student Desk',
    },
    {
      'role': PortalRole.parent,
      'title': 'Parent Portal',
      'subtitle':
          'Track linked children’s attendance, published results, fee invoices, timetable & notices.',
      'icon': Icons.family_restroom_rounded,
      'badge': 'Guardian Access',
    },
    {
      'role': PortalRole.teacher,
      'title': 'Teacher Portal',
      'subtitle':
          'Assigned classes, daily attendance register, marks entry, assignments & leave requests.',
      'icon': Icons.co_present_rounded,
      'badge': 'Faculty Desk',
    },
    {
      'role': PortalRole.principal,
      'title': 'Principal Portal',
      'subtitle':
          'School-wide oversight, academic performance, attendance, fee reports & audit trail.',
      'icon': Icons.account_balance_rounded,
      'badge': 'Leadership',
    },
    {
      'role': PortalRole.admin,
      'title': 'Admin Portal',
      'subtitle':
          'Manage students, teachers, parents, staff, attendance, exams, fees, finances & inventory.',
      'icon': Icons.admin_panel_settings_rounded,
      'badge': 'School Office',
    },
  ];

  void _proceedToLogin() {
    Navigator.pushNamed(
      context,
      AppRoutes.login,
      arguments: _selectedRole,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedTitle =
        _roles.firstWhere((r) => r['role'] == _selectedRole)['title'] as String;

    return Scaffold(
      backgroundColor: AppColors.background,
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
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Column(
                  children: [
                    CrawfordLogo(size: 40, showText: true, compact: true),
                    SizedBox(height: 12),
                    Text(
                      'Crawford School Portals',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Select your designated portal and sign in with your registered school credentials',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.secondaryText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: _roles.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = _roles[index];
                    final PortalRole role = item['role'] as PortalRole;
                    final bool isSelected = _selectedRole == role;

                    return InkWell(
                      onTap: () => setState(() => _selectedRole = role),
                      borderRadius: BorderRadius.circular(16),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardWhite,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryRed
                                : AppColors.borderGrey,
                            width: isSelected ? 2.0 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected
                                  ? AppColors.primaryRed.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryRed
                                    : AppColors.darkNavy.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                item['icon'] as IconData,
                                color: isSelected
                                    ? AppColors.pureWhite
                                    : AppColors.darkNavy,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item['title'] as String,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? AppColors.primaryRed
                                                : AppColors.primaryText,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColors.accentRedLight
                                              : AppColors.lightGrey,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          item['badge'] as String,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? AppColors.primaryRed
                                                : AppColors.secondaryText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item['subtitle'] as String,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.secondaryText,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14.0),
                child: CustomButton(
                  text: 'Sign In to $selectedTitle',
                  icon: Icons.login_rounded,
                  onPressed: _proceedToLogin,
                  type: ButtonType.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
