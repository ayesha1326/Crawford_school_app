import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/data/models/app_user.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class AuthViewModel extends BaseViewModel {
  Future<AppUser?> signIn({
    required String email,
    required String password,
    PortalRole? expectedRole,
  }) async {
    return runAsync<AppUser>(() async {
      final user = await AuthService.signIn(
        email: email,
        password: password,
        expectedRole: expectedRole,
      );
      await SessionController.instance.setAuthenticatedUser(user);
      return user;
    });
  }

  Future<AppUser?> registerUser({
    required String name,
    required String email,
    required String password,
    required PortalRole role,
    bool retryExistingAuth = false,
  }) async {
    return runAsync<AppUser>(() async {
      final profile = await AuthService.registerWithEmailAndPassword(
        name: name,
        email: email,
        password: password,
        role: role,
        retryExistingAuth: retryExistingAuth,
      );
      if (!profile.isPendingApproval) {
        await SessionController.instance.setAuthenticatedUser(profile);
      }
      return profile;
    });
  }

  Future<AppUser?> registerAdmin({
    required String name,
    required String email,
    required String phone,
    required String password,
    String accessCode = '',
    String designation = 'School Administrator',
    bool retryExistingAuth = false,
  }) async {
    return runAsync<AppUser>(() async {
      final profile = await AuthService.registerAdmin(
        name: name,
        email: email,
        phone: phone,
        password: password,
        accessCode: accessCode,
        designation: designation,
        retryExistingAuth: retryExistingAuth,
      );
      await SessionController.instance.setAuthenticatedUser(profile);
      return profile;
    });
  }

  Future<bool> sendPasswordReset(String email) async {
    final res = await runAsync<bool>(
      () async {
        await AuthService.sendPasswordResetEmail(email);
        return true;
      },
      successText: 'Password reset link sent to $email.',
    );
    return res ?? false;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await runAsync<bool>(
      () async {
        await AuthService.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
        return true;
      },
      successText: 'Your password has been updated securely.',
    );
    return res ?? false;
  }

  Future<void> signOut() async {
    await SessionController.instance.signOut();
    notifyListeners();
  }
}
