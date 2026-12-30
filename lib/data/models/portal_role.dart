/// Official authenticated portal roles for Crawford Grammar School.
enum PortalRole {
  student,
  parent,
  teacher,
  principal,
  admin;

  String get firestoreValue => name;

  String get displayName {
    switch (this) {
      case PortalRole.student:
        return 'Student Portal';
      case PortalRole.parent:
        return 'Parent Portal';
      case PortalRole.teacher:
        return 'Teacher Portal';
      case PortalRole.principal:
        return 'Principal Portal';
      case PortalRole.admin:
        return 'Admin Portal';
    }
  }

  String get shortLabel {
    switch (this) {
      case PortalRole.student:
        return 'Student';
      case PortalRole.parent:
        return 'Parent';
      case PortalRole.teacher:
        return 'Teacher';
      case PortalRole.principal:
        return 'Principal';
      case PortalRole.admin:
        return 'Admin';
    }
  }

  static PortalRole? tryParse(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    for (final role in PortalRole.values) {
      if (role.name == normalized) return role;
    }
    return null;
  }
}
