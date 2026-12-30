import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class AssignmentModel {
  final String id;
  final String title;
  final String subject;
  final String grade;
  final String section;
  final String assignedDate;
  final String dueDate;
  final int totalMarks;
  final String instructions;
  final String attachmentUrl;
  final String attachmentName;
  final String teacherUid;
  final String teacherName;
  final String academicSession;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AssignmentModel({
    required this.id,
    required this.title,
    required this.subject,
    required this.grade,
    this.section = 'A',
    required this.assignedDate,
    required this.dueDate,
    required this.totalMarks,
    required this.instructions,
    this.attachmentUrl = '',
    this.attachmentName = '',
    this.teacherUid = '',
    this.teacherName = '',
    this.academicSession = '2026-2027',
    this.createdAt,
    this.updatedAt,
  });

  String get classKey => '$grade-$section';

  factory AssignmentModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return AssignmentModel(
      id: id ?? (map['id'] as String? ?? ''),
      title: map['title'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      grade: map['grade'] as String? ?? '',
      section: map['section'] as String? ?? 'A',
      assignedDate: map['assignedDate'] as String? ?? '',
      dueDate: map['dueDate'] as String? ?? '',
      totalMarks: (map['totalMarks'] as num?)?.toInt() ?? 10,
      instructions: map['instructions'] as String? ?? '',
      attachmentUrl: map['attachmentUrl'] as String? ?? '',
      attachmentName: map['attachmentName'] as String? ?? '',
      teacherUid: map['teacherUid'] as String? ?? '',
      teacherName: map['teacherName'] as String? ?? '',
      academicSession: map['academicSession'] as String? ?? '2026-2027',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'subject': subject.trim(),
      'grade': grade,
      'section': section,
      'classKey': '$grade-$section',
      'assignedDate': assignedDate.trim(),
      'dueDate': dueDate.trim(),
      'totalMarks': totalMarks,
      'instructions': instructions.trim(),
      'attachmentUrl': attachmentUrl,
      'attachmentName': attachmentName,
      'teacherUid': teacherUid,
      'teacherName': teacherName,
      'academicSession': academicSession,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
