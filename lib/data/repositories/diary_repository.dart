import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class DiaryRepository {
  DiaryRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('class_diary');

  static Stream<List<ClassDiaryModel>> watchDiary({
    String? classKey,
    String? teacherUid,
    String? subject,
    String? dateKey,
    bool publishedOnly = false,
  }) {
    Query<Map<String, dynamic>> query = _col;
    if (classKey != null && classKey.isNotEmpty && classKey != 'All') {
      query = query.where('classKey', isEqualTo: classKey);
    } else if (teacherUid != null && teacherUid.isNotEmpty) {
      query = query.where('teacherUid', isEqualTo: teacherUid);
    }
    if (publishedOnly) {
      query = query.where('isPublished', isEqualTo: true);
    }

    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => ClassDiaryModel.fromMap(d.data(), id: d.id))
          .where((entry) {
        if (subject != null &&
            subject.isNotEmpty &&
            subject != 'All' &&
            entry.subject.toLowerCase() != subject.toLowerCase()) {
          return false;
        }
        if (dateKey != null &&
            dateKey.isNotEmpty &&
            entry.dateKey != dateKey) {
          return false;
        }
        return true;
      }).toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  static Future<String> saveDiary(ClassDiaryModel entry) async {
    await FirebaseInitializer.ensureInitialized();
    if (entry.id.isNotEmpty) {
      await _col.doc(entry.id).update(entry.toMap(isNew: false));
      await AuditLogRepository.log(
        action: 'UPDATE_DIARY',
        module: 'Class Diary',
        details:
            'Updated diary for ${entry.effectiveClassKey} (${entry.subject}) on ${entry.dateKey}',
      );
      return entry.id;
    }
    final ref = await _col.add(entry.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_DIARY',
      module: 'Class Diary',
      details:
          'Published diary for ${entry.effectiveClassKey} (${entry.subject}) on ${entry.dateKey}',
    );
    return ref.id;
  }

  static Future<void> togglePublish(String id, bool publish) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(id).update({
      'isPublished': publish,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteDiary(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(id).delete();
    await AuditLogRepository.log(
      action: 'DELETE_DIARY',
      module: 'Class Diary',
      details: 'Deleted class diary entry $id',
    );
  }
}
