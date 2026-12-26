import 'package:intl/intl.dart';

class DateUtilsHelper {
  static String formatRelative(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24 && now.day == dt.day) {
      return DateFormat('h:mm a').format(dt);
    }
    if (diff.inHours < 48 && now.difference(dt).inDays <= 1) {
      return 'Yesterday, ${DateFormat('h:mm a').format(dt)}';
    }
    if (now.year == dt.year) {
      return DateFormat('MMM d, h:mm a').format(dt);
    }
    return DateFormat('MMM d, yyyy').format(dt);
  }

  static String formatFull(DateTime dt) =>
      DateFormat('EEE, MMM d, yyyy • h:mm a').format(dt);

  static String formatDateOnly(DateTime dt) =>
      DateFormat('MMM d, yyyy').format(dt);

  static String formatTimeOnly(DateTime dt) => DateFormat('h:mm a').format(dt);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
