import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/admin_record_model.dart';
import 'package:crawford_school_app/data/models/app_user.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class AdminRecordRepository {
  AdminRecordRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('admins');

  static Stream<List<AdminRecordModel>> watchAdmins() {
    return _col.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AdminRecordModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  /// Provisions a new active Admin account in Firebase Auth and Firestore (`users` + `admins`)
  /// WITHOUT signing out the currently logged-in Administrator.
  static Future<({String uid, String adminId})> createAdminAccount({
    required String name,
    required String email,
    required String password,
    required String phone,
    String adminId = '',
    String designation = 'School Administrator',
  }) async {
    await FirebaseInitializer.ensureInitialized();
    final emailLower = email.trim().toLowerCase();
    final codeUpper = adminId.trim().toUpperCase();

    final dupUserEmail =
        await _db.collection('users').where('email', isEqualTo: emailLower).limit(1).get();
    if (dupUserEmail.docs.isNotEmpty) {
      throw Exception('An account with email "$emailLower" already exists.');
    }
    final dupAdminEmail = await _col.where('email', isEqualTo: emailLower).limit(1).get();
    if (dupAdminEmail.docs.isNotEmpty) {
      throw Exception('An Admin account with email "$emailLower" already exists.');
    }
    if (codeUpper.isNotEmpty) {
      final dupId = await _col.where('adminId', isEqualTo: codeUpper).limit(1).get();
      if (dupId.docs.isNotEmpty) {
        throw Exception('Admin ID "$codeUpper" already exists.');
      }
    }

    String createdUid = await AuthService.createManagedUserAccount(
      name: name,
      email: emailLower,
      phone: phone,
      password: password,
      role: PortalRole.admin,
      officialId: codeUpper,
      designation: designation,
    );
    String resolvedAdminId = codeUpper;
    if (resolvedAdminId.isEmpty && createdUid.length >= 6) {
      resolvedAdminId = 'ADM-${createdUid.substring(0, 6).toUpperCase()}';
    }

    await AuditLogRepository.log(
      action: 'CREATE_ADMIN_ACCOUNT',
      module: 'Administration',
      details:
          'Created active Admin account $name ($emailLower) [${resolvedAdminId.isEmpty ? createdUid : resolvedAdminId}]',
    );
    return (uid: createdUid, adminId: resolvedAdminId);
  }

  static Future<String> createAdminInvite(AdminRecordModel record) async {
    await FirebaseInitializer.ensureInitialized();
    final codeUpper = record.adminId.trim().toUpperCase();
    final emailLower = record.email.trim().toLowerCase();

    final dupId = await _col.where('adminId', isEqualTo: codeUpper).get();
    if (dupId.docs.isNotEmpty) {
      throw Exception('Admin ID "$codeUpper" already exists.');
    }
    final dupEmail = await _col.where('email', isEqualTo: emailLower).get();
    if (dupEmail.docs.isNotEmpty) {
      throw Exception('An Admin record with "$emailLower" already exists.');
    }

    final docRef = _col.doc(codeUpper);
    await docRef.set(
      AdminRecordModel(
        id: docRef.id,
        adminId: codeUpper,
        name: record.name,
        email: emailLower,
        phone: record.phone,
        designation: record.designation,
        isSuperAdmin: record.isSuperAdmin,
        allowRegistration: true,
        registrationStatus: 'pending',
        isActive: record.isActive,
      ).toMap(isNew: true),
    );

    await AuditLogRepository.log(
      action: 'CREATE_ADMIN_INVITE',
      module: 'Administration',
      details:
          'Super Admin authorized new Admin record ${record.name} ($emailLower) [$codeUpper]',
    );
    return docRef.id;
  }

  static Future<void> toggleAdminStatus(
    AdminRecordModel record,
    bool active,
  ) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.update(_col.doc(record.id), {
      'isActive': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (record.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(record.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'isActive': active,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
  }

  static Stream<List<AppUser>> watchPendingApprovals() {
    return _db
        .collection('users')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => AppUser.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> approvePendingAccount(AppUser pending) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    final userRef = _db.collection('users').doc(pending.uid);

    if (pending.role == PortalRole.teacher) {
      final empId = 'TCH-${pending.uid.substring(0, 6).toUpperCase()}';
      final tRef = _db.collection('teachers').doc(pending.uid);
      batch.set(
        tRef,
        {
          'uid': pending.uid,
          'authUid': pending.uid,
          'employeeId': empId,
          'name': pending.name,
          'designation': 'Subject Teacher',
          'qualification': 'Pending Update',
          'subject': 'General',
          'assignedSubjects': <String>[],
          'assignedClasses': <String>[],
          'email': pending.email.toLowerCase(),
          'phone': pending.phone,
          'photoUrl': pending.photoUrl,
          'joiningDate': DateTime.now().toIso8601String().split('T').first,
          'salary': 0.0,
          'address': '',
          'employmentStatus': 'Active',
          'isActive': true,
          'registrationStatus': 'registered',
          'responsibilities': '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      batch.update(userRef, {
        'status': 'active',
        'isActive': true,
        'registrationStatus': 'registered',
        'teacherId': tRef.id,
        'linkedRecordId': tRef.id,
        'officialId': empId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else if (pending.role == PortalRole.principal) {
      final empId = 'PRI-${pending.uid.substring(0, 6).toUpperCase()}';
      final pRef = _db.collection('principals').doc(pending.uid);
      batch.set(
        pRef,
        {
          'uid': pending.uid,
          'authUid': pending.uid,
          'employeeId': empId,
          'name': pending.name,
          'email': pending.email.toLowerCase(),
          'phone': pending.phone,
          'designation': 'School Principal',
          'assignedRole': 'principal',
          'isActive': true,
          'registrationStatus': 'registered',
          'photoUrl': pending.photoUrl,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      batch.update(userRef, {
        'status': 'active',
        'isActive': true,
        'registrationStatus': 'registered',
        'principalId': pRef.id,
        'linkedRecordId': pRef.id,
        'officialId': empId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.update(userRef, {
        'status': 'active',
        'isActive': true,
        'registrationStatus': 'registered',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    await AuditLogRepository.log(
      action: 'APPROVE_USER_ACCOUNT',
      module: 'Approvals',
      details: 'Approved ${pending.role.shortLabel} account for ${pending.name} (${pending.email})',
    );
  }

  static Future<void> rejectPendingAccount(AppUser pending) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('users').doc(pending.uid).update({
      'status': 'inactive',
      'isActive': false,
      'registrationStatus': 'rejected',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await AuditLogRepository.log(
      action: 'REJECT_USER_ACCOUNT',
      module: 'Approvals',
      details: 'Rejected ${pending.role.shortLabel} request for ${pending.email}',
    );
  }

  static Stream<List<AppUser>> watchAllUsers() {
    return _db.collection('users').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AppUser.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> toggleUserAccountStatus(
    AppUser user,
    bool active,
  ) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('users').doc(user.uid).update({
      'isActive': active,
      'status': active ? 'active' : 'inactive',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await AuditLogRepository.log(
      action: active ? 'ACTIVATE_USER_ACCOUNT' : 'DEACTIVATE_USER_ACCOUNT',
      module: 'Account Management',
      details:
          '${active ? "Activated" : "Deactivated"} ${user.role.shortLabel} account for ${user.name} (${user.email})',
    );
  }
}
