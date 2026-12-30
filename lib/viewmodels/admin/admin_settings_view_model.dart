import 'package:crawford_school_app/core/constants/admin_security_config.dart';
import 'package:crawford_school_app/core/utils/password_generator.dart';
import 'package:crawford_school_app/data/models/academic_session_model.dart';
import 'package:crawford_school_app/data/models/school_settings_model.dart';
import 'package:crawford_school_app/data/models/section_model.dart';
import 'package:crawford_school_app/data/repositories/settings_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class AdminSettingsViewModel extends BaseViewModel {
  Stream<SchoolSettingsModel> get settingsStream =>
      SettingsRepository.watchSettings();
  Stream<List<AcademicSessionModel>> get sessionsStream =>
      SettingsRepository.watchSessions();
  Stream<List<SectionModel>> watchSections({String? grade}) =>
      SettingsRepository.watchSections(grade: grade);

  Future<SchoolSettingsModel> loadSettings() => SettingsRepository.getSettings();

  Future<bool> saveSettings(SchoolSettingsModel settings) async {
    final res = await runAsync<bool>(
      () async {
        await SettingsRepository.saveSettings(settings);
        return true;
      },
      successText: 'School settings updated successfully.',
    );
    return res ?? false;
  }

  Future<bool> saveSession(AcademicSessionModel session) async {
    final res = await runAsync<bool>(
      () async {
        await SettingsRepository.saveSession(session);
        return true;
      },
      successText: 'Academic session saved.',
    );
    return res ?? false;
  }

  Future<bool> deleteSession(String id) async {
    final res = await runAsync<bool>(
      () async {
        await SettingsRepository.deleteSession(id);
        return true;
      },
      successText: 'Academic session removed.',
    );
    return res ?? false;
  }

  Future<bool> saveSection(SectionModel section) async {
    final res = await runAsync<bool>(
      () async {
        await SettingsRepository.saveSection(section);
        return true;
      },
      successText: 'Section saved.',
    );
    return res ?? false;
  }

  Future<bool> deleteSection(String id) async {
    final res = await runAsync<bool>(
      () async {
        await SettingsRepository.deleteSection(id);
        return true;
      },
      successText: 'Section deleted.',
    );
    return res ?? false;
  }

  String generateEmailForRole({
    required String role,
    required String fullName,
    String identifier = '',
    required SchoolSettingsModel settings,
  }) {
    final template = role == 'teacher'
        ? settings.teacherEmailFormat
        : role == 'parent'
            ? settings.parentEmailFormat
            : settings.studentEmailFormat;
    return AccountCredentialGenerator.buildOfficialEmail(
      fullName: fullName,
      identifier: identifier,
      domain: settings.schoolDomain,
      emailFormat: template,
      usernameFormat: settings.usernameFormat,
    );
  }

  Future<AdminRegistrationPolicy> loadAdminRegistrationPolicy() =>
      SettingsRepository.getAdminRegistrationPolicy();

  Future<bool> saveAdminRegistrationPolicy({
    required bool enabled,
    required bool requireAccessCode,
    String newAccessCode = '',
  }) async {
    final res = await runAsync<bool>(
      () async {
        await SettingsRepository.saveAdminRegistrationPolicy(
          enabled: enabled,
          requireAccessCode: requireAccessCode,
          newAccessCode: newAccessCode,
        );
        return true;
      },
      successText: 'Admin registration security policy updated.',
    );
    return res ?? false;
  }

  String generateInitialPassword() =>
      AccountCredentialGenerator.generateSecurePassword();
}
