import 'package:flutter/foundation.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';

/// Base ViewModel providing uniform loading, saving, error, and success states.
abstract class BaseViewModel extends ChangeNotifier {
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void setError(Object error) {
    _errorMessage = FirestoreErrorHandler.messageFromException(error);
    _successMessage = null;
    notifyListeners();
  }

  void setSuccess(String message) {
    _successMessage = message;
    _errorMessage = null;
    notifyListeners();
  }

  Future<T?> runAsync<T>(
    Future<T> Function() action, {
    bool saving = true,
    String? successText,
  }) async {
    if (saving) {
      _isSaving = true;
    } else {
      _isLoading = true;
    }
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await action();
      if (successText != null) {
        _successMessage = successText;
      }
      return result;
    } catch (e) {
      _errorMessage = FirestoreErrorHandler.messageFromException(e);
      return null;
    } finally {
      if (saving) {
        _isSaving = false;
      } else {
        _isLoading = false;
      }
      notifyListeners();
    }
  }
}
