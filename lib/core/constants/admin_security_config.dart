/// Independent, configurable security settings for Admin Portal registration.
///
/// Zero dependency on any previous or deleted Initial Admin account.
/// - By default, when no active Admin exists (`system_config/admin_registration`
///   is absent or `enabled == true`) and no custom access code is configured,
///   the first Administrator can register directly without guessing any hidden code.
/// - After the first Admin registers, `system_config/admin_registration` is
///   locked (`enabled: false`, `primaryAdminUid: <uid>`), requiring additional
///   Admins to be created through the authorized Admin Dashboard workflow.
/// - An Access Code can be configured independently at build time via:
///     `--dart-define=ADMIN_REGISTRATION_CODE=<your-secret>`
///   or at runtime inside **Admin -> School Settings -> Admin Registration Security**
///   (stored in `system_config/admin_registration` and
///   `system_config/admin_registration_secret`).
class AdminSecurityConfig {
  AdminSecurityConfig._();

  static const bool defaultRegistrationEnabled = bool.fromEnvironment(
    'ADMIN_REGISTRATION_ENABLED',
    defaultValue: true,
  );

  /// Optional compile-time Access Code (`--dart-define=ADMIN_REGISTRATION_CODE=...`).
  /// Empty by default so first-Admin setup never rejects registration with an
  /// undocumented hardcoded secret.
  static const String configuredRegistrationCode = String.fromEnvironment(
    'ADMIN_REGISTRATION_CODE',
    defaultValue: '',
  );

  static bool get hasBuildTimeAccessCode =>
      configuredRegistrationCode.trim().isNotEmpty;
}

class AdminRegistrationPolicy {
  final bool enabled;
  final bool requireAccessCode;
  final bool useCustomSecret;
  final String primaryAdminUid;

  const AdminRegistrationPolicy({
    required this.enabled,
    required this.requireAccessCode,
    required this.useCustomSecret,
    this.primaryAdminUid = '',
  });

  factory AdminRegistrationPolicy.defaults() => AdminRegistrationPolicy(
        enabled: AdminSecurityConfig.defaultRegistrationEnabled,
        requireAccessCode: AdminSecurityConfig.hasBuildTimeAccessCode,
        useCustomSecret: false,
      );

  factory AdminRegistrationPolicy.fromMap(Map<String, dynamic> map) {
    final useCustomSecret = map['useCustomSecret'] as bool? ?? false;
    final hasExplicitCodeRequirement = map['requireAccessCode'] as bool? ?? false;
    return AdminRegistrationPolicy(
      enabled: map['enabled'] as bool? ??
          AdminSecurityConfig.defaultRegistrationEnabled,
      requireAccessCode: (hasExplicitCodeRequirement && useCustomSecret) ||
          AdminSecurityConfig.hasBuildTimeAccessCode,
      useCustomSecret: useCustomSecret,
      primaryAdminUid: (map['primaryAdminUid'] as String? ?? '').trim(),
    );
  }
}
