import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class ExpenseModel {
  final String id;
  final String title;
  final String category;
  final double amount;
  final DateTime expenseDate;
  final String description;
  final String receiptUrl;
  final String voucherNumber;
  final String recordedByUid;
  final String recordedByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ExpenseModel({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.expenseDate,
    this.description = '',
    this.receiptUrl = '',
    this.voucherNumber = '',
    this.recordedByUid = '',
    this.recordedByName = '',
    this.createdAt,
    this.updatedAt,
  });

  static const List<String> categories = [
    'Electricity Bills',
    'Water Bills',
    'Internet Bills',
    'Maintenance Expenses',
    'Staff Expenses',
    'Transport Expenses',
    'Equipment Expenses',
    'Other School Expenses',
  ];

  factory ExpenseModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return ExpenseModel(
      id: id ?? (map['id'] as String? ?? ''),
      title: (map['title'] as String? ?? '').trim(),
      category: map['category'] as String? ?? 'Other School Expenses',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      expenseDate: AppFormatters.parseDate(map['expenseDate']) ?? DateTime.now(),
      description: map['description'] as String? ?? '',
      receiptUrl: map['receiptUrl'] as String? ?? '',
      voucherNumber: map['voucherNumber'] as String? ?? '',
      recordedByUid: map['recordedByUid'] as String? ?? '',
      recordedByName: map['recordedByName'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'category': category,
      'amount': amount,
      'expenseDate': Timestamp.fromDate(expenseDate),
      'description': description.trim(),
      'receiptUrl': receiptUrl,
      'voucherNumber': voucherNumber,
      'recordedByUid': recordedByUid,
      'recordedByName': recordedByName,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
