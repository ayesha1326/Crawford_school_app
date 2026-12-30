import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class TextbookStock {
  final String id;
  final String title;
  final String grade;
  final String subject;
  final String publisher;
  final int totalCopies;
  final int availableCopies;
  final int issuedCopies;
  final double pricePerCopy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TextbookStock({
    required this.id,
    required this.title,
    required this.grade,
    required this.subject,
    required this.publisher,
    required this.totalCopies,
    required this.availableCopies,
    required this.issuedCopies,
    required this.pricePerCopy,
    this.createdAt,
    this.updatedAt,
  });

  factory TextbookStock.fromMap(Map<String, dynamic> map, {String? id}) {
    return TextbookStock(
      id: id ?? (map['id'] as String? ?? ''),
      title: map['title'] as String? ?? '',
      grade: map['grade'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      publisher: map['publisher'] as String? ?? '',
      totalCopies: (map['totalCopies'] as num?)?.toInt() ?? 0,
      availableCopies: (map['availableCopies'] as num?)?.toInt() ?? 0,
      issuedCopies: (map['issuedCopies'] as num?)?.toInt() ?? 0,
      pricePerCopy: (map['pricePerCopy'] as num?)?.toDouble() ?? 0.0,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'grade': grade,
      'subject': subject.trim(),
      'publisher': publisher.trim(),
      'totalCopies': totalCopies,
      'availableCopies': availableCopies,
      'issuedCopies': issuedCopies,
      'pricePerCopy': pricePerCopy,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  TextbookStock copyWith({
    String? id,
    String? title,
    String? grade,
    String? subject,
    String? publisher,
    int? totalCopies,
    int? availableCopies,
    int? issuedCopies,
    double? pricePerCopy,
  }) {
    return TextbookStock(
      id: id ?? this.id,
      title: title ?? this.title,
      grade: grade ?? this.grade,
      subject: subject ?? this.subject,
      publisher: publisher ?? this.publisher,
      totalCopies: totalCopies ?? this.totalCopies,
      availableCopies: availableCopies ?? this.availableCopies,
      issuedCopies: issuedCopies ?? this.issuedCopies,
      pricePerCopy: pricePerCopy ?? this.pricePerCopy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
