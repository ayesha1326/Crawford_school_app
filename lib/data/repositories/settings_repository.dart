import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/constants/admin_security_config.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/academic_session_model.dart';
import 'package:crawford_school_app/data/models/campus_visit_model.dart';
import 'package:crawford_school_app/data/models/feedback_model.dart';
import 'package:crawford_school_app/data/models/school_settings_model.dart';
import 'package:crawford_school_app/data/models/section_model.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class SettingsRepository {
  SettingsRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static DocumentReference<Map<String, dynamic>> get _settingsDoc =>
      _db.collection('school_settings').doc('general');
  static CollectionReference<Map<String, dynamic>> get _sessionsCol =>
      _db.collection('academic_sessions');
  static CollectionReference<Map<String, dynamic>> get _sectionsCol =>
      _db.collection('sections');

  static Stream<SchoolSettingsModel> watchSettings() {
    return _settingsDoc.snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) {
        return const SchoolSettingsModel();
      }
      return SchoolSettingsModel.fromMap(snap.data()!, id: snap.id);
    });
  }

  static Future<SchoolSettingsModel> getSettings() async {
    await FirebaseInitializer.ensureInitialized();
    final snap = await _settingsDoc.get();
    if (!snap.exists || snap.data() == null) {
      return const SchoolSettingsModel();
    }
    return SchoolSettingsModel.fromMap(snap.data()!, id: snap.id);
  }

  static Future<void> saveSettings(SchoolSettingsModel settings) async {
    await FirebaseInitializer.ensureInitialized();
    await _settingsDoc.set(settings.toMap(), SetOptions(merge: true));
    await AuditLogRepository.log(
      action: 'UPDATE_SETTINGS',
      module: 'School Settings',
      details:
          'Updated school settings (domain: ${settings.schoolDomain}, session: ${settings.currentSession})',
    );
  }

  static Future<AdminRegistrationPolicy> getAdminRegistrationPolicy() {
    return AuthService.getAdminRegistrationPolicy();
  }

  static Future<void> saveAdminRegistrationPolicy({
    required bool enabled,
    required bool requireAccessCode,
    String newAccessCode = '',
  }) async {
    await FirebaseInitializer.ensureInitialized();
    final trimmedCode = newAccessCode.trim();
    final configRef = _db.collection('system_config').doc('admin_registration');
    final secretRef =
        _db.collection('system_config').doc('admin_registration_secret');

    final existingSnap = await configRef.get();
    final existingCustom =
        existingSnap.data()?['useCustomSecret'] as bool? ?? false;

    final batch = _db.batch();
    batch.set(
      configRef,
      {
        'enabled': enabled,
        'requireAccessCode': requireAccessCode,
        'useCustomSecret': trimmedCode.isNotEmpty ? true : existingCustom,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    if (trimmedCode.isNotEmpty) {
      batch.set(
        secretRef,
        {
          'accessCode': trimmedCode,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();

    await AuditLogRepository.log(
      action: 'UPDATE_ADMIN_SECURITY_POLICY',
      module: 'School Settings',
      details:
          'Updated Admin registration policy (enabled: $enabled, requireAccessCode: $requireAccessCode${trimmedCode.isNotEmpty ? ", accessCodeUpdated: true" : ""})',
    );
  }

  // --- Academic Sessions ---
  static Stream<List<AcademicSessionModel>> watchSessions() {
    return _sessionsCol.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AcademicSessionModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => b.name.compareTo(a.name));
      return list;
    });
  }

  static Future<void> saveSession(AcademicSessionModel session) async {
    await FirebaseInitializer.ensureInitialized();
    final batch = _db.batch();
    if (session.isCurrent) {
      final existing = await _sessionsCol.where('isCurrent', isEqualTo: true).get();
      for (final d in existing.docs) {
        if (d.id != session.id) {
          batch.update(d.reference, {
            'isCurrent': false,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
      batch.set(
        _settingsDoc,
        {'currentSession': session.name.trim(), 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
    }

    if (session.id.isNotEmpty) {
      batch.update(_sessionsCol.doc(session.id), session.toMap(isNew: false));
    } else {
      batch.set(_sessionsCol.doc(), session.toMap(isNew: true));
    }
    await batch.commit();
  }

  static Future<void> deleteSession(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _sessionsCol.doc(id).delete();
  }

  // --- Sections ---
  static Stream<List<SectionModel>> watchSections({String? grade}) {
    Query<Map<String, dynamic>> q = _sectionsCol;
    if (grade != null && grade.isNotEmpty && grade != 'All') {
      q = q.where('grade', isEqualTo: grade);
    }
    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => SectionModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => a.classKey.compareTo(b.classKey));
      return list;
    });
  }

  static Future<void> saveSection(SectionModel section) async {
    await FirebaseInitializer.ensureInitialized();
    if (section.id.isNotEmpty) {
      await _sectionsCol.doc(section.id).update(section.toMap(isNew: false));
    } else {
      final existing = await _sectionsCol
          .where('grade', isEqualTo: section.grade)
          .where('name', isEqualTo: section.name.trim().toUpperCase())
          .get();
      if (existing.docs.isNotEmpty) {
        throw Exception(
          'Section ${section.name.toUpperCase()} already exists in ${section.grade}.',
        );
      }
      await _sectionsCol.add(section.toMap(isNew: true));
    }
  }

  static Future<void> deleteSection(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _sectionsCol.doc(id).delete();
  }

  // --- Public Feedback & Campus Visits ---
  static Future<void> submitFeedback(FeedbackModel feedback) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('feedback').add(feedback.toMap());
  }

  static Future<void> submitCampusVisit(CampusVisitModel visit) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('campus_visits').add(visit.toMap());
  }
}
