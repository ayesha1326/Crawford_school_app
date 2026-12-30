import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/errors/app_exceptions.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/timetable_period.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class TimetableRepository {
  TimetableRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('timetables');

  static Stream<List<TimetablePeriod>> watchAllTimetables({
    String? grade,
    String? section,
    String? teacherUid,
    String? day,
  }) {
    Query<Map<String, dynamic>> q = _col;
    if (teacherUid != null && teacherUid.isNotEmpty) {
      q = q.where('teacherUid', isEqualTo: teacherUid);
    } else if (grade != null &&
        section != null &&
        grade.isNotEmpty &&
        grade != 'All' &&
        section.isNotEmpty &&
        section != 'All') {
      q = q.where('classKey', isEqualTo: '$grade-$section');
    }

    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => TimetablePeriod.fromMap(d.data(), id: d.id))
          .where((p) {
        if (grade != null && grade.isNotEmpty && grade != 'All' && p.grade != grade) {
          return false;
        }
        if (section != null &&
            section.isNotEmpty &&
            section != 'All' &&
            p.section != section) {
          return false;
        }
        if (day != null &&
            day.isNotEmpty &&
            day != 'All' &&
            p.day.toLowerCase() != day.toLowerCase()) {
          return false;
        }
        return true;
      }).toList();
      list.sort((a, b) {
        final dayCmp = _dayOrder(a.day).compareTo(_dayOrder(b.day));
        if (dayCmp != 0) return dayCmp;
        return a.periodNumber.compareTo(b.periodNumber);
      });
      return list;
    });
  }

  static int _dayOrder(String day) {
    const order = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    final idx = order.indexOf(day.trim().toLowerCase());
    return idx == -1 ? 99 : idx;
  }

  /// Validates that neither the class nor the teacher is double-booked
  /// for the same day and period number.
  static Future<void> _checkConflicts(
    TimetablePeriod period, {
    String? excludeId,
  }) async {
    final classKey = '${period.grade}-${period.section}';
    final classSnap = await _col
        .where('classKey', isEqualTo: classKey)
        .where('day', isEqualTo: period.day)
        .where('periodNumber', isEqualTo: period.periodNumber)
        .get();
    for (final d in classSnap.docs) {
      if (d.id != excludeId) {
        throw ConflictException(
          '$classKey already has a period scheduled on ${period.day} (P${period.periodNumber}).',
        );
      }
    }

    if (!period.isBreak && period.teacherUid.trim().isNotEmpty) {
      final teacherSnap = await _col
          .where('teacherUid', isEqualTo: period.teacherUid.trim())
          .where('day', isEqualTo: period.day)
          .where('periodNumber', isEqualTo: period.periodNumber)
          .get();
      for (final d in teacherSnap.docs) {
        if (d.id != excludeId) {
          final otherClass = d.data()['classKey'] as String? ?? 'another class';
          throw ConflictException(
            '${period.teacherName} is already assigned to $otherClass on ${period.day} (P${period.periodNumber}).',
          );
        }
      }
    }
  }

  static Future<String> savePeriod(TimetablePeriod period) async {
    await FirebaseInitializer.ensureInitialized();
    await _checkConflicts(period,
        excludeId: period.id.isNotEmpty ? period.id : null);

    if (period.id.isNotEmpty) {
      await _col.doc(period.id).update(period.toMap(isNew: false));
      await AuditLogRepository.log(
        action: 'UPDATE_TIMETABLE',
        module: 'Timetable',
        details:
            'Updated ${period.grade}-${period.section} ${period.day} P${period.periodNumber} (${period.subject})',
      );
      return period.id;
    }

    final ref = await _col.add(period.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_TIMETABLE',
      module: 'Timetable',
      details:
          'Added ${period.grade}-${period.section} ${period.day} P${period.periodNumber} (${period.subject})',
    );
    return ref.id;
  }

  static Future<void> deletePeriod(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(id).delete();
  }
}
