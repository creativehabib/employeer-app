import 'package:intl/intl.dart';

/// WhatsApp-style date & time formatting helper (12-hour AM/PM by default,
/// with optional 24-hour mode).
class TimeFormatHelper {
  const TimeFormatHelper._();

  /// Global preference toggled in Community & Privacy Settings (12h AM/PM by default).
  static bool use24HourDefault = false;

  static String formatTime(DateTime dt, {bool? use24Hour}) {
    final pattern = (use24Hour ?? use24HourDefault) ? 'HH:mm' : 'h:mm a';
    return DateFormat(pattern).format(dt);
  }

  /// For Calls tab & Call Info rows:
  /// - Today, 8:37 PM
  /// - Yesterday, 8:37 PM
  /// - 20 Dec 2026, 8:37 PM
  static String formatCallTimestamp(
    DateTime dt, {
    required bool bn,
    bool? use24Hour,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final time = formatTime(dt, use24Hour: use24Hour);
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) {
      return bn ? 'আজ, $time' : 'Today, $time';
    }
    if (diffDays == 1) {
      return bn ? 'গতকাল, $time' : 'Yesterday, $time';
    }
    final date = DateFormat('d MMM yyyy').format(dt);
    return '$date, $time';
  }

  /// Compact label for Chats list trailing time:
  /// - 8:37 PM (today)
  /// - Yesterday (yesterday)
  /// - 20 Dec (same year) / 20 Dec 2025 (older year)
  static String formatChatListTime(
    DateTime dt, {
    required bool bn,
    bool? use24Hour,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) {
      return formatTime(dt, use24Hour: use24Hour);
    }
    if (diffDays == 1) {
      return bn ? 'গতকাল' : 'Yesterday';
    }
    if (dt.year == ref.year) {
      return DateFormat('d MMM').format(dt);
    }
    return DateFormat('d MMM yyyy').format(dt);
  }
}
