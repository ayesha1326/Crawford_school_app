import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentFeesScreen extends StatefulWidget {
  final bool embedded;
  const StudentFeesScreen({Key? key, this.embedded = false}) : super(key: key);

  @override
  State<StudentFeesScreen> createState() => _StudentFeesScreenState();
}

class _StudentFeesScreenState extends State<StudentFeesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final child = session.selectedChild;
    final tabBar = TabBar(
      controller: _tabController,
      isScrollable: AppResponsive.isMobile(context),
      labelColor: widget.embedded || !AppResponsive.isDesktop(context)
          ? Colors.white
          : AppColors.primaryRed,
      unselectedLabelColor: widget.embedded || !AppResponsive.isDesktop(context)
          ? Colors.white70
          : AppColors.secondaryText,
      indicatorColor: AppColors.primaryRed,
      tabs: const [
        Tab(text: 'Invoices'),
        Tab(text: 'Payment History'),
      ],
    );

    final content = child == null
        ? const EmptyStateView(
            icon: Icons.receipt_long_outlined,
            title: 'No Student Linked',
            message: 'Currently, no fee transactions are available.',
          )
        : TabBarView(
            controller: _tabController,
            children: [
              StreamBuilder<List<FeeInvoiceModel>>(
                stream: FinanceRepository.watchInvoices(studentId: child.id),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final invs = snap.data ?? const [];
                  if (invs.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.receipt_long_outlined,
                      title: 'No Fee Invoices Yet',
                      message: 'Currently, no fee transactions are available.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: invs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final inv = invs[index];
                      return Card(
                        child: ListTile(
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.studentChallanDetail,
                            arguments: inv,
                          ),
                          title: Text(
                              '${inv.billingPeriod} • ${inv.invoiceNumber}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            'Total: ${AppFormatters.pkr(inv.totalAmount)} • Paid: ${AppFormatters.pkr(inv.paidAmount)}\nBalance: ${AppFormatters.pkr(inv.balanceAmount)} • Due: ${AppFormatters.formatDate(inv.dueDate)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: Chip(
                            label: Text(inv.effectiveStatus.toUpperCase(),
                                style: const TextStyle(fontSize: 10)),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              StreamBuilder<List<FeePaymentModel>>(
                stream: FinanceRepository.watchPayments(studentId: child.id),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final payments = snap.data ?? const [];
                  if (payments.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.payments_outlined,
                      title: 'No Payments Yet',
                      message: 'Currently, no fee transactions are available.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: payments.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = payments[index];
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.successLight,
                            child: Icon(Icons.check_circle_outline,
                                color: AppColors.successGreen),
                          ),
                          title: Text(p.receiptNumber,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            'Invoice: ${p.invoiceNumber} • ${p.paymentMethod}\nDate: ${AppFormatters.formatDate(p.paymentDate)}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          isThreeLine: true,
                          trailing: Text(
                            AppFormatters.pkr(p.amount),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.successGreen),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          );

    if (widget.embedded) {
      return Column(
        children: [
          Material(color: AppColors.darkNavy, child: tabBar),
          Expanded(child: content),
        ],
      );
    }

    return RoleGuard(
      allowedRoles: const [
        PortalRole.student,
        PortalRole.parent,
        PortalRole.admin,
        PortalRole.principal,
      ],
      child: ResponsivePortalScaffold(
        activeRoute: session.role == PortalRole.parent
            ? AppRoutes.parentFees
            : AppRoutes.studentFees,
        title: child == null
            ? 'Fee Invoices & History'
            : '${child.name} • Fees',
        subtitle: child?.classDisplay,
        bottomTabBar: tabBar,
        body: content,
      ),
    );
  }
}
