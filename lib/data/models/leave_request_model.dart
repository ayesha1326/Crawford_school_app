import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

enum LeaveStatus { pending, approved, rejected }

class TeacherLeaveRequest {
  final String id;
  final String teacherUid;
  final String teacherName;
  final String leaveType;
  final String startDate;
  final String endDate;
  final int numberOfDays;
  final String reason;
  final LeaveStatus status;
  final String applyDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TeacherLeaveRequest({
    required this.id,
    required this.teacherUid,
    required this.teacherName,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.numberOfDays,
    required this.reason,
    this.status = LeaveStatus.pending,
    required this.applyDate,
    this.createdAt,
    this.updatedAt,
  });

  factory TeacherLeaveRequest.fromMap(Map<String, dynamic> map, {String? id}) {
    final statusStr = (map['status'] as String? ?? 'pending').toLowerCase();
    final st = LeaveStatus.values.firstWhere(
      (e) => e.name == statusStr,
      orElse: () => LeaveStatus.pending,
    );
    return TeacherLeaveRequest(
      id: id ?? (map['id'] as String? ?? ''),
      teacherUid: map['teacherUid'] as String? ?? '',
      teacherName: map['teacherName'] as String? ?? '',
      leaveType: map['leaveType'] as String? ?? 'Casual Leave',
      startDate: map['startDate'] as String? ?? '',
      endDate: map['endDate'] as String? ?? '',
      numberOfDays: (map['numberOfDays'] as num?)?.toInt() ?? 1,
      reason: map['reason'] as String? ?? '',
      status: st,
      applyDate: map['applyDate'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'teacherUid': teacherUid,
      'teacherName': teacherName,
      'leaveType': leaveType,
      'startDate': startDate.trim(),
      'endDate': endDate.trim(),
      'numberOfDays': numberOfDays,
      'reason': reason.trim(),
      'status': status.name,
      'applyDate': applyDate.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
