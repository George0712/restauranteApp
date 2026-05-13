import 'package:intl/intl.dart';
import 'package:restaurante_app/core/value_objects/value_objects.dart';

class CurrencyFormatter {
  static final NumberFormat _formatter = NumberFormat('#,##0', 'es_CO');

  /// Formatea un número double a moneda colombiana (COP)
  /// Ejemplo: 15000.0 -> $15.000
  static String format(dynamic value) {
    if (value is MoneyAmount) {
      return '\$${_formatter.format(value.value)}';
    }
    if (value is num) {
      return '\$${_formatter.format(value)}';
    }
    return value.toString();
  }

  /// Formatea un número int a moneda colombiana (COP)
  /// Ejemplo: 15000 -> $15.000
  static String formatInt(int value) {
    return '\$${_formatter.format(value)}';
  }
}
