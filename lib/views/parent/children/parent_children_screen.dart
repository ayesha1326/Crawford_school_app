import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/viewmodels/parent/parent_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class ParentChildrenScreen extends StatelessWidget {
  const ParentChildrenScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [
        PortalRole.parent,
        PortalRole.admin,
        PortalRole.principal,
      ],
      child: Consumer<ParentViewModel>(
        builder: (context, vm, _) {
          final children = vm.linkedChildren;
          final active = vm.selectedChild;

          return ResponsivePortalScaffold(
            activeRoute: AppRoutes.parentChildren,
            title: 'My Linked Children',
            subtitle: '${children.length} student profile(s) linked',
            body: children.isEmpty
                ? const EmptyStateView(
                    icon: Icons.family_restroom_outlined,
                    title: 'No Linked Children',
                    message:
                        'Ask School Administration to link your child accounts.',
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text(
                        'Select Active Child',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkNavy),
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(children.length, (i) {
                        final child = children[i];
                        final isSelected = i == vm.selectedChildIndex;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primaryRed
                                  : AppColors.borderGrey,
                              width: isSelected ? 1.8 : 1.0,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 26,
                                      backgroundColor: AppColors.darkNavy,
                                      backgroundImage: child.photoUrl.isNotEmpty
                                          ? NetworkImage(child.photoUrl)
                                          : null,
                                      child: child.photoUrl.isEmpty
                                          ? Text(
                                              child.name.isNotEmpty
                                                  ? child.name[0].toUpperCase()
                                                  : 'S',
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            child.name,
                                            style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800),
                                          ),
                                          Text(
                                            '${child.classDisplay} • Roll ${child.rollNumber} • Adm ${child.admissionNumber}',
                                            style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.secondaryText),
                                          ),
                                          Text(
                                            'Session ${child.academicSession} • Status: ${child.status}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.secondaryText),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isSelected)
                                      const Chip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text('Active',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700)),
                                        backgroundColor: AppColors.primaryRed,
                                      )
                                    else
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                          minimumSize: Size.zero,
                                        ),
                                        onPressed: () => vm.selectChild(i),
                                        child: const Text('Select',
                                            style: TextStyle(fontSize: 12)),
                                      ),
                                  ],
                                ),
                                const Divider(height: 20),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _ChildQuickAction(
                                      label: 'Attendance',
                                      icon: Icons.event_available_rounded,
                                      onTap: () {
                                        vm.selectChild(i);
                                        Navigator.pushNamed(context,
                                            AppRoutes.parentAttendance);
                                      },
                                    ),
                                    _ChildQuickAction(
                                      label: 'Results',
                                      icon: Icons.assessment_rounded,
                                      onTap: () {
                                        vm.selectChild(i);
                                        Navigator.pushNamed(
                                            context, AppRoutes.parentResults);
                                      },
                                    ),
                                    _ChildQuickAction(
                                      label: 'Class Diary',
                                      icon: Icons.auto_stories_rounded,
                                      onTap: () {
                                        vm.selectChild(i);
                                        Navigator.pushNamed(
                                            context, AppRoutes.parentDiary);
                                      },
                                    ),
                                    _ChildQuickAction(
                                      label: 'Homework',
                                      icon: Icons.edit_note_rounded,
                                      onTap: () {
                                        vm.selectChild(i);
                                        Navigator.pushNamed(
                                            context, AppRoutes.parentHomework);
                                      },
                                    ),
                                    _ChildQuickAction(
                                      label: 'Timetable',
                                      icon: Icons.calendar_month_rounded,
                                      onTap: () {
                                        vm.selectChild(i);
                                        Navigator.pushNamed(
                                            context, AppRoutes.parentTimetable);
                                      },
                                    ),
                                    _ChildQuickAction(
                                      label: 'Fees',
                                      icon: Icons.receipt_long_rounded,
                                      onTap: () {
                                        vm.selectChild(i);
                                        Navigator.pushNamed(
                                            context, AppRoutes.parentFees);
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      if (active != null) _buildSelectedChildDetails(active),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedChildDetails(Student child) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${child.name} • Profile Summary (Read-Only)',
            style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: AppColors.darkNavy),
          ),
          const Divider(height: 18),
          _infoRow('Full Name', child.name),
          _infoRow('Admission Number', child.admissionNumber),
          _infoRow('Roll Number', child.rollNumber),
          _infoRow('Class & Section', child.classDisplay),
          _infoRow('Academic Session', child.academicSession),
          _infoRow('Admission Date', child.admissionDate.isEmpty ? 'N/A' : child.admissionDate),
          _infoRow('Guardian Name', child.parentName),
          _infoRow('Emergency Contact', child.emergencyContact),
          _infoRow('Blood Group', child.bloodGroup),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.secondaryText)),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(val,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _ChildQuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ChildQuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: AppColors.primaryRed),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
    );
  }
}
