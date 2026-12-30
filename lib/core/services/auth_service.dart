import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:crawford_school_app/core/constants/admin_security_config.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/app_user.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';

/// Thrown when Firebase Auth succeeds (`createUserWithEmailAndPassword`)
/// but writing the Firestore `users/{uid}` profile fails, allowing safe retry
/// without creating a duplicate Firebase Auth account.
class ProfileSaveIncompleteException implements Exception {
  final String message;
  final String uid;
  final String email;
  final String name;
  final PortalRole role;

  const ProfileSaveIncompleteException({
    required this.message,
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
  });

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();

  static FirebaseAuth get _auth => FirebaseInitializer.auth;
  static FirebaseFirestore get _db => FirebaseInitializer.firestore;

  static User? get currentFirebaseUser =>
      FirebaseInitializer.isInitialized ? _auth.currentUser : null;

  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Loads the configurable Admin Registration security policy without depending
  /// on any previous Initial Admin account.
  static Future<AdminRegistrationPolicy> getAdminRegistrationPolicy() async {
    try {
      await FirebaseInitializer.ensureInitialized();
      final doc = await _db
          .collection('system_config')
          .doc('admin_registration')
          .get();
      if (!doc.exists || doc.data() == null) {
        return AdminRegistrationPolicy.defaults();
      }
      return AdminRegistrationPolicy.fromMap(doc.data()!);
    } catch (_) {
      return AdminRegistrationPolicy.defaults();
    }
  }

  /// Loads the authenticated user's profile and authoritative role from `/users/{uid}`.
  static Future<AppUser> fetchUserProfile(String uid) async {
    await FirebaseInitializer.ensureInitialized();
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      throw StateError(
        'Your Firestore user profile was not found. Please complete registration setup or contact School Administration.',
      );
    }
    return AppUser.fromMap(doc.data()!, id: doc.id);
  }

  /// Verifies any explicitly linked school record is active and matches `uid`.
  static Future<void> _verifyLinkedSchoolRecord(AppUser profile) async {
    if (profile.role == PortalRole.admin) return;
    final recordId = profile.linkedRecordId.trim();
    if (recordId.isEmpty) return;

    String collection;
    switch (profile.role) {
      case PortalRole.student:
        collection = 'students';
        break;
      case PortalRole.teacher:
        collection = 'teachers';
        break;
      case PortalRole.parent:
        collection = 'parents';
        break;
      case PortalRole.principal:
        collection = 'principals';
        break;
      case PortalRole.admin:
        collection = 'admins';
        break;
    }

    try {
      final candidate = await _db.collection(collection).doc(recordId).get();
      if (!candidate.exists) return;
      final data = candidate.data() ?? const <String, dynamic>{};
      final linkedUid =
          (data['authUid'] as String? ?? data['uid'] as String? ?? '').trim();
      if (linkedUid.isNotEmpty && linkedUid != profile.uid) {
        throw StateError(
          'Account security check failed: school record UID mismatch. Contact School Administration.',
        );
      }

      final explicitActive = data['isActive'] as bool? ?? true;
      final statusOk = profile.role == PortalRole.student
          ? (data['status'] as String? ?? 'Active') == 'Active'
          : profile.role == PortalRole.teacher
              ? (data['employmentStatus'] as String? ?? 'Active') != 'Inactive'
              : explicitActive;

      if (!explicitActive || !statusOk) {
        throw StateError(
          'Your school record is currently inactive. Please contact School Administration.',
        );
      }
    } on StateError {
      rethrow;
    } catch (_) {
      // Do not fail login if an optional record doc hasn't been assigned yet.
    }
  }

  /// Signs in with Firebase Auth, validates `/users/{uid}` status and role.
  static Future<AppUser> signIn({
    required String email,
    required String password,
    PortalRole? expectedRole,
  }) async {
    await FirebaseInitializer.ensureInitialized();

    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    final firebaseUser = cred.user;
    if (firebaseUser == null) {
      throw StateError('Authentication failed. Please try again.');
    }

    try {
      final profile = await fetchUserProfile(firebaseUser.uid);

      if (profile.isPendingApproval) {
        await _auth.signOut();
        throw StateError(
          'Your ${profile.role.shortLabel} account is pending Admin approval. Please wait for School Administration to approve your account.',
        );
      }

      if (!profile.isActive) {
        await _auth.signOut();
        throw StateError(
          'Your account is currently inactive. Please contact School Administration.',
        );
      }

      if (expectedRole != null && profile.role != expectedRole) {
        await _auth.signOut();
        throw StateError(
          'Access denied: This account is registered for ${profile.role.displayName}, not ${expectedRole.displayName}.',
        );
      }

      await _verifyLinkedSchoolRecord(profile);

      await _db.collection('users').doc(firebaseUser.uid).set({
        'lastLoginAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return profile;
    } catch (e) {
      if (_auth.currentUser != null && e is StateError) {
        await _auth.signOut();
      }
      rethrow;
    }
  }

  /// Validates an already-signed-in Firebase user during startup (`SplashScreen`).
  static Future<AppUser?> validatePersistedSession() async {
    await FirebaseInitializer.ensureInitialized();
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    try {
      await fbUser.reload();
      final profile = await fetchUserProfile(fbUser.uid);
      if (!profile.isActive || profile.isPendingApproval) {
        await _auth.signOut();
        return null;
      }
      await _verifyLinkedSchoolRecord(profile);
      return profile;
    } catch (_) {
      await _auth.signOut();
      return null;
    }
  }

  /// Registers an Admin account in both Firebase Authentication and Cloud Firestore
  /// (`users/{uid}` and `admins/{uid}`) protected by the configurable Admin
  /// Registration policy/access code — with zero dependency on any deleted Initial Admin.
  static Future<AppUser> registerAdmin({
    required String name,
    required String email,
    required String phone,
    required String password,
    String accessCode = '',
    String designation = 'School Administrator',
    bool retryExistingAuth = false,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    final trimmedCode = accessCode.trim();
    final effectiveDesignation = designation.trim().isEmpty
        ? 'School Administrator'
        : designation.trim();

    final policy = await getAdminRegistrationPolicy();
    if (!policy.enabled) {
      throw StateError(
        'An active School Administrator is already registered. Additional Admin accounts must be created inside the Admin Dashboard (Account Management -> Create Admin).',
      );
    }

    if (policy.requireAccessCode) {
      if (trimmedCode.isEmpty) {
        throw StateError('Admin Registration Access Code is required.');
      }
      if (!policy.useCustomSecret &&
          AdminSecurityConfig.hasBuildTimeAccessCode &&
          trimmedCode != AdminSecurityConfig.configuredRegistrationCode.trim()) {
        throw StateError(
          'Invalid Admin Registration Access Code. Check the configured ADMIN_REGISTRATION_CODE value.',
        );
      }
    }

    User? authUser;
    var createdFreshAuth = false;
    if (retryExistingAuth &&
        _auth.currentUser != null &&
        (_auth.currentUser!.email ?? '').trim().toLowerCase() ==
            normalizedEmail) {
      authUser = _auth.currentUser;
    } else {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      authUser = cred.user;
      createdFreshAuth = true;
    }

    if (authUser == null) {
      throw StateError('Failed to create Firebase Authentication account.');
    }

    try {
      final uid = authUser.uid;
      final adminCode = 'ADM-${uid.substring(0, 6).toUpperCase()}';
      final adminRef = _db.collection('admins').doc(uid);
      final userRef = _db.collection('users').doc(uid);

      final profile = AppUser(
        uid: uid,
        name: trimmedName,
        email: normalizedEmail,
        phone: trimmedPhone,
        role: PortalRole.admin,
        status: 'active',
        isActive: true,
        isSuperAdmin: true,
        linkedRecordId: uid,
        officialId: adminCode,
        registrationStatus: 'registered',
        designation: effectiveDesignation,
      );

      Future<void> commitAdminDocs({required bool forceOwnPrimaryUid}) async {
        final batch = _db.batch();
        final regConfigRef =
            _db.collection('system_config').doc('admin_registration');
        final effectivePrimaryUid =
            (forceOwnPrimaryUid || policy.primaryAdminUid.isEmpty)
                ? uid
                : policy.primaryAdminUid;
        batch.set(adminRef, {
          'uid': uid,
          'authUid': uid,
          'adminId': adminCode,
          'employeeId': adminCode,
          'name': trimmedName,
          'email': normalizedEmail,
          'phone': trimmedPhone,
          'designation': effectiveDesignation,
          'role': 'admin',
          'isSuperAdmin': true,
          'allowRegistration': true,
          'status': 'active',
          'isActive': true,
          'registrationStatus': 'registered',
          if (policy.useCustomSecret && trimmedCode.isNotEmpty)
            'verificationCode': trimmedCode,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        batch.set(userRef, profile.toMap(isNew: true));
        batch.set(
          regConfigRef,
          {
            'enabled': false,
            'requireAccessCode':
                policy.useCustomSecret && policy.requireAccessCode,
            'useCustomSecret': policy.useCustomSecret,
            'primaryAdminUid': effectivePrimaryUid,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
        await batch.commit();
      }

      try {
        await commitAdminDocs(forceOwnPrimaryUid: false);
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied' && policy.primaryAdminUid.isNotEmpty) {
          await commitAdminDocs(forceOwnPrimaryUid: true);
        } else {
          rethrow;
        }
      }

      if (policy.useCustomSecret && trimmedCode.isNotEmpty) {
        await adminRef
            .update({'verificationCode': FieldValue.delete()})
            .catchError((_) {});
      }

      try {
        await authUser.updateDisplayName(trimmedName);
        if (!authUser.emailVerified) {
          await authUser.sendEmailVerification();
        }
      } catch (_) {}

      return profile;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' &&
          createdFreshAuth &&
          policy.useCustomSecret) {
        await authUser.delete().catchError((_) {});
        throw StateError(
          'Admin registration rejected by security rules. Verify your Admin Access Code and ensure Firestore rules are up to date.',
        );
      }
      throw ProfileSaveIncompleteException(
        message:
            'Firebase Authentication created your account ($normalizedEmail), but saving your Admin profile in Firestore failed (${e.code}): ${e.message ?? e.toString()}. Click "Retry Save Profile" below after verifying rules/network.',
        uid: authUser.uid,
        email: normalizedEmail,
        name: trimmedName,
        role: PortalRole.admin,
      );
    } catch (e) {
      throw ProfileSaveIncompleteException(
        message:
            'Firebase Authentication created your account ($normalizedEmail), but saving your Admin profile in Firestore failed: $e. Use "Retry Save Profile" below without registering again.',
        uid: authUser.uid,
        email: normalizedEmail,
        name: trimmedName,
        role: PortalRole.admin,
      );
    }
  }

  /// Real Firebase Email & Password registration for Student, Parent, Teacher, and Principal.
  /// Never requires a pre-existing official school record just to create an account:
  /// - If Admin already pre-created a matching record by email, links it immediately.
  /// - Students & Parents activate immediately and open their portals.
  /// - Self-registered Teachers & Principals without a pre-created Admin record are saved
  ///   as `status: 'pending', isActive: false` until approved by Admin.
  /// Handles Auth-success + Firestore-failure cleanly via `ProfileSaveIncompleteException`.
  static Future<AppUser> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
    required PortalRole role,
    bool retryExistingAuth = false,
  }) async {
    if (role == PortalRole.admin) {
      throw StateError(
        'Use Admin Registration on the Admin Portal to register an Administrator account.',
      );
    }

    await FirebaseInitializer.ensureInitialized();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();

    User? authUser;
    if (retryExistingAuth &&
        _auth.currentUser != null &&
        (_auth.currentUser!.email ?? '').trim().toLowerCase() ==
            normalizedEmail) {
      authUser = _auth.currentUser;
    } else {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      authUser = cred.user;
    }

    if (authUser == null) {
      throw StateError('Failed to create Firebase Authentication account.');
    }

    try {
      final profile = await _saveOrLinkRoleProfile(
        authUser: authUser,
        name: trimmedName,
        normalizedEmail: normalizedEmail,
        role: role,
      );

      try {
        await authUser.updateDisplayName(profile.name);
        if (!authUser.emailVerified) {
          await authUser.sendEmailVerification();
        }
      } catch (_) {}

      return profile;
    } catch (e) {
      throw ProfileSaveIncompleteException(
        message:
            'Your Firebase Authentication account was created ($normalizedEmail), but saving your Firestore profile failed: $e. Click "Retry Save Profile" without creating a new account.',
        uid: authUser.uid,
        email: normalizedEmail,
        name: trimmedName,
        role: role,
      );
    }
  }

  static Future<AppUser> _saveOrLinkRoleProfile({
    required User authUser,
    required String name,
    required String normalizedEmail,
    required PortalRole role,
  }) async {
    final uid = authUser.uid;
    final userRef = _db.collection('users').doc(uid);

    final String collection;
    final String emailField;
    switch (role) {
      case PortalRole.student:
        collection = 'students';
        emailField = 'studentEmail';
        break;
      case PortalRole.teacher:
        collection = 'teachers';
        emailField = 'email';
        break;
      case PortalRole.parent:
        collection = 'parents';
        emailField = 'email';
        break;
      case PortalRole.principal:
        collection = 'principals';
        emailField = 'email';
        break;
      case PortalRole.admin:
        throw StateError('Invalid role.');
    }

    // Check if an unclaimed Admin pre-created official record matches this email.
    DocumentSnapshot<Map<String, dynamic>>? matchedPreRecord;
    try {
      final q = await _db
          .collection(collection)
          .where(emailField, isEqualTo: normalizedEmail)
          .limit(1)
          .get();
      if (q.docs.isNotEmpty) {
        final d = q.docs.first;
        final data = d.data();
        final existingUid =
            (data['authUid'] as String? ?? data['uid'] as String? ?? '').trim();
        final regStatus =
            (data['registrationStatus'] as String? ?? '').trim().toLowerCase();
        final isRecActive = (data['isActive'] as bool? ?? true) &&
            (role != PortalRole.student ||
                (data['status'] as String? ?? 'Active') == 'Active') &&
            (role != PortalRole.teacher ||
                (data['employmentStatus'] as String? ?? 'Active') !=
                    'Inactive');
        if (existingUid.isEmpty &&
            regStatus != 'registered' &&
            isRecActive) {
          matchedPreRecord = d;
        }
      }
    } catch (_) {
      // Fall back to standard self-registered user profile if no pre-record match.
    }

    if (matchedPreRecord != null) {
      final preDoc = matchedPreRecord;
      final data = preDoc.data() ?? const <String, dynamic>{};
      final officialName =
          (data['name'] as String? ?? '').trim().isNotEmpty
              ? (data['name'] as String).trim()
              : name;
      final officialId = (data['studentCode'] as String? ??
              data['admissionNumber'] as String? ??
              data['employeeId'] as String? ??
              data['parentCode'] as String? ??
              preDoc.id)
          .trim()
          .toUpperCase();
      final linkedChildren = role == PortalRole.parent
          ? List<String>.from(data['linkedStudentIds'] ?? const [])
          : const <String>[];

      final profile = AppUser(
        uid: uid,
        name: officialName,
        email: normalizedEmail,
        phone:
            (data['phone'] as String? ?? data['parentPhone'] as String? ?? '')
                .trim(),
        role: role,
        status: 'active',
        isActive: true,
        linkedRecordId: preDoc.id,
        officialId: officialId,
        registrationStatus: 'registered',
        linkedStudentIds: linkedChildren,
        studentId: role == PortalRole.student ? preDoc.id : null,
        teacherId: role == PortalRole.teacher ? preDoc.id : null,
        principalId: role == PortalRole.principal ? preDoc.id : null,
        designation: (data['designation'] as String? ?? role.shortLabel).trim(),
      );

      await _db.runTransaction((tx) async {
        tx.update(preDoc.reference, {
          'uid': uid,
          'authUid': uid,
          'registrationStatus': 'registered',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(userRef, profile.toMap(isNew: true));
      });
      return profile;
    }

    // No Admin pre-created record matched:
    // - Student & Parent activate immediately with starter Firestore record.
    // - Teacher & Principal require Admin approval (saved with status: 'pending', isActive: false).
    if (role == PortalRole.student) {
      final generatedCode = 'STU-${uid.substring(0, 6).toUpperCase()}';
      final profile = AppUser(
        uid: uid,
        name: name,
        email: normalizedEmail,
        role: PortalRole.student,
        status: 'active',
        isActive: true,
        linkedRecordId: uid,
        officialId: generatedCode,
        registrationStatus: 'registered',
        studentId: uid,
        designation: 'Student Account',
      );
      final studentRef = _db.collection('students').doc(uid);
      final batch = _db.batch();
      batch.set(userRef, profile.toMap(isNew: true));
      batch.set(studentRef, {
        'uid': uid,
        'authUid': uid,
        'name': name,
        'studentCode': generatedCode,
        'admissionNumber': generatedCode,
        'rollNumber': 'Pending',
        'grade': 'Unassigned',
        'section': 'A',
        'classId': 'Unassigned',
        'sectionId': 'A',
        'classKey': 'Unassigned-A',
        'academicSession': '2026-2027',
        'studentEmail': normalizedEmail,
        'parentId': '',
        'parentIds': <String>[],
        'parentName': '',
        'parentEmail': '',
        'parentPhone': '',
        'address': '',
        'emergencyContact': '',
        'status': 'Active',
        'isActive': true,
        'registrationStatus': 'registered',
        'monthlyFee': 0.0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return profile;
    }

    if (role == PortalRole.parent) {
      final generatedCode = 'PAR-${uid.substring(0, 6).toUpperCase()}';
      final profile = AppUser(
        uid: uid,
        name: name,
        email: normalizedEmail,
        role: PortalRole.parent,
        status: 'active',
        isActive: true,
        linkedRecordId: uid,
        officialId: generatedCode,
        registrationStatus: 'registered',
        linkedStudentIds: const [],
        designation: 'Parent / Guardian',
      );
      final parentRef = _db.collection('parents').doc(uid);
      final batch = _db.batch();
      batch.set(userRef, profile.toMap(isNew: true));
      batch.set(parentRef, {
        'uid': uid,
        'authUid': uid,
        'parentCode': generatedCode,
        'name': name,
        'email': normalizedEmail,
        'phone': '',
        'cnic': '',
        'address': '',
        'relationship': 'Parent / Guardian',
        'linkedStudentIds': <String>[],
        'registrationStatus': 'registered',
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return profile;
    }

    // Teacher or Principal without pre-created official record -> pending Admin approval.
    final pendingProfile = AppUser(
      uid: uid,
      name: name,
      email: normalizedEmail,
      role: role,
      status: 'pending',
      isActive: false,
      registrationStatus: 'pending_approval',
      designation: role.shortLabel,
    );
    await userRef.set(pendingProfile.toMap(isNew: true));
    await _auth.signOut();
    return pendingProfile;
  }

  static Future<FirebaseAuth> _getSecondaryAuth() async {
    final defaultApp = await FirebaseInitializer.ensureInitialized();
    const secondaryAppName = 'CrawfordAccountProvisioner';
    FirebaseApp secondaryApp;
    try {
      secondaryApp = Firebase.app(secondaryAppName);
    } catch (_) {
      secondaryApp = await Firebase.initializeApp(
        name: secondaryAppName,
        options: defaultApp.options,
      );
    }
    return FirebaseAuth.instanceFor(app: secondaryApp);
  }

  /// Creates a Firebase Auth account for an Admin-created school record WITHOUT signing
  /// out the currently logged-in Admin via an isolated secondary FirebaseApp instance.
  static Future<String> createManagedUserAccount({
    required String name,
    required String email,
    required String phone,
    required String password,
    required PortalRole role,
    String username = '',
    String? recordId,
    String officialId = '',
    String designation = '',
    List<String> linkedStudentIds = const [],
    String? studentId,
    String? teacherId,
    String? principalId,
  }) async {
    if (role != PortalRole.teacher &&
        role != PortalRole.parent &&
        role != PortalRole.student &&
        role != PortalRole.principal &&
        role != PortalRole.admin) {
      throw ArgumentError(
        'Account provisioning is not supported for this role.',
      );
    }

    await FirebaseInitializer.ensureInitialized();
    final currentAdmin = _auth.currentUser;
    if (role == PortalRole.admin && currentAdmin == null) {
      throw StateError('An active Administrator session is required to create Admin accounts.');
    }

    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    final resolvedRecordId = recordId ?? studentId ?? teacherId ?? principalId;

    final secondaryAuth = await _getSecondaryAuth();
    try {
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final newUserAuth = cred.user!;
      final newUid = newUserAuth.uid;
      try {
        await newUserAuth.updateDisplayName(trimmedName);
      } catch (_) {}

      final isAdminRole = role == PortalRole.admin;
      final effectiveOfficialId = officialId.trim().isNotEmpty
          ? officialId.trim().toUpperCase()
          : (isAdminRole
              ? 'ADM-${newUid.substring(0, 6).toUpperCase()}'
              : '');
      final effectiveDesignation = designation.trim().isNotEmpty
          ? designation.trim()
          : (isAdminRole ? 'School Administrator' : '');

      final newUser = AppUser(
        uid: newUid,
        name: trimmedName,
        email: normalizedEmail,
        username: username.trim().toUpperCase(),
        phone: trimmedPhone,
        role: role,
        status: 'active',
        isActive: true,
        isSuperAdmin: isAdminRole,
        linkedRecordId: isAdminRole ? newUid : (resolvedRecordId ?? ''),
        officialId: effectiveOfficialId,
        registrationStatus: 'registered',
        linkedStudentIds: linkedStudentIds,
        studentId: studentId,
        teacherId: teacherId,
        principalId: principalId,
        designation: effectiveDesignation,
      );

      try {
        if (isAdminRole) {
          final batch = _db.batch();
          batch.set(_db.collection('users').doc(newUid), newUser.toMap(isNew: true));
          batch.set(_db.collection('admins').doc(newUid), {
            'uid': newUid,
            'authUid': newUid,
            'adminId': effectiveOfficialId,
            'employeeId': effectiveOfficialId,
            'name': trimmedName,
            'email': normalizedEmail,
            'phone': trimmedPhone,
            'designation': effectiveDesignation,
            'role': 'admin',
            'isSuperAdmin': true,
            'allowRegistration': true,
            'status': 'active',
            'isActive': true,
            'registrationStatus': 'registered',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          await batch.commit();
        } else {
          await _db
              .collection('users')
              .doc(newUid)
              .set(newUser.toMap(isNew: true));
        }
      } catch (e) {
        await newUserAuth.delete().catchError((_) {});
        rethrow;
      }

      return newUid;
    } finally {
      await secondaryAuth.signOut();
    }
  }

  static Future<void> sendVerificationEmail() async {
    await FirebaseInitializer.ensureInitialized();
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in user found.');
    }
    await user.sendEmailVerification();
  }

  static Future<void> reloadCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.reload();
    }
  }

  static Future<void> sendPasswordResetEmail(String email) async {
    await FirebaseInitializer.ensureInitialized();
    await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
  }

  /// Securely updates the currently authenticated user's Firebase Auth password
  /// after re-authenticating with their current password.
  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw StateError('No signed-in user session found.');
    }
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }

  static Future<void> signOut() async {
    if (FirebaseInitializer.isInitialized) {
      await _auth.signOut();
    }
  }
}
