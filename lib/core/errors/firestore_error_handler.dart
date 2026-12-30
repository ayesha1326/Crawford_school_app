import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Converts Firebase and network exceptions into clean, actionable messages
/// and logs the underlying Firebase code for diagnostics.
class FirestoreErrorHandler {
  FirestoreErrorHandler._();

  static String messageFromException(Object error) {
    if (error is FirebaseAuthException) {
      debugPrint('[FirebaseAuthError] code=${error.code} message=${error.message}');
      switch (error.code) {
        case 'user-not-found':
        case 'invalid-credential':
          return 'Invalid email or password. Please verify your credentials.';
        case 'wrong-password':
          return 'Incorrect password. Please try again.';
        case 'invalid-email':
          return 'The email address format is invalid.';
        case 'user-disabled':
          return 'This account has been deactivated. Contact School Administration.';
        case 'email-already-in-use':
          return 'Your account is already registered. Please log in.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'too-many-requests':
          return 'Too many failed attempts. Please wait a moment and try again.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network and try again.';
        case 'operation-not-allowed':
          return 'Email/password sign-in is not enabled in Firebase Console.';
        default:
          return error.message ?? 'Authentication failed (${error.code}).';
      }
    }

    if (error is FirebaseException) {
      debugPrint(
        '[FirestoreError] plugin=${error.plugin} code=${error.code} message=${error.message}',
      );
      switch (error.code) {
        case 'permission-denied':
          return 'Permission denied (permission-denied): Your account or security rules do not allow accessing this collection.';
        case 'unauthenticated':
          return 'Session required (unauthenticated): Please log in again to access school records.';
        case 'unavailable':
        case 'network-request-failed':
          return 'Service unavailable (unavailable): Unable to reach Firebase. Check your internet connection and retry.';
        case 'not-found':
          return 'Record not found (not-found): The requested Firestore document does not exist.';
        case 'already-exists':
          return 'Duplicate record (already-exists): This record already exists.';
        case 'failed-precondition':
          return 'Index or precondition required (failed-precondition): ${error.message ?? "Create the required Firestore composite index or verify Firebase initialization."}';
        case 'invalid-argument':
          return 'Invalid query or data format (invalid-argument): ${error.message ?? "Please verify submitted values."}';
        default:
          return '${error.code}: ${error.message ?? "Database request failed."}';
      }
    }

    debugPrint('[AppError] $error');
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    if (text.startsWith('StateError: ')) {
      return text.substring('StateError: '.length);
    }
    return text;
  }
}
