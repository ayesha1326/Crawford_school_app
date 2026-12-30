import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/finance_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminFinancesScreen extends StatefulWidget {
  const AdminFinancesScreen({Key? key}) : super(key: key);

  @override
  State<AdminFinancesScreen> createState() => _AdminFinancesScreenState();
}

class _AdminFinancesScreenState extends State<AdminFinancesScreen> {
  String _categoryFilter = 'All';
  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  Future<void> _openExpenseForm([ExpenseModel? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String category = existing?.category ?? ExpenseModel.categories.first;
    DateTime expenseDate = existing?.expenseDate ?? DateTime.now();
    String receiptUrl = existing?.receiptUrl ?? '';
    bool isSaving = false;
    bool isUploading = false;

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Edit School Expense' : 'Record School Expense',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Expense Title *',
                      hintText: 'e.g. Monthly K-Electric Bill',
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Expense title',
                      minLength: 2,
                      maxLength: 80,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: ExpenseModel.categories.contains(category)
                        ? category
                        : ExpenseModel.categories.first,
                    decoration: const InputDecoration(labelText: 'Category *'),
                    items: ExpenseModel.categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Amount (PKR) *'),
                    validator: (v) => FormValidators.validateNumericRange(
                      v,
                      fieldName: 'Amount',
                      min: 1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Expense Date'),
                    subtitle: Text(AppFormatters.formatDate(expenseDate)),
                    trailing: TextButton(
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: context,
                          initialDate: expenseDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (p != null) setModalState(() => expenseDate = p);
                      },
                      child: const Text('Change'),
                    ),
                  ),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Description / Invoice Notes'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: (isSaving || isUploading)
                        ? null
                        : () async {
                            final picked = await StorageService.pickImage();
                            if (picked == null) return;
                            setModalState(() => isUploading = true);
                            try {
                              final res = await StorageService.uploadImageFile(
                                file: picked,
                                storageFolder: 'expenses',
                                fileNamePrefix: 'receipt',
                              );
                              setModalState(() => receiptUrl = res.url);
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
                                setModalState(() => isUploading = false);
                              }
                            }
                          },
                    icon: isUploading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.attach_file_rounded, size: 18),
                    label: Text(isUploading
                        ? 'Uploading Receipt...'
                        : (receiptUrl.isEmpty
                            ? 'Attach Receipt Image (optional)'
                            : 'Receipt Attached ✓')),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (isSaving || isUploading)
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final model = ExpenseModel(
                                  id: existing?.id ?? '',
                                  title: titleCtrl.text.trim(),
                                  category: category,
                                  amount: double.parse(amountCtrl.text.trim()),
                                  expenseDate: expenseDate,
                                  description: descCtrl.text.trim(),
                                  receiptUrl: receiptUrl,
                                  voucherNumber: existing?.voucherNumber ?? '',
                                );
                                if (isEditing) {
                                  await FinanceRepository.updateExpense(model);
                                } else {
                                  await FinanceRepository.createExpense(model);
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? 'Expense updated.'
                                        : 'Expense recorded.'),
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
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text(isEditing ? 'Update Expense' : 'Save Expense'),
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
    final now = DateTime.now();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Financial Dashboard & Expenses',
        subtitle: 'Live Firestore fee income, dues & school expenses',
        activeRoute: AppRoutes.adminFinances,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Expense'),
                onPressed: () => _openExpenseForm(),
              )
            : null,
        body: StreamBuilder<List<FeeInvoiceModel>>(
          stream: FinanceRepository.watchInvoices(),
          builder: (context, invSnap) {
            return StreamBuilder<List<FeePaymentModel>>(
              stream: FinanceRepository.watchPayments(),
              builder: (context, paySnap) {
                return StreamBuilder<List<ExpenseModel>>(
                  stream: FinanceRepository.watchExpenses(),
                  builder: (context, expSnap) {
                    if (invSnap.connectionState == ConnectionState.waiting ||
                        paySnap.connectionState == ConnectionState.waiting ||
                        expSnap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (expSnap.hasError) {
                      return ErrorStateView(error: expSnap.error!);
                    }

                    final invoices = invSnap.data ?? const [];
                    final payments = paySnap.data ?? const [];
                    final expenses = expSnap.data ?? const [];

                    final totalCollected = payments.fold<double>(
                        0.0, (sum, p) => sum + p.amount);
                    final totalOutstanding = invoices.fold<double>(
                        0.0, (sum, i) => sum + i.balanceAmount);
                    final totalExpenses = expenses.fold<double>(
                        0.0, (sum, e) => sum + e.amount);

                    final monthlyIncome = payments
                        .where((p) =>
                            p.paymentDate.year == now.year &&
                            p.paymentDate.month == now.month)
                        .fold<double>(0.0, (sum, p) => sum + p.amount);
                    final monthlyExpenses = expenses
                        .where((e) =>
                            e.expenseDate.year == now.year &&
                            e.expenseDate.month == now.month)
                        .fold<double>(0.0, (sum, e) => sum + e.amount);

                    final filteredExpenses = expenses
                        .where((e) =>
                            _categoryFilter == 'All' ||
                            e.category == _categoryFilter)
                        .toList();

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.darkNavy, Color(0xFF1E3848)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Real-Time Financial Summary',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _metricBox(
                                      'Fees Collected',
                                      AppFormatters.pkrCompact(totalCollected),
                                      AppColors.successGreen,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _metricBox(
                                      'Outstanding Dues',
                                      AppFormatters.pkrCompact(totalOutstanding),
                                      AppColors.warningAmber,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _metricBox(
                                      'Total Expenses',
                                      AppFormatters.pkrCompact(totalExpenses),
                                      AppColors.primaryRed,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'This Month Income: ${AppFormatters.pkr(monthlyIncome)}',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 11.5),
                                  ),
                                  Text(
                                    'Expenses: ${AppFormatters.pkr(monthlyExpenses)}',
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: ['All', ...ExpenseModel.categories]
                                .map((cat) {
                              final sel = _categoryFilter == cat;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(cat),
                                  selected: sel,
                                  selectedColor: AppColors.primaryRed,
                                  labelStyle: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: sel
                                        ? Colors.white
                                        : AppColors.primaryText,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _categoryFilter = cat),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'School Expenses',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        if (expenses.isEmpty)
                          EmptyStateView(
                            icon: Icons.account_balance_wallet_outlined,
                            title: 'No School Expenses Yet',
                            message:
                                'Currently, no expense transactions are available.',
                            actionLabel:
                                _isAdmin ? 'Record First Expense' : null,
                            onAction:
                                _isAdmin ? () => _openExpenseForm() : null,
                          )
                        else if (filteredExpenses.isEmpty)
                          const EmptyStateView(
                            icon: Icons.filter_list_off_rounded,
                            title: 'No Expenses in Category',
                            message: 'Try selecting another expense category.',
                          )
                        else
                          ...filteredExpenses.map((e) => Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  onTap: _isAdmin
                                      ? () => _openExpenseForm(e)
                                      : null,
                                  leading: const CircleAvatar(
                                    backgroundColor: AppColors.accentRedLight,
                                    child: Icon(Icons.receipt_outlined,
                                        color: AppColors.primaryRed),
                                  ),
                                  title: Text(
                                    e.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5),
                                  ),
                                  subtitle: Text(
                                    '${e.category} • ${AppFormatters.formatDate(e.expenseDate)}\n${e.description}',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  isThreeLine: true,
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        AppFormatters.pkr(e.amount),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryRed,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      if (_isAdmin)
                                        InkWell(
                                          onTap: () async {
                                            final ok =
                                                await showConfirmDeleteDialog(
                                              context,
                                              title: 'Delete Expense',
                                              message:
                                                  'Delete expense "${e.title}"?',
                                            );
                                            if (ok) {
                                              await FinanceRepository
                                                  .deleteExpense(e);
                                            }
                                          },
                                          child: const Padding(
                                            padding: EdgeInsets.only(top: 4),
                                            child: Text(
                                              'Delete',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: AppColors.secondaryText,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              )),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _metricBox(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 13.5)),
        ],
      ),
    );
  }
}
