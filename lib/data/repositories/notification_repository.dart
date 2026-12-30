import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/notification_model.dart';
import 'package:crawford_school_app/data/models/parent_meeting_model.dart';

class NotificationRepository {
  NotificationRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _notifCol =>
      _db.collection('notifications');
  static CollectionReference<Map<String, dynamic>> get _meetingCol =>
      _db.collection('parent_meetings');

  static Stream<List<AppNotificationModel>> watchNotifications({
    required String role,
    required String uid,
    String? classKey,
  }) {
    return _notifCol.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AppNotificationModel.fromMap(d.data(), id: d.id))
          .where((n) {
        if (n.targetUid.isNotEmpty) return n.targetUid == uid;
        final roleMatch = n.targetRole == 'all' || n.targetRole == role;
        if (!roleMatch) return false;
        if (n.classKey.isNotEmpty &&
            classKey != null &&
            classKey.isNotEmpty &&
            n.classKey != classKey) {
          return false;
        }
        return true;
      }).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<String> sendNotification(AppNotificationModel notif) async {
    await FirebaseInitializer.ensureInitialized();
    final ref = await _notifCol.add(notif.toMap(isNew: true));
    return ref.id;
  }

  static Future<void> markAsRead(String id, String uid) async {
    if (uid.isEmpty) return;
    await FirebaseInitializer.ensureInitialized();
    await _notifCol.doc(id).update({
      'readByUids': FieldValue.arrayUnion([uid]),
    });
  }

  static Future<void> deleteNotification(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _notifCol.doc(id).delete();
  }

  // --- Parent Meetings ---
  static Stream<List<ParentMeetingModel>> watchMeetings({
    String? parentUid,
    String? teacherUid,
  }) {
    Query<Map<String, dynamic>> q = _meetingCol;
    if (parentUid != null && parentUid.isNotEmpty) {
      q = q.where('parentUid', isEqualTo: parentUid);
    } else if (teacherUid != null && teacherUid.isNotEmpty) {
      q = q.where('teacherUid', isEqualTo: teacherUid);
    }
    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => ParentMeetingModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<String> requestMeeting(ParentMeetingModel meeting) async {
    await FirebaseInitializer.ensureInitialized();
    final ref = await _meetingCol.add(meeting.toMap(isNew: true));
    return ref.id;
  }

  static Future<void> updateMeetingStatus({
    required String id,
    required String status,
    String remarks = '',
  }) async {
    await FirebaseInitializer.ensureInitialized();
    await _meetingCol.doc(id).update({
      'status': status,
      'teacherRemarks': remarks.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
