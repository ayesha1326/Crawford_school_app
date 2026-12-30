import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/constants/asset_paths.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/widgets/common/crawford_logo.dart';
import 'package:crawford_school_app/widgets/common/custom_button.dart';
import 'package:crawford_school_app/widgets/common/safe_image.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // School Building Hero Banner with Crawford Badge
              Stack(
                children: [
                  SafeImage(
                    assetPath: AssetPaths.schoolBuilding,
                    height: 260,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.account_balance_rounded,
                    label: 'Crawford Main Academic Campus',
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppColors.background,
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.6, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.darkNavy.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.verified_rounded, color: AppColors.primaryRed, size: 16),
                          SizedBox(width: 6),
                          Text(
                            AppConstants.schoolEstablished,
                            style: TextStyle(
                              color: AppColors.pureWhite,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    const CrawfordLogo(
                      size: 56,
                      showText: true,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Excellence in Education,\nLeadership & Character',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Welcome to the official digital portal of Crawford Grammar School. Access student records, fee vouchers, academic performance, and institutional announcements in one unified platform.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: AppColors.secondaryText,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Primary Action: Get Started / Select Portal
                    CustomButton(
                      text: 'Select Your Portal',
                      icon: Icons.grid_view_rounded,
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.roleSelection);
                      },
                      type: ButtonType.primary,
                    ),
                    const SizedBox(height: 12),

                    // Direct Apply for Admission button
                    CustomButton(
                      text: 'Apply for Admission 2026',
                      icon: Icons.edit_note_rounded,
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.admissionsLanding);
                      },
                      type: ButtonType.secondary,
                    ),
                    const SizedBox(height: 12),

                    // Login & Register Rows
                    Row(
                      children: [
                        Expanded(
                          child: CustomButton(
                            text: 'Login',
                            onPressed: () {
                              Navigator.pushNamed(context, AppRoutes.login);
                            },
                            type: ButtonType.outline,
                            height: 48,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CustomButton(
                            text: 'Register',
                            onPressed: () {
                              Navigator.pushNamed(context, AppRoutes.register);
                            },
                            type: ButtonType.outline,
                            height: 48,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Quick Informational Tour Links
                    InkWell(
                      onTap: () {
                        Navigator.pushNamed(context, AppRoutes.aboutSchool);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.cardWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderGrey),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: AppColors.primaryRed, size: 20),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Explore About School, Vision & Facilities',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ),
                            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.secondaryText),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Quick Campus Visit & Feedback Row
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => Navigator.pushNamed(context, AppRoutes.bookCampusVisit),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.cardWhite,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.borderGrey),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.tour_rounded, color: AppColors.darkNavy, size: 16),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Campus Visit',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.darkNavy),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () => Navigator.pushNamed(context, AppRoutes.giveFeedback),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.cardWhite,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.borderGrey),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.rate_review_rounded, color: AppColors.primaryRed, size: 16),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Feedback',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primaryRed),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
