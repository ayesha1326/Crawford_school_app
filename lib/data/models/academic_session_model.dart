import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class AcademicSessionModel {
  final String id;
  final String name; // e.g. '2026-2027'
  final String startDate;
  final String endDate;
  final bool isCurrent;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AcademicSessionModel({
    this.id = '',
    required this.name,
    this.startDate = '',
    this.endDate = '',
    this.isCurrent = false,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory AcademicSessionModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return AcademicSessionModel(
      id: id ?? (map['id'] as String? ?? ''),
      name: (map['name'] as String? ?? '').trim(),
      startDate: (map['startDate'] as String? ?? '').trim(),
      endDate: (map['endDate'] as String? ?? '').trim(),
      isCurrent: map['isCurrent'] as bool? ?? false,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'name': name.trim(),
      'startDate': startDate.trim(),
      'endDate': endDate.trim(),
      'isCurrent': isCurrent,
      'isActive': isActive,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  AcademicSessionModel copyWith({
    String? id,
    String? name,
    String? startDate,
    String? endDate,
    bool? isCurrent,
    bool? isActive,
  }) {
    return AcademicSessionModel(
      id: id ?? this.id,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isCurrent: isCurrent ?? this.isCurrent,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
