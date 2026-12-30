import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class TimetablePeriod {
  final String id;
  final int periodNumber;
  final String day;
  final String grade;
  final String section;
  final String startTime;
  final String endTime;
  final String subject;
  final String teacherName;
  final String teacherUid;
  final String room;
  final bool isBreak;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TimetablePeriod({
    this.id = '',
    required this.periodNumber,
    required this.day,
    this.grade = '',
    this.section = '',
    required this.startTime,
    required this.endTime,
    required this.subject,
    required this.teacherName,
    this.teacherUid = '',
    required this.room,
    this.isBreak = false,
    this.createdAt,
    this.updatedAt,
  });

  factory TimetablePeriod.fromMap(Map<String, dynamic> map, {String? id}) {
    return TimetablePeriod(
      id: id ?? (map['id'] as String? ?? ''),
      periodNumber: (map['periodNumber'] as num?)?.toInt() ?? 1,
      day: map['day'] as String? ?? 'Monday',
      grade: map['grade'] as String? ?? '',
      section: map['section'] as String? ?? '',
      startTime: map['startTime'] as String? ?? '',
      endTime: map['endTime'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      teacherName: map['teacherName'] as String? ?? '',
      teacherUid: map['teacherUid'] as String? ?? '',
      room: map['room'] as String? ?? '',
      isBreak: map['isBreak'] as bool? ?? false,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'periodNumber': periodNumber,
      'day': day,
      'grade': grade,
      'section': section,
      'classKey': '$grade-$section',
      'startTime': startTime.trim(),
      'endTime': endTime.trim(),
      'subject': subject.trim(),
      'teacherName': teacherName.trim(),
      'teacherUid': teacherUid,
      'room': room.trim(),
      'isBreak': isBreak,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
