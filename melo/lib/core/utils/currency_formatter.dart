import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _formatter = NumberFormat('#,##0.00');

  static String format(num amount) {
    return 'ETB ${_formatter.format(amount)}';
  }
}
