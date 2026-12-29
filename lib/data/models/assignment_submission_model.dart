import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class AssignmentSubmissionModel {
  final String id;
  final String assignmentId;
  final String assignmentTitle;
  final String studentId;
  final String studentUid;
  final String studentName;
  final String rollNumber;
  final String grade;
  final String section;
  final String notes;
  final String attachmentUrl;
  final String attachmentName;
  final String status; // 'submitted' | 'graded'
  final double? obtainedMarks;
  final String teacherFeedback;
  final DateTime? submittedAt;
  final DateTime? updatedAt;

  const AssignmentSubmissionModel({
    this.id = '',
    required this.assignmentId,
    this.assignmentTitle = '',
    required this.studentId,
    this.studentUid = '',
    required this.studentName,
    required this.rollNumber,
    required this.grade,
    required this.section,
    this.notes = '',
    this.attachmentUrl = '',
    this.attachmentName = '',
    this.status = 'submitted',
    this.obtainedMarks,
    this.teacherFeedback = '',
    this.submittedAt,
    this.updatedAt,
  });

  factory AssignmentSubmissionModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
  }) {
    return AssignmentSubmissionModel(
      id: id ?? (map['id'] as String? ?? ''),
      assignmentId: (map['assignmentId'] as String? ?? '').trim(),
      assignmentTitle: (map['assignmentTitle'] as String? ?? '').trim(),
      studentId: (map['studentId'] as String? ?? '').trim(),
      studentUid: (map['studentUid'] as String? ?? '').trim(),
      studentName: (map['studentName'] as String? ?? '').trim(),
      rollNumber: (map['rollNumber'] as String? ?? '').trim(),
      grade: (map['grade'] as String? ?? '').trim(),
      section: (map['section'] as String? ?? '').trim(),
      notes: (map['notes'] as String? ?? '').trim(),
      attachmentUrl: (map['attachmentUrl'] as String? ?? '').trim(),
      attachmentName: (map['attachmentName'] as String? ?? '').trim(),
      status: (map['status'] as String? ?? 'submitted').trim(),
      obtainedMarks: (map['obtainedMarks'] as num?)?.toDouble(),
      teacherFeedback: (map['teacherFeedback'] as String? ?? '').trim(),
      submittedAt: AppFormatters.parseDate(map['submittedAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'assignmentId': assignmentId,
      'assignmentTitle': assignmentTitle,
      'studentId': studentId,
      'studentUid': studentUid,
      'studentName': studentName.trim(),
      'rollNumber': rollNumber.trim(),
      'grade': grade,
      'section': section,
      'classKey': '$grade-$section',
      'notes': notes.trim(),
      'attachmentUrl': attachmentUrl,
      'attachmentName': attachmentName,
      'status': status,
      if (obtainedMarks != null) 'obtainedMarks': obtainedMarks,
      'teacherFeedback': teacherFeedback.trim(),
      if (isNew) 'submittedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
