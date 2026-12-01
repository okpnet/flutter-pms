import 'package:approval_stamp/approval_stamp.dart' show formatDate;

/// 値を、書式で文字にする。
///
/// 書式: 空 = そのまま(日時は `yyyy/MM/dd`)/ `number:N` = 桁区切り + 小数 N 桁(四捨五入)/ `date:パターン` = 日時の書式
/// (`approval_stamp` の `formatDate`。文字列は ISO 8601 として読む)。読めない値は、そのまま文字にする(失敗させない)。
class ValueFormat {
  const ValueFormat._();

  static String format(Object? value, [String format = '']) {
    if (value == null) return '';
    final f = format.trim();
    if (f.startsWith('number:')) {
      final digits = int.tryParse(f.substring(7).trim()) ?? 0;
      final n = value is num ? value : num.tryParse(value.toString());
      return n == null ? value.toString() : _number(n, digits);
    }
    if (f.startsWith('date:')) {
      final d = _date(value);
      return d == null ? value.toString() : formatDate(d, f.substring(5));
    }
    if (value is DateTime) return formatDate(value, 'yyyy/MM/dd');
    return value.toString();
  }

  static DateTime? _date(Object value) =>
      value is DateTime ? value : DateTime.tryParse(value.toString());

  static String _number(num n, int digits) {
    final d = digits.clamp(0, 6);
    final fixed = n.abs().toStringAsFixed(d);
    final dot = fixed.indexOf('.');
    final intPart = dot < 0 ? fixed : fixed.substring(0, dot);
    final frac = dot < 0 ? '' : fixed.substring(dot);
    final grouped = intPart.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    final negative = n < 0 && double.parse(fixed) != 0;
    return '${negative ? '-' : ''}$grouped$frac';
  }
}
