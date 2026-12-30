import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:crawford_school_app/core/services/firebase_options.dart';

/// Centralized Firebase initialization and instance access.
/// Never relies on a stale boolean flag; always checks `Firebase.apps`.
class FirebaseInitializer {
  FirebaseInitializer._();

  static String? _lastError;
  static Future<FirebaseApp>? _pendingInit;

  static String? get initError => _lastError;

  /// True only if the `[DEFAULT]` Firebase app actually exists in `Firebase.apps`.
  static bool get isInitialized =>
      Firebase.apps.any((app) => app.name == defaultFirebaseAppName);

  /// Initializes the `[DEFAULT]` Firebase app once using `DefaultFirebaseOptions.currentPlatform`.
  /// Throws the actual error if initialization fails or the platform is unsupported.
  static Future<FirebaseApp> ensureInitialized() async {
    if (isInitialized) {
      _lastError = null;
      return Firebase.app();
    }

    if (_pendingInit != null) {
      return _pendingInit!;
    }

    _pendingInit = () async {
      try {
        final app = await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        _lastError = null;
        return app;
      } on FirebaseException catch (e) {
        if (e.code == 'duplicate-app') {
          _lastError = null;
          return Firebase.app();
        }
        _lastError = '${e.code}: ${e.message ?? e.toString()}';
        rethrow;
      } catch (e) {
        _lastError = e.toString();
        rethrow;
      } finally {
        _pendingInit = null;
      }
    }();

    return _pendingInit!;
  }

  /// Safe initializer for `main()` that records any error so the UI can show it clearly.
  static Future<bool> initialize() async {
    try {
      await ensureInitialized();
      return true;
    } catch (e) {
      _lastError = e.toString();
      return false;
    }
  }

  static FirebaseApp get defaultApp {
    if (!isInitialized) {
      throw StateError(
        _lastError ??
            'Firebase is not initialized. Please restart the app or check Firebase configuration.',
      );
    }
    return Firebase.app();
  }

  static FirebaseAuth get auth => FirebaseAuth.instanceFor(app: defaultApp);

  static FirebaseFirestore get firestore =>
      FirebaseFirestore.instanceFor(app: defaultApp);

  static FirebaseStorage get storage =>
      FirebaseStorage.instanceFor(app: defaultApp);
}
