import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/assignment_submission_model.dart';
import 'package:crawford_school_app/data/models/study_material_model.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class StudyMaterialRepository {
  StudyMaterialRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _materialsCol =>
      _db.collection('study_materials');
  static CollectionReference<Map<String, dynamic>> get _submissionsCol =>
      _db.collection('assignment_submissions');

  // --- Study Materials ---
  static Stream<List<StudyMaterialModel>> watchStudyMaterials({
    String? grade,
    String? teacherUid,
    String? subject,
  }) {
    Query<Map<String, dynamic>> query = _materialsCol;
    if (teacherUid != null && teacherUid.isNotEmpty) {
      query = query.where('teacherUid', isEqualTo: teacherUid);
    } else if (grade != null && grade.isNotEmpty && grade != 'All') {
      query = query.where('grade', isEqualTo: grade);
    }

    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => StudyMaterialModel.fromMap(d.data(), id: d.id))
          .where((m) {
        if (subject != null &&
            subject.isNotEmpty &&
            subject != 'All' &&
            m.subject.toLowerCase() != subject.toLowerCase()) {
          return false;
        }
        return true;
      }).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<String> saveStudyMaterial(StudyMaterialModel material) async {
    await FirebaseInitializer.ensureInitialized();
    if (material.id.isNotEmpty) {
      await _materialsCol.doc(material.id).update(material.toMap(isNew: false));
      return material.id;
    }
    final ref = await _materialsCol.add(material.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'UPLOAD_MATERIAL',
      module: 'Study Materials',
      details:
          'Uploaded ${material.materialType} "${material.title}" for ${material.grade}',
    );
    return ref.id;
  }

  static Future<void> deleteStudyMaterial(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _materialsCol.doc(id).delete();
  }

  // --- Assignment Submissions ---
  static Stream<List<AssignmentSubmissionModel>> watchSubmissions({
    String? assignmentId,
    String? studentId,
  }) {
    Query<Map<String, dynamic>> query = _submissionsCol;
    if (assignmentId != null && assignmentId.isNotEmpty) {
      query = query.where('assignmentId', isEqualTo: assignmentId);
    } else if (studentId != null && studentId.isNotEmpty) {
      query = query.where('studentId', isEqualTo: studentId);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AssignmentSubmissionModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => (b.submittedAt ?? DateTime.now())
          .compareTo(a.submittedAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> submitAssignment(AssignmentSubmissionModel sub) async {
    await FirebaseInitializer.ensureInitialized();
    final docId = '${sub.assignmentId}_${sub.studentId}';
    final docRef = _submissionsCol.doc(docId);
    final existing = await docRef.get();
    await docRef.set(sub.toMap(isNew: !existing.exists), SetOptions(merge: true));
  }

  static Future<void> gradeSubmission({
    required String submissionId,
    required double obtainedMarks,
    required String feedback,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    await _submissionsCol.doc(submissionId).update({
      'obtainedMarks': obtainedMarks,
      'teacherFeedback': feedback.trim(),
      'status': 'graded',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
