import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminFeesScreen extends StatefulWidget {
  const AdminFeesScreen({Key? key}) : super(key: key);

  @override
  State<AdminFeesScreen> createState() => _AdminFeesScreenState();
}

class _AdminFeesScreenState extends State<AdminFeesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _invoiceStatusFilter = 'All';
  String _searchQuery = '';

  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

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

  Future<void> _openCreateFeeStructureDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final tuitionCtrl = TextEditingController();
    final admissionCtrl = TextEditingController(text: '0');
    final examCtrl = TextEditingController(text: '0');
    final transportCtrl = TextEditingController(text: '0');
    final otherCtrl = TextEditingController(text: '0');
    String grade = 'Grade 1';
    String frequency = 'Monthly';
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Create Fee Structure',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Structure Title *',
                      hintText: 'e.g. Standard Monthly Tuition',
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Title',
                      minLength: 2,
                      maxLength: 60,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: grade,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Class *'),
                          items: AppConstants.grades
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => grade = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: frequency,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Frequency *'),
                          items: ['Monthly', 'Term-wise', 'Annual']
                              .map((f) =>
                                  DropdownMenuItem(value: f, child: Text(f)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => frequency = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: tuitionCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Tuition Fee *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Tuition fee',
                            min: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: admissionCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Admission Fee'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Admission fee',
                            min: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: examCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Exam Fee'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Exam fee',
                            min: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: transportCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Transport Fee'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Transport fee',
                            min: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: otherCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Other Charges'),
                    validator: (v) => FormValidators.validateNumericRange(
                      v,
                      fieldName: 'Other charges',
                      min: 0,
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
                                await FinanceRepository.createFeeStructure(
                                  FeeStructureModel(
                                    id: '',
                                    title: titleCtrl.text.trim(),
                                    grade: grade,
                                    frequency: frequency,
                                    tuitionFee:
                                        double.parse(tuitionCtrl.text.trim()),
                                    admissionFee:
                                        double.parse(admissionCtrl.text.trim()),
                                    examinationFee:
                                        double.parse(examCtrl.text.trim()),
                                    transportFee:
                                        double.parse(transportCtrl.text.trim()),
                                    otherCharges:
                                        double.parse(otherCtrl.text.trim()),
                                  ),
                                );
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Fee structure created.'),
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
                          : const Text('Save Structure'),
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

  Future<void> _openGenerateInvoiceDialog() async {
    final formKey = GlobalKey<FormState>();
    String selectedStudentId = '';
    Student? selectedStudent;
    final periodCtrl = TextEditingController(text: 'December 2026');
    final tuitionCtrl = TextEditingController();
    final admissionCtrl = TextEditingController(text: '0');
    final examCtrl = TextEditingController(text: '0');
    final transportCtrl = TextEditingController(text: '0');
    final otherCtrl = TextEditingController(text: '0');
    final discountCtrl = TextEditingController(text: '0');
    DateTime dueDate = DateTime.now().add(const Duration(days: 10));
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Generate Student Fee Invoice',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<Student>>(
                    stream: StudentRepository.watchStudents(status: 'Active'),
                    builder: (context, snap) {
                      final students = snap.data ?? const [];
                      return DropdownButtonFormField<String>(
                        value: students.any((s) => s.id == selectedStudentId)
                            ? selectedStudentId
                            : null,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Select Student *'),
                        items: students
                            .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(
                                    '${s.name} (${s.classDisplay} • ${s.admissionNumber})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          final st = students.firstWhere((s) => s.id == v);
                          setModalState(() {
                            selectedStudentId = v;
                            selectedStudent = st;
                            tuitionCtrl.text =
                                st.monthlyFee.toStringAsFixed(0);
                          });
                        },
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Select a student' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: periodCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Billing Month / Term *',
                      hintText: 'e.g. December 2026 or Term 1',
                    ),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Billing period'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: tuitionCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Tuition Fee *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Tuition fee',
                            min: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: admissionCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Admission Fee'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Admission fee',
                            min: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: examCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Exam Fee'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Exam fee',
                            min: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: transportCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Transport Fee'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Transport fee',
                            min: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: otherCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Other Charges'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Other charges',
                            min: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: discountCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Discount'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Discount',
                            min: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Due Date'),
                    subtitle: Text(AppFormatters.formatDate(dueDate)),
                    trailing: TextButton(
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: context,
                          initialDate: dueDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (p != null) setModalState(() => dueDate = p);
                      },
                      child: const Text('Change'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate() ||
                                  selectedStudent == null) {
                                return;
                              }
                              final tuition =
                                  double.parse(tuitionCtrl.text.trim());
                              final admission =
                                  double.parse(admissionCtrl.text.trim());
                              final exam = double.parse(examCtrl.text.trim());
                              final transport =
                                  double.parse(transportCtrl.text.trim());
                              final other = double.parse(otherCtrl.text.trim());
                              final discount =
                                  double.parse(discountCtrl.text.trim());
                              final gross = tuition +
                                  admission +
                                  exam +
                                  transport +
                                  other;
                              final total = (gross - discount).clamp(0.0, gross);
                              if (total <= 0) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Net invoice amount must be greater than 0.'),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                                return;
                              }

                              setModalState(() => isSaving = true);
                              try {
                                final invNo =
                                    'INV-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
                                await FinanceRepository.createInvoice(
                                  FeeInvoiceModel(
                                    id: '',
                                    invoiceNumber: invNo,
                                    studentId: selectedStudent!.id,
                                    studentName: selectedStudent!.name,
                                    admissionNumber:
                                        selectedStudent!.admissionNumber,
                                    rollNumber: selectedStudent!.rollNumber,
                                    grade: selectedStudent!.grade,
                                    section: selectedStudent!.section,
                                    billingPeriod: periodCtrl.text.trim(),
                                    issueDate: DateTime.now(),
                                    dueDate: dueDate,
                                    tuitionFee: tuition,
                                    admissionFee: admission,
                                    examinationFee: exam,
                                    transportFee: transport,
                                    otherCharges: other,
                                    discount: discount,
                                    totalAmount: total,
                                    balanceAmount: total,
                                  ),
                                );
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text('Invoice $invNo generated.'),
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
                          : const Text('Generate Invoice'),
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

  Future<void> _openRecordPaymentDialog(FeeInvoiceModel invoice) async {
    final formKey = GlobalKey<FormState>();
    final amtCtrl =
        TextEditingController(text: invoice.balanceAmount.toStringAsFixed(0));
    final remarksCtrl = TextEditingController();
    String method = 'Bank Transfer';
    DateTime payDate = DateTime.now();
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: const Text('Record Fee Payment'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${invoice.studentName} (${invoice.invoiceNumber})',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    'Remaining Balance: ${AppFormatters.pkr(invoice.balanceAmount)}',
                    style: const TextStyle(
                        color: AppColors.primaryRed,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Payment Amount *'),
                    validator: (v) => FormValidators.validateNumericRange(
                      v,
                      fieldName: 'Payment amount',
                      min: 1,
                      max: invoice.balanceAmount,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: method,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Payment Method *'),
                    items: [
                      'Bank Transfer',
                      'Cash at Accounts Desk',
                      'JazzCash / EasyPaisa',
                      'Cheque / Pay Order',
                    ]
                        .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDlgState(() => method = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: remarksCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Receipt Remarks'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.successGreen),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDlgState(() => isSaving = true);
                      try {
                        final receipt = await FinanceRepository.recordPayment(
                          invoice: invoice,
                          amount: double.parse(amtCtrl.text.trim()),
                          paymentMethod: method,
                          paymentDate: payDate,
                          remarks: remarksCtrl.text.trim(),
                        );
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content:
                                Text('Payment recorded. Receipt: $receipt'),
                            backgroundColor: AppColors.successGreen,
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                                FirestoreErrorHandler.messageFromException(e)),
                            backgroundColor: AppColors.primaryRed,
                          ),
                        );
                      } finally {
                        if (context.mounted) {
                          setDlgState(() => isSaving = false);
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Confirm Payment'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Fee Management',
        subtitle: 'Fee structures, invoices & payment receipts',
        activeRoute: AppRoutes.adminFees,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: Text(_tabController.index == 1
                    ? 'Add Structure'
                    : 'Generate Invoice'),
                onPressed: () {
                  if (_tabController.index == 1) {
                    _openCreateFeeStructureDialog();
                  } else {
                    _openGenerateInvoiceDialog();
                  }
                },
              )
            : null,
        bottomTabBar: TabBar(
          controller: _tabController,
          isScrollable: AppResponsive.isMobile(context),
          onTap: (_) => setState(() {}),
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
            Tab(text: 'Invoices'),
            Tab(text: 'Fee Structures'),
            Tab(text: 'Payment History'),
          ],
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildInvoicesTab(),
            _buildStructuresTab(),
            _buildPaymentsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoicesTab() {
    return Column(
      children: [
        Container(
          color: AppColors.cardWhite,
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search by student name or invoice number...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'unpaid', 'partial', 'overdue', 'paid']
                      .map((st) {
                    final sel = _invoiceStatusFilter == st;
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
                        onSelected: (_) =>
                            setState(() => _invoiceStatusFilter = st),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<List<FeeInvoiceModel>>(
            stream: FinanceRepository.watchInvoices(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ErrorStateView(error: snapshot.error!);
              }
              final all = snapshot.data ?? const [];
              final q = _searchQuery.toLowerCase();
              final filtered = all.where((inv) {
                final mStatus = _invoiceStatusFilter == 'All' ||
                    inv.effectiveStatus == _invoiceStatusFilter;
                final mSearch = q.isEmpty ||
                    inv.studentName.toLowerCase().contains(q) ||
                    inv.invoiceNumber.toLowerCase().contains(q);
                return mStatus && mSearch;
              }).toList();

              if (all.isEmpty) {
                return EmptyStateView(
                  icon: Icons.receipt_long_outlined,
                  title: 'No Fee Records Yet',
                  message: 'Currently, no fee transactions are available.',
                  actionLabel: _isAdmin ? 'Generate First Invoice' : null,
                  onAction: _isAdmin ? _openGenerateInvoiceDialog : null,
                );
              }
              if (filtered.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.search_off_rounded,
                  title: 'No Matching Invoices',
                  message: 'Try another search query or invoice status filter.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 84),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final inv = filtered[index];
                  final st = inv.effectiveStatus;
                  return Card(
                    child: InkWell(
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.studentChallanDetail,
                        arguments: inv,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${inv.invoiceNumber} • ${inv.billingPeriod}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: AppColors.darkNavy,
                                ),
                              ),
                              Chip(
                                label: Text(
                                  st.toUpperCase(),
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${inv.studentName} (${inv.grade}-${inv.section})',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Total: ${AppFormatters.pkr(inv.totalAmount)} • Paid: ${AppFormatters.pkr(inv.paidAmount)} • Balance: ${AppFormatters.pkr(inv.balanceAmount)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'Due: ${AppFormatters.formatDate(inv.dueDate)}',
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.secondaryText),
                          ),
                          if (_isAdmin && !inv.isPaid) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (inv.paidAmount == 0)
                                  TextButton(
                                    onPressed: () async {
                                      final ok = await showConfirmDeleteDialog(
                                        context,
                                        title: 'Delete Invoice',
                                        message:
                                            'Delete unpaid invoice ${inv.invoiceNumber}?',
                                      );
                                      if (ok) {
                                        await FinanceRepository.deleteInvoice(
                                            inv);
                                      }
                                    },
                                    child: const Text('Delete',
                                        style: TextStyle(
                                            color: AppColors.primaryRed)),
                                  ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.successGreen,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 8),
                                  ),
                                  onPressed: () =>
                                      _openRecordPaymentDialog(inv),
                                  icon: const Icon(Icons.payments_outlined,
                                      size: 16),
                                  label: const Text('Record Payment',
                                      style: TextStyle(fontSize: 12)),
                                ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showPaymentReceiptDialog(FeePaymentModel p) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Official Fee Payment Receipt'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Receipt No: ${p.receiptNumber}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Student: ${p.studentName}'),
            Text('Invoice No: ${p.invoiceNumber}'),
            Text('Amount Paid: ${AppFormatters.pkr(p.amount)}',
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.successGreen)),
            Text('Method: ${p.paymentMethod}'),
            Text('Payment Date: ${AppFormatters.formatDate(p.paymentDate)}'),
            Text('Recorded By: ${p.recordedByName}'),
            if (p.remarks.isNotEmpty) Text('Remarks: ${p.remarks}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildStructuresTab() {
    return StreamBuilder<List<FeeStructureModel>>(
      stream: FinanceRepository.watchFeeStructures(),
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
            icon: Icons.account_tree_outlined,
            title: 'No Fee Structures Defined',
            message:
                'Define monthly or term-wise fee structures for each class.',
            actionLabel: _isAdmin ? 'Create Fee Structure' : null,
            onAction: _isAdmin ? _openCreateFeeStructureDialog : null,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final fs = list[index];
            return Card(
              child: ListTile(
                title: Text('${fs.title} (${fs.grade})',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${fs.frequency} • Tuition ${AppFormatters.pkr(fs.tuitionFee)} • Total ${AppFormatters.pkr(fs.totalFee)}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: _isAdmin
                    ? IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: AppColors.primaryRed),
                        onPressed: () async {
                          final ok = await showConfirmDeleteDialog(
                            context,
                            title: 'Delete Fee Structure',
                            message: 'Delete "${fs.title}" (${fs.grade})?',
                          );
                          if (ok) {
                            await FinanceRepository.deleteFeeStructure(fs.id);
                          }
                        },
                      )
                    : null,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPaymentsTab() {
    return StreamBuilder<List<FeePaymentModel>>(
      stream: FinanceRepository.watchPayments(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorStateView(error: snapshot.error!);
        }
        final payments = snapshot.data ?? const [];
        if (payments.isEmpty) {
          return const EmptyStateView(
            icon: Icons.payments_outlined,
            title: 'No Payments Recorded',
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
                onTap: () => _showPaymentReceiptDialog(p),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.successLight,
                  child: Icon(Icons.receipt_rounded,
                      color: AppColors.successGreen),
                ),
                title: Text(
                  '${p.receiptNumber} • ${p.studentName}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                subtitle: Text(
                  'Invoice: ${p.invoiceNumber} • ${p.paymentMethod}\nDate: ${AppFormatters.formatDate(p.paymentDate)} • By: ${p.recordedByName}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                isThreeLine: true,
                trailing: Text(
                  AppFormatters.pkr(p.amount),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.successGreen,
                    fontSize: 13,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
