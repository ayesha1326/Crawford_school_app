import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/parent_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class ParentRepository {
  ParentRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('parents');

  static Stream<List<ParentModel>> watchParents() {
    return _col.snapshots().map((snap) {
      final list =
          snap.docs.map((d) => ParentModel.fromMap(d.data(), id: d.id)).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> _validateDuplicates(
    ParentModel parent, {
    String? excludeDocId,
  }) async {
    final normalized = parent.email.trim().toLowerCase();
    final q = await _col.where('email', isEqualTo: normalized).get();
    for (final d in q.docs) {
      if (d.id != excludeDocId) {
        throw Exception(
          'A parent record with email "$normalized" already exists.',
        );
      }
    }

    final codeUpper = parent.parentCode.trim().toUpperCase();
    if (codeUpper.isNotEmpty) {
      final cq = await _col.where('parentCode', isEqualTo: codeUpper).get();
      for (final d in cq.docs) {
        if (d.id != excludeDocId) {
          throw Exception('Duplicate Parent ID "$codeUpper" already exists.');
        }
      }
    }
  }

  static Future<List<String>> _resolveLinkedStudentIds(
      ParentModel parent) async {
    final ids = <String>{...parent.linkedStudentIds};
    final emailLower = parent.email.trim().toLowerCase();
    if (emailLower.isNotEmpty) {
      final matches = await _db
          .collection('students')
          .where('parentEmail', isEqualTo: emailLower)
          .get();
      for (final d in matches.docs) {
        if ((d.data()['status'] as String? ?? 'Active') == 'Active') {
          ids.add(d.id);
        }
      }
    }
    return ids.toList();
  }

  /// Creates an official Parent record (`registrationStatus: 'pending'`) OR
  /// optionally creates their Auth account immediately if `accountPassword` is provided.
  static Future<String> createParent({
    required ParentModel parent,
    String? accountPassword,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicates(parent);

    final docRef = _col.doc();
    final resolvedStudentIds = await _resolveLinkedStudentIds(parent);
    final generatedCode = parent.parentCode.trim().isNotEmpty
        ? parent.parentCode.trim().toUpperCase()
        : 'PAR-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    final batch = _db.batch();
    batch.set(
      docRef,
      parent
          .copyWith(
            uid: '',
            authUid: null,
            parentCode: generatedCode,
            linkedStudentIds: resolvedStudentIds,
            registrationStatus: 'pending',
          )
          .toMap(isNew: true),
    );

    for (final studentId in resolvedStudentIds) {
      final stRef = _db.collection('students').doc(studentId);
      final stSnap = await stRef.get();
      if (stSnap.exists) {
        final existingPrimary =
            (stSnap.data()?['parentId'] as String? ?? '').trim();
        batch.update(stRef, {
          if (existingPrimary.isEmpty) 'parentId': docRef.id,
          'parentIds': FieldValue.arrayUnion([docRef.id]),
          if (existingPrimary.isEmpty) 'parentName': parent.name.trim(),
          if (existingPrimary.isEmpty)
            'parentEmail': parent.email.trim().toLowerCase(),
          if (existingPrimary.isEmpty) 'parentPhone': parent.phone.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();

    if (accountPassword != null && accountPassword.isNotEmpty) {
      final uid = await AuthService.createManagedUserAccount(
        name: parent.name,
        email: parent.email,
        phone: parent.phone,
        password: accountPassword,
        role: PortalRole.parent,
        recordId: docRef.id,
        designation: '${parent.relationship} / Guardian',
        linkedStudentIds: resolvedStudentIds,
      );
      await docRef.update({
        'uid': uid,
        'authUid': uid,
        'registrationStatus': 'registered',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await AuditLogRepository.log(
      action: 'CREATE_PARENT',
      module: 'Parents',
      details:
          'Created parent record ${parent.name} (${parent.email}) linked to ${resolvedStudentIds.length} children',
    );
    return docRef.id;
  }

  static Future<void> updateParent(
    ParentModel parent, {
    List<String> previousStudentIds = const [],
  }) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicates(parent, excludeDocId: parent.id);

    final batch = _db.batch();
    batch.update(_col.doc(parent.id), parent.toMap(isNew: false));

    if (parent.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(parent.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'name': parent.name.trim(),
          'phone': parent.phone.trim(),
          'isActive': parent.isActive,
          'linkedRecordId': parent.id,
          'linkedStudentIds': parent.linkedStudentIds,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    for (final oldId in previousStudentIds) {
      if (!parent.linkedStudentIds.contains(oldId)) {
        final stRef = _db.collection('students').doc(oldId);
        final stSnap = await stRef.get();
        if (stSnap.exists) {
          final currentPrimary =
              (stSnap.data()?['parentId'] as String? ?? '').trim();
          batch.update(stRef, {
            'parentIds': FieldValue.arrayRemove([parent.id]),
            if (currentPrimary == parent.id) 'parentId': '',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    }

    for (final childId in parent.linkedStudentIds) {
      final stRef = _db.collection('students').doc(childId);
      final stSnap = await stRef.get();
      if (stSnap.exists) {
        final existingPrimary =
            (stSnap.data()?['parentId'] as String? ?? '').trim();
        batch.update(stRef, {
          'parentIds': FieldValue.arrayUnion([parent.id]),
          if (existingPrimary.isEmpty || existingPrimary == parent.id) ...{
            'parentId': parent.id,
            'parentName': parent.name.trim(),
            'parentEmail': parent.email.trim().toLowerCase(),
            'parentPhone': parent.phone.trim(),
          },
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();
    await AuditLogRepository.log(
      action: 'UPDATE_PARENT',
      module: 'Parents',
      details: 'Updated parent ${parent.name} (${parent.email})',
    );
  }

  static Future<void> toggleParentStatus(ParentModel parent, bool active) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.update(_col.doc(parent.id), {
      'isActive': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (parent.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(parent.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'isActive': active,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
    await AuditLogRepository.log(
      action: 'STATUS_PARENT',
      module: 'Parents',
      details: '${active ? "Activated" : "Deactivated"} parent ${parent.name}',
    );
  }

  static Future<void> deleteParent(ParentModel parent) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.delete(_col.doc(parent.id));
    if (parent.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(parent.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'isActive': false,
          'linkedStudentIds': <String>[],
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    for (final sid in parent.linkedStudentIds) {
      final stRef = _db.collection('students').doc(sid);
      final stSnap = await stRef.get();
      if (stSnap.exists) {
        final currentPrimary =
            (stSnap.data()?['parentId'] as String? ?? '').trim();
        batch.update(stRef, {
          'parentIds': FieldValue.arrayRemove([parent.id]),
          if (currentPrimary == parent.id) 'parentId': '',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
    await AuditLogRepository.log(
      action: 'DELETE_PARENT',
      module: 'Parents',
      details: 'Deleted parent ${parent.name} (${parent.email})',
    );
  }
}
