import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class Student {
  final String id;
  final String uid;
  final String? authUid;
  final String name;
  final String studentCode;
  final String admissionNumber;
  final String rollNumber;
  final String photoUrl;
  final String dateOfBirth;
  final String gender;
  final String grade;
  final String section;
  final String classId;
  final String sectionId;
  final String academicSession;
  final String admissionDate;
  final String username;
  final String studentEmail;
  final String parentId;
  final List<String> parentIds;
  final String parentName;
  final String parentEmail;
  final String parentPhone;
  final String address;
  final String emergencyContact;
  final String medicalNotes;
  final String bloodGroup;
  final String status; // 'Active', 'Inactive', 'Graduated', 'Transferred'
  final String registrationStatus; // 'pending' | 'registered'
  final double monthlyFee;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Student({
    required this.id,
    this.uid = '',
    this.authUid,
    required this.name,
    this.studentCode = '',
    required this.admissionNumber,
    required this.rollNumber,
    this.photoUrl = '',
    this.dateOfBirth = '',
    this.gender = 'Female',
    required this.grade,
    required this.section,
    this.classId = '',
    this.sectionId = '',
    this.academicSession = '2026-2027',
    this.admissionDate = '',
    this.username = '',
    this.studentEmail = '',
    this.parentId = '',
    this.parentIds = const [],
    required this.parentName,
    this.parentEmail = '',
    required this.parentPhone,
    required this.address,
    required this.emergencyContact,
    this.medicalNotes = '',
    this.bloodGroup = 'O+',
    this.status = 'Active',
    this.registrationStatus = 'pending',
    this.monthlyFee = 12000.0,
    this.createdBy = '',
    this.createdAt,
    this.updatedAt,
  });

  String get classDisplay => '$grade-$section';
  String get effectiveStudentCode =>
      studentCode.trim().isNotEmpty ? studentCode.trim().toUpperCase() : admissionNumber.trim().toUpperCase();
  bool get isActive => status == 'Active';
  bool get isRegistered =>
      registrationStatus == 'registered' ||
      (authUid != null && authUid!.isNotEmpty) ||
      uid.isNotEmpty;

  factory Student.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedUid =
        (map['authUid'] as String? ?? map['uid'] as String? ?? '').trim();
    final primaryParentId = (map['parentId'] as String? ?? '').trim();
    final rawParentIds = List<String>.from(map['parentIds'] ?? const []);
    final mergedParentIds = <String>{
      if (primaryParentId.isNotEmpty) primaryParentId,
      ...rawParentIds.where((e) => e.trim().isNotEmpty),
    }.toList();
    final admNo = (map['admissionNumber'] as String? ?? '').trim();
    final rawCode = (map['studentCode'] as String? ?? '').trim();
    final gradeVal = (map['grade'] as String? ?? '').trim();
    final sectionVal = (map['section'] as String? ?? '').trim();
    final rawClassId = (map['classId'] as String? ?? '').trim();
    final rawSectionId = (map['sectionId'] as String? ?? '').trim();

    return Student(
      id: id ?? (map['id'] as String? ?? ''),
      uid: resolvedUid,
      authUid: resolvedUid.isEmpty ? null : resolvedUid,
      name: (map['name'] as String? ?? '').trim(),
      studentCode: rawCode.isNotEmpty ? rawCode.toUpperCase() : admNo.toUpperCase(),
      admissionNumber: admNo,
      rollNumber: (map['rollNumber'] as String? ?? '').trim(),
      photoUrl: map['photoUrl'] as String? ?? '',
      dateOfBirth: map['dateOfBirth'] as String? ?? '',
      gender: map['gender'] as String? ?? 'Female',
      grade: gradeVal,
      section: sectionVal,
      classId: rawClassId.isNotEmpty
          ? rawClassId
          : (gradeVal.isNotEmpty ? '$gradeVal-$sectionVal' : ''),
      sectionId: rawSectionId.isNotEmpty ? rawSectionId : sectionVal,
      academicSession: map['academicSession'] as String? ?? '2026-2027',
      admissionDate: map['admissionDate'] as String? ?? '',
      username: (map['username'] as String? ?? '').trim().toUpperCase(),
      studentEmail: (map['studentEmail'] as String? ?? '').trim().toLowerCase(),
      parentId: primaryParentId.isNotEmpty
          ? primaryParentId
          : (mergedParentIds.isNotEmpty ? mergedParentIds.first : ''),
      parentIds: mergedParentIds,
      parentName: (map['parentName'] as String? ?? '').trim(),
      parentEmail: (map['parentEmail'] as String? ?? '').trim().toLowerCase(),
      parentPhone: (map['parentPhone'] as String? ?? '').trim(),
      address: (map['address'] as String? ?? '').trim(),
      emergencyContact: (map['emergencyContact'] as String? ?? '').trim(),
      medicalNotes: map['medicalNotes'] as String? ?? '',
      bloodGroup: map['bloodGroup'] as String? ?? 'O+',
      status: map['status'] as String? ?? 'Active',
      registrationStatus: (map['registrationStatus'] as String? ??
              (resolvedUid.isNotEmpty ? 'registered' : 'pending'))
          .trim(),
      monthlyFee: (map['monthlyFee'] as num?)?.toDouble() ?? 12000.0,
      createdBy: map['createdBy'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    final effectiveUid =
        (authUid != null && authUid!.isNotEmpty) ? authUid! : uid;
    final admUpper = admissionNumber.trim().toUpperCase();
    final codeUpper = studentCode.trim().isNotEmpty
        ? studentCode.trim().toUpperCase()
        : admUpper;
    final mergedParents = <String>{
      if (parentId.trim().isNotEmpty) parentId.trim(),
      ...parentIds.where((e) => e.trim().isNotEmpty),
    }.toList();

    return {
      'uid': effectiveUid,
      'authUid': effectiveUid.isEmpty ? null : effectiveUid,
      'name': name.trim(),
      'studentCode': codeUpper,
      'admissionNumber': admUpper,
      'rollNumber': rollNumber.trim(),
      'photoUrl': photoUrl,
      'dateOfBirth': dateOfBirth.trim(),
      'gender': gender,
      'grade': grade,
      'section': section,
      'classId': classId.trim().isNotEmpty ? classId.trim() : '$grade-$section',
      'sectionId': sectionId.trim().isNotEmpty ? sectionId.trim() : section,
      'classKey': '$grade-$section',
      'academicSession': academicSession.trim(),
      'admissionDate': admissionDate.trim(),
      'username': username.trim().toUpperCase(),
      'studentEmail': studentEmail.trim().toLowerCase(),
      'parentId': parentId.trim().isNotEmpty
          ? parentId.trim()
          : (mergedParents.isNotEmpty ? mergedParents.first : ''),
      'parentIds': mergedParents,
      'parentName': parentName.trim(),
      'parentEmail': parentEmail.trim().toLowerCase(),
      'parentPhone': parentPhone.trim(),
      'address': address.trim(),
      'emergencyContact': emergencyContact.trim(),
      'medicalNotes': medicalNotes.trim(),
      'bloodGroup': bloodGroup,
      'status': status,
      'isActive': status == 'Active',
      'registrationStatus':
          effectiveUid.isNotEmpty ? 'registered' : registrationStatus,
      'monthlyFee': monthlyFee,
      'createdBy': createdBy,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Student copyWith({
    String? id,
    String? uid,
    String? authUid,
    String? name,
    String? studentCode,
    String? admissionNumber,
    String? rollNumber,
    String? photoUrl,
    String? dateOfBirth,
    String? gender,
    String? grade,
    String? section,
    String? classId,
    String? sectionId,
    String? academicSession,
    String? admissionDate,
    String? username,
    String? studentEmail,
    String? parentId,
    List<String>? parentIds,
    String? parentName,
    String? parentEmail,
    String? parentPhone,
    String? address,
    String? emergencyContact,
    String? medicalNotes,
    String? bloodGroup,
    String? status,
    String? registrationStatus,
    double? monthlyFee,
    String? createdBy,
  }) {
    return Student(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      authUid: authUid ?? this.authUid,
      name: name ?? this.name,
      studentCode: studentCode ?? this.studentCode,
      admissionNumber: admissionNumber ?? this.admissionNumber,
      rollNumber: rollNumber ?? this.rollNumber,
      photoUrl: photoUrl ?? this.photoUrl,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      grade: grade ?? this.grade,
      section: section ?? this.section,
      classId: classId ?? this.classId,
      sectionId: sectionId ?? this.sectionId,
      academicSession: academicSession ?? this.academicSession,
      admissionDate: admissionDate ?? this.admissionDate,
      username: username ?? this.username,
      studentEmail: studentEmail ?? this.studentEmail,
      parentId: parentId ?? this.parentId,
      parentIds: parentIds ?? this.parentIds,
      parentName: parentName ?? this.parentName,
      parentEmail: parentEmail ?? this.parentEmail,
      parentPhone: parentPhone ?? this.parentPhone,
      address: address ?? this.address,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      medicalNotes: medicalNotes ?? this.medicalNotes,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      status: status ?? this.status,
      registrationStatus: registrationStatus ?? this.registrationStatus,
      monthlyFee: monthlyFee ?? this.monthlyFee,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
