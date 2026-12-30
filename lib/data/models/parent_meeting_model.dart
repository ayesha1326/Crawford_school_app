import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class ParentMeetingModel {
  final String id;
  final String parentUid;
  final String parentId;
  final String parentName;
  final String studentId;
  final String studentName;
  final String teacherId;
  final String teacherUid;
  final String teacherName;
  final String meetingDate;
  final String slot;
  final String agenda;
  final String status; // 'pending' | 'approved' | 'completed' | 'declined'
  final String teacherRemarks;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ParentMeetingModel({
    this.id = '',
    required this.parentUid,
    this.parentId = '',
    required this.parentName,
    this.studentId = '',
    this.studentName = '',
    this.teacherId = '',
    this.teacherUid = '',
    required this.teacherName,
    required this.meetingDate,
    required this.slot,
    required this.agenda,
    this.status = 'pending',
    this.teacherRemarks = '',
    this.createdAt,
    this.updatedAt,
  });

  factory ParentMeetingModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return ParentMeetingModel(
      id: id ?? (map['id'] as String? ?? ''),
      parentUid: (map['parentUid'] as String? ?? '').trim(),
      parentId: (map['parentId'] as String? ?? '').trim(),
      parentName: (map['parentName'] as String? ?? '').trim(),
      studentId: (map['studentId'] as String? ?? '').trim(),
      studentName: (map['studentName'] as String? ?? '').trim(),
      teacherId: (map['teacherId'] as String? ?? '').trim(),
      teacherUid: (map['teacherUid'] as String? ?? '').trim(),
      teacherName: (map['teacherName'] as String? ?? '').trim(),
      meetingDate: (map['meetingDate'] as String? ?? '').trim(),
      slot: (map['slot'] as String? ?? '').trim(),
      agenda: (map['agenda'] as String? ?? '').trim(),
      status: (map['status'] as String? ?? 'pending').trim(),
      teacherRemarks: (map['teacherRemarks'] as String? ?? '').trim(),
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'parentUid': parentUid,
      'parentId': parentId,
      'parentName': parentName.trim(),
      'studentId': studentId,
      'studentName': studentName.trim(),
      'teacherId': teacherId,
      'teacherUid': teacherUid,
      'teacherName': teacherName.trim(),
      'meetingDate': meetingDate.trim(),
      'slot': slot.trim(),
      'agenda': agenda.trim(),
      'status': status,
      'teacherRemarks': teacherRemarks.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
