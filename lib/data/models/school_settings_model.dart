import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class SchoolSettingsModel {
  final String id;
  final String schoolName;
  final String schoolDomain;
  final String studentEmailFormat;
  final String teacherEmailFormat;
  final String parentEmailFormat;
  final String usernameFormat;
  final String currentSession;
  final String attendanceMode; // 'daily' | 'subject_period'
  final bool allowStudentAssignmentSubmission;
  final bool autoPublishTeacherMarks;
  final String schoolPhone;
  final String schoolEmail;
  final String schoolAddress;
  final DateTime? updatedAt;

  const SchoolSettingsModel({
    this.id = 'general',
    this.schoolName = AppConstants.appName,
    this.schoolDomain = 'crawford.edu.pk',
    this.studentEmailFormat = '{username}@{domain}',
    this.teacherEmailFormat = '{username}@{domain}',
    this.parentEmailFormat = '{username}.parent@{domain}',
    this.usernameFormat = '{first}.{last}',
    this.currentSession = AppConstants.currentSession,
    this.attendanceMode = 'daily',
    this.allowStudentAssignmentSubmission = true,
    this.autoPublishTeacherMarks = true,
    this.schoolPhone = AppConstants.schoolPhone,
    this.schoolEmail = AppConstants.schoolEmail,
    this.schoolAddress = AppConstants.schoolAddress,
    this.updatedAt,
  });

  factory SchoolSettingsModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return SchoolSettingsModel(
      id: id ?? 'general',
      schoolName: (map['schoolName'] as String? ?? AppConstants.appName).trim(),
      schoolDomain:
          (map['schoolDomain'] as String? ?? 'crawford.edu.pk').trim(),
      studentEmailFormat:
          (map['studentEmailFormat'] as String? ?? '{username}@{domain}')
              .trim(),
      teacherEmailFormat:
          (map['teacherEmailFormat'] as String? ?? '{username}@{domain}')
              .trim(),
      parentEmailFormat: (map['parentEmailFormat'] as String? ??
              '{username}.parent@{domain}')
          .trim(),
      usernameFormat:
          (map['usernameFormat'] as String? ?? '{first}.{last}').trim(),
      currentSession:
          (map['currentSession'] as String? ?? AppConstants.currentSession)
              .trim(),
      attendanceMode: (map['attendanceMode'] as String? ?? 'daily').trim(),
      allowStudentAssignmentSubmission:
          map['allowStudentAssignmentSubmission'] as bool? ?? true,
      autoPublishTeacherMarks:
          map['autoPublishTeacherMarks'] as bool? ?? true,
      schoolPhone:
          (map['schoolPhone'] as String? ?? AppConstants.schoolPhone).trim(),
      schoolEmail:
          (map['schoolEmail'] as String? ?? AppConstants.schoolEmail).trim(),
      schoolAddress:
          (map['schoolAddress'] as String? ?? AppConstants.schoolAddress)
              .trim(),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'schoolName': schoolName.trim(),
      'schoolDomain': schoolDomain.trim().toLowerCase(),
      'studentEmailFormat': studentEmailFormat.trim(),
      'teacherEmailFormat': teacherEmailFormat.trim(),
      'parentEmailFormat': parentEmailFormat.trim(),
      'usernameFormat': usernameFormat.trim(),
      'currentSession': currentSession.trim(),
      'attendanceMode': attendanceMode,
      'allowStudentAssignmentSubmission': allowStudentAssignmentSubmission,
      'autoPublishTeacherMarks': autoPublishTeacherMarks,
      'schoolPhone': schoolPhone.trim(),
      'schoolEmail': schoolEmail.trim(),
      'schoolAddress': schoolAddress.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  SchoolSettingsModel copyWith({
    String? schoolName,
    String? schoolDomain,
    String? studentEmailFormat,
    String? teacherEmailFormat,
    String? parentEmailFormat,
    String? usernameFormat,
    String? currentSession,
    String? attendanceMode,
    bool? allowStudentAssignmentSubmission,
    bool? autoPublishTeacherMarks,
    String? schoolPhone,
    String? schoolEmail,
    String? schoolAddress,
  }) {
    return SchoolSettingsModel(
      id: id,
      schoolName: schoolName ?? this.schoolName,
      schoolDomain: schoolDomain ?? this.schoolDomain,
      studentEmailFormat: studentEmailFormat ?? this.studentEmailFormat,
      teacherEmailFormat: teacherEmailFormat ?? this.teacherEmailFormat,
      parentEmailFormat: parentEmailFormat ?? this.parentEmailFormat,
      usernameFormat: usernameFormat ?? this.usernameFormat,
      currentSession: currentSession ?? this.currentSession,
      attendanceMode: attendanceMode ?? this.attendanceMode,
      allowStudentAssignmentSubmission: allowStudentAssignmentSubmission ??
          this.allowStudentAssignmentSubmission,
      autoPublishTeacherMarks:
          autoPublishTeacherMarks ?? this.autoPublishTeacherMarks,
      schoolPhone: schoolPhone ?? this.schoolPhone,
      schoolEmail: schoolEmail ?? this.schoolEmail,
      schoolAddress: schoolAddress ?? this.schoolAddress,
      updatedAt: updatedAt,
    );
  }
}
