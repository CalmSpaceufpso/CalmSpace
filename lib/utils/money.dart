/// 80000 → "$80.000" (pesos colombianos, sin decimales).
String formatCop(num value) {
  final digits = value.round().abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
    grouped.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}\$$grouped';
}
