import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class HomeworkModel {
  final String id;
  final String title;
  final String description;
  final String subject;
  final String grade;
  final String section;
  final String assignedDate;
  final String dueDate;
  final String attachmentUrl;
  final String attachmentName;
  final String teacherUid;
  final String teacherName;
  final String academicSession;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const HomeworkModel({
    this.id = '',
    required this.title,
    required this.description,
    required this.subject,
    required this.grade,
    required this.section,
    required this.assignedDate,
    required this.dueDate,
    this.attachmentUrl = '',
    this.attachmentName = '',
    this.teacherUid = '',
    this.teacherName = '',
    this.academicSession = '2026-2027',
    this.createdAt,
    this.updatedAt,
  });

  String get classKey => '$grade-$section';

  factory HomeworkModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return HomeworkModel(
      id: id ?? (map['id'] as String? ?? ''),
      title: (map['title'] as String? ?? '').trim(),
      description: (map['description'] as String? ?? '').trim(),
      subject: (map['subject'] as String? ?? '').trim(),
      grade: (map['grade'] as String? ?? '').trim(),
      section: (map['section'] as String? ?? 'A').trim(),
      assignedDate: (map['assignedDate'] as String? ?? '').trim(),
      dueDate: (map['dueDate'] as String? ?? '').trim(),
      attachmentUrl: (map['attachmentUrl'] as String? ?? '').trim(),
      attachmentName: (map['attachmentName'] as String? ?? '').trim(),
      teacherUid: (map['teacherUid'] as String? ?? '').trim(),
      teacherName: (map['teacherName'] as String? ?? '').trim(),
      academicSession:
          (map['academicSession'] as String? ?? '2026-2027').trim(),
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'description': description.trim(),
      'subject': subject.trim(),
      'grade': grade,
      'section': section,
      'classKey': classKey,
      'assignedDate': assignedDate.trim(),
      'dueDate': dueDate.trim(),
      'attachmentUrl': attachmentUrl,
      'attachmentName': attachmentName,
      'teacherUid': teacherUid,
      'teacherName': teacherName.trim(),
      'academicSession': academicSession,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
