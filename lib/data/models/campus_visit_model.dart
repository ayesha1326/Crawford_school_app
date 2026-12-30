import 'package:cloud_firestore/cloud_firestore.dart';

class CampusVisitModel {
  final String id;
  final String passNumber;
  final String parentName;
  final String phone;
  final String email;
  final String visitDate;
  final String timeSlot;
  final String gradeLevel;
  final int visitorCount;
  final List<String> areasOfInterest;
  final String notes;
  final String status;

  const CampusVisitModel({
    this.id = '',
    required this.passNumber,
    required this.parentName,
    required this.phone,
    required this.email,
    required this.visitDate,
    required this.timeSlot,
    required this.gradeLevel,
    required this.visitorCount,
    this.areasOfInterest = const [],
    this.notes = '',
    this.status = 'scheduled',
  });

  Map<String, dynamic> toMap() {
    return {
      'passNumber': passNumber,
      'parentName': parentName.trim(),
      'phone': phone.trim(),
      'email': email.trim().toLowerCase(),
      'visitDate': visitDate.trim(),
      'timeSlot': timeSlot.trim(),
      'gradeLevel': gradeLevel,
      'visitorCount': visitorCount,
      'areasOfInterest': areasOfInterest,
      'notes': notes.trim(),
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
