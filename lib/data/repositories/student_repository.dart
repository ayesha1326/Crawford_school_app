import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/core/utils/password_generator.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class StudentRepository {
  StudentRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('students');

  static Stream<List<Student>> streamStudents({
    String? grade,
    String? section,
    String? status,
  }) {
    return _col.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => Student.fromMap(d.data(), id: d.id))
          .where((s) {
        if (grade != null && grade != 'All' && s.grade != grade) return false;
        if (section != null && section != 'All' && s.section != section) {
          return false;
        }
        if (status != null && status != 'All' && s.status != status) {
          return false;
        }
        return true;
      }).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Stream<List<Student>> watchStudents({
    String? grade,
    String? section,
    String? status,
  }) =>
      streamStudents(grade: grade, section: section, status: status);

  static Future<List<Student>> getStudents({
    String? grade,
    String? section,
    String? status,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    final snap = await _col.get();
    final list = snap.docs
        .map((d) => Student.fromMap(d.data(), id: d.id))
        .where((s) {
      if (grade != null && grade != 'All' && s.grade != grade) return false;
      if (section != null && section != 'All' && s.section != section) {
        return false;
      }
      if (status != null && status != 'All' && s.status != status) {
        return false;
      }
      return true;
    }).toList();
    list.sort((a, b) =>
        (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
    return list;
  }

  static Future<Student> getStudentById(String id) async {
    await FirebaseInitializer.ensureInitialized();
    if (id.trim().isEmpty) {
      throw StateError('Student document ID cannot be empty.');
    }
    final doc = await _col.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
        message: 'Student record no longer exists in Firestore.',
      );
    }
    return Student.fromMap(doc.data()!, id: doc.id);
  }

  static Future<List<Student>> searchStudents(String query) async {
    final q = query.trim().toLowerCase();
    final all = await getStudents();
    if (q.isEmpty) return all;
    return all
        .where((s) =>
            s.name.toLowerCase().contains(q) ||
            s.effectiveStudentCode.toLowerCase().contains(q) ||
            s.admissionNumber.toLowerCase().contains(q) ||
            s.rollNumber.toLowerCase().contains(q) ||
            s.studentEmail.toLowerCase().contains(q) ||
            s.parentName.toLowerCase().contains(q))
        .toList();
  }

  static Stream<List<Student>> watchStudentsForClassKeys(
      List<String> classKeys) {
    if (classKeys.isEmpty) {
      return Stream.value(const []);
    }
    if (classKeys.contains('All Grades')) {
      return watchStudents(status: 'Active');
    }
    return _col
        .where('classKey', whereIn: classKeys.take(30).toList())
        .snapshots()
        .map((snap) {
      final list =
          snap.docs.map((d) => Student.fromMap(d.data(), id: d.id)).toList();
      list.sort((a, b) => a.rollNumber.compareTo(b.rollNumber));
      return list;
    });
  }

  static Future<void> _validateDuplicates(
    Student student, {
    String? excludeDocId,
  }) async {
    final admUpper = student.admissionNumber.trim().toUpperCase();
    final admQuery =
        await _col.where('admissionNumber', isEqualTo: admUpper).get();
    for (final doc in admQuery.docs) {
      if (doc.id != excludeDocId) {
        throw Exception(
          'Duplicate Admission Number "$admUpper" already exists.',
        );
      }
    }

    final normalizedUsername =
        AccountCredentialGenerator.normalizeUsername(student.username);
    if (normalizedUsername.isNotEmpty) {
      final unameQuery =
          await _col.where('username', isEqualTo: normalizedUsername).get();
      for (final doc in unameQuery.docs) {
        if (doc.id != excludeDocId) {
          throw Exception(
            'School username "$normalizedUsername" is already assigned to another student.',
          );
        }
      }
      final lookupSnap = await _db
          .collection('student_usernames')
          .doc(normalizedUsername)
          .get();
      if (lookupSnap.exists) {
        final mappedStudentId =
            (lookupSnap.data()?['studentId'] as String? ?? '').trim();
        if (mappedStudentId.isNotEmpty && mappedStudentId != excludeDocId) {
          throw Exception(
            'School username "$normalizedUsername" is already reserved.',
          );
        }
      }
    }

    final codeUpper = student.effectiveStudentCode;
    if (codeUpper.isNotEmpty) {
      final codeQuery =
          await _col.where('studentCode', isEqualTo: codeUpper).get();
      for (final doc in codeQuery.docs) {
        if (doc.id != excludeDocId) {
          throw Exception(
            'Duplicate Student ID "$codeUpper" already exists.',
          );
        }
      }
    }

    final emailLower = student.studentEmail.trim().toLowerCase();
    if (emailLower.isNotEmpty) {
      final emailQuery =
          await _col.where('studentEmail', isEqualTo: emailLower).get();
      for (final doc in emailQuery.docs) {
        if (doc.id != excludeDocId) {
          throw Exception(
            'A student record with email "$emailLower" already exists.',
          );
        }
      }
    }

    final rollQuery = await _col
        .where('grade', isEqualTo: student.grade)
        .where('section', isEqualTo: student.section)
        .where('rollNumber', isEqualTo: student.rollNumber.trim())
        .where('academicSession', isEqualTo: student.academicSession.trim())
        .get();
    for (final doc in rollQuery.docs) {
      if (doc.id != excludeDocId) {
        throw Exception(
          'Roll No. ${student.rollNumber} is already assigned in ${student.grade}-${student.section} (${student.academicSession}).',
        );
      }
    }
  }

  static Future<List<String>> _resolveParentIds(Student student) async {
    final ids = <String>{
      if (student.parentId.trim().isNotEmpty) student.parentId.trim(),
      ...student.parentIds.where((e) => e.trim().isNotEmpty),
    };
    final parentEmailLower = student.parentEmail.trim().toLowerCase();
    if (parentEmailLower.isNotEmpty) {
      final q = await _db
          .collection('parents')
          .where('email', isEqualTo: parentEmailLower)
          .limit(2)
          .get();
      for (final d in q.docs) {
        ids.add(d.id);
      }
    }
    return ids.toList();
  }

  static Future<String> _resolveClassId(String grade, String section) async {
    final classKey = '$grade-$section';
    final snap = await _db
        .collection('classes')
        .where('classKey', isEqualTo: classKey)
        .limit(1)
        .get();
    if (snap.docs.isNotEmpty) {
      return snap.docs.first.id;
    }
    return classKey;
  }

  /// Generates a unique school username (e.g. `CGS-5-12`, falling back to `CGS-5B-12`
  /// if another section already owns `CGS-5-12`).
  static Future<String> generateUniqueStudentUsername({
    required String grade,
    required String rollNumber,
    required String section,
    String? excludeDocId,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    final primary = AccountCredentialGenerator.buildStudentSchoolUsername(
      grade: grade,
      rollNumber: rollNumber,
    );
    if (primary.isEmpty) {
      throw Exception('Roll number is required to generate a school username.');
    }
    final candidates = <String>[
      primary,
      AccountCredentialGenerator.buildStudentSchoolUsername(
        grade: grade,
        rollNumber: rollNumber,
        section: section,
      ),
    ];

    for (final candidate in candidates) {
      if (candidate.isEmpty) continue;
      final q = await _col.where('username', isEqualTo: candidate).get();
      final conflictStudent = q.docs.any((d) => d.id != excludeDocId);
      if (conflictStudent) continue;

      final lookup =
          await _db.collection('student_usernames').doc(candidate).get();
      if (lookup.exists) {
        final mappedId = (lookup.data()?['studentId'] as String? ?? '').trim();
        if (mappedId.isNotEmpty && mappedId != excludeDocId) continue;
      }
      return candidate;
    }

    throw Exception(
      'Unable to allocate a unique school username for $grade-$section Roll $rollNumber.',
    );
  }

  /// Creates an official student school record in `students` ONLY.
  /// Does NOT automatically create a Firebase Auth user account.
  static Future<String> addStudent(Student student) async {
    await FirebaseInitializer.ensureInitialized();
    final resolvedUsername = student.username.trim().isNotEmpty
        ? AccountCredentialGenerator.normalizeUsername(student.username)
        : await generateUniqueStudentUsername(
            grade: student.grade,
            rollNumber: student.rollNumber,
            section: student.section,
          );
    final normalizedStudent = student.copyWith(username: resolvedUsername);
    await _validateDuplicates(normalizedStudent);

    final docRef = _col.doc();
    final resolvedParentIds = await _resolveParentIds(normalizedStudent);
    final resolvedClassId =
        await _resolveClassId(normalizedStudent.grade, normalizedStudent.section);
    final primaryParentId = normalizedStudent.parentId.isNotEmpty
        ? normalizedStudent.parentId
        : (resolvedParentIds.isNotEmpty ? resolvedParentIds.first : '');

    final batch = _db.batch();
    final actorUid = SessionController.instance.user?.uid ?? '';
    final payload = normalizedStudent
        .copyWith(
          uid: '',
          authUid: null,
          classId: resolvedClassId,
          sectionId: normalizedStudent.section,
          parentId: primaryParentId,
          parentIds: resolvedParentIds,
          registrationStatus: 'pending',
          createdBy: actorUid,
        )
        .toMap(isNew: true);
    batch.set(docRef, payload);
    if (resolvedUsername.isNotEmpty) {
      batch.set(_db.collection('student_usernames').doc(resolvedUsername), {
        'username': resolvedUsername,
        'uid': '',
        'studentId': docRef.id,
        'grade': normalizedStudent.grade,
        'section': normalizedStudent.section,
        'rollNumber': normalizedStudent.rollNumber,
        'academicSession': normalizedStudent.academicSession,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    for (final pid in resolvedParentIds) {
      final parentRef = _db.collection('parents').doc(pid);
      final parentSnap = await parentRef.get();
      if (parentSnap.exists) {
        batch.update(parentRef, {
          'linkedStudentIds': FieldValue.arrayUnion([docRef.id]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        final parentUid = (parentSnap.data()?['authUid'] as String? ??
                parentSnap.data()?['uid'] as String? ??
                '')
            .trim();
        if (parentUid.isNotEmpty) {
          final userRef = _db.collection('users').doc(parentUid);
          if ((await userRef.get()).exists) {
            batch.update(userRef, {
              'linkedStudentIds': FieldValue.arrayUnion([docRef.id]),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    }

    await batch.commit();

    await AuditLogRepository.log(
      action: 'CREATE_STUDENT',
      module: 'Students',
      details:
          'Added student ${student.name} (${student.effectiveStudentCode}) in ${student.classDisplay}',
    );
    return docRef.id;
  }

  static Future<String> createStudent(Student student) => addStudent(student);

  /// Creates a student record and optionally provisions their Firebase Auth
  /// login account using an isolated secondary FirebaseApp session so Admin stays logged in.
  static Future<({String studentId, String uid, String username})>
      createStudentWithAccount({
    required Student student,
    String? accountPassword,
  }) async {
    final resolvedUsername = student.username.trim().isNotEmpty
        ? AccountCredentialGenerator.normalizeUsername(student.username)
        : await generateUniqueStudentUsername(
            grade: student.grade,
            rollNumber: student.rollNumber,
            section: student.section,
          );
    final normalizedStudent = student.copyWith(username: resolvedUsername);
    final studentId = await addStudent(normalizedStudent);
    String uid = '';
    if (accountPassword != null && accountPassword.isNotEmpty) {
      if (normalizedStudent.studentEmail.trim().isEmpty) {
        throw Exception(
          'Student real email address is required for Firebase login and password recovery.',
        );
      }
      final provisioned = await provisionStudentLogin(
        student: normalizedStudent.copyWith(id: studentId),
        password: accountPassword,
      );
      uid = provisioned.uid;
      return (
        studentId: studentId,
        uid: uid,
        username: provisioned.username,
      );
    }
    return (studentId: studentId, uid: uid, username: resolvedUsername);
  }

  /// Provisions a Firebase Auth login for an existing Student record using their
  /// real registered email without signing out the currently logged-in Admin.
  static Future<({String uid, String username})> provisionStudentLogin({
    required Student student,
    required String password,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    final email = student.studentEmail.trim().toLowerCase();
    if (email.isEmpty) {
      throw Exception(
        'Student real email address must be saved before creating a login account.',
      );
    }
    final resolvedUsername = student.username.trim().isNotEmpty
        ? AccountCredentialGenerator.normalizeUsername(student.username)
        : await generateUniqueStudentUsername(
            grade: student.grade,
            rollNumber: student.rollNumber,
            section: student.section,
            excludeDocId: student.id,
          );

    final uid = await AuthService.createManagedUserAccount(
      name: student.name,
      email: email,
      phone: student.parentPhone,
      password: password,
      role: PortalRole.student,
      username: resolvedUsername,
      recordId: student.id,
      officialId: student.effectiveStudentCode,
      designation: '${student.classDisplay} • Roll ${student.rollNumber}',
      studentId: student.id,
    );
    final batch = _db.batch();
    batch.update(_col.doc(student.id), {
      'uid': uid,
      'authUid': uid,
      'username': resolvedUsername,
      'registrationStatus': 'registered',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      _db.collection('student_usernames').doc(resolvedUsername),
      {
        'username': resolvedUsername,
        'uid': uid,
        'studentId': student.id,
        'grade': student.grade,
        'section': student.section,
        'rollNumber': student.rollNumber,
        'academicSession': student.academicSession,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
    await AuditLogRepository.log(
      action: 'PROVISION_STUDENT_LOGIN',
      module: 'Students',
      details: 'Created login account for student ${student.name} ($resolvedUsername)',
    );
    return (uid: uid, username: resolvedUsername);
  }

  static Future<void> updateStudent(
    Student student, {
    String? previousParentId,
    List<String> previousParentIds = const [],
  }) async {
    await FirebaseInitializer.ensureInitialized();
    if (student.id.isEmpty) {
      throw Exception('Cannot update student without document ID.');
    }

    final docRef = _col.doc(student.id);
    final currentSnap = await docRef.get();
    if (!currentSnap.exists || currentSnap.data() == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
        message: 'Student document not found in Firestore.',
      );
    }

    await _validateDuplicates(student, excludeDocId: student.id);

    // Preserve existing auth link & registration metadata from Firestore.
    final currentData = currentSnap.data()!;
    final preservedUid = (currentData['authUid'] as String? ??
            currentData['uid'] as String? ??
            student.uid)
        .trim();
    final preservedRegStatus = (currentData['registrationStatus'] as String? ??
            student.registrationStatus)
        .trim();
    final prevUsername =
        AccountCredentialGenerator.normalizeUsername(currentData['username'] as String? ?? '');
    final nextUsername = student.username.trim().isNotEmpty
        ? AccountCredentialGenerator.normalizeUsername(student.username)
        : (prevUsername.isNotEmpty
            ? prevUsername
            : await generateUniqueStudentUsername(
                grade: student.grade,
                rollNumber: student.rollNumber,
                section: student.section,
                excludeDocId: student.id,
              ));

    final resolvedParentIds = await _resolveParentIds(student);
    final resolvedClassId = await _resolveClassId(student.grade, student.section);
    final primaryParentId = student.parentId.isNotEmpty
        ? student.parentId
        : (resolvedParentIds.isNotEmpty ? resolvedParentIds.first : '');

    final batch = _db.batch();
    batch.update(
      docRef,
      student
          .copyWith(
            uid: preservedUid,
            authUid: preservedUid.isEmpty ? null : preservedUid,
            username: nextUsername,
            registrationStatus: preservedRegStatus,
            classId: resolvedClassId,
            sectionId: student.section,
            parentId: primaryParentId,
            parentIds: resolvedParentIds,
          )
          .toMap(isNew: false),
    );

    if (prevUsername.isNotEmpty && prevUsername != nextUsername) {
      batch.delete(_db.collection('student_usernames').doc(prevUsername));
    }
    if (nextUsername.isNotEmpty) {
      batch.set(
        _db.collection('student_usernames').doc(nextUsername),
        {
          'username': nextUsername,
          'uid': preservedUid,
          'studentId': student.id,
          'grade': student.grade,
          'section': student.section,
          'rollNumber': student.rollNumber,
          'academicSession': student.academicSession,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    if (preservedUid.isNotEmpty) {
      final userRef = _db.collection('users').doc(preservedUid);
      final userSnap = await userRef.get();
      if (userSnap.exists) {
        batch.update(userRef, {
          'name': student.name.trim(),
          if (nextUsername.isNotEmpty) 'username': nextUsername,
          'status': student.status == 'Active' ? 'active' : 'inactive',
          'isActive': student.status == 'Active',
          'officialId': student.effectiveStudentCode,
          'studentId': student.id,
          'linkedRecordId': student.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    final oldSet = <String>{
      if (previousParentId != null && previousParentId.isNotEmpty)
        previousParentId,
      ...previousParentIds.where((e) => e.trim().isNotEmpty),
    };
    final newSet = resolvedParentIds.toSet();

    for (final oldPid in oldSet.difference(newSet)) {
      final oldParentRef = _db.collection('parents').doc(oldPid);
      final oldSnap = await oldParentRef.get();
      if (oldSnap.exists) {
        batch.update(oldParentRef, {
          'linkedStudentIds': FieldValue.arrayRemove([student.id]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        final oldUid = (oldSnap.data()?['authUid'] as String? ??
                oldSnap.data()?['uid'] as String? ??
                '')
            .trim();
        if (oldUid.isNotEmpty) {
          final oldUserRef = _db.collection('users').doc(oldUid);
          if ((await oldUserRef.get()).exists) {
            batch.update(oldUserRef, {
              'linkedStudentIds': FieldValue.arrayRemove([student.id]),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    }

    for (final newPid in newSet) {
      final newParentRef = _db.collection('parents').doc(newPid);
      final newSnap = await newParentRef.get();
      if (newSnap.exists) {
        batch.update(newParentRef, {
          'linkedStudentIds': FieldValue.arrayUnion([student.id]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        final newUid = (newSnap.data()?['authUid'] as String? ??
                newSnap.data()?['uid'] as String? ??
                '')
            .trim();
        if (newUid.isNotEmpty) {
          final newUserRef = _db.collection('users').doc(newUid);
          if ((await newUserRef.get()).exists) {
            batch.update(newUserRef, {
              'linkedStudentIds': FieldValue.arrayUnion([student.id]),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    }

    await batch.commit();

    await AuditLogRepository.log(
      action: 'UPDATE_STUDENT',
      module: 'Students',
      details:
          'Updated student ${student.name} (${student.effectiveStudentCode})',
    );
  }

  static Future<bool> hasRelatedHistory(String studentId) async {
    final att = await _db
        .collection('attendance')
        .where('targetId', isEqualTo: studentId)
        .limit(1)
        .get();
    if (att.docs.isNotEmpty) return true;

    final marks = await _db
        .collection('marks')
        .where('studentId', isEqualTo: studentId)
        .limit(1)
        .get();
    if (marks.docs.isNotEmpty) return true;

    final invoices = await _db
        .collection('invoices')
        .where('studentId', isEqualTo: studentId)
        .limit(1)
        .get();
    return invoices.docs.isNotEmpty;
  }

  static Future<void> archiveStudent(Student student, {bool archive = true}) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.update(_col.doc(student.id), {
      'status': archive ? 'Inactive' : 'Active',
      'isActive': !archive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (student.uid.isNotEmpty) {
      final stUserRef = _db.collection('users').doc(student.uid);
      if ((await stUserRef.get()).exists) {
        batch.update(stUserRef, {
          'status': archive ? 'inactive' : 'active',
          'isActive': !archive,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
    await AuditLogRepository.log(
      action: archive ? 'ARCHIVE_STUDENT' : 'ACTIVATE_STUDENT',
      module: 'Students',
      details:
          '${archive ? "Archived" : "Reactivated"} student ${student.name} (${student.effectiveStudentCode})',
    );
  }

  /// Safely archives students with attendance/marks/fee history so historical
  /// records stay intact, or permanently deletes students with no history.
  /// Returns `'archived'` or `'deleted'`.
  static Future<String> deleteStudent(Student student) async {
    await FirebaseInitializer.ensureInitialized();
    final docRef = _col.doc(student.id);
    final current = await docRef.get();
    if (!current.exists) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
        message: 'Student document not found in Firestore.',
      );
    }

    final hasHistory = await hasRelatedHistory(student.id);
    if (hasHistory) {
      await archiveStudent(student, archive: true);
      return 'archived';
    }

    final batch = _db.batch();
    batch.delete(docRef);

    if (student.uid.isNotEmpty) {
      final stUserRef = _db.collection('users').doc(student.uid);
      if ((await stUserRef.get()).exists) {
        batch.update(stUserRef, {
          'status': 'inactive',
          'isActive': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    final affectedParents = <String>{
      if (student.parentId.isNotEmpty) student.parentId,
      ...student.parentIds,
    };

    for (final pid in affectedParents) {
      final parentRef = _db.collection('parents').doc(pid);
      final parentSnap = await parentRef.get();
      if (parentSnap.exists) {
        batch.update(parentRef, {
          'linkedStudentIds': FieldValue.arrayRemove([student.id]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        final uid = (parentSnap.data()?['authUid'] as String? ??
                parentSnap.data()?['uid'] as String? ??
                '')
            .trim();
        if (uid.isNotEmpty) {
          final userRef = _db.collection('users').doc(uid);
          if ((await userRef.get()).exists) {
            batch.update(userRef, {
              'linkedStudentIds': FieldValue.arrayRemove([student.id]),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    }

    await batch.commit();

    await AuditLogRepository.log(
      action: 'DELETE_STUDENT',
      module: 'Students',
      details: 'Deleted student ${student.name} (${student.admissionNumber})',
    );
    return 'deleted';
  }
}
