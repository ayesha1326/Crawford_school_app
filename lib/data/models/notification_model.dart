import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class AppNotificationModel {
  final String id;
  final String title;
  final String body;
  final String category; // 'Academic', 'Attendance', 'Results', 'Fees', 'General'
  final String targetRole; // 'all', 'admin', 'teacher', 'student', 'parent'
  final String targetUid;
  final String classKey;
  final List<String> readByUids;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;

  const AppNotificationModel({
    this.id = '',
    required this.title,
    required this.body,
    this.category = 'General',
    this.targetRole = 'all',
    this.targetUid = '',
    this.classKey = '',
    this.readByUids = const [],
    this.createdByUid = '',
    this.createdByName = '',
    this.createdAt,
  });

  bool isReadBy(String uid) => uid.isNotEmpty && readByUids.contains(uid);

  factory AppNotificationModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
  }) {
    return AppNotificationModel(
      id: id ?? (map['id'] as String? ?? ''),
      title: (map['title'] as String? ?? '').trim(),
      body: (map['body'] as String? ?? '').trim(),
      category: (map['category'] as String? ?? 'General').trim(),
      targetRole: (map['targetRole'] as String? ?? 'all').trim(),
      targetUid: (map['targetUid'] as String? ?? '').trim(),
      classKey: (map['classKey'] as String? ?? '').trim(),
      readByUids: List<String>.from(map['readByUids'] ?? const []),
      createdByUid: (map['createdByUid'] as String? ?? '').trim(),
      createdByName: (map['createdByName'] as String? ?? '').trim(),
      createdAt: AppFormatters.parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'body': body.trim(),
      'category': category,
      'targetRole': targetRole,
      if (targetUid.isNotEmpty) 'targetUid': targetUid,
      if (classKey.isNotEmpty) 'classKey': classKey,
      'readByUids': readByUids,
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
