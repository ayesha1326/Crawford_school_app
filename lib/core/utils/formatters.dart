import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _currency = NumberFormat('#,##0', 'en_US');
  static final DateFormat _shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _dateKey = DateFormat('yyyy-MM-dd');

  static String pkr(num amount) => 'PKR ${_currency.format(amount)}';

  static String pkrCompact(num amount) {
    if (amount.abs() >= 1000000) {
      return 'PKR ${(amount / 1000000).toStringAsFixed(2)}M';
    }
    if (amount.abs() >= 1000) {
      return 'PKR ${(amount / 1000).toStringAsFixed(1)}K';
    }
    return 'PKR ${_currency.format(amount)}';
  }

  static String formatDate(DateTime? dt) =>
      dt == null ? '—' : _shortDate.format(dt);

  static String formatDateTime(DateTime? dt) =>
      dt == null ? '—' : _dateTime.format(dt);

  static String toDateKey(DateTime dt) => _dateKey.format(dt);

  static DateTime? parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  static String gradeLetter(double percentage) {
    if (percentage >= 90) return 'A*';
    if (percentage >= 80) return 'A';
    if (percentage >= 70) return 'B';
    if (percentage >= 60) return 'C';
    if (percentage >= 50) return 'D';
    return 'F';
  }
}
