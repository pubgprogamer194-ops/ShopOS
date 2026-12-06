import 'package:intl/intl.dart';

String money(double v, String symbol) {
  final value = v.isNaN ? 0.0 : v;
  final negative = value < 0;
  final abs = value.abs();
  final pattern = (abs - abs.roundToDouble()).abs() < 0.005 ? '#,##0' : '#,##0.00';
  final text = NumberFormat(pattern, 'en').format(abs);
  return '${negative ? '−' : ''}$symbol $text';
}

String plainNumber(double v) {
  final abs = v.abs();
  final pattern = (abs - abs.roundToDouble()).abs() < 0.005 ? '#,##0' : '#,##0.00';
  return NumberFormat(pattern, 'en').format(abs);
}

String clockLabel(DateTime d) => DateFormat('h:mm a', 'en').format(d);

String dayLabel(DateTime d) => DateFormat('d MMM yyyy', 'en').format(d);

String shortDay(DateTime d) => DateFormat('EEE', 'en').format(d);

String dateTimeLabel(DateTime d) =>
    '${DateFormat('d MMM yyyy', 'en').format(d)} · ${DateFormat('h:mm a', 'en').format(d)}';

String durationLabel(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String bytesLabel(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String timeAgo(DateTime d, bool urdu) {
  final diff = DateTime.now().difference(d);
  if (diff.inSeconds < 60) return urdu ? 'ابھی' : 'just now';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return urdu ? '$m منٹ پہلے' : '${m}m ago';
  }
  if (diff.inHours < 24 && sameDay(d, DateTime.now())) {
    return urdu ? '${diff.inHours} گھنٹے پہلے' : '${diff.inHours}h ago';
  }
  if (sameDay(d, DateTime.now().subtract(const Duration(days: 1)))) {
    return urdu ? 'کل' : 'yesterday';
  }
  return dayLabel(d);
}

/// Relative day header used by lists: Today / Yesterday / 12 Nov 2026.
String dayHeading(DateTime d, bool urdu) {
  final now = DateTime.now();
  if (sameDay(d, now)) return urdu ? 'آج' : 'Today';
  if (sameDay(d, now.subtract(const Duration(days: 1)))) return urdu ? 'کل' : 'Yesterday';
  return dateTimeLabel(d).split(' · ').first;
}
