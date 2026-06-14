import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final _formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
  static final _compactFormatter = NumberFormat.compactCurrency(symbol: '\$', decimalDigits: 1);

  static String format(double amount) => _formatter.format(amount);

  static String formatCompact(double amount) {
    if (amount >= 10000) return _compactFormatter.format(amount);
    return _formatter.format(amount);
  }

  static String formatNegative(double amount) => '-${_formatter.format(amount)}';

  static double tryParse(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(cleaned) ?? 0.0;
  }
}
