import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class StaffModel {
  final String id;
  final String name;
  final String employeeId;
  final String department;
  final String designation;
  final String phone;
  final String email;
  final double salary;
  final String joiningDate;
  final String photoUrl;
  final String employmentStatus; // 'Active', 'On Leave', 'Inactive'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StaffModel({
    required this.id,
    required this.name,
    required this.employeeId,
    required this.department,
    required this.designation,
    required this.phone,
    this.email = '',
    required this.salary,
    required this.joiningDate,
    this.photoUrl = '',
    this.employmentStatus = 'Active',
    this.createdAt,
    this.updatedAt,
  });

  factory StaffModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return StaffModel(
      id: id ?? (map['id'] as String? ?? ''),
      name: (map['name'] as String? ?? '').trim(),
      employeeId: (map['employeeId'] as String? ?? '').trim(),
      department: (map['department'] as String? ?? '').trim(),
      designation: (map['designation'] as String? ?? '').trim(),
      phone: (map['phone'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim(),
      salary: (map['salary'] as num?)?.toDouble() ?? 0.0,
      joiningDate: (map['joiningDate'] as String? ?? '').trim(),
      photoUrl: map['photoUrl'] as String? ?? '',
      employmentStatus: map['employmentStatus'] as String? ?? 'Active',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'name': name.trim(),
      'employeeId': employeeId.trim().toUpperCase(),
      'department': department.trim(),
      'designation': designation.trim(),
      'phone': phone.trim(),
      'email': email.trim().toLowerCase(),
      'salary': salary,
      'joiningDate': joiningDate.trim(),
      'photoUrl': photoUrl,
      'employmentStatus': employmentStatus,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  StaffModel copyWith({
    String? id,
    String? name,
    String? employeeId,
    String? department,
    String? designation,
    String? phone,
    String? email,
    double? salary,
    String? joiningDate,
    String? photoUrl,
    String? employmentStatus,
  }) {
    return StaffModel(
      id: id ?? this.id,
      name: name ?? this.name,
      employeeId: employeeId ?? this.employeeId,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      salary: salary ?? this.salary,
      joiningDate: joiningDate ?? this.joiningDate,
      photoUrl: photoUrl ?? this.photoUrl,
      employmentStatus: employmentStatus ?? this.employmentStatus,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
