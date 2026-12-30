import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class FeeStructureModel {
  final String id;
  final String title;
  final String grade;
  final String frequency; // 'Monthly', 'Term-wise', 'Annual'
  final double tuitionFee;
  final double admissionFee;
  final double examinationFee;
  final double transportFee;
  final double otherCharges;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const FeeStructureModel({
    required this.id,
    required this.title,
    required this.grade,
    this.frequency = 'Monthly',
    required this.tuitionFee,
    this.admissionFee = 0,
    this.examinationFee = 0,
    this.transportFee = 0,
    this.otherCharges = 0,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  double get totalFee =>
      tuitionFee + admissionFee + examinationFee + transportFee + otherCharges;

  factory FeeStructureModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return FeeStructureModel(
      id: id ?? (map['id'] as String? ?? ''),
      title: (map['title'] as String? ?? '').trim(),
      grade: (map['grade'] as String? ?? '').trim(),
      frequency: map['frequency'] as String? ?? 'Monthly',
      tuitionFee: (map['tuitionFee'] as num?)?.toDouble() ?? 0.0,
      admissionFee: (map['admissionFee'] as num?)?.toDouble() ?? 0.0,
      examinationFee: (map['examinationFee'] as num?)?.toDouble() ?? 0.0,
      transportFee: (map['transportFee'] as num?)?.toDouble() ?? 0.0,
      otherCharges: (map['otherCharges'] as num?)?.toDouble() ?? 0.0,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'grade': grade,
      'frequency': frequency,
      'tuitionFee': tuitionFee,
      'admissionFee': admissionFee,
      'examinationFee': examinationFee,
      'transportFee': transportFee,
      'otherCharges': otherCharges,
      'totalFee': totalFee,
      'isActive': isActive,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class FeeInvoiceModel {
  final String id;
  final String invoiceNumber;
  final String studentId;
  final String studentName;
  final String admissionNumber;
  final String rollNumber;
  final String grade;
  final String section;
  final String billingPeriod; // e.g., 'December 2026' or 'Term 1'
  final DateTime issueDate;
  final DateTime dueDate;
  final double tuitionFee;
  final double admissionFee;
  final double examinationFee;
  final double transportFee;
  final double otherCharges;
  final double discount;
  final double totalAmount;
  final double paidAmount;
  final double balanceAmount;
  final String status; // 'unpaid', 'partial', 'paid', 'overdue'
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const FeeInvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.studentId,
    required this.studentName,
    this.admissionNumber = '',
    this.rollNumber = '',
    required this.grade,
    required this.section,
    required this.billingPeriod,
    required this.issueDate,
    required this.dueDate,
    required this.tuitionFee,
    this.admissionFee = 0,
    this.examinationFee = 0,
    this.transportFee = 0,
    this.otherCharges = 0,
    this.discount = 0,
    required this.totalAmount,
    this.paidAmount = 0,
    required this.balanceAmount,
    this.status = 'unpaid',
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  bool get isPaid => status == 'paid' || balanceAmount <= 0.0;

  bool get isOverdue => !isPaid && dueDate.isBefore(DateTime.now());

  String get effectiveStatus {
    if (balanceAmount <= 0) return 'paid';
    if (paidAmount > 0) return 'partial';
    if (dueDate.isBefore(DateTime(
        DateTime.now().year, DateTime.now().month, DateTime.now().day))) {
      return 'overdue';
    }
    return 'unpaid';
  }

  factory FeeInvoiceModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final total = (map['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final paid = (map['paidAmount'] as num?)?.toDouble() ?? 0.0;
    final balance =
        (map['balanceAmount'] as num?)?.toDouble() ?? (total - paid).clamp(0.0, total);
    return FeeInvoiceModel(
      id: id ?? (map['id'] as String? ?? ''),
      invoiceNumber: map['invoiceNumber'] as String? ?? '',
      studentId: map['studentId'] as String? ?? '',
      studentName: map['studentName'] as String? ?? '',
      admissionNumber: map['admissionNumber'] as String? ?? '',
      rollNumber: map['rollNumber'] as String? ?? '',
      grade: map['grade'] as String? ?? '',
      section: map['section'] as String? ?? '',
      billingPeriod: map['billingPeriod'] as String? ?? '',
      issueDate: AppFormatters.parseDate(map['issueDate']) ?? DateTime.now(),
      dueDate: AppFormatters.parseDate(map['dueDate']) ?? DateTime.now(),
      tuitionFee: (map['tuitionFee'] as num?)?.toDouble() ?? 0.0,
      admissionFee: (map['admissionFee'] as num?)?.toDouble() ?? 0.0,
      examinationFee: (map['examinationFee'] as num?)?.toDouble() ?? 0.0,
      transportFee: (map['transportFee'] as num?)?.toDouble() ?? 0.0,
      otherCharges: (map['otherCharges'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: total,
      paidAmount: paid,
      balanceAmount: balance,
      status: map['status'] as String? ?? 'unpaid',
      notes: map['notes'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'invoiceNumber': invoiceNumber,
      'studentId': studentId,
      'studentName': studentName,
      'admissionNumber': admissionNumber,
      'rollNumber': rollNumber,
      'grade': grade,
      'section': section,
      'billingPeriod': billingPeriod.trim(),
      'issueDate': Timestamp.fromDate(issueDate),
      'dueDate': Timestamp.fromDate(dueDate),
      'tuitionFee': tuitionFee,
      'admissionFee': admissionFee,
      'examinationFee': examinationFee,
      'transportFee': transportFee,
      'otherCharges': otherCharges,
      'discount': discount,
      'totalAmount': totalAmount,
      'paidAmount': paidAmount,
      'balanceAmount': balanceAmount,
      'status': status,
      'notes': notes.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class FeePaymentModel {
  final String id;
  final String receiptNumber;
  final String invoiceId;
  final String invoiceNumber;
  final String studentId;
  final String studentName;
  final double amount;
  final String paymentMethod;
  final DateTime paymentDate;
  final String remarks;
  final String recordedByUid;
  final String recordedByName;
  final DateTime? createdAt;

  const FeePaymentModel({
    required this.id,
    required this.receiptNumber,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.studentId,
    required this.studentName,
    required this.amount,
    required this.paymentMethod,
    required this.paymentDate,
    this.remarks = '',
    this.recordedByUid = '',
    this.recordedByName = '',
    this.createdAt,
  });

  factory FeePaymentModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return FeePaymentModel(
      id: id ?? (map['id'] as String? ?? ''),
      receiptNumber: map['receiptNumber'] as String? ?? '',
      invoiceId: map['invoiceId'] as String? ?? '',
      invoiceNumber: map['invoiceNumber'] as String? ?? '',
      studentId: map['studentId'] as String? ?? '',
      studentName: map['studentName'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: map['paymentMethod'] as String? ?? 'Cash',
      paymentDate: AppFormatters.parseDate(map['paymentDate']) ?? DateTime.now(),
      remarks: map['remarks'] as String? ?? '',
      recordedByUid: map['recordedByUid'] as String? ?? '',
      recordedByName: map['recordedByName'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'receiptNumber': receiptNumber,
      'invoiceId': invoiceId,
      'invoiceNumber': invoiceNumber,
      'studentId': studentId,
      'studentName': studentName,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'paymentDate': Timestamp.fromDate(paymentDate),
      'remarks': remarks.trim(),
      'recordedByUid': recordedByUid,
      'recordedByName': recordedByName,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
