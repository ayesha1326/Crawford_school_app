import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({Key? key}) : super(key: key);

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _gradeFilter = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'School Reports & Analytics',
        subtitle: 'Live Firebase attendance, academic results, and fee reports',
        activeRoute: AppRoutes.adminReports,
        bottomTabBar: TabBar(
          controller: _tabController,
          isScrollable: AppResponsive.isMobile(context),
          labelColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          unselectedLabelColor: AppResponsive.isDesktop(context)
              ? AppColors.secondaryText
              : Colors.white70,
          indicatorColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          tabs: const [
            Tab(text: 'Attendance Reports'),
            Tab(text: 'Result Reports'),
            Tab(text: 'Fee Reports'),
          ],
        ),
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<String>(
                value: _gradeFilter,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Filter by Class'),
                items: ['All', ...AppConstants.grades]
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _gradeFilter = v);
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildAttendanceReport(),
                  _buildResultsReport(),
                  _buildFeeReport(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceReport() {
    return StreamBuilder<List<AttendanceRecordModel>>(
      stream: AttendanceRepository.watchAllStudentAttendance(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) return ErrorStateView(error: snap.error!);
        final all = (snap.data ?? const []).where((r) =>
            _gradeFilter == 'All' || r.grade == _gradeFilter).toList();
        if (all.isEmpty) {
          return const EmptyStateView(
            icon: Icons.how_to_reg_outlined,
            title: 'No Attendance Records',
            message: 'Student attendance summaries will appear here.',
          );
        }

        final Map<String, List<AttendanceRecordModel>> byClass = {};
        for (final r in all) {
          final key = r.classKey.isEmpty ? 'Unassigned' : r.classKey;
          byClass.putIfAbsent(key, () => []).add(r);
        }
        final keys = byClass.keys.toList()..sort();

        return ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: keys.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, idx) {
            final k = keys[idx];
            final list = byClass[k]!;
            final present =
                list.where((r) => r.status == AttendanceStatus.present).length;
            final absent =
                list.where((r) => r.status == AttendanceStatus.absent).length;
            final leave = list
                .where((r) =>
                    r.status == AttendanceStatus.leave ||
                    r.status == AttendanceStatus.late)
                .length;
            final pct = list.isEmpty ? 0.0 : (present / list.length) * 100;

            return Card(
              child: ListTile(
                title: Text(k,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                    'Total Marks: ${list.length} • Present: $present • Absent: $absent • Leave/Late: $leave'),
                trailing: Text(
                  '${pct.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: pct >= 75
                        ? AppColors.successGreen
                        : AppColors.primaryRed,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildResultsReport() {
    return StreamBuilder<List<StudentExamMark>>(
      stream: ExamRepository.watchMarks(grade: _gradeFilter),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) return ErrorStateView(error: snap.error!);
        final marks = snap.data ?? const [];
        if (marks.isEmpty) {
          return const EmptyStateView(
            icon: Icons.grading_outlined,
            title: 'No Examination Marks Recorded',
            message: 'Academic performance reports will appear here.',
          );
        }

        final Map<String, List<StudentExamMark>> bySubject = {};
        for (final m in marks) {
          bySubject.putIfAbsent('${m.examName} • ${m.subject}', () => []).add(m);
        }
        final keys = bySubject.keys.toList()..sort();

        return ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: keys.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, idx) {
            final k = keys[idx];
            final list = bySubject[k]!;
            final avgPct = list.fold<double>(0, (s, m) => s + m.percentage) /
                list.length;
            final passed = list.where((m) => m.isPassed).length;

            return Card(
              child: ListTile(
                title: Text(k,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                    'Students Graded: ${list.length} • Passed: $passed/${list.length} • Avg Grade: ${AppFormatters.gradeLetter(avgPct)}'),
                trailing: Text(
                  '${avgPct.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppColors.darkNavy,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFeeReport() {
    return StreamBuilder<List<FeeInvoiceModel>>(
      stream: FinanceRepository.watchInvoices(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) return ErrorStateView(error: snap.error!);
        final invoices = (snap.data ?? const []).where((i) =>
            _gradeFilter == 'All' || i.grade == _gradeFilter).toList();
        if (invoices.isEmpty) {
          return const EmptyStateView(
            icon: Icons.receipt_long_outlined,
            title: 'No Fee Invoices Generated',
            message: 'Fee collection and outstanding reports will appear here.',
          );
        }
        final totalBilled =
            invoices.fold<double>(0, (s, i) => s + i.totalAmount);
        final totalCollected =
            invoices.fold<double>(0, (s, i) => s + i.paidAmount);
        final totalDue =
            invoices.fold<double>(0, (s, i) => s + i.balanceAmount);
        final unpaid = invoices.where((i) => !i.isPaid).toList();

        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fee Collection Summary',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    Text('Total Invoiced: ${AppFormatters.pkr(totalBilled)}'),
                    Text(
                      'Collected: ${AppFormatters.pkr(totalCollected)}',
                      style: const TextStyle(
                          color: AppColors.successGreen,
                          fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Outstanding Balance: ${AppFormatters.pkr(totalDue)}',
                      style: const TextStyle(
                          color: AppColors.primaryRed,
                          fontWeight: FontWeight.w700),
                    ),
                    Text('Unpaid / Partial Invoices: ${unpaid.length}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ...unpaid.map((inv) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('${inv.studentName} (${inv.grade}-${inv.section})',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${inv.invoiceNumber} • ${inv.billingPeriod} • Due: ${AppFormatters.formatDate(inv.dueDate)}'),
                    trailing: Text(
                      AppFormatters.pkr(inv.balanceAmount),
                      style: const TextStyle(
                          color: AppColors.primaryRed,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                )),
          ],
        );
      },
    );
  }
}
