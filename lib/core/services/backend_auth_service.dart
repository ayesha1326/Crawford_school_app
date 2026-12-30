import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:crawford_school_app/core/constants/backend_config.dart';
import 'package:crawford_school_app/core/utils/password_generator.dart';

class BackendAuthException implements Exception {
  final int statusCode;
  final String message;
  final bool isUnavailable;

  const BackendAuthException({
    required this.statusCode,
    required this.message,
    this.isUnavailable = false,
  });

  @override
  String toString() => message;
}

class BackendAuthService {
  BackendAuthService._();

  static Uri _endpoint(String name) {
    final base = BackendConfig.authBackendBaseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/$name');
  }

  static Future<Map<String, dynamic>> _postJson(
    String functionName,
    Map<String, dynamic> body, {
    String? bearerToken,
  }) async {
    final http.Response resp;
    try {
      resp = await http
          .post(
            _endpoint(functionName),
            headers: {
              'Content-Type': 'application/json',
              if (bearerToken != null && bearerToken.isNotEmpty)
                'Authorization': 'Bearer $bearerToken',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));
    } catch (e) {
      throw BackendAuthException(
        statusCode: 0,
        isUnavailable: true,
        message:
            'Authentication backend ($functionName) is unreachable. Deploy Firebase Functions or start the local backend before using username authentication.',
      );
    }

    Map<String, dynamic> parsed = const {};
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map<String, dynamic>) {
        parsed = decoded;
      }
    } catch (_) {}

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return parsed;
    }

    final isNotDeployed = resp.statusCode == 404;
    final msg = (parsed['error'] as String? ?? '').trim().isNotEmpty
        ? (parsed['error'] as String).trim()
        : isNotDeployed
            ? 'Cloud Function "$functionName" is not deployed yet on Firebase project crawford-2169c.'
            : 'Authentication backend rejected the request (HTTP ${resp.statusCode}).';
    throw BackendAuthException(
      statusCode: resp.statusCode,
      isUnavailable: isNotDeployed || resp.statusCode >= 502,
      message: msg,
    );
  }

  /// Authenticates a student strictly with school username + password via Admin SDK.
  /// Returns a Firebase Auth custom token for `signInWithCustomToken`.
  static Future<({String customToken, String uid, String username})>
      studentLoginWithUsername({
    required String username,
    required String password,
  }) async {
    final normalized = AccountCredentialGenerator.normalizeUsername(username);
    final res = await _postJson('studentLogin', {
      'username': normalized,
      'password': password,
    });
    final token = (res['customToken'] as String? ?? '').trim();
    if (token.isEmpty) {
      throw const BackendAuthException(
        statusCode: 500,
        message: 'Backend did not return a valid session token.',
      );
    }
    return (
      customToken: token,
      uid: (res['uid'] as String? ?? '').trim(),
      username: (res['username'] as String? ?? normalized).trim(),
    );
  }

  /// Requests Firebase password reset email delivery to the student's real
  /// registered email resolved securely on the backend from their username.
  static Future<String> requestStudentPasswordReset({
    required String username,
  }) async {
    final normalized = AccountCredentialGenerator.normalizeUsername(username);
    final res = await _postJson('studentPasswordReset', {
      'username': normalized,
    });
    return (res['message'] as String? ?? '').trim().isNotEmpty
        ? (res['message'] as String).trim()
        : 'If an active student account matches that school username, Firebase has sent a password reset link to the registered email address on file.';
  }

  /// Admin-authenticated student account creation through Firebase Admin SDK.
  static Future<({String uid, String username})> adminCreateStudentAccount({
    required String adminIdToken,
    required String studentId,
    required String name,
    required String admissionNumber,
    required String rollNumber,
    required String grade,
    required String section,
    required String academicSession,
    required String realEmail,
    required String password,
    String phone = '',
    String requestedUsername = '',
  }) async {
    final res = await _postJson(
      'adminCreateStudentAccount',
      {
        'studentId': studentId,
        'name': name,
        'admissionNumber': admissionNumber,
        'rollNumber': rollNumber,
        'grade': grade,
        'section': section,
        'academicSession': academicSession,
        'realEmail': realEmail.trim().toLowerCase(),
        'password': password,
        'phone': phone,
        if (requestedUsername.trim().isNotEmpty)
          'username':
              AccountCredentialGenerator.normalizeUsername(requestedUsername),
      },
      bearerToken: adminIdToken,
    );
    return (
      uid: (res['uid'] as String? ?? '').trim(),
      username: (res['username'] as String? ?? '').trim(),
    );
  }

  /// Admin-authenticated teacher account creation through Firebase Admin SDK.
  static Future<String> adminCreateTeacherAccount({
    required String adminIdToken,
    required String teacherId,
    required String employeeId,
    required String name,
    required String realEmail,
    required String password,
    String phone = '',
    String designation = 'Subject Teacher',
  }) async {
    final res = await _postJson(
      'adminCreateTeacherAccount',
      {
        'teacherId': teacherId,
        'employeeId': employeeId,
        'name': name,
        'realEmail': realEmail.trim().toLowerCase(),
        'password': password,
        'phone': phone,
        'designation': designation,
      },
      bearerToken: adminIdToken,
    );
    return (res['uid'] as String? ?? '').trim();
  }

  /// Admin-authenticated additional Admin creation through Firebase Admin SDK.
  static Future<({String uid, String adminId})> adminCreateAdminAccount({
    required String adminIdToken,
    required String name,
    required String realEmail,
    required String password,
    String phone = '',
    String adminId = '',
    String designation = 'School Administrator',
  }) async {
    final res = await _postJson(
      'adminCreateAdminAccount',
      {
        'name': name.trim(),
        'realEmail': realEmail.trim().toLowerCase(),
        'password': password,
        'phone': phone.trim(),
        if (adminId.trim().isNotEmpty) 'adminId': adminId.trim().toUpperCase(),
        'designation': designation.trim().isEmpty
            ? 'School Administrator'
            : designation.trim(),
      },
      bearerToken: adminIdToken,
    );
    return (
      uid: (res['uid'] as String? ?? '').trim(),
      adminId: (res['adminId'] as String? ?? '').trim(),
    );
  }
}
