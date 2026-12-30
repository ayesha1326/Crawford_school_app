import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class PrincipalModel {
  final String id;
  final String uid;
  final String? authUid;
  final String employeeId;
  final String name;
  final String email;
  final String phone;
  final String designation;
  final String assignedRole;
  final String registrationStatus; // 'pending' | 'registered'
  final bool isActive;
  final String photoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PrincipalModel({
    required this.id,
    this.uid = '',
    this.authUid,
    required this.employeeId,
    required this.name,
    required this.email,
    required this.phone,
    this.designation = 'School Principal',
    this.assignedRole = 'principal',
    this.registrationStatus = 'pending',
    this.isActive = true,
    this.photoUrl = '',
    this.createdAt,
    this.updatedAt,
  });

  bool get isRegistered =>
      registrationStatus == 'registered' ||
      (authUid != null && authUid!.isNotEmpty) ||
      uid.isNotEmpty;

  factory PrincipalModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedUid = (map['authUid'] as String? ?? map['uid'] as String? ?? '').trim();
    return PrincipalModel(
      id: id ?? (map['id'] as String? ?? ''),
      uid: resolvedUid,
      authUid: resolvedUid.isEmpty ? null : resolvedUid,
      employeeId: (map['employeeId'] as String? ?? '').trim().toUpperCase(),
      name: (map['name'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim().toLowerCase(),
      phone: (map['phone'] as String? ?? '').trim(),
      designation: (map['designation'] as String? ?? 'School Principal').trim(),
      assignedRole: (map['assignedRole'] as String? ?? 'principal').trim().toLowerCase(),
      registrationStatus: (map['registrationStatus'] as String? ??
              (resolvedUid.isNotEmpty ? 'registered' : 'pending'))
          .trim(),
      isActive: map['isActive'] as bool? ?? true,
      photoUrl: map['photoUrl'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    final effectiveUid = (authUid != null && authUid!.isNotEmpty) ? authUid! : uid;
    return {
      'uid': effectiveUid,
      'authUid': effectiveUid.isEmpty ? null : effectiveUid,
      'employeeId': employeeId.trim().toUpperCase(),
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'designation': designation.trim(),
      'assignedRole': 'principal',
      'registrationStatus':
          effectiveUid.isNotEmpty ? 'registered' : registrationStatus,
      'isActive': isActive,
      'photoUrl': photoUrl,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  PrincipalModel copyWith({
    String? id,
    String? uid,
    String? authUid,
    String? employeeId,
    String? name,
    String? email,
    String? phone,
    String? designation,
    String? registrationStatus,
    bool? isActive,
    String? photoUrl,
  }) {
    return PrincipalModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      authUid: authUid ?? this.authUid,
      employeeId: employeeId ?? this.employeeId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      designation: designation ?? this.designation,
      assignedRole: assignedRole,
      registrationStatus: registrationStatus ?? this.registrationStatus,
      isActive: isActive ?? this.isActive,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
