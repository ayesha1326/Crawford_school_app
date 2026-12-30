import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class AuditLogModel {
  final String id;
  final String action;
  final String module;
  final String details;
  final String actorUid;
  final String actorName;
  final String actorRole;
  final DateTime? createdAt;

  const AuditLogModel({
    required this.id,
    required this.action,
    required this.module,
    required this.details,
    required this.actorUid,
    required this.actorName,
    required this.actorRole,
    this.createdAt,
  });

  factory AuditLogModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return AuditLogModel(
      id: id ?? (map['id'] as String? ?? ''),
      action: map['action'] as String? ?? '',
      module: map['module'] as String? ?? '',
      details: map['details'] as String? ?? '',
      actorUid: map['actorUid'] as String? ?? '',
      actorName: map['actorName'] as String? ?? '',
      actorRole: map['actorRole'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'action': action,
      'module': module,
      'details': details,
      'actorUid': actorUid,
      'actorName': actorName,
      'actorRole': actorRole,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
