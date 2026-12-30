import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

enum AttendanceStatus {
  present,
  absent,
  late,
  leave;

  String get label {
    switch (this) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.absent:
        return 'Absent';
      case AttendanceStatus.late:
        return 'Late';
      case AttendanceStatus.leave:
        return 'Leave';
    }
  }

  static AttendanceStatus fromString(String? raw) {
    final v = (raw ?? 'present').trim().toLowerCase();
    for (final s in AttendanceStatus.values) {
      if (s.name == v) return s;
    }
    return AttendanceStatus.present;
  }
}

class AttendanceRecordModel {
  final String id;
  final String targetId; // studentId, teacherId, or staffId
  final String studentUid; // Firebase Auth UID for students when linked
  final String targetType; // 'student', 'teacher', 'staff'
  final String targetName;
  final String rollOrEmpId;
  final String grade;
  final String section;
  final String academicSession;
  final String subject;
  final int periodNumber;
  final String dateKey; // yyyy-MM-dd
  final DateTime date;
  final AttendanceStatus status;
  final String remarks;
  final String markedByUid;
  final String markedByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AttendanceRecordModel({
    required this.id,
    required this.targetId,
    this.studentUid = '',
    required this.targetType,
    required this.targetName,
    this.rollOrEmpId = '',
    this.grade = '',
    this.section = '',
    this.academicSession = '2026-2027',
    this.subject = '',
    this.periodNumber = 0,
    required this.dateKey,
    required this.date,
    required this.status,
    this.remarks = '',
    this.markedByUid = '',
    this.markedByName = '',
    this.createdAt,
    this.updatedAt,
  });

  String get classKey => grade.isNotEmpty ? '$grade-$section' : '';

  factory AttendanceRecordModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final parsedDate =
        AppFormatters.parseDate(map['date']) ?? DateTime.now();
    return AttendanceRecordModel(
      id: id ?? (map['id'] as String? ?? ''),
      targetId: map['targetId'] as String? ?? '',
      studentUid: (map['studentUid'] as String? ?? '').trim(),
      targetType: map['targetType'] as String? ?? 'student',
      targetName: map['targetName'] as String? ?? '',
      rollOrEmpId: map['rollOrEmpId'] as String? ?? '',
      grade: map['grade'] as String? ?? '',
      section: map['section'] as String? ?? '',
      academicSession:
          (map['academicSession'] as String? ?? '2026-2027').trim(),
      subject: (map['subject'] as String? ?? '').trim(),
      periodNumber: (map['periodNumber'] as num?)?.toInt() ?? 0,
      dateKey: map['dateKey'] as String? ?? AppFormatters.toDateKey(parsedDate),
      date: parsedDate,
      status: AttendanceStatus.fromString(map['status'] as String?),
      remarks: map['remarks'] as String? ?? '',
      markedByUid: map['markedByUid'] as String? ?? '',
      markedByName: map['markedByName'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'targetId': targetId,
      if (studentUid.isNotEmpty) 'studentUid': studentUid,
      'targetType': targetType,
      'targetName': targetName,
      'rollOrEmpId': rollOrEmpId,
      'grade': grade,
      'section': section,
      'classKey': grade.isNotEmpty ? '$grade-$section' : '',
      'academicSession': academicSession,
      if (subject.isNotEmpty) 'subject': subject,
      'periodNumber': periodNumber,
      'dateKey': dateKey,
      'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
      'status': status.name,
      'remarks': remarks.trim(),
      'markedByUid': markedByUid,
      'markedByName': markedByName,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
