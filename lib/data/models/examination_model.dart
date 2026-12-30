import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class ExamSubjectConfig {
  final String subjectName;
  final double totalMarks;
  final double passingMarks;

  const ExamSubjectConfig({
    required this.subjectName,
    required this.totalMarks,
    required this.passingMarks,
  });

  factory ExamSubjectConfig.fromMap(Map<String, dynamic> map) {
    return ExamSubjectConfig(
      subjectName: (map['subjectName'] as String? ?? '').trim(),
      totalMarks: (map['totalMarks'] as num?)?.toDouble() ?? 100.0,
      passingMarks: (map['passingMarks'] as num?)?.toDouble() ?? 40.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'subjectName': subjectName.trim(),
      'totalMarks': totalMarks,
      'passingMarks': passingMarks,
    };
  }
}

class ExaminationModel {
  final String id;
  final String name;
  final String term;
  final String academicSession;
  final List<String> assignedGrades;
  final List<ExamSubjectConfig> subjects;
  final String examDate;
  final bool isPublished;
  final bool isApproved;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ExaminationModel({
    required this.id,
    required this.name,
    this.term = 'Term 1',
    this.academicSession = '2026-2027',
    this.assignedGrades = const [],
    this.subjects = const [],
    this.examDate = '',
    this.isPublished = false,
    this.isApproved = false,
    this.createdBy = '',
    this.createdAt,
    this.updatedAt,
  });

  factory ExaminationModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawSubs = List<Map<String, dynamic>>.from(map['subjects'] ?? const []);
    return ExaminationModel(
      id: id ?? (map['id'] as String? ?? ''),
      name: (map['name'] as String? ?? '').trim(),
      term: map['term'] as String? ?? 'Term 1',
      academicSession: map['academicSession'] as String? ?? '2026-2027',
      assignedGrades: List<String>.from(map['assignedGrades'] ?? const []),
      subjects: rawSubs.map(ExamSubjectConfig.fromMap).toList(),
      examDate: map['examDate'] as String? ?? '',
      isPublished: map['isPublished'] as bool? ?? false,
      isApproved: map['isApproved'] as bool? ?? false,
      createdBy: map['createdBy'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'name': name.trim(),
      'term': term.trim(),
      'academicSession': academicSession.trim(),
      'assignedGrades': assignedGrades,
      'subjects': subjects.map((s) => s.toMap()).toList(),
      'examDate': examDate.trim(),
      'isPublished': isPublished,
      'isApproved': isApproved,
      'createdBy': createdBy,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  ExaminationModel copyWith({
    String? id,
    String? name,
    String? term,
    String? academicSession,
    List<String>? assignedGrades,
    List<ExamSubjectConfig>? subjects,
    String? examDate,
    bool? isPublished,
    bool? isApproved,
  }) {
    return ExaminationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      term: term ?? this.term,
      academicSession: academicSession ?? this.academicSession,
      assignedGrades: assignedGrades ?? this.assignedGrades,
      subjects: subjects ?? this.subjects,
      examDate: examDate ?? this.examDate,
      isPublished: isPublished ?? this.isPublished,
      isApproved: isApproved ?? this.isApproved,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
