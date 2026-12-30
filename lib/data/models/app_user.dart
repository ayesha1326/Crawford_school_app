import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String username;
  final String phone;
  final PortalRole role;
  final String status; // 'active' | 'pending' | 'inactive'
  final bool isActive;
  final bool isSuperAdmin;
  final String photoUrl;
  final String linkedRecordId;
  final String officialId;
  final String registrationStatus;
  final List<String> linkedStudentIds;
  final String? studentId;
  final String? teacherId;
  final String? principalId;
  final String designation;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.username = '',
    this.phone = '',
    required this.role,
    this.status = 'active',
    this.isActive = true,
    this.isSuperAdmin = false,
    this.photoUrl = '',
    this.linkedRecordId = '',
    this.officialId = '',
    this.registrationStatus = 'registered',
    this.linkedStudentIds = const [],
    this.studentId,
    this.teacherId,
    this.principalId,
    this.designation = '',
    this.createdAt,
    this.updatedAt,
  });

  bool get isPendingApproval => status.toLowerCase() == 'pending';

  factory AppUser.fromMap(Map<String, dynamic> map, {String? id}) {
    final parsedRole = PortalRole.tryParse(map['role'] as String?);
    if (parsedRole == null) {
      throw StateError('Invalid or missing user role in Firestore profile.');
    }
    final studentId = map['studentId'] as String?;
    final teacherId = map['teacherId'] as String?;
    final principalId = map['principalId'] as String?;
    final rawLinked = (map['linkedRecordId'] as String? ?? '').trim();
    final effectiveLinkedId = rawLinked.isNotEmpty
        ? rawLinked
        : (studentId ?? teacherId ?? principalId ?? '');

    final rawStatus = (map['status'] as String? ?? '').trim().toLowerCase();
    final rawActive = map['isActive'] as bool?;
    final resolvedActive =
        rawActive ?? (rawStatus.isEmpty ? true : rawStatus == 'active');
    final resolvedStatus = rawStatus.isNotEmpty
        ? rawStatus
        : (resolvedActive ? 'active' : 'inactive');

    return AppUser(
      uid: id ?? (map['uid'] as String? ?? ''),
      name: (map['name'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim().toLowerCase(),
      username: (map['username'] as String? ?? '').trim().toUpperCase(),
      phone: (map['phone'] as String? ?? '').trim(),
      role: parsedRole,
      status: resolvedStatus,
      isActive: resolvedActive && resolvedStatus == 'active',
      isSuperAdmin: map['isSuperAdmin'] as bool? ?? false,
      photoUrl: map['photoUrl'] as String? ?? '',
      linkedRecordId: effectiveLinkedId,
      officialId: (map['officialId'] as String? ?? '').trim(),
      registrationStatus:
          (map['registrationStatus'] as String? ?? 'registered').trim(),
      linkedStudentIds: List<String>.from(map['linkedStudentIds'] ?? const []),
      studentId: studentId,
      teacherId: teacherId,
      principalId: principalId,
      designation: map['designation'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    final effectiveLinked = linkedRecordId.isNotEmpty
        ? linkedRecordId
        : (studentId ?? teacherId ?? principalId ?? '');
    final effectiveStatus =
        status.isNotEmpty ? status : (isActive ? 'active' : 'inactive');
    return {
      'uid': uid,
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      if (username.trim().isNotEmpty) 'username': username.trim().toUpperCase(),
      'phone': phone.trim(),
      'role': role.firestoreValue,
      'status': effectiveStatus,
      'isActive': isActive && effectiveStatus == 'active',
      'isSuperAdmin': isSuperAdmin,
      'photoUrl': photoUrl,
      if (effectiveLinked.isNotEmpty) 'linkedRecordId': effectiveLinked,
      if (officialId.trim().isNotEmpty) 'officialId': officialId.trim(),
      'registrationStatus': registrationStatus,
      'linkedStudentIds': linkedStudentIds,
      if (studentId != null && studentId!.isNotEmpty) 'studentId': studentId,
      if (teacherId != null && teacherId!.isNotEmpty) 'teacherId': teacherId,
      if (principalId != null && principalId!.isNotEmpty)
        'principalId': principalId,
      'designation': designation.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  AppUser copyWith({
    String? name,
    String? phone,
    String? status,
    bool? isActive,
    bool? isSuperAdmin,
    String? photoUrl,
    String? linkedRecordId,
    String? officialId,
    String? registrationStatus,
    List<String>? linkedStudentIds,
    String? studentId,
    String? teacherId,
    String? principalId,
    String? designation,
  }) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email,
      username: username,
      phone: phone ?? this.phone,
      role: role,
      status: status ?? this.status,
      isActive: isActive ?? this.isActive,
      isSuperAdmin: isSuperAdmin ?? this.isSuperAdmin,
      photoUrl: photoUrl ?? this.photoUrl,
      linkedRecordId: linkedRecordId ?? this.linkedRecordId,
      officialId: officialId ?? this.officialId,
      registrationStatus: registrationStatus ?? this.registrationStatus,
      linkedStudentIds: linkedStudentIds ?? this.linkedStudentIds,
      studentId: studentId ?? this.studentId,
      teacherId: teacherId ?? this.teacherId,
      principalId: principalId ?? this.principalId,
      designation: designation ?? this.designation,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
