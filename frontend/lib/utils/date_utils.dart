import 'package:intl/intl.dart';

/// Helpers for consistent date formatting across the app.
DateTime initialDateFrom(String value) {
  final parsed = DateTime.tryParse(value);
  return parsed ?? DateTime.now();
}

/// Format a date as YYYY-MM-DD (backend expects ISO date strings).
String formatIsoDate(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Format server date strings for human-friendly display.
String formatDisplayDate(String raw) {
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) {
    return raw;
  }
  return DateFormat('d MMMM y').format(parsed);
}
