import 'package:intl/intl.dart';

final inrFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

String formatPaise(int paise) => inrFormat.format(paise / 100);

int parseRupeesToPaise(String raw) {
  final cleaned = raw.replaceAll(',', '').replaceAll('₹', '').trim();
  if (cleaned.isEmpty) return 0;
  final value = double.tryParse(cleaned);
  if (value == null) {
    throw FormatException('Not a valid INR amount', raw);
  }
  return (value * 100).round();
}

String ymd(DateTime date) {
  final d = date.toLocal();
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
