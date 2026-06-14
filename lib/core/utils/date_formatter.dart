import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final _dayMonthYear = DateFormat('MMM dd, yyyy');
  static final _dayMonth = DateFormat('MMM dd');
  static final _dayOfWeek = DateFormat('EEEE, dd');
  static final _monthYear = DateFormat('MMMM yyyy');
  static final _iso = DateFormat('yyyy-MM-dd');
  static final _weekDay = DateFormat('EEE');
  static final _monthShort = DateFormat('MMM');

  static String format(DateTime date) => _dayMonthYear.format(date);
  static String formatShort(DateTime date) => _dayMonth.format(date);
  static String formatGroupHeader(DateTime date) => _dayOfWeek.format(date);
  static String formatMonthYear(DateTime date) => _monthYear.format(date);
  static String toIso(DateTime date) => _iso.format(date);
  static String weekDay(DateTime date) => _weekDay.format(date);
  static String monthShort(DateTime date) => _monthShort.format(date);
  static DateTime fromIso(String value) => _iso.parse(value);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isToday(DateTime date) => isSameDay(date, DateTime.now());

  static bool isYesterday(DateTime date) =>
      isSameDay(date, DateTime.now().subtract(const Duration(days: 1)));

  static String relativeDay(DateTime date) {
    if (isToday(date)) return 'Today';
    if (isYesterday(date)) return 'Yesterday';
    return formatGroupHeader(date);
  }
}
