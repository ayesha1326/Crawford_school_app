import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/homework_model.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class HomeworkRepository {
  HomeworkRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('homework');

  static Stream<List<HomeworkModel>> watchHomework({
    String? grade,
    String? section,
    String? teacherUid,
    String? subject,
  }) {
    Query<Map<String, dynamic>> query = _col;
    if (teacherUid != null && teacherUid.isNotEmpty) {
      query = query.where('teacherUid', isEqualTo: teacherUid);
    } else if (grade != null && grade.isNotEmpty && grade != 'All') {
      if (section != null && section.isNotEmpty && section != 'All') {
        query = query.where('classKey', isEqualTo: '$grade-$section');
      } else {
        query = query.where('grade', isEqualTo: grade);
      }
    }

    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => HomeworkModel.fromMap(d.data(), id: d.id))
          .where((hw) {
        if (subject != null &&
            subject.isNotEmpty &&
            subject != 'All' &&
            hw.subject.toLowerCase() != subject.toLowerCase()) {
          return false;
        }
        return true;
      }).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<String> saveHomework(HomeworkModel hw) async {
    await FirebaseInitializer.ensureInitialized();
    if (hw.id.isNotEmpty) {
      await _col.doc(hw.id).update(hw.toMap(isNew: false));
      return hw.id;
    }
    final ref = await _col.add(hw.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_HOMEWORK',
      module: 'Homework',
      details: 'Assigned homework "${hw.title}" to ${hw.classKey}',
    );
    return ref.id;
  }

  static Future<void> deleteHomework(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(id).delete();
  }
}
