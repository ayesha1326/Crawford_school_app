import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class ParentModel {
  final String id;
  final String uid;
  final String? authUid;
  final String parentCode;
  final String name;
  final String email;
  final String phone;
  final String cnic;
  final String address;
  final String relationship; // 'Father', 'Mother', 'Guardian'
  final List<String> linkedStudentIds;
  final String registrationStatus; // 'pending' | 'registered'
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ParentModel({
    required this.id,
    this.uid = '',
    this.authUid,
    this.parentCode = '',
    required this.name,
    required this.email,
    required this.phone,
    this.cnic = '',
    required this.address,
    this.relationship = 'Father',
    this.linkedStudentIds = const [],
    this.registrationStatus = 'pending',
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  bool get isRegistered =>
      registrationStatus == 'registered' ||
      (authUid != null && authUid!.isNotEmpty) ||
      uid.isNotEmpty;

  factory ParentModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedUid =
        (map['authUid'] as String? ?? map['uid'] as String? ?? '').trim();
    return ParentModel(
      id: id ?? (map['id'] as String? ?? ''),
      uid: resolvedUid,
      authUid: resolvedUid.isEmpty ? null : resolvedUid,
      parentCode: (map['parentCode'] as String? ?? '').trim().toUpperCase(),
      name: (map['name'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim().toLowerCase(),
      phone: (map['phone'] as String? ?? '').trim(),
      cnic: (map['cnic'] as String? ?? '').trim(),
      address: (map['address'] as String? ?? '').trim(),
      relationship: map['relationship'] as String? ?? 'Father',
      linkedStudentIds: List<String>.from(map['linkedStudentIds'] ?? const []),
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
    return {
      'uid': effectiveUid,
      'authUid': effectiveUid.isEmpty ? null : effectiveUid,
      if (parentCode.trim().isNotEmpty)
        'parentCode': parentCode.trim().toUpperCase(),
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'cnic': cnic.trim(),
      'address': address.trim(),
      'relationship': relationship,
      'linkedStudentIds': linkedStudentIds,
      'registrationStatus':
          effectiveUid.isNotEmpty ? 'registered' : registrationStatus,
      'isActive': isActive,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  ParentModel copyWith({
    String? id,
    String? uid,
    String? authUid,
    String? parentCode,
    String? name,
    String? email,
    String? phone,
    String? cnic,
    String? address,
    String? relationship,
    List<String>? linkedStudentIds,
    String? registrationStatus,
    bool? isActive,
  }) {
    return ParentModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      authUid: authUid ?? this.authUid,
      parentCode: parentCode ?? this.parentCode,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      cnic: cnic ?? this.cnic,
      address: address ?? this.address,
      relationship: relationship ?? this.relationship,
      linkedStudentIds: linkedStudentIds ?? this.linkedStudentIds,
      registrationStatus: registrationStatus ?? this.registrationStatus,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
