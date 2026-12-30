import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/app_user.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';

/// Holds the active authenticated user session & role-specific context.
class SessionController extends ChangeNotifier {
  SessionController._();
  static final SessionController instance = SessionController._();

  AppUser? _user;
  Student? _studentProfile;
  Teacher? _teacherProfile;
  List<Student> _linkedChildren = [];
  int _selectedChildIndex = 0;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _studentSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _childrenSub;

  AppUser? get user => _user;
  PortalRole? get role => _user?.role;
  bool get isAuthenticated => _user != null && (_user?.isActive ?? false);

  Student? get studentProfile => _studentProfile;
  Teacher? get teacherProfile => _teacherProfile;
  List<Student> get linkedChildren => List.unmodifiable(_linkedChildren);
  int get selectedChildIndex => _selectedChildIndex;

  Student? get selectedChild {
    if (_user?.role == PortalRole.student) {
      return _studentProfile;
    }
    if (_linkedChildren.isEmpty) return null;
    if (_selectedChildIndex < 0 ||
        _selectedChildIndex >= _linkedChildren.length) {
      return _linkedChildren.first;
    }
    return _linkedChildren[_selectedChildIndex];
  }

  void selectChild(int index) {
    if (index >= 0 && index < _linkedChildren.length) {
      _selectedChildIndex = index;
      notifyListeners();
    }
  }

  String get displayName =>
      _user?.name.isNotEmpty == true ? _user!.name : 'Guest';

  String get subtitle {
    final u = _user;
    if (u == null) return 'Not signed in';
    switch (u.role) {
      case PortalRole.student:
        if (_studentProfile != null) {
          return '${_studentProfile!.classDisplay} • Roll No. ${_studentProfile!.rollNumber}';
        }
        return 'Student Account';
      case PortalRole.parent:
        if (_linkedChildren.isEmpty) {
          return 'Parent Account • No linked children yet';
        }
        return 'Parent of ${_linkedChildren.map((c) => c.name).join(", ")}';
      case PortalRole.teacher:
        if (_teacherProfile != null) {
          return '${_teacherProfile!.designation} • ${_teacherProfile!.subject}';
        }
        return 'Faculty Member';
      case PortalRole.principal:
        return u.designation.isNotEmpty ? u.designation : 'School Principal';
      case PortalRole.admin:
        return u.designation.isNotEmpty
            ? u.designation
            : 'School Administrator';
    }
  }

  Future<void> setAuthenticatedUser(AppUser appUser) async {
    await FirebaseInitializer.ensureInitialized();
    _user = appUser;
    _studentProfile = null;
    _teacherProfile = null;
    _linkedChildren = [];
    _selectedChildIndex = 0;

    await _userSub?.cancel();
    await _studentSub?.cancel();
    await _childrenSub?.cancel();

    final db = FirebaseInitializer.firestore;

    _userSub = db.collection('users').doc(appUser.uid).snapshots().listen(
      (snap) {
        if (!snap.exists || snap.data() == null) return;
        try {
          final updated = AppUser.fromMap(snap.data()!, id: snap.id);
          final idsChanged = !listEquals(
            updated.linkedStudentIds,
            _user?.linkedStudentIds ?? const [],
          );
          _user = updated;
          if (updated.role == PortalRole.parent && idsChanged) {
            _subscribeParentChildren(updated.linkedStudentIds);
          }
          notifyListeners();
        } catch (_) {}
      },
    );

    if (appUser.role == PortalRole.student) {
      await _loadStudentProfile(appUser);
    } else if (appUser.role == PortalRole.teacher) {
      await _loadTeacherProfile(appUser);
    } else if (appUser.role == PortalRole.parent) {
      _subscribeParentChildren(appUser.linkedStudentIds);
    }

    notifyListeners();
  }

  Future<void> _loadStudentProfile(AppUser appUser) async {
    final db = FirebaseInitializer.firestore;
    try {
      String? resolvedStudentId = appUser.studentId;
      if (resolvedStudentId == null || resolvedStudentId.isEmpty) {
        final byUid = await db
            .collection('students')
            .where('uid', isEqualTo: appUser.uid)
            .limit(1)
            .get();
        if (byUid.docs.isNotEmpty) {
          resolvedStudentId = byUid.docs.first.id;
        } else {
          final byEmail = await db
              .collection('students')
              .where('studentEmail', isEqualTo: appUser.email.toLowerCase())
              .limit(1)
              .get();
          if (byEmail.docs.isNotEmpty) {
            resolvedStudentId = byEmail.docs.first.id;
          }
        }
      }

      if (resolvedStudentId != null && resolvedStudentId.isNotEmpty) {
        _studentSub = db
            .collection('students')
            .doc(resolvedStudentId)
            .snapshots()
            .listen((doc) {
          if (doc.exists && doc.data() != null) {
            _studentProfile = Student.fromMap(doc.data()!, id: doc.id);
            notifyListeners();
          }
        });
        final first =
            await db.collection('students').doc(resolvedStudentId).get();
        if (first.exists && first.data() != null) {
          _studentProfile = Student.fromMap(first.data()!, id: first.id);
        }
      }
    } catch (_) {}
  }

  Future<void> _loadTeacherProfile(AppUser appUser) async {
    final db = FirebaseInitializer.firestore;
    try {
      if (appUser.teacherId != null && appUser.teacherId!.isNotEmpty) {
        final doc = await db.collection('teachers').doc(appUser.teacherId).get();
        if (doc.exists && doc.data() != null) {
          _teacherProfile = Teacher.fromMap(doc.data()!, id: doc.id);
          return;
        }
      }
      final byUid = await db
          .collection('teachers')
          .where('uid', isEqualTo: appUser.uid)
          .limit(1)
          .get();
      if (byUid.docs.isNotEmpty) {
        final d = byUid.docs.first;
        _teacherProfile = Teacher.fromMap(d.data(), id: d.id);
        return;
      }
      final byEmail = await db
          .collection('teachers')
          .where('email', isEqualTo: appUser.email.toLowerCase())
          .limit(1)
          .get();
      if (byEmail.docs.isNotEmpty) {
        final d = byEmail.docs.first;
        _teacherProfile = Teacher.fromMap(d.data(), id: d.id);
      }
    } catch (_) {}
  }

  void _subscribeParentChildren(List<String> linkedIds) {
    _childrenSub?.cancel();
    if (linkedIds.isEmpty) {
      _linkedChildren = [];
      _selectedChildIndex = 0;
      notifyListeners();
      return;
    }

    final queryIds = linkedIds.take(30).toList();
    _childrenSub = FirebaseInitializer.firestore
        .collection('students')
        .where(FieldPath.documentId, whereIn: queryIds)
        .snapshots()
        .listen((snap) {
      _linkedChildren = snap.docs
          .map((d) => Student.fromMap(d.data(), id: d.id))
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      if (_selectedChildIndex >= _linkedChildren.length) {
        _selectedChildIndex = 0;
      }
      notifyListeners();
    });
  }

  Future<AppUser?> restoreSessionIfSignedIn() async {
    if (!FirebaseInitializer.isInitialized) return null;
    try {
      final profile = await AuthService.validatePersistedSession();
      if (profile == null) return null;
      await setAuthenticatedUser(profile);
      return profile;
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async {
    await _userSub?.cancel();
    await _studentSub?.cancel();
    await _childrenSub?.cancel();
    _user = null;
    _studentProfile = null;
    _teacherProfile = null;
    _linkedChildren = [];
    _selectedChildIndex = 0;
    await AuthService.signOut();
    notifyListeners();
  }
}
