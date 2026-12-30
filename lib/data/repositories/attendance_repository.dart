import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class AttendanceRepository {
  AttendanceRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('attendance');

  static Stream<List<AttendanceRecordModel>> watchAttendanceByDate({
    required String dateKey,
    String? targetType,
    String? grade,
    String? section,
  }) {
    Query<Map<String, dynamic>> query =
        _col.where('dateKey', isEqualTo: dateKey);
    if (targetType != null && targetType != 'All') {
      query = query.where('targetType', isEqualTo: targetType);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AttendanceRecordModel.fromMap(d.data(), id: d.id))
          .where((r) {
        if (grade != null && grade != 'All' && r.grade != grade) return false;
        if (section != null && section != 'All' && r.section != section) {
          return false;
        }
        return true;
      }).toList();
      list.sort((a, b) => a.rollOrEmpId.compareTo(b.rollOrEmpId));
      return list;
    });
  }

  static Stream<List<AttendanceRecordModel>> watchTargetAttendance(
    String targetId, {
    String targetType = 'student',
  }) {
    return _col
        .where('targetId', isEqualTo: targetId)
        .where('targetType', isEqualTo: targetType)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => AttendanceRecordModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  static Stream<List<AttendanceRecordModel>> watchClassAttendanceHistory({
    required String grade,
    required String section,
  }) {
    return _col
        .where('classKey', isEqualTo: '$grade-$section')
        .where('targetType', isEqualTo: 'student')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => AttendanceRecordModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  static Stream<List<AttendanceRecordModel>> watchAllStudentAttendance() {
    return _col
        .where('targetType', isEqualTo: 'student')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => AttendanceRecordModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  static Future<void> saveBatchAttendance(
      List<AttendanceRecordModel> records) async {
    if (records.isEmpty) return;
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    for (final r in records) {
      final periodSuffix = r.periodNumber > 0 ? '_p${r.periodNumber}' : '';
      final docId = '${r.targetType}_${r.targetId}_${r.dateKey}$periodSuffix';
      final docRef = _col.doc(docId);
      final existing = await docRef.get();
      batch.set(
        docRef,
        r.toMap(isNew: !existing.exists),
        SetOptions(merge: true),
      );
    }
    await batch.commit();
    final first = records.first;
    await AuditLogRepository.log(
      action: 'SAVE_ATTENDANCE',
      module: 'Attendance',
      details:
          'Saved ${records.length} ${first.targetType} attendance records for ${first.dateKey}${first.classKey.isNotEmpty ? " (${first.classKey})" : ""}',
    );
  }
}
