import 'package:intl/intl.dart';
import 'app_config.dart';

class Fmt {
  Fmt._();

  static final NumberFormat _money = NumberFormat('#,##0.00');
  static final DateFormat _date = DateFormat('d MMM yyyy');
  static final DateFormat _short = DateFormat('d MMM');

  static String money(double v) => '${AppConfig.currency} ${_money.format(v)}';
  static String date(DateTime d) => _date.format(d);
  static String shortDate(DateTime d) => _short.format(d);
  static String range(DateTime a, DateTime b) => '${shortDate(a)} - ${date(b)}';
}
