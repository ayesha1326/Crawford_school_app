import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/examination_model.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class ExamRepository {
  ExamRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _examsCol =>
      _db.collection('examinations');
  static CollectionReference<Map<String, dynamic>> get _marksCol =>
      _db.collection('marks');

  static Stream<List<ExaminationModel>> watchExaminations({
    bool publishedOnly = false,
  }) {
    Query<Map<String, dynamic>> query = _examsCol;
    if (publishedOnly) {
      query = query.where('isPublished', isEqualTo: true);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => ExaminationModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<String> createExamination(ExaminationModel exam) async {
    await FirebaseInitializer.ensureInitialized();
    final existing = await _examsCol
        .where('name', isEqualTo: exam.name.trim())
        .where('academicSession', isEqualTo: exam.academicSession.trim())
        .get();
    if (existing.docs.isNotEmpty) {
      throw Exception(
        'Examination "${exam.name}" already exists for ${exam.academicSession}.',
      );
    }
    final ref = await _examsCol.add(exam.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_EXAM',
      module: 'Examinations',
      details: 'Created examination "${exam.name}" (${exam.term})',
    );
    return ref.id;
  }

  static Future<void> updateExamination(ExaminationModel exam) async {
    await FirebaseInitializer.ensureInitialized();
    await _examsCol.doc(exam.id).update(exam.toMap(isNew: false));
    await AuditLogRepository.log(
      action: 'UPDATE_EXAM',
      module: 'Examinations',
      details: 'Updated examination "${exam.name}"',
    );
  }

  static Future<void> togglePublishExamination(
    ExaminationModel exam,
    bool publish,
  ) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.update(_examsCol.doc(exam.id), {
      'isPublished': publish,
      'isApproved': publish ? true : exam.isApproved,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final marksSnap =
        await _marksCol.where('examId', isEqualTo: exam.id).get();
    for (final doc in marksSnap.docs) {
      batch.update(doc.reference, {
        'isPublished': publish,
        if (publish) 'isApproved': true,
        'publicationStatus': publish ? 'published' : 'draft',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    await AuditLogRepository.log(
      action: publish ? 'PUBLISH_RESULTS' : 'UNPUBLISH_RESULTS',
      module: 'Examinations',
      details:
          '${publish ? "Published" : "Unpublished"} results for "${exam.name}"',
    );
  }

  static Future<void> deleteExamination(ExaminationModel exam) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.delete(_examsCol.doc(exam.id));
    final marksSnap =
        await _marksCol.where('examId', isEqualTo: exam.id).get();
    for (final doc in marksSnap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    await AuditLogRepository.log(
      action: 'DELETE_EXAM',
      module: 'Examinations',
      details: 'Deleted examination "${exam.name}"',
    );
  }

  static Stream<List<StudentExamMark>> watchMarks({
    String? examId,
    String? grade,
    String? section,
    String? subject,
    String? studentId,
    String? studentUid,
    String? academicSession,
    bool publishedOnly = false,
  }) {
    Query<Map<String, dynamic>> query = _marksCol;
    if (studentId != null && studentId.isNotEmpty) {
      query = query.where('studentId', isEqualTo: studentId);
    } else if (studentUid != null && studentUid.isNotEmpty) {
      query = query.where('studentUid', isEqualTo: studentUid);
    } else if (examId != null && examId.isNotEmpty) {
      query = query.where('examId', isEqualTo: examId);
    }
    if (publishedOnly) {
      query = query.where('isPublished', isEqualTo: true);
    }

    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => StudentExamMark.fromMap(d.data(), id: d.id))
          .where((m) {
        if (publishedOnly && !m.isPublished) return false;
        if (examId != null && examId.isNotEmpty && m.examId != examId) {
          return false;
        }
        if (grade != null && grade != 'All' && m.grade != grade) return false;
        if (section != null && section != 'All' && m.section != section) {
          return false;
        }
        if (subject != null && subject != 'All' && m.subject != subject) {
          return false;
        }
        if (academicSession != null &&
            academicSession != 'All' &&
            academicSession.isNotEmpty &&
            m.academicSession != academicSession) {
          return false;
        }
        return true;
      }).toList();
      list.sort((a, b) =>
          (b.updatedAt ?? DateTime.now()).compareTo(a.updatedAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> saveMark(StudentExamMark mark) async {
    await FirebaseInitializer.ensureInitialized();
    if (mark.obtainedMarks < 0 || mark.obtainedMarks > mark.totalMarks) {
      throw Exception(
        'Obtained marks (${mark.obtainedMarks}) cannot exceed total marks (${mark.totalMarks}).',
      );
    }

    final safeSubject = mark.subject
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final docId = mark.id.isNotEmpty
        ? mark.id
        : '${mark.examId}_${mark.studentId}_$safeSubject';
    final docRef = _marksCol.doc(docId);
    final existing = await docRef.get();

    await docRef.set(
      mark.copyWith(id: docId).toMap(isNew: !existing.exists),
      SetOptions(merge: true),
    );
  }

  static Future<void> saveBatchMarks(List<StudentExamMark> marks) async {
    if (marks.isEmpty) return;
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    for (final mark in marks) {
      if (mark.obtainedMarks < 0 || mark.obtainedMarks > mark.totalMarks) {
        throw Exception(
          'Invalid marks for ${mark.studentName}: ${mark.obtainedMarks} / ${mark.totalMarks}',
        );
      }
      final safeSubject = mark.subject
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
      final docId = mark.id.isNotEmpty
          ? mark.id
          : '${mark.examId}_${mark.studentId}_$safeSubject';
      final docRef = _marksCol.doc(docId);
      final existing = await docRef.get();
      batch.set(
        docRef,
        mark.copyWith(id: docId).toMap(isNew: !existing.exists),
        SetOptions(merge: true),
      );
    }
    await batch.commit();
    final first = marks.first;
    await AuditLogRepository.log(
      action: 'SAVE_MARKS_BATCH',
      module: 'Results',
      details:
          'Saved ${marks.length} mark entries for ${first.examName} (${first.subject}, ${first.grade}-${first.section})',
    );
  }

  static Future<void> approveMark(String markId, bool approved) async {
    await FirebaseInitializer.ensureInitialized();
    await _marksCol.doc(markId).update({
      'isApproved': approved,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteMark(String markId) async {
    await FirebaseInitializer.ensureInitialized();
    await _marksCol.doc(markId).delete();
  }
}
