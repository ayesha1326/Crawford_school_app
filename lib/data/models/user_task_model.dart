import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

/// User-scoped task/reminder stored at `users/{uid}/tasks` (MAD Lab #4 CRUD).
/// Includes >6 fields of distinct types:
/// - String: title, category, contactEmail, contactPhone, notes
/// - int/double: priorityLevel, estimatedMinutes
/// - bool: isCompleted
/// - DateTime/Timestamp: createdAt, updatedAt
class UserTaskModel {
  final String id;
  final String uid;
  final String title;
  final String category; // 'Academic', 'Administrative', 'Parent Follow-up', 'Finance', 'Other'
  final String contactEmail;
  final String contactPhone;
  final String notes;
  final int priorityLevel; // 1 to 5
  final bool isCompleted;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserTaskModel({
    required this.id,
    required this.uid,
    required this.title,
    required this.category,
    this.contactEmail = '',
    this.contactPhone = '',
    this.notes = '',
    this.priorityLevel = 3,
    this.isCompleted = false,
    this.createdAt,
    this.updatedAt,
  });

  static const List<String> categories = [
    'Academic',
    'Administrative',
    'Parent Follow-up',
    'Finance',
    'Other',
  ];

  factory UserTaskModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return UserTaskModel(
      id: id ?? (map['id'] as String? ?? ''),
      uid: map['uid'] as String? ?? '',
      title: (map['title'] as String? ?? '').trim(),
      category: map['category'] as String? ?? 'Academic',
      contactEmail: map['contactEmail'] as String? ?? '',
      contactPhone: map['contactPhone'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      priorityLevel: (map['priorityLevel'] as num?)?.toInt() ?? 3,
      isCompleted: map['isCompleted'] as bool? ?? false,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'uid': uid,
      'title': title.trim(),
      'category': category,
      'contactEmail': contactEmail.trim().toLowerCase(),
      'contactPhone': contactPhone.trim(),
      'notes': notes.trim(),
      'priorityLevel': priorityLevel,
      'isCompleted': isCompleted,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  UserTaskModel copyWith({
    String? title,
    String? category,
    String? contactEmail,
    String? contactPhone,
    String? notes,
    int? priorityLevel,
    bool? isCompleted,
  }) {
    return UserTaskModel(
      id: id,
      uid: uid,
      title: title ?? this.title,
      category: category ?? this.category,
      contactEmail: contactEmail ?? this.contactEmail,
      contactPhone: contactPhone ?? this.contactPhone,
      notes: notes ?? this.notes,
      priorityLevel: priorityLevel ?? this.priorityLevel,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
