import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/data/models/admission_application.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminAdmissionsScreen extends StatefulWidget {
  const AdminAdmissionsScreen({Key? key}) : super(key: key);

  @override
  State<AdminAdmissionsScreen> createState() => _AdminAdmissionsScreenState();
}

class _AdminAdmissionsScreenState extends State<AdminAdmissionsScreen> {
  String _statusFilter = 'All';
  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  Future<void> _updateStatus(
    AdmissionApplication app,
    AdmissionStatus status,
  ) async {
    try {
      final remark = status == AdmissionStatus.approved
          ? 'Approved for enrollment by School Administration.'
          : status == AdmissionStatus.rejected
              ? 'Application declined for the requested session.'
              : 'Application is under review.';
      await AcademicExtrasRepository.updateAdmissionStatus(
          app.id, status, remark);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Application ${app.applicationNumber} marked ${status.name}.'),
          backgroundColor: AppColors.successGreen,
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
        title: 'Admissions Review',
        subtitle: 'Submitted admission applications',
        activeRoute: AppRoutes.adminAdmissions,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'pending', 'underReview', 'approved', 'rejected']
                      .map((st) {
                    final sel = _statusFilter == st;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(st.toUpperCase()),
                        selected: sel,
                        selectedColor: AppColors.primaryRed,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sel ? Colors.white : AppColors.primaryText,
                        ),
                        onSelected: (_) => setState(() => _statusFilter = st),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<AdmissionApplication>>(
                stream: AcademicExtrasRepository.watchAdmissions(),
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
                  final list = all
                      .where((a) =>
                          _statusFilter == 'All' ||
                          a.status.name == _statusFilter)
                      .toList();

                  if (all.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.fact_check_outlined,
                      title: 'No Admission Applications Yet',
                      message:
                          'Submitted online admission applications will appear here in real time.',
                    );
                  }
                  if (list.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.filter_list_off_rounded,
                      title: 'No Matching Applications',
                      message: 'No applications match the selected status filter.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final app = list[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    app.applicationNumber,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryRed,
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      app.status.name.toUpperCase(),
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                app.studentFullName,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Applying for: ${app.applyingGrade} • Father: ${app.fatherName}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.secondaryText),
                              ),
                              Text(
                                'Contact: ${app.guardianContact} • ${app.guardianEmail}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.secondaryText),
                              ),
                              if (_isAdmin) ...[
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () => _updateStatus(
                                          app, AdmissionStatus.rejected),
                                      child: const Text('Reject'),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              AppColors.successGreen),
                                      onPressed: () => _updateStatus(
                                          app, AdmissionStatus.approved),
                                      child: const Text('Approve'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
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
