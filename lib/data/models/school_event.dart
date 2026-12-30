import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class SchoolNotice {
  final String id;
  final String title;
  final String date;
  final String category;
  final String content;
  final String issuedBy;
  final String issuedByUid;
  final String targetRole; // 'all', 'teacher', 'student', 'parent'
  final String classKey; // optional class-specific announcement
  final bool isHighPriority;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SchoolNotice({
    required this.id,
    required this.title,
    required this.date,
    required this.category,
    required this.content,
    required this.issuedBy,
    this.issuedByUid = '',
    this.targetRole = 'all',
    this.classKey = '',
    this.isHighPriority = false,
    this.createdAt,
    this.updatedAt,
  });

  factory SchoolNotice.fromMap(Map<String, dynamic> map, {String? id}) {
    return SchoolNotice(
      id: id ?? (map['id'] as String? ?? ''),
      title: (map['title'] as String? ?? '').trim(),
      date: map['date'] as String? ?? '',
      category: map['category'] as String? ?? 'General',
      content: map['content'] as String? ?? '',
      issuedBy: map['issuedBy'] as String? ?? 'School Administration',
      issuedByUid: map['issuedByUid'] as String? ?? '',
      targetRole: map['targetRole'] as String? ?? 'all',
      classKey: map['classKey'] as String? ?? '',
      isHighPriority: map['isHighPriority'] as bool? ?? false,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'date': date.trim(),
      'category': category,
      'content': content.trim(),
      'issuedBy': issuedBy.trim(),
      if (issuedByUid.isNotEmpty) 'issuedByUid': issuedByUid,
      'targetRole': targetRole,
      if (classKey.isNotEmpty) 'classKey': classKey,
      'isHighPriority': isHighPriority,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class SchoolEvent {
  final String id;
  final String title;
  final String category;
  final String date;
  final String time;
  final String location;
  final String description;
  final String targetAudience; // 'all', 'students', 'parents', 'teachers'
  final String imageUrl;
  final bool isPublished;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SchoolEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.time,
    required this.location,
    required this.description,
    this.targetAudience = 'all',
    this.imageUrl = '',
    this.isPublished = true,
    this.createdAt,
    this.updatedAt,
  });

  factory SchoolEvent.fromMap(Map<String, dynamic> map, {String? id}) {
    return SchoolEvent(
      id: id ?? (map['id'] as String? ?? ''),
      title: map['title'] as String? ?? '',
      category: map['category'] as String? ?? 'School Event',
      date: map['date'] as String? ?? '',
      time: map['time'] as String? ?? '',
      location: map['location'] as String? ?? 'Crawford Campus',
      description: map['description'] as String? ?? '',
      targetAudience: map['targetAudience'] as String? ?? 'all',
      imageUrl: map['imageUrl'] as String? ?? '',
      isPublished: map['isPublished'] as bool? ?? true,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'category': category.trim(),
      'date': date.trim(),
      'time': time.trim(),
      'location': location.trim(),
      'description': description.trim(),
      'targetAudience': targetAudience,
      'imageUrl': imageUrl,
      'isPublished': isPublished,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
