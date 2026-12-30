import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class StudentExamMark {
  final String id;
  final String examId;
  final String examName;
  final String academicSession;
  final String studentId;
  final String studentUid;
  final String studentName;
  final String rollNumber;
  final String grade;
  final String section;
  final String classId;
  final String sectionId;
  final String subject;
  final String subjectId;
  final double totalMarks;
  final double passingMarks;
  final double obtainedMarks;
  final String remarks;
  final String teacherUid;
  final String teacherId;
  final String teacherName;
  final bool isApproved;
  final bool isPublished;
  final String publicationStatus;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StudentExamMark({
    required this.id,
    this.examId = '',
    required this.examName,
    this.academicSession = '2026-2027',
    required this.studentId,
    this.studentUid = '',
    required this.studentName,
    required this.rollNumber,
    required this.grade,
    required this.section,
    this.classId = '',
    this.sectionId = '',
    required this.subject,
    this.subjectId = '',
    required this.totalMarks,
    this.passingMarks = 40.0,
    required this.obtainedMarks,
    this.remarks = '',
    this.teacherUid = '',
    this.teacherId = '',
    this.teacherName = '',
    this.isApproved = false,
    this.isPublished = false,
    this.publicationStatus = 'draft',
    this.createdAt,
    this.updatedAt,
  });

  double get percentage =>
      totalMarks > 0 ? (obtainedMarks / totalMarks) * 100 : 0.0;

  bool get isPassed => obtainedMarks >= passingMarks;

  String get gradeLetter => AppFormatters.gradeLetter(percentage);

  factory StudentExamMark.fromMap(Map<String, dynamic> map, {String? id}) {
    final gradeVal = (map['grade'] as String? ?? '').trim();
    final sectionVal = (map['section'] as String? ?? '').trim();
    final subjectVal = (map['subject'] as String? ?? '').trim();
    final pubFlag = map['isPublished'] as bool? ?? false;

    return StudentExamMark(
      id: id ?? (map['id'] as String? ?? ''),
      examId: map['examId'] as String? ?? '',
      examName: (map['examName'] as String? ?? '').trim(),
      academicSession:
          (map['academicSession'] as String? ?? '2026-2027').trim(),
      studentId: map['studentId'] as String? ?? '',
      studentUid: (map['studentUid'] as String? ?? '').trim(),
      studentName: (map['studentName'] as String? ?? '').trim(),
      rollNumber: (map['rollNumber'] as String? ?? '').trim(),
      grade: gradeVal,
      section: sectionVal,
      classId: (map['classId'] as String? ?? '').trim(),
      sectionId: (map['sectionId'] as String? ?? sectionVal).trim(),
      subject: subjectVal,
      subjectId: (map['subjectId'] as String? ?? subjectVal).trim(),
      totalMarks: (map['totalMarks'] as num?)?.toDouble() ?? 100.0,
      passingMarks: (map['passingMarks'] as num?)?.toDouble() ?? 40.0,
      obtainedMarks: (map['obtainedMarks'] as num?)?.toDouble() ?? 0.0,
      remarks: map['remarks'] as String? ?? '',
      teacherUid: map['teacherUid'] as String? ?? '',
      teacherId: map['teacherId'] as String? ?? '',
      teacherName: map['teacherName'] as String? ?? '',
      isApproved: map['isApproved'] as bool? ?? false,
      isPublished: pubFlag,
      publicationStatus:
          (map['publicationStatus'] as String? ?? (pubFlag ? 'published' : 'draft'))
              .trim(),
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    final normalizedSubject = subject.trim();
    return {
      'examId': examId,
      'examName': examName.trim(),
      'academicSession': academicSession.trim(),
      'studentId': studentId,
      'studentUid': studentUid.trim(),
      'studentName': studentName.trim(),
      'rollNumber': rollNumber.trim(),
      'grade': grade,
      'section': section,
      'classId': classId.trim().isNotEmpty ? classId.trim() : '$grade-$section',
      'sectionId': sectionId.trim().isNotEmpty ? sectionId.trim() : section,
      'classKey': '$grade-$section',
      'subject': normalizedSubject,
      'subjectId':
          subjectId.trim().isNotEmpty ? subjectId.trim() : normalizedSubject,
      'totalMarks': totalMarks,
      'passingMarks': passingMarks,
      'obtainedMarks': obtainedMarks,
      'gradeLetter': gradeLetter,
      'remarks': remarks.trim(),
      'teacherUid': teacherUid,
      if (teacherId.isNotEmpty) 'teacherId': teacherId,
      'teacherName': teacherName,
      'isApproved': isApproved,
      'isPublished': isPublished,
      'publicationStatus': isPublished ? 'published' : publicationStatus,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  StudentExamMark copyWith({
    String? id,
    String? examId,
    String? examName,
    String? academicSession,
    String? studentId,
    String? studentUid,
    String? studentName,
    String? rollNumber,
    String? grade,
    String? section,
    String? classId,
    String? sectionId,
    String? subject,
    String? subjectId,
    double? totalMarks,
    double? passingMarks,
    double? obtainedMarks,
    String? remarks,
    String? teacherUid,
    String? teacherId,
    String? teacherName,
    bool? isApproved,
    bool? isPublished,
    String? publicationStatus,
  }) {
    return StudentExamMark(
      id: id ?? this.id,
      examId: examId ?? this.examId,
      examName: examName ?? this.examName,
      academicSession: academicSession ?? this.academicSession,
      studentId: studentId ?? this.studentId,
      studentUid: studentUid ?? this.studentUid,
      studentName: studentName ?? this.studentName,
      rollNumber: rollNumber ?? this.rollNumber,
      grade: grade ?? this.grade,
      section: section ?? this.section,
      classId: classId ?? this.classId,
      sectionId: sectionId ?? this.sectionId,
      subject: subject ?? this.subject,
      subjectId: subjectId ?? this.subjectId,
      totalMarks: totalMarks ?? this.totalMarks,
      passingMarks: passingMarks ?? this.passingMarks,
      obtainedMarks: obtainedMarks ?? this.obtainedMarks,
      remarks: remarks ?? this.remarks,
      teacherUid: teacherUid ?? this.teacherUid,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      isApproved: isApproved ?? this.isApproved,
      isPublished: isPublished ?? this.isPublished,
      publicationStatus: publicationStatus ?? this.publicationStatus,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
