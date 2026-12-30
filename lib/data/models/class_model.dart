import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class SchoolClass {
  final String id;
  final String grade;
  final String section;
  final String classTeacherId;
  final String classTeacherName;
  final String roomNumber;
  final int totalStudents;
  final List<String> subjects;
  final String academicSession;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SchoolClass({
    this.id = '',
    required this.grade,
    required this.section,
    this.classTeacherId = '',
    required this.classTeacherName,
    required this.roomNumber,
    required this.totalStudents,
    required this.subjects,
    this.academicSession = '2026-2027',
    this.createdAt,
    this.updatedAt,
  });

  String get displayName => '$grade-$section';

  factory SchoolClass.fromMap(Map<String, dynamic> map, {String? id}) {
    return SchoolClass(
      id: id ?? (map['id'] as String? ?? ''),
      grade: (map['grade'] as String? ?? '').trim(),
      section: (map['section'] as String? ?? '').trim(),
      classTeacherId: map['classTeacherId'] as String? ?? '',
      classTeacherName: (map['classTeacherName'] as String? ?? '').trim(),
      roomNumber: (map['roomNumber'] as String? ?? '').trim(),
      totalStudents: (map['totalStudents'] as num?)?.toInt() ?? 35,
      subjects: List<String>.from(map['subjects'] ?? const []),
      academicSession: map['academicSession'] as String? ?? '2026-2027',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'grade': grade,
      'section': section,
      'classKey': displayName,
      'classTeacherId': classTeacherId,
      'classTeacherName': classTeacherName.trim(),
      'roomNumber': roomNumber.trim(),
      'totalStudents': totalStudents,
      'subjects': subjects,
      'academicSession': academicSession,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  SchoolClass copyWith({
    String? id,
    String? grade,
    String? section,
    String? classTeacherId,
    String? classTeacherName,
    String? roomNumber,
    int? totalStudents,
    List<String>? subjects,
    String? academicSession,
  }) {
    return SchoolClass(
      id: id ?? this.id,
      grade: grade ?? this.grade,
      section: section ?? this.section,
      classTeacherId: classTeacherId ?? this.classTeacherId,
      classTeacherName: classTeacherName ?? this.classTeacherName,
      roomNumber: roomNumber ?? this.roomNumber,
      totalStudents: totalStudents ?? this.totalStudents,
      subjects: subjects ?? this.subjects,
      academicSession: academicSession ?? this.academicSession,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
