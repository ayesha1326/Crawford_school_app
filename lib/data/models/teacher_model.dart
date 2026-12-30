import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class Teacher {
  final String id;
  final String uid;
  final String? authUid;
  final String employeeId;
  final String name;
  final String designation;
  final String qualification;
  final String subject;
  final List<String> assignedSubjects;
  final List<String> assignedClasses;
  final String email;
  final String phone;
  final String photoUrl;
  final String joiningDate;
  final double salary;
  final String address;
  final String employmentStatus; // 'Active', 'On Leave', 'Inactive'
  final String registrationStatus; // 'pending' | 'registered'
  final String responsibilities;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Teacher({
    required this.id,
    this.uid = '',
    this.authUid,
    required this.employeeId,
    required this.name,
    this.designation = 'Subject Teacher',
    required this.qualification,
    required this.subject,
    this.assignedSubjects = const [],
    required this.assignedClasses,
    required this.email,
    required this.phone,
    this.photoUrl = '',
    required this.joiningDate,
    required this.salary,
    this.address = '',
    this.employmentStatus = 'Active',
    this.registrationStatus = 'pending',
    this.responsibilities = '',
    this.createdAt,
    this.updatedAt,
  });

  bool get isActive => employmentStatus == 'Active';
  bool get isRegistered =>
      registrationStatus == 'registered' ||
      (authUid != null && authUid!.isNotEmpty) ||
      uid.isNotEmpty;

  factory Teacher.fromMap(Map<String, dynamic> map, {String? id}) {
    final primarySubj = (map['subject'] as String? ?? '').trim();
    final rawSubjects = List<String>.from(map['assignedSubjects'] ?? const []);
    final subjects = rawSubjects.isNotEmpty
        ? rawSubjects
        : (primarySubj.isNotEmpty ? [primarySubj] : <String>[]);
    final resolvedUid =
        (map['authUid'] as String? ?? map['uid'] as String? ?? '').trim();

    return Teacher(
      id: id ?? (map['id'] as String? ?? ''),
      uid: resolvedUid,
      authUid: resolvedUid.isEmpty ? null : resolvedUid,
      employeeId: (map['employeeId'] as String? ?? '').trim().toUpperCase(),
      name: (map['name'] as String? ?? '').trim(),
      designation: (map['designation'] as String? ?? 'Teacher').trim(),
      qualification: (map['qualification'] as String? ?? '').trim(),
      subject: primarySubj,
      assignedSubjects: subjects,
      assignedClasses: List<String>.from(map['assignedClasses'] ?? const []),
      email: (map['email'] as String? ?? '').trim().toLowerCase(),
      phone: (map['phone'] as String? ?? '').trim(),
      photoUrl: map['photoUrl'] as String? ?? '',
      joiningDate: (map['joiningDate'] as String? ?? '').trim(),
      salary: (map['salary'] as num?)?.toDouble() ?? 0.0,
      address: (map['address'] as String? ?? '').trim(),
      employmentStatus: map['employmentStatus'] as String? ?? 'Active',
      registrationStatus: (map['registrationStatus'] as String? ??
              (resolvedUid.isNotEmpty ? 'registered' : 'pending'))
          .trim(),
      responsibilities: map['responsibilities'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    final subjects = assignedSubjects.isNotEmpty
        ? assignedSubjects
        : (subject.trim().isNotEmpty ? [subject.trim()] : <String>[]);
    final effectiveUid =
        (authUid != null && authUid!.isNotEmpty) ? authUid! : uid;

    return {
      'uid': effectiveUid,
      'authUid': effectiveUid.isEmpty ? null : effectiveUid,
      'employeeId': employeeId.trim().toUpperCase(),
      'name': name.trim(),
      'designation': designation.trim(),
      'qualification': qualification.trim(),
      'subject': subject.trim(),
      'assignedSubjects': subjects,
      'assignedClasses': assignedClasses,
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'photoUrl': photoUrl,
      'joiningDate': joiningDate.trim(),
      'salary': salary,
      'address': address.trim(),
      'employmentStatus': employmentStatus,
      'isActive': employmentStatus == 'Active',
      'registrationStatus':
          effectiveUid.isNotEmpty ? 'registered' : registrationStatus,
      'responsibilities': responsibilities.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Teacher copyWith({
    String? id,
    String? uid,
    String? authUid,
    String? employeeId,
    String? name,
    String? designation,
    String? qualification,
    String? subject,
    List<String>? assignedSubjects,
    List<String>? assignedClasses,
    String? email,
    String? phone,
    String? photoUrl,
    String? joiningDate,
    double? salary,
    String? address,
    String? employmentStatus,
    String? registrationStatus,
    String? responsibilities,
  }) {
    return Teacher(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      authUid: authUid ?? this.authUid,
      employeeId: employeeId ?? this.employeeId,
      name: name ?? this.name,
      designation: designation ?? this.designation,
      qualification: qualification ?? this.qualification,
      subject: subject ?? this.subject,
      assignedSubjects: assignedSubjects ?? this.assignedSubjects,
      assignedClasses: assignedClasses ?? this.assignedClasses,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      joiningDate: joiningDate ?? this.joiningDate,
      salary: salary ?? this.salary,
      address: address ?? this.address,
      employmentStatus: employmentStatus ?? this.employmentStatus,
      registrationStatus: registrationStatus ?? this.registrationStatus,
      responsibilities: responsibilities ?? this.responsibilities,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
