import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/admission_application.dart';
import 'package:crawford_school_app/data/models/assignment_model.dart';
import 'package:crawford_school_app/data/models/leave_request_model.dart';
import 'package:crawford_school_app/data/models/library_book.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/models/subject_model.dart';
import 'package:crawford_school_app/data/models/textbook_model.dart';
import 'package:crawford_school_app/data/models/timetable_period.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class AcademicExtrasRepository {
  AcademicExtrasRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;

  // --- Announcements / Notices ---
  static Stream<List<SchoolNotice>> watchNotices({String? roleFilter}) {
    return _db.collection('announcements').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => SchoolNotice.fromMap(d.data(), id: d.id))
          .where((n) =>
              roleFilter == null ||
              n.targetRole == 'all' ||
              n.targetRole == roleFilter)
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<String> createNotice(SchoolNotice notice) async {
    await FirebaseInitializer.ensureInitialized();
    final ref =
        await _db.collection('announcements').add(notice.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_NOTICE',
      module: 'Announcements',
      details: 'Published announcement "${notice.title}"',
    );
    return ref.id;
  }

  static Future<void> deleteNotice(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('announcements').doc(id).delete();
  }

  // --- Events ---
  static Stream<List<SchoolEvent>> watchEvents() {
    return _db.collection('events').snapshots().map((s) {
      final list =
          s.docs.map((d) => SchoolEvent.fromMap(d.data(), id: d.id)).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> createEvent(SchoolEvent event) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('events').add(event.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_EVENT',
      module: 'Events',
      details: 'Created event "${event.title}"',
    );
  }

  static Future<void> updateEvent(SchoolEvent event) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('events').doc(event.id).update(event.toMap(isNew: false));
  }

  static Future<void> deleteEvent(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('events').doc(id).delete();
  }

  // --- Timetables ---
  static Stream<List<TimetablePeriod>> watchTimetable({
    String? grade,
    String? section,
    String? teacherUid,
  }) {
    Query<Map<String, dynamic>> q = _db.collection('timetables');
    if (teacherUid != null && teacherUid.isNotEmpty) {
      q = q.where('teacherUid', isEqualTo: teacherUid);
    } else if (grade != null && section != null && grade.isNotEmpty) {
      q = q.where('classKey', isEqualTo: '$grade-$section');
    }
    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => TimetablePeriod.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => a.periodNumber.compareTo(b.periodNumber));
      return list;
    });
  }

  static Future<void> createTimetablePeriod(TimetablePeriod period) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('timetables').add(period.toMap(isNew: true));
  }

  static Future<void> deleteTimetablePeriod(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('timetables').doc(id).delete();
  }

  // --- Assignments ---
  static Stream<List<AssignmentModel>> watchAssignments({
    String? grade,
    String? section,
    String? teacherUid,
  }) {
    Query<Map<String, dynamic>> q = _db.collection('assignments');
    if (teacherUid != null && teacherUid.isNotEmpty) {
      q = q.where('teacherUid', isEqualTo: teacherUid);
    } else if (grade != null && grade.isNotEmpty) {
      q = q.where('grade', isEqualTo: grade);
    }
    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AssignmentModel.fromMap(d.data(), id: d.id))
          .where(
              (a) => section == null || section.isEmpty || a.section == section)
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> createAssignment(AssignmentModel assignment) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('assignments').add(assignment.toMap(isNew: true));
  }

  static Future<void> updateAssignment(AssignmentModel assignment) async {
    await FirebaseInitializer.ensureInitialized();
    await _db
        .collection('assignments')
        .doc(assignment.id)
        .update(assignment.toMap(isNew: false));
  }

  static Future<void> deleteAssignment(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('assignments').doc(id).delete();
  }

  // --- Subjects & Syllabus ---
  static Stream<List<SubjectModel>> watchSubjects({String? grade}) {
    return _db.collection('subjects').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => SubjectModel.fromMap(d.data(), id: d.id))
          .where((s) =>
              grade == null || grade.isEmpty || s.grade.isEmpty || s.grade == grade)
          .toList();
      list.sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  static Future<void> createSubject(SubjectModel subject) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('subjects').add(subject.toMap(isNew: true));
  }

  static Future<void> updateSubject(SubjectModel subject) async {
    await FirebaseInitializer.ensureInitialized();
    await _db
        .collection('subjects')
        .doc(subject.id)
        .update(subject.toMap(isNew: false));
  }

  static Future<void> deleteSubject(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('subjects').doc(id).delete();
  }

  // --- Library Books ---
  static Stream<List<LibraryBook>> watchLibraryBooks() {
    return _db.collection('libraryBooks').snapshots().map((snap) {
      final list = snap.docs
          .map((d) {
            final m = d.data();
            return LibraryBook(
              id: d.id,
              title: m['title'] as String? ?? '',
              author: m['author'] as String? ?? '',
              category: m['category'] as String? ?? 'General',
              isbn: m['isbn'] as String? ?? '',
              isAvailable: m['isAvailable'] as bool? ?? true,
              shelfLocation: m['shelfLocation'] as String? ?? '',
              coverPlaceholder: m['coverPlaceholder'] as String? ?? '',
            );
          })
          .toList();
      list.sort((a, b) => a.title.compareTo(b.title));
      return list;
    });
  }

  // --- Textbooks Stock ---
  static Stream<List<TextbookStock>> watchTextbooks() {
    return _db.collection('textbooks').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => TextbookStock.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> createTextbook(TextbookStock book) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('textbooks').add(book.toMap(isNew: true));
  }

  static Future<void> updateTextbook(TextbookStock book) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('textbooks').doc(book.id).update(book.toMap(isNew: false));
  }

  static Future<void> deleteTextbook(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('textbooks').doc(id).delete();
  }

  // --- Teacher Leave Requests ---
  static Stream<List<TeacherLeaveRequest>> watchLeaveRequests({
    String? teacherUid,
  }) {
    Query<Map<String, dynamic>> q = _db.collection('leaveRequests');
    if (teacherUid != null && teacherUid.isNotEmpty) {
      q = q.where('teacherUid', isEqualTo: teacherUid);
    }
    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => TeacherLeaveRequest.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> createLeaveRequest(TeacherLeaveRequest req) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('leaveRequests').add(req.toMap(isNew: true));
  }

  static Future<void> updateLeaveStatus(String id, LeaveStatus status) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('leaveRequests').doc(id).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // --- Admissions ---
  static Stream<List<AdmissionApplication>> watchAdmissions() {
    return _db.collection('admissions').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AdmissionApplication.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> submitAdmission(AdmissionApplication app) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('admissions').add(app.toMap(isNew: true));
  }

  static Future<void> updateAdmissionStatus(
    String id,
    AdmissionStatus status,
    String remarks,
  ) async {
    await FirebaseInitializer.ensureInitialized();
    await _db.collection('admissions').doc(id).update({
      'status': status.name,
      'remarks': remarks.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await AuditLogRepository.log(
      action: 'ADMISSION_${status.name.toUpperCase()}',
      module: 'Admissions',
      details: 'Updated admission $id to ${status.name}',
    );
  }
}
