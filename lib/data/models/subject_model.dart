import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class SubjectModel {
  final String id;
  final String name;
  final String code;
  final String grade;
  final String teacherName;
  final String room;
  final int creditHours;
  final double currentScore;
  final String description;
  final List<String> chapters;
  final DateTime? createdAt;

  const SubjectModel({
    required this.id,
    required this.name,
    required this.code,
    this.grade = '',
    required this.teacherName,
    required this.room,
    required this.creditHours,
    this.currentScore = 0.0,
    required this.description,
    required this.chapters,
    this.createdAt,
  });

  factory SubjectModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return SubjectModel(
      id: id ?? (map['id'] as String? ?? ''),
      name: map['name'] as String? ?? '',
      code: map['code'] as String? ?? '',
      grade: map['grade'] as String? ?? '',
      teacherName: map['teacherName'] as String? ?? '',
      room: map['room'] as String? ?? '',
      creditHours: (map['creditHours'] as num?)?.toInt() ?? 3,
      currentScore: (map['currentScore'] as num?)?.toDouble() ?? 0.0,
      description: map['description'] as String? ?? '',
      chapters: List<String>.from(map['chapters'] ?? const []),
      createdAt: AppFormatters.parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'name': name.trim(),
      'code': code.trim(),
      'grade': grade,
      'teacherName': teacherName.trim(),
      'room': room.trim(),
      'creditHours': creditHours,
      'currentScore': currentScore,
      'description': description.trim(),
      'chapters': chapters,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
