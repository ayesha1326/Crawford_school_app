import 'dart:math';

/// Generates cryptographically random initial passwords and institutional
/// usernames/emails according to Admin School Settings.
class AccountCredentialGenerator {
  AccountCredentialGenerator._();

  static const String _upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const String _lower = 'abcdefghjkmnpqrstuvwxyz';
  static const String _digits = '23456789';
  static const String _symbols = '@#\$%&*!';

  /// Generates a strong initial password (never hardcoded or predictable).
  static String generateSecurePassword({int length = 12}) {
    final rng = Random.secure();
    final chars = <String>[
      _upper[rng.nextInt(_upper.length)],
      _lower[rng.nextInt(_lower.length)],
      _digits[rng.nextInt(_digits.length)],
      _symbols[rng.nextInt(_symbols.length)],
    ];
    const all = '$_upper$_lower$_digits$_symbols';
    for (int i = chars.length; i < length; i++) {
      chars.add(all[rng.nextInt(all.length)]);
    }
    chars.shuffle(rng);
    return chars.join();
  }

  /// Sanitizes a name or identifier into a clean lowercase username token.
  static String buildUsername({
    required String fullName,
    String identifier = '',
    String usernameFormat = '{first}.{last}',
  }) {
    final cleanParts = fullName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final first = cleanParts.isNotEmpty ? cleanParts.first : 'user';
    final last = cleanParts.length > 1 ? cleanParts.last : '';
    final cleanId = identifier
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');

    String raw = usernameFormat
        .replaceAll('{first}', first)
        .replaceAll('{last}', last.isNotEmpty ? last : first)
        .replaceAll('{id}', cleanId.isNotEmpty ? cleanId : first);

    raw = raw.replaceAll(RegExp(r'\.+'), '.').replaceAll(RegExp(r'^\.+|\.+$'), '');
    if (raw.isEmpty) raw = 'user';
    if (cleanId.isNotEmpty && !usernameFormat.contains('{id}')) {
      raw = '$raw.${cleanId.substring(0, cleanId.length > 6 ? 6 : cleanId.length)}';
    }
    return raw;
  }

  /// Formats an official institutional email from configured template & domain.
  static String buildOfficialEmail({
    required String fullName,
    String identifier = '',
    required String domain,
    required String emailFormat,
    required String usernameFormat,
  }) {
    final username = buildUsername(
      fullName: fullName,
      identifier: identifier,
      usernameFormat: usernameFormat,
    );
    final cleanDomain = domain.trim().toLowerCase().isEmpty
        ? 'crawford.edu.pk'
        : domain.trim().toLowerCase().replaceAll('@', '');
    final cleanId = identifier
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');

    return emailFormat
        .replaceAll('{username}', username)
        .replaceAll('{id}', cleanId.isNotEmpty ? cleanId : username)
        .replaceAll('{domain}', cleanDomain)
        .toLowerCase();
  }

  /// Normalizes a student school username consistently (e.g. ` cgs-5-12 ` -> `CGS-5-12`).
  static String normalizeUsername(String raw) {
    return raw
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(RegExp(r'[^A-Z0-9\-_]'), '');
  }

  /// Extracts a compact class token from a grade name (e.g. `Grade 5` -> `5`).
  static String extractClassCode(String grade) {
    final clean = grade.trim().toUpperCase();
    if (clean.isEmpty) return 'GEN';
    final digits = clean.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) return digits;
    if (clean.contains('NURSERY')) return 'NUR';
    if (clean.contains('PREP')) return 'PREP';
    if (clean.contains('KG')) return 'KG';
    if (clean.contains('PLAY')) return 'PG';
    final letters = clean.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return letters.isNotEmpty
        ? letters.substring(0, letters.length > 6 ? 6 : letters.length)
        : 'GEN';
  }

  /// Generates canonical school username: `CGS-<class>-<roll>` (e.g. `CGS-5-12`),
  /// or `CGS-<class><section>-<roll>` when section disambiguation is needed.
  static String buildStudentSchoolUsername({
    required String grade,
    required String rollNumber,
    String? section,
  }) {
    final classCode = extractClassCode(grade);
    final cleanRoll = rollNumber
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final cleanSec = (section ?? '')
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (cleanRoll.isEmpty) return '';
    if (cleanSec.isNotEmpty) {
      return normalizeUsername('CGS-$classCode$cleanSec-$cleanRoll');
    }
    return normalizeUsername('CGS-$classCode-$cleanRoll');
  }

  /// Masks an email address before UI display (e.g. `am***@gmail.com`).
  static String maskEmail(String email) {
    final clean = email.trim().toLowerCase();
    final parts = clean.split('@');
    if (parts.length != 2) return '***';
    final local = parts[0];
    final domain = parts[1];
    final visible =
        local.length <= 2 ? local.substring(0, local.isEmpty ? 0 : 1) : local.substring(0, 2);
    return '$visible***@$domain';
  }
}
