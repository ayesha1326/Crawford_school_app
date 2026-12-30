import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/audit_log_model.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';

class AuditLogRepository {
  AuditLogRepository._();

  static CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseInitializer.firestore.collection('auditLogs');

  static Stream<List<AuditLogModel>> watchRecentLogs({int limit = 50}) {
    return _col.snapshots().map((s) {
      final list = s.docs
          .map((d) => AuditLogModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now()));
      return list.take(limit).toList();
    });
  }

  static Future<void> log({
    required String action,
    required String module,
    required String details,
  }) async {
    try {
      await FirebaseInitializer.ensureInitialized();
      final user = SessionController.instance.user;
      await _col.add({
        'action': action,
        'module': module,
        'details': details,
        'actorUid': user?.uid ?? '',
        'actorName': user?.name ?? 'System',
        'actorRole': user?.role.firestoreValue ?? 'system',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Never block primary business operation if audit write fails
    }
  }
}
