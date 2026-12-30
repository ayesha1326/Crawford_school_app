import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class AdminRecordModel {
  final String id;
  final String uid;
  final String? authUid;
  final String adminId;
  final String name;
  final String email;
  final String phone;
  final String designation;
  final bool isSuperAdmin;
  final bool allowRegistration;
  final String registrationStatus; // 'pending' | 'registered'
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AdminRecordModel({
    required this.id,
    this.uid = '',
    this.authUid,
    required this.adminId,
    required this.name,
    required this.email,
    required this.phone,
    this.designation = 'School Administrator',
    this.isSuperAdmin = false,
    this.allowRegistration = true,
    this.registrationStatus = 'pending',
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory AdminRecordModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedUid =
        (map['authUid'] as String? ?? map['uid'] as String? ?? '').trim();
    return AdminRecordModel(
      id: id ?? (map['id'] as String? ?? ''),
      uid: resolvedUid,
      authUid: resolvedUid.isEmpty ? null : resolvedUid,
      adminId: (map['adminId'] as String? ?? map['employeeId'] as String? ?? '')
          .trim()
          .toUpperCase(),
      name: (map['name'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim().toLowerCase(),
      phone: (map['phone'] as String? ?? '').trim(),
      designation:
          (map['designation'] as String? ?? 'School Administrator').trim(),
      isSuperAdmin: map['isSuperAdmin'] as bool? ?? false,
      allowRegistration: map['allowRegistration'] as bool? ?? true,
      registrationStatus: (map['registrationStatus'] as String? ??
              (resolvedUid.isNotEmpty ? 'registered' : 'pending'))
          .trim(),
      isActive: map['isActive'] as bool? ?? true,
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    final effectiveUid =
        (authUid != null && authUid!.isNotEmpty) ? authUid! : uid;
    final code = adminId.trim().toUpperCase();
    return {
      'uid': effectiveUid,
      'authUid': effectiveUid.isEmpty ? null : effectiveUid,
      'adminId': code,
      'employeeId': code,
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'designation': designation.trim(),
      'role': 'admin',
      'isSuperAdmin': isSuperAdmin,
      'allowRegistration': allowRegistration,
      'registrationStatus':
          effectiveUid.isNotEmpty ? 'registered' : registrationStatus,
      'isActive': isActive,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
