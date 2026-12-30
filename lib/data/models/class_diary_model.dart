import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class ClassDiaryModel {
  final String id;
  final String grade;
  final String section;
  final String classKey;
  final String subject;
  final String dateKey;
  final DateTime date;
  final String topicTaught;
  final String lessonDetails;
  final String homework;
  final String teacherRemarks;
  final List<String> attachmentUrls;
  final List<String> attachmentNames;
  final String teacherUid;
  final String teacherId;
  final String teacherName;
  final String academicSession;
  final bool isPublished;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ClassDiaryModel({
    this.id = '',
    required this.grade,
    required this.section,
    this.classKey = '',
    required this.subject,
    required this.dateKey,
    required this.date,
    required this.topicTaught,
    required this.lessonDetails,
    this.homework = '',
    this.teacherRemarks = '',
    this.attachmentUrls = const [],
    this.attachmentNames = const [],
    this.teacherUid = '',
    this.teacherId = '',
    this.teacherName = '',
    this.academicSession = '2026-2027',
    this.isPublished = true,
    this.createdAt,
    this.updatedAt,
  });

  String get effectiveClassKey =>
      classKey.isNotEmpty ? classKey : '$grade-$section';

  factory ClassDiaryModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final dt = AppFormatters.parseDate(map['date']) ?? DateTime.now();
    final g = (map['grade'] as String? ?? '').trim();
    final s = (map['section'] as String? ?? '').trim();
    final ck = (map['classKey'] as String? ?? '').trim();

    return ClassDiaryModel(
      id: id ?? (map['id'] as String? ?? ''),
      grade: g,
      section: s,
      classKey: ck.isNotEmpty ? ck : '$g-$s',
      subject: (map['subject'] as String? ?? '').trim(),
      dateKey: (map['dateKey'] as String? ?? AppFormatters.toDateKey(dt)).trim(),
      date: dt,
      topicTaught: (map['topicTaught'] as String? ?? '').trim(),
      lessonDetails: (map['lessonDetails'] as String? ?? '').trim(),
      homework: (map['homework'] as String? ?? '').trim(),
      teacherRemarks: (map['teacherRemarks'] as String? ?? '').trim(),
      attachmentUrls: List<String>.from(map['attachmentUrls'] ?? const []),
      attachmentNames: List<String>.from(map['attachmentNames'] ?? const []),
      teacherUid: (map['teacherUid'] as String? ?? '').trim(),
      teacherId: (map['teacherId'] as String? ?? '').trim(),
      teacherName: (map['teacherName'] as String? ?? '').trim(),
      academicSession:
          (map['academicSession'] as String? ?? '2026-2027').trim(),
      isPublished: map['isPublished'] as bool? ?? true,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'grade': grade,
      'section': section,
      'classKey': effectiveClassKey,
      'subject': subject.trim(),
      'dateKey': dateKey.trim(),
      'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
      'topicTaught': topicTaught.trim(),
      'lessonDetails': lessonDetails.trim(),
      'homework': homework.trim(),
      'teacherRemarks': teacherRemarks.trim(),
      'attachmentUrls': attachmentUrls,
      'attachmentNames': attachmentNames,
      'teacherUid': teacherUid,
      'teacherId': teacherId,
      'teacherName': teacherName.trim(),
      'academicSession': academicSession.trim(),
      'isPublished': isPublished,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  ClassDiaryModel copyWith({
    String? id,
    String? grade,
    String? section,
    String? subject,
    String? dateKey,
    DateTime? date,
    String? topicTaught,
    String? lessonDetails,
    String? homework,
    String? teacherRemarks,
    List<String>? attachmentUrls,
    List<String>? attachmentNames,
    bool? isPublished,
  }) {
    final g = grade ?? this.grade;
    final s = section ?? this.section;
    return ClassDiaryModel(
      id: id ?? this.id,
      grade: g,
      section: s,
      classKey: '$g-$s',
      subject: subject ?? this.subject,
      dateKey: dateKey ?? this.dateKey,
      date: date ?? this.date,
      topicTaught: topicTaught ?? this.topicTaught,
      lessonDetails: lessonDetails ?? this.lessonDetails,
      homework: homework ?? this.homework,
      teacherRemarks: teacherRemarks ?? this.teacherRemarks,
      attachmentUrls: attachmentUrls ?? this.attachmentUrls,
      attachmentNames: attachmentNames ?? this.attachmentNames,
      teacherUid: teacherUid,
      teacherId: teacherId,
      teacherName: teacherName,
      academicSession: academicSession,
      isPublished: isPublished ?? this.isPublished,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
