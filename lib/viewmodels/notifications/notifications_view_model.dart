import 'package:crawford_school_app/data/models/notification_model.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/notification_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class NotificationsViewModel extends BaseViewModel {
  Stream<List<AppNotificationModel>> watchNotifications({
    required String role,
    required String uid,
    String? classKey,
  }) =>
      NotificationRepository.watchNotifications(
        role: role,
        uid: uid,
        classKey: classKey,
      );

  Stream<List<SchoolNotice>> watchNotices({String? roleFilter}) =>
      AcademicExtrasRepository.watchNotices(roleFilter: roleFilter);

  Future<bool> sendNotification(AppNotificationModel notif) async {
    final res = await runAsync<bool>(
      () async {
        await NotificationRepository.sendNotification(notif);
        return true;
      },
      successText: 'Notification sent.',
    );
    return res ?? false;
  }

  Future<void> markAsRead(String id, String uid) async {
    try {
      await NotificationRepository.markAsRead(id, uid);
    } catch (_) {}
  }

  Future<bool> deleteNotification(String id) async {
    final res = await runAsync<bool>(
      () async {
        await NotificationRepository.deleteNotification(id);
        return true;
      },
      successText: 'Notification removed.',
    );
    return res ?? false;
  }
}
