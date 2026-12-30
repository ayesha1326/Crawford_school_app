import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/principal_model.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class PrincipalRepository {
  PrincipalRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('principals');

  static Stream<List<PrincipalModel>> watchPrincipals() {
    return _col.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => PrincipalModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> _validateDuplicates(
    PrincipalModel principal, {
    String? excludeDocId,
  }) async {
    final empUpper = principal.employeeId.trim().toUpperCase();
    final empQ = await _col.where('employeeId', isEqualTo: empUpper).get();
    for (final doc in empQ.docs) {
      if (doc.id != excludeDocId) {
        throw Exception('Duplicate Employee ID "$empUpper" already exists.');
      }
    }

    final emailLower = principal.email.trim().toLowerCase();
    final emailQ = await _col.where('email', isEqualTo: emailLower).get();
    for (final doc in emailQ.docs) {
      if (doc.id != excludeDocId) {
        throw Exception(
          'A principal record with email "$emailLower" already exists.',
        );
      }
    }
  }

  static Future<String> createPrincipal({
    required PrincipalModel principal,
    String? accountPassword,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicates(principal);
    final docRef = _col.doc();

    String uid = principal.uid;
    await docRef.set(principal.copyWith(uid: uid, authUid: null).toMap(isNew: true));

    if (accountPassword != null && accountPassword.isNotEmpty) {
      uid = await AuthService.createManagedUserAccount(
        name: principal.name,
        email: principal.email,
        phone: principal.phone,
        password: accountPassword,
        role: PortalRole.principal,
        recordId: docRef.id,
        designation: principal.designation,
        principalId: docRef.id,
      );
      await docRef.update({
        'uid': uid,
        'authUid': uid,
        'registrationStatus': 'registered',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await AuditLogRepository.log(
      action: 'CREATE_PRINCIPAL',
      module: 'Principals',
      details:
          'Created official principal record ${principal.name} (${principal.employeeId})',
    );
    return docRef.id;
  }

  static Future<void> updatePrincipal(PrincipalModel principal) async {
    await FirebaseInitializer.ensureInitialized();
    if (principal.id.isEmpty) {
      throw Exception('Cannot update principal without document ID.');
    }
    await _validateDuplicates(principal, excludeDocId: principal.id);

    final batch = _db.batch();
    batch.update(_col.doc(principal.id), principal.toMap(isNew: false));
    if (principal.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(principal.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'name': principal.name.trim(),
          'phone': principal.phone.trim(),
          'designation': principal.designation.trim(),
          'isActive': principal.isActive,
          'principalId': principal.id,
          'linkedRecordId': principal.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
    await AuditLogRepository.log(
      action: 'UPDATE_PRINCIPAL',
      module: 'Principals',
      details: 'Updated principal ${principal.name} (${principal.employeeId})',
    );
  }

  static Future<void> togglePrincipalStatus(
    PrincipalModel principal,
    bool active,
  ) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.update(_col.doc(principal.id), {
      'isActive': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (principal.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(principal.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'isActive': active,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
  }

  static Future<void> deletePrincipal(PrincipalModel principal) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.delete(_col.doc(principal.id));
    if (principal.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(principal.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'isActive': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
    await AuditLogRepository.log(
      action: 'DELETE_PRINCIPAL',
      module: 'Principals',
      details: 'Removed principal ${principal.name} (${principal.employeeId})',
    );
  }
}
