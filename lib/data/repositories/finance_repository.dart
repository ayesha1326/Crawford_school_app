import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/finance_model.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class FinanceRepository {
  FinanceRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _structuresCol =>
      _db.collection('feeStructures');
  static CollectionReference<Map<String, dynamic>> get _invoicesCol =>
      _db.collection('invoices');
  static CollectionReference<Map<String, dynamic>> get _paymentsCol =>
      _db.collection('payments');
  static CollectionReference<Map<String, dynamic>> get _expensesCol =>
      _db.collection('expenses');

  static Stream<List<FeeStructureModel>> watchFeeStructures() {
    return _structuresCol.snapshots().map((s) {
      final list = s.docs
          .map((d) => FeeStructureModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<String> createFeeStructure(FeeStructureModel model) async {
    await FirebaseInitializer.ensureInitialized();
    final dup = await _structuresCol
        .where('title', isEqualTo: model.title.trim())
        .where('grade', isEqualTo: model.grade)
        .get();
    if (dup.docs.isNotEmpty) {
      throw Exception(
        'Fee structure "${model.title}" for ${model.grade} already exists.',
      );
    }
    final ref = await _structuresCol.add(model.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_FEE_STRUCTURE',
      module: 'Finance',
      details: 'Created fee structure "${model.title}" (${model.grade})',
    );
    return ref.id;
  }

  static Future<void> updateFeeStructure(FeeStructureModel model) async {
    await FirebaseInitializer.ensureInitialized();
    await _structuresCol.doc(model.id).update(model.toMap(isNew: false));
  }

  static Future<void> deleteFeeStructure(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _structuresCol.doc(id).delete();
  }

  static Stream<List<FeeInvoiceModel>> watchInvoices({String? studentId}) {
    Query<Map<String, dynamic>> q = _invoicesCol;
    if (studentId != null && studentId.isNotEmpty) {
      q = q.where('studentId', isEqualTo: studentId);
    }
    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => FeeInvoiceModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.issueDate.compareTo(a.issueDate));
      return list;
    });
  }

  static Future<String> createInvoice(FeeInvoiceModel invoice) async {
    await FirebaseInitializer.ensureInitialized();
    final dup = await _invoicesCol
        .where('invoiceNumber', isEqualTo: invoice.invoiceNumber.trim())
        .get();
    if (dup.docs.isNotEmpty) {
      throw Exception(
        'Invoice number "${invoice.invoiceNumber}" already exists.',
      );
    }
    final sanitized = FeeInvoiceModel(
      id: '',
      invoiceNumber: invoice.invoiceNumber,
      studentId: invoice.studentId,
      studentName: invoice.studentName,
      admissionNumber: invoice.admissionNumber,
      rollNumber: invoice.rollNumber,
      grade: invoice.grade,
      section: invoice.section,
      billingPeriod: invoice.billingPeriod,
      issueDate: invoice.issueDate,
      dueDate: invoice.dueDate,
      tuitionFee: invoice.tuitionFee,
      admissionFee: invoice.admissionFee,
      examinationFee: invoice.examinationFee,
      transportFee: invoice.transportFee,
      otherCharges: invoice.otherCharges,
      discount: invoice.discount,
      totalAmount: invoice.totalAmount,
      paidAmount: 0.0,
      balanceAmount: invoice.totalAmount,
      status: 'unpaid',
      notes: invoice.notes,
    );

    final ref = await _invoicesCol.add(sanitized.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_INVOICE',
      module: 'Finance',
      details:
          'Generated invoice ${invoice.invoiceNumber} for ${invoice.studentName} (${invoice.billingPeriod})',
    );
    return ref.id;
  }

  static Future<void> deleteInvoice(FeeInvoiceModel invoice) async {
    await FirebaseInitializer.ensureInitialized();
    if (invoice.paidAmount > 0) {
      throw Exception(
        'Cannot delete an invoice that already has recorded payments.',
      );
    }
    await _invoicesCol.doc(invoice.id).delete();
  }

  static Future<String> recordPayment({
    required FeeInvoiceModel invoice,
    required double amount,
    required String paymentMethod,
    required DateTime paymentDate,
    String remarks = '',
  }) async {
    await FirebaseInitializer.ensureInitialized();
    if (amount <= 0) {
      throw Exception('Payment amount must be greater than 0.');
    }

    final actor = SessionController.instance.user;
    final paymentRef = _paymentsCol.doc();
    final invoiceRef = _invoicesCol.doc(invoice.id);
    final receiptNo =
        'RCP-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';

    await _db.runTransaction((tx) async {
      final invSnap = await tx.get(invoiceRef);
      if (!invSnap.exists || invSnap.data() == null) {
        throw Exception('Invoice record no longer exists.');
      }
      final currentInv =
          FeeInvoiceModel.fromMap(invSnap.data()!, id: invSnap.id);

      if (currentInv.balanceAmount <= 0) {
        throw Exception('This invoice is already fully paid.');
      }
      if (amount > currentInv.balanceAmount) {
        throw Exception(
          'Payment (${amount.toStringAsFixed(0)}) exceeds remaining balance (${currentInv.balanceAmount.toStringAsFixed(0)}).',
        );
      }

      final newPaid = currentInv.paidAmount + amount;
      final newBalance =
          (currentInv.totalAmount - newPaid).clamp(0.0, currentInv.totalAmount);
      final newStatus = newBalance <= 0.0 ? 'paid' : 'partial';

      tx.set(
        paymentRef,
        FeePaymentModel(
          id: paymentRef.id,
          receiptNumber: receiptNo,
          invoiceId: currentInv.id,
          invoiceNumber: currentInv.invoiceNumber,
          studentId: currentInv.studentId,
          studentName: currentInv.studentName,
          amount: amount,
          paymentMethod: paymentMethod,
          paymentDate: paymentDate,
          remarks: remarks,
          recordedByUid: actor?.uid ?? '',
          recordedByName: actor?.name ?? 'Admin',
        ).toMap(isNew: true),
      );

      tx.update(invoiceRef, {
        'paidAmount': newPaid,
        'balanceAmount': newBalance,
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    await AuditLogRepository.log(
      action: 'RECORD_FEE_PAYMENT',
      module: 'Finance',
      details:
          'Recorded PKR ${amount.toStringAsFixed(0)} ($receiptNo) for ${invoice.studentName} (${invoice.invoiceNumber})',
    );
    return receiptNo;
  }

  static Stream<List<FeePaymentModel>> watchPayments({String? studentId}) {
    Query<Map<String, dynamic>> q = _paymentsCol;
    if (studentId != null && studentId.isNotEmpty) {
      q = q.where('studentId', isEqualTo: studentId);
    }
    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => FeePaymentModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
      return list;
    });
  }

  static Stream<List<ExpenseModel>> watchExpenses() {
    return _expensesCol.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => ExpenseModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
      return list;
    });
  }

  static Future<String> createExpense(ExpenseModel expense) async {
    await FirebaseInitializer.ensureInitialized();
    final actor = SessionController.instance.user;
    final payload = ExpenseModel(
      id: '',
      title: expense.title,
      category: expense.category,
      amount: expense.amount,
      expenseDate: expense.expenseDate,
      description: expense.description,
      receiptUrl: expense.receiptUrl,
      voucherNumber: expense.voucherNumber.isNotEmpty
          ? expense.voucherNumber
          : 'EXP-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}',
      recordedByUid: actor?.uid ?? '',
      recordedByName: actor?.name ?? 'Admin',
    ).toMap(isNew: true);
    final ref = await _expensesCol.add(payload);
    await AuditLogRepository.log(
      action: 'CREATE_EXPENSE',
      module: 'Finance',
      details:
          'Recorded expense "${expense.title}" (${expense.category}) PKR ${expense.amount.toStringAsFixed(0)}',
    );
    return ref.id;
  }

  static Future<void> updateExpense(ExpenseModel expense) async {
    await FirebaseInitializer.ensureInitialized();
    await _expensesCol.doc(expense.id).update(expense.toMap(isNew: false));
  }

  static Future<void> deleteExpense(ExpenseModel expense) async {
    await FirebaseInitializer.ensureInitialized();
    await _expensesCol.doc(expense.id).delete();
    await AuditLogRepository.log(
      action: 'DELETE_EXPENSE',
      module: 'Finance',
      details: 'Deleted expense "${expense.title}"',
    );
  }
}
