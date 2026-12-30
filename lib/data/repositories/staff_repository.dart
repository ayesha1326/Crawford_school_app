import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/staff_model.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class StaffRepository {
  StaffRepository._();

  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseInitializer.firestore.collection('staff');

  static Stream<List<StaffModel>> watchStaff() {
    return _col.snapshots().map((snap) {
      final list =
          snap.docs.map((d) => StaffModel.fromMap(d.data(), id: d.id)).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> _validateDuplicateEmployeeId(
    String employeeId, {
    String? excludeDocId,
  }) async {
    final upper = employeeId.trim().toUpperCase();
    final q = await _col.where('employeeId', isEqualTo: upper).get();
    for (final doc in q.docs) {
      if (doc.id != excludeDocId) {
        throw Exception('Duplicate Staff Employee ID "$upper" already exists.');
      }
    }
  }

  static Future<String> createStaff(StaffModel staff) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicateEmployeeId(staff.employeeId);
    final ref = await _col.add(staff.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_STAFF',
      module: 'Staff',
      details: 'Added staff ${staff.name} (${staff.employeeId})',
    );
    return ref.id;
  }

  static Future<void> updateStaff(StaffModel staff) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicateEmployeeId(staff.employeeId, excludeDocId: staff.id);
    await _col.doc(staff.id).update(staff.toMap(isNew: false));
    await AuditLogRepository.log(
      action: 'UPDATE_STAFF',
      module: 'Staff',
      details: 'Updated staff ${staff.name} (${staff.employeeId})',
    );
  }

  static Future<void> deleteStaff(StaffModel staff) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(staff.id).delete();
    await AuditLogRepository.log(
      action: 'DELETE_STAFF',
      module: 'Staff',
      details: 'Deleted staff ${staff.name} (${staff.employeeId})',
    );
  }
}
