/// Formats integer euros the way the screens do: `14.476 €`, `+1.450 €`.
abstract final class MoneyFormat {
  static String amount(int value, {bool signed = false}) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    final sign = negative ? '-' : (signed ? '+' : '');
    return '$sign$buffer €';
  }
}
