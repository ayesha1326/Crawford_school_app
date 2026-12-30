import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class TeacherRepository {
  TeacherRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('teachers');

  static Stream<List<Teacher>> watchTeachers() {
    return _col.snapshots().map((snap) {
      final list =
          snap.docs.map((d) => Teacher.fromMap(d.data(), id: d.id)).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> _validateDuplicates(
    Teacher teacher, {
    String? excludeDocId,
  }) async {
    final empUpper = teacher.employeeId.trim().toUpperCase();
    final empQ = await _col.where('employeeId', isEqualTo: empUpper).get();
    for (final doc in empQ.docs) {
      if (doc.id != excludeDocId) {
        throw Exception('Duplicate Employee ID "$empUpper" already exists.');
      }
    }

    final emailLower = teacher.email.trim().toLowerCase();
    final emailQ = await _col.where('email', isEqualTo: emailLower).get();
    for (final doc in emailQ.docs) {
      if (doc.id != excludeDocId) {
        throw Exception(
          'A teacher record with email "$emailLower" already exists.',
        );
      }
    }
  }

  static Future<String> createTeacher({
    required Teacher teacher,
    String? accountPassword,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicates(teacher);
    final docRef = _col.doc();
    await docRef.set(teacher.copyWith(uid: '', authUid: null, registrationStatus: 'pending').toMap(isNew: true));

    String uid = '';
    if (accountPassword != null && accountPassword.isNotEmpty) {
      uid = await AuthService.createManagedUserAccount(
        name: teacher.name,
        email: teacher.email,
        phone: teacher.phone,
        password: accountPassword,
        role: PortalRole.teacher,
        recordId: docRef.id,
        designation: teacher.designation,
        teacherId: docRef.id,
      );
      await docRef.update({
        'uid': uid,
        'authUid': uid,
        'registrationStatus': 'registered',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await AuditLogRepository.log(
      action: 'CREATE_TEACHER',
      module: 'Teachers',
      details:
          'Added teacher ${teacher.name} (${teacher.employeeId})${uid.isNotEmpty ? " with login account" : ""}',
    );
    return docRef.id;
  }

  static Future<void> updateTeacher(Teacher teacher) async {
    await FirebaseInitializer.ensureInitialized();
    if (teacher.id.isEmpty) {
      throw Exception('Cannot update teacher without document ID.');
    }
    await _validateDuplicates(teacher, excludeDocId: teacher.id);

    final batch = _db.batch();
    batch.update(_col.doc(teacher.id), teacher.toMap(isNew: false));

    if (teacher.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(teacher.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'name': teacher.name.trim(),
          'phone': teacher.phone.trim(),
          'designation': teacher.designation.trim(),
          'isActive': teacher.employmentStatus != 'Inactive',
          'teacherId': teacher.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();
    await AuditLogRepository.log(
      action: 'UPDATE_TEACHER',
      module: 'Teachers',
      details: 'Updated teacher ${teacher.name} (${teacher.employeeId})',
    );
  }

  static Future<void> setTeacherActiveStatus(
    Teacher teacher,
    String status,
  ) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.update(_col.doc(teacher.id), {
      'employmentStatus': status,
      'isActive': status != 'Inactive',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (teacher.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(teacher.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'isActive': status != 'Inactive',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
    await AuditLogRepository.log(
      action: 'STATUS_TEACHER',
      module: 'Teachers',
      details: 'Changed ${teacher.name} status to $status',
    );
  }

  static Future<void> deleteTeacher(Teacher teacher) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    batch.delete(_col.doc(teacher.id));
    if (teacher.uid.isNotEmpty) {
      final userRef = _db.collection('users').doc(teacher.uid);
      if ((await userRef.get()).exists) {
        batch.update(userRef, {
          'isActive': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
    await AuditLogRepository.log(
      action: 'DELETE_TEACHER',
      module: 'Teachers',
      details: 'Removed teacher ${teacher.name} (${teacher.employeeId})',
    );
  }
}
