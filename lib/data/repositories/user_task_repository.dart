import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/user_task_model.dart';

/// User-scoped CRUD repository at `users/{uid}/tasks` (MAD Lab Assignment #4).
class UserTaskRepository {
  UserTaskRepository._();

  static CollectionReference<Map<String, dynamic>> _userTasksCol(String uid) =>
      FirebaseInitializer.firestore
          .collection('users')
          .doc(uid)
          .collection('tasks');

  static Stream<List<UserTaskModel>> watchTasks(String uid) {
    return _userTasksCol(uid).snapshots().map((snap) {
      final list = snap.docs
          .map((d) => UserTaskModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<void> _preventDuplicateTitle(
    String uid,
    String title, {
    String? excludeId,
  }) async {
    final normalized = title.trim().toLowerCase();
    final snap = await _userTasksCol(uid).get();
    for (final doc in snap.docs) {
      if (doc.id == excludeId) continue;
      final existing =
          (doc.data()['title'] as String? ?? '').trim().toLowerCase();
      if (existing == normalized) {
        throw Exception('A task with title "${title.trim()}" already exists.');
      }
    }
  }

  static Future<String> createTask(String uid, UserTaskModel task) async {
    await FirebaseInitializer.ensureInitialized();
    await _preventDuplicateTitle(uid, task.title);
    final ref = await _userTasksCol(uid).add(task.toMap(isNew: true));
    return ref.id;
  }

  static Future<void> updateTask(String uid, UserTaskModel task) async {
    await FirebaseInitializer.ensureInitialized();
    if (task.id.isEmpty) throw Exception('Task ID is required.');
    await _preventDuplicateTitle(uid, task.title, excludeId: task.id);
    await _userTasksCol(uid).doc(task.id).update(task.toMap(isNew: false));
  }

  static Future<void> deleteTask(String uid, String taskId) async {
    await FirebaseInitializer.ensureInitialized();
    await _userTasksCol(uid).doc(taskId).delete();
  }
}
