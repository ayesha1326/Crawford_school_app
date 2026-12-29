import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class StudyMaterialModel {
  final String id;
  final String title;
  final String description;
  final String materialType; // 'PDF' | 'Notes' | 'Worksheet' | 'Image'
  final String subject;
  final String grade;
  final String section;
  final String fileUrl;
  final String fileName;
  final String teacherUid;
  final String teacherName;
  final String academicSession;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StudyMaterialModel({
    this.id = '',
    required this.title,
    this.description = '',
    this.materialType = 'Notes',
    required this.subject,
    required this.grade,
    this.section = 'All',
    this.fileUrl = '',
    this.fileName = '',
    this.teacherUid = '',
    this.teacherName = '',
    this.academicSession = '2026-2027',
    this.createdAt,
    this.updatedAt,
  });

  factory StudyMaterialModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return StudyMaterialModel(
      id: id ?? (map['id'] as String? ?? ''),
      title: (map['title'] as String? ?? '').trim(),
      description: (map['description'] as String? ?? '').trim(),
      materialType: (map['materialType'] as String? ?? 'Notes').trim(),
      subject: (map['subject'] as String? ?? '').trim(),
      grade: (map['grade'] as String? ?? '').trim(),
      section: (map['section'] as String? ?? 'All').trim(),
      fileUrl: (map['fileUrl'] as String? ?? '').trim(),
      fileName: (map['fileName'] as String? ?? '').trim(),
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
      'materialType': materialType,
      'subject': subject.trim(),
      'grade': grade,
      'section': section,
      'classKey': section == 'All' ? grade : '$grade-$section',
      'fileUrl': fileUrl,
      'fileName': fileName,
      'teacherUid': teacherUid,
      'teacherName': teacherName.trim(),
      'academicSession': academicSession,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
