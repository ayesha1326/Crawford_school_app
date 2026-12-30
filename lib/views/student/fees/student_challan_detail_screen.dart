import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/widgets/common/crawford_logo.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentChallanDetailScreen extends StatelessWidget {
  const StudentChallanDetailScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    final FeeInvoiceModel? invoice = arg is FeeInvoiceModel ? arg : null;

    return RoleGuard(
      allowedRoles: const [
        PortalRole.student,
        PortalRole.parent,
        PortalRole.admin,
        PortalRole.principal,
      ],
      child: ResponsivePortalScaffold(
        activeRoute: AppRoutes.studentFees,
        title: 'Fee Voucher Details',
        subtitle: invoice?.invoiceNumber,
        body: invoice == null
            ? const EmptyStateView(
                icon: Icons.receipt_long_outlined,
                title: 'No Invoice Selected',
                message: 'Select a fee invoice from the Fees screen to view details.',
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardWhite,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderGrey, width: 1.2),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          color: AppColors.darkNavy,
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(15)),
                        ),
                        child: Row(
                          children: [
                            const CrawfordLogo(
                                size: 28, isWhite: true, showText: false),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppConstants.appName,
                                    style: TextStyle(
                                      color: AppColors.pureWhite,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    'Accounts & Financial Bursar Office',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: invoice.isPaid
                                    ? AppColors.successGreen
                                    : AppColors.primaryRed,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                invoice.effectiveStatus.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.pureWhite,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: _meta('Invoice No', invoice.invoiceNumber)),
                                const SizedBox(width: 12),
                                Expanded(child: _meta('Billing Period', invoice.billingPeriod)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(child: _meta('Student Name', invoice.studentName)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _meta('Class',
                                      '${invoice.grade}-${invoice.section}'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _meta('Issue Date',
                                      AppFormatters.formatDate(invoice.issueDate)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _meta('Due Date',
                                      AppFormatters.formatDate(invoice.dueDate)),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            const Text(
                              'Fee Breakdown',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            _feeRow('Tuition Fee', invoice.tuitionFee),
                            if (invoice.admissionFee > 0)
                              _feeRow('Admission Fee', invoice.admissionFee),
                            if (invoice.examinationFee > 0)
                              _feeRow(
                                  'Examination Fee', invoice.examinationFee),
                            if (invoice.transportFee > 0)
                              _feeRow('Transport Fee', invoice.transportFee),
                            if (invoice.otherCharges > 0)
                              _feeRow('Other Charges', invoice.otherCharges),
                            if (invoice.discount > 0)
                              _feeRow('Discount', -invoice.discount),
                            const Divider(height: 20),
                            _feeRow('Total Payable', invoice.totalAmount,
                                bold: true),
                            _feeRow('Paid Amount', invoice.paidAmount,
                                color: AppColors.successGreen),
                            _feeRow('Remaining Balance', invoice.balanceAmount,
                                bold: true,
                                color: invoice.balanceAmount > 0
                                    ? AppColors.primaryRed
                                    : AppColors.successGreen),
                            const SizedBox(height: 18),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.lightGrey,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                invoice.isPaid
                                    ? 'This fee voucher has been verified as PAID.'
                                    : 'Please submit fee payment at the School Accounts Office or bank branch. Official payment status updates automatically once recorded by Accounts.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _meta(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style:
                const TextStyle(fontSize: 10, color: AppColors.secondaryText)),
        const SizedBox(height: 2),
        Text(val,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _feeRow(String label, double amt, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                    color: AppColors.primaryText)),
          ),
          const SizedBox(width: 8),
          Text(
            AppFormatters.pkr(amt),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: color ?? AppColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}
