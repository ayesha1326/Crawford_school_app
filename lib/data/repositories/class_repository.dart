import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/class_model.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class ClassRepository {
  ClassRepository._();

  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseInitializer.firestore.collection('classes');

  static Stream<List<SchoolClass>> watchClasses() {
    return _col.snapshots().map((snap) {
      final list =
          snap.docs.map((d) => SchoolClass.fromMap(d.data(), id: d.id)).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> _validateDuplicateClass(
    SchoolClass schoolClass, {
    String? excludeDocId,
  }) async {
    final q = await _col
        .where('grade', isEqualTo: schoolClass.grade)
        .where('section', isEqualTo: schoolClass.section)
        .where('academicSession', isEqualTo: schoolClass.academicSession)
        .get();
    for (final doc in q.docs) {
      if (doc.id != excludeDocId) {
        throw Exception(
          'Class ${schoolClass.displayName} (${schoolClass.academicSession}) already exists.',
        );
      }
    }
  }

  static Future<String> createClass(SchoolClass schoolClass) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicateClass(schoolClass);
    final ref = await _col.add(schoolClass.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_CLASS',
      module: 'Classes',
      details: 'Created class ${schoolClass.displayName}',
    );
    return ref.id;
  }

  static Future<void> updateClass(SchoolClass schoolClass) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicateClass(schoolClass, excludeDocId: schoolClass.id);
    await _col.doc(schoolClass.id).update(schoolClass.toMap(isNew: false));
    await AuditLogRepository.log(
      action: 'UPDATE_CLASS',
      module: 'Classes',
      details: 'Updated class ${schoolClass.displayName}',
    );
  }

  static Future<void> deleteClass(SchoolClass schoolClass) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(schoolClass.id).delete();
    await AuditLogRepository.log(
      action: 'DELETE_CLASS',
      module: 'Classes',
      details: 'Deleted class ${schoolClass.displayName}',
    );
  }
}
