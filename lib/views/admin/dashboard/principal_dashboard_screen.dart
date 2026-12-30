import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/audit_log_model.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/finance_model.dart';
import 'package:crawford_school_app/data/models/inventory_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/staff_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/data/repositories/inventory_repository.dart';
import 'package:crawford_school_app/data/repositories/staff_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/data/repositories/teacher_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/section_heading.dart';
import 'package:crawford_school_app/widgets/common/stat_card.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class PrincipalDashboardScreen extends StatefulWidget {
  const PrincipalDashboardScreen({Key? key}) : super(key: key);

  @override
  State<PrincipalDashboardScreen> createState() =>
      _PrincipalDashboardScreenState();
}

class _PrincipalDashboardScreenState extends State<PrincipalDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final user = SessionController.instance.user;

    return RoleGuard(
      allowedRoles: const [PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Principal Executive Portal',
        subtitle: 'School-wide leadership oversight',
        activeRoute: AppRoutes.principalDashboard,
        actions: [
          IconButton(
            icon: const Icon(Icons.campaign_rounded),
            tooltip: 'Announcements',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.notices),
          ),
        ],
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.darkNavy, Color(0xFF1E3848)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    UserAvatarWidget(
                      name: user?.name ?? 'Principal',
                      photoUrl: user?.photoUrl ?? '',
                      radius: 26,
                      backgroundColor: AppColors.primaryRed,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Principal Oversight Console (Read-Only)',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                          Text(
                            user?.name ?? 'Principal',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            user?.email ?? '',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Live School-wide Statistics
              StreamBuilder<List<Student>>(
                stream: StudentRepository.watchStudents(),
                builder: (context, stuSnap) {
                  return StreamBuilder<List<Teacher>>(
                    stream: TeacherRepository.watchTeachers(),
                    builder: (context, tchSnap) {
                      return StreamBuilder<List<StaffModel>>(
                        stream: StaffRepository.watchStaff(),
                        builder: (context, stfSnap) {
                          return StreamBuilder<List<FeePaymentModel>>(
                            stream: FinanceRepository.watchPayments(),
                            builder: (context, paySnap) {
                              return StreamBuilder<List<FeeInvoiceModel>>(
                                stream: FinanceRepository.watchInvoices(),
                                builder: (context, invSnap) {
                                  return StreamBuilder<List<ExpenseModel>>(
                                    stream: FinanceRepository.watchExpenses(),
                                    builder: (context, expSnap) {
                                      return StreamBuilder<
                                          List<InventoryAssetModel>>(
                                        stream:
                                            InventoryRepository.watchAssets(),
                                        builder: (context, astSnap) {
                                          final firstError = stuSnap.error ??
                                              tchSnap.error ??
                                              stfSnap.error ??
                                              paySnap.error ??
                                              invSnap.error ??
                                              expSnap.error ??
                                              astSnap.error;
                                          if (firstError != null) {
                                            return ErrorStateView(
                                              error: firstError,
                                              onRetry: () => setState(() {}),
                                            );
                                          }

                                          final isLoading = (stuSnap.connectionState ==
                                                      ConnectionState.waiting &&
                                                  !stuSnap.hasData) ||
                                              (tchSnap.connectionState ==
                                                      ConnectionState.waiting &&
                                                  !tchSnap.hasData);
                                          if (isLoading) {
                                            return const Center(
                                              child: Padding(
                                                padding: EdgeInsets.all(24),
                                                child: CircularProgressIndicator(),
                                              ),
                                            );
                                          }

                                          final students =
                                              stuSnap.data ?? const [];
                                          final teachers =
                                              tchSnap.data ?? const [];
                                          final staff =
                                              stfSnap.data ?? const [];
                                          final payments =
                                              paySnap.data ?? const [];
                                          final invoices =
                                              invSnap.data ?? const [];
                                          final expenses =
                                              expSnap.data ?? const [];
                                          final assets =
                                              astSnap.data ?? const [];

                                          final collected =
                                              payments.fold<double>(
                                                  0, (s, p) => s + p.amount);
                                          final outstanding =
                                              invoices.fold<double>(0,
                                                  (s, i) => s + i.balanceAmount);
                                          final expTotal =
                                              expenses.fold<double>(
                                                  0, (s, e) => s + e.amount);

                                          return GridView(
                                            shrinkWrap: true,
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            gridDelegate:
                                                SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount:
                                                  AppResponsive.gridColumns(
                                                context,
                                                mobile: 2,
                                                tablet: 2,
                                                desktop: 4,
                                              ),
                                              crossAxisSpacing: 10,
                                              mainAxisSpacing: 10,
                                              mainAxisExtent: 148,
                                            ),
                                            children: [
                                              StatCard(
                                                title: 'Students',
                                                value: '${students.length}',
                                                icon: Icons.school_rounded,
                                                iconColor: AppColors.primaryRed,
                                                subtitle:
                                                    'View Student Directory',
                                                onTap: () => Navigator.pushNamed(
                                                    context,
                                                    AppRoutes.adminStudents),
                                              ),
                                              StatCard(
                                                title: 'Faculty & Staff',
                                                value:
                                                    '${teachers.length} / ${staff.length}',
                                                icon: Icons.badge_rounded,
                                                iconColor: AppColors.infoBlue,
                                                subtitle:
                                                    'Teachers / Support Staff',
                                                onTap: () => Navigator.pushNamed(
                                                    context,
                                                    AppRoutes.adminTeachers),
                                              ),
                                              StatCard(
                                                title: 'Fee Recovery',
                                                value:
                                                    AppFormatters.pkrCompact(
                                                        collected),
                                                icon: Icons
                                                    .account_balance_wallet_rounded,
                                                iconColor:
                                                    AppColors.successGreen,
                                                subtitle:
                                                    'Due: ${AppFormatters.pkrCompact(outstanding)}',
                                                onTap: () => Navigator.pushNamed(
                                                    context,
                                                    AppRoutes.adminFees),
                                              ),
                                              StatCard(
                                                title: 'Expenses & Assets',
                                                value:
                                                    AppFormatters.pkrCompact(
                                                        expTotal),
                                                icon: Icons.inventory_2_rounded,
                                                iconColor:
                                                    AppColors.warningAmber,
                                                subtitle:
                                                    '${assets.length} Asset Types',
                                                onTap: () => Navigator.pushNamed(
                                                    context,
                                                    AppRoutes.adminFinances),
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 20),

              const SectionHeading(title: 'School Reports & Oversight'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _navChip('Students', Icons.groups_rounded,
                      AppRoutes.adminStudents),
                  _navChip('Teachers', Icons.badge_rounded,
                      AppRoutes.adminTeachers),
                  _navChip('Staff', Icons.support_agent_rounded,
                      AppRoutes.adminStaff),
                  _navChip('Classes', Icons.meeting_room_rounded,
                      AppRoutes.adminClasses),
                  _navChip('Attendance', Icons.how_to_reg_rounded,
                      AppRoutes.adminAttendance),
                  _navChip('Exams & Marks', Icons.grading_rounded,
                      AppRoutes.adminExams),
                  _navChip('Fee Reports', Icons.receipt_long_rounded,
                      AppRoutes.adminFees),
                  _navChip('Expenses', Icons.account_balance_rounded,
                      AppRoutes.adminFinances),
                  _navChip('Inventory', Icons.inventory_2_rounded,
                      AppRoutes.adminInventory),
                ],
              ),
              const SizedBox(height: 20),

              SectionHeading(
                title: 'Recent Administrative Activities',
                actionText: 'View All',
                onAction: () =>
                    Navigator.pushNamed(context, AppRoutes.adminAuditLogs),
              ),
              StreamBuilder<List<AuditLogModel>>(
                stream: AuditLogRepository.watchRecentLogs(limit: 8),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final logs = snap.data ?? const [];
                  if (logs.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No administrative activities recorded yet.',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.secondaryText),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: logs
                        .map((l) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                dense: true,
                                title: Text('${l.module}: ${l.action}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5)),
                                subtitle: Text(
                                    '${l.details}\n${AppFormatters.formatDateTime(l.createdAt)}'),
                                isThreeLine: true,
                              ),
                            ))
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navChip(String label, IconData icon, String route) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: AppColors.darkNavy),
      label: Text(label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      onPressed: () => Navigator.pushNamed(context, route),
    );
  }
}
