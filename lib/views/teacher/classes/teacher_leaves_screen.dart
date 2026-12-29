import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/leave_request_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherLeavesScreen extends StatefulWidget {
  const TeacherLeavesScreen({Key? key}) : super(key: key);

  @override
  State<TeacherLeavesScreen> createState() => _TeacherLeavesScreenState();
}

class _TeacherLeavesScreenState extends State<TeacherLeavesScreen> {
  Future<void> _openApplyDialog() async {
    final formKey = GlobalKey<FormState>();
    final startCtrl =
        TextEditingController(text: AppFormatters.toDateKey(DateTime.now()));
    final endCtrl =
        TextEditingController(text: AppFormatters.toDateKey(DateTime.now()));
    final daysCtrl = TextEditingController(text: '1');
    final reasonCtrl = TextEditingController();
    String leaveType = 'Casual Leave';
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
                children: [
                  const Text(
                    'Submit Leave Application',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkNavy),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: leaveType,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Leave Type *'),
                    items: [
                      'Casual Leave',
                      'Medical Leave',
                      'Earned Leave',
                      'Emergency'
                    ]
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => leaveType = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: startCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Start Date *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Start date'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: endCtrl,
                          decoration:
                              const InputDecoration(labelText: 'End Date *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'End date'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: daysCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Number of Days *'),
                    validator: (v) => FormValidators.validateNumericRange(
                      v,
                      fieldName: 'Days',
                      min: 1,
                      max: 60,
                      allowDecimal: false,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: reasonCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Reason *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Reason',
                      minLength: 4,
                      maxLength: 300,
                    ),
                  ),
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
                                final user = SessionController.instance.user;
                                await AcademicExtrasRepository
                                    .createLeaveRequest(
                                  TeacherLeaveRequest(
                                    id: '',
                                    teacherUid: user?.uid ?? '',
                                    teacherName: user?.name ?? 'Teacher',
                                    leaveType: leaveType,
                                    startDate: startCtrl.text.trim(),
                                    endDate: endCtrl.text.trim(),
                                    numberOfDays:
                                        int.parse(daysCtrl.text.trim()),
                                    reason: reasonCtrl.text.trim(),
                                    applyDate:
                                        AppFormatters.toDateKey(DateTime.now()),
                                  ),
                                );
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Leave application sent.'),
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
                      child: const Text('Submit Request'),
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
    final role = SessionController.instance.role;
    final uid = SessionController.instance.user?.uid ?? '';
    final canApprove =
        role == PortalRole.admin || role == PortalRole.principal;

    return RoleGuard(
      allowedRoles: const [
        PortalRole.teacher,
        PortalRole.admin,
        PortalRole.principal,
      ],
      child: ResponsivePortalScaffold(
        title: 'Leave Requests',
        subtitle: 'Submit and track leave requests',
        activeRoute: AppRoutes.teacherLeaves,
        floatingActionButton: role == PortalRole.teacher
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Apply Leave'),
                onPressed: _openApplyDialog,
              )
            : null,
        body: StreamBuilder<List<TeacherLeaveRequest>>(
          stream: AcademicExtrasRepository.watchLeaveRequests(
            teacherUid: role == PortalRole.teacher ? uid : null,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ErrorStateView(error: snapshot.error!);
            }
            final list = snapshot.data ?? const [];
            if (list.isEmpty) {
              return EmptyStateView(
                icon: Icons.event_note_rounded,
                title: 'No Leave Requests Yet',
                message: 'Submitted faculty leave applications will appear here.',
                actionLabel: role == PortalRole.teacher ? 'Apply Leave' : null,
                onAction: role == PortalRole.teacher ? _openApplyDialog : null,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final r = list[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${r.teacherName} • ${r.leaveType}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                            Chip(
                              label: Text(r.status.name.toUpperCase(),
                                  style: const TextStyle(fontSize: 10)),
                            ),
                          ],
                        ),
                        Text(
                          '${r.startDate} to ${r.endDate} (${r.numberOfDays} day(s))',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.secondaryText),
                        ),
                        const SizedBox(height: 4),
                        Text(r.reason, style: const TextStyle(fontSize: 12)),
                        if (canApprove && r.status == LeaveStatus.pending) ...[
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () =>
                                    AcademicExtrasRepository.updateLeaveStatus(
                                        r.id, LeaveStatus.rejected),
                                child: const Text('Reject'),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.successGreen),
                                onPressed: () =>
                                    AcademicExtrasRepository.updateLeaveStatus(
                                        r.id, LeaveStatus.approved),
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
    );
  }
}
