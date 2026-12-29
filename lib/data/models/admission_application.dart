import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

enum AdmissionStatus { pending, underReview, approved, rejected }

class AdmissionApplication {
  final String id;
  final String applicationNumber;
  final String studentFullName;
  final String dateOfBirth;
  final String gender;
  final String applyingGrade;
  final String fatherName;
  final String guardianContact;
  final String guardianEmail;
  final String address;
  final String previousSchool;
  final String submissionDate;
  final AdmissionStatus status;
  final String remarks;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AdmissionApplication({
    this.id = '',
    required this.applicationNumber,
    required this.studentFullName,
    required this.dateOfBirth,
    required this.gender,
    required this.applyingGrade,
    required this.fatherName,
    required this.guardianContact,
    required this.guardianEmail,
    required this.address,
    required this.previousSchool,
    required this.submissionDate,
    this.status = AdmissionStatus.pending,
    this.remarks = 'Application received and queued for review.',
    this.createdAt,
    this.updatedAt,
  });

  factory AdmissionApplication.fromMap(Map<String, dynamic> map, {String? id}) {
    final stStr = (map['status'] as String? ?? 'pending').toLowerCase();
    final st = AdmissionStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == stStr,
      orElse: () => AdmissionStatus.pending,
    );
    return AdmissionApplication(
      id: id ?? (map['id'] as String? ?? ''),
      applicationNumber: map['applicationNumber'] as String? ?? '',
      studentFullName: map['studentFullName'] as String? ?? '',
      dateOfBirth: map['dateOfBirth'] as String? ?? '',
      gender: map['gender'] as String? ?? 'Female',
      applyingGrade: map['applyingGrade'] as String? ?? 'Grade 1',
      fatherName: map['fatherName'] as String? ?? '',
      guardianContact: map['guardianContact'] as String? ?? '',
      guardianEmail: map['guardianEmail'] as String? ?? '',
      address: map['address'] as String? ?? '',
      previousSchool: map['previousSchool'] as String? ?? '',
      submissionDate: map['submissionDate'] as String? ?? '',
      status: st,
      remarks: map['remarks'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'applicationNumber': applicationNumber,
      'studentFullName': studentFullName.trim(),
      'dateOfBirth': dateOfBirth.trim(),
      'gender': gender,
      'applyingGrade': applyingGrade,
      'fatherName': fatherName.trim(),
      'guardianContact': guardianContact.trim(),
      'guardianEmail': guardianEmail.trim().toLowerCase(),
      'address': address.trim(),
      'previousSchool': previousSchool.trim(),
      'submissionDate': submissionDate.trim(),
      'status': status.name,
      'remarks': remarks.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
