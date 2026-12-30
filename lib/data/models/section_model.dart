import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class SectionModel {
  final String id;
  final String name;
  final String grade;
  final String classId;
  final String roomNumber;
  final int capacity;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SectionModel({
    this.id = '',
    required this.name,
    required this.grade,
    this.classId = '',
    this.roomNumber = '',
    this.capacity = 35,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  String get classKey => '$grade-$name';

  factory SectionModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return SectionModel(
      id: id ?? (map['id'] as String? ?? ''),
      name: (map['name'] as String? ?? '').trim(),
      grade: (map['grade'] as String? ?? '').trim(),
      classId: (map['classId'] as String? ?? '').trim(),
      roomNumber: (map['roomNumber'] as String? ?? '').trim(),
      capacity: (map['capacity'] as num?)?.toInt() ?? 35,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'name': name.trim().toUpperCase(),
      'grade': grade.trim(),
      'classId': classId.trim(),
      'classKey': '$grade-${name.trim().toUpperCase()}',
      'roomNumber': roomNumber.trim(),
      'capacity': capacity,
      'isActive': isActive,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
