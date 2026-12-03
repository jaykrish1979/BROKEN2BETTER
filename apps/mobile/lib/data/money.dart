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

/// Nest `numeric` columns JSON-encode as strings (`"5170.00"`, `"1.0000"`).
/// Never throw: null, garbage, and empty all yield null.
num? asNum(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  if (value is String) {
    final cleaned = value.replaceAll(',', '').replaceAll('₹', '').trim();
    if (cleaned.isEmpty) return null;
    return num.tryParse(cleaned);
  }
  return num.tryParse('$value');
}

int? asInt(dynamic value) => asNum(value)?.round();

double? asDouble(dynamic value) => asNum(value)?.toDouble();

/// Live Nest sends INR as a numeric string (`"5170.00"`), not `amount` paise.
int inrToPaiseValue(dynamic value) {
  final n = asNum(value);
  if (n == null) return 0;
  return (n * 100).round();
}

int paiseFromJson(
  Map<String, dynamic> json, {
  String inrKey = 'amountInr',
  String paiseKey = 'amountPaise',
  List<String> extraInrKeys = const ['limitInr', 'amount'],
  List<String> extraPaiseKeys = const ['shareAmountPaise'],
}) {
  for (final key in [paiseKey, ...extraPaiseKeys]) {
    if (!json.containsKey(key) || json[key] == null) continue;
    final p = asInt(json[key]);
    if (p != null) return p;
  }
  for (final key in [inrKey, ...extraInrKeys]) {
    if (!json.containsKey(key) || json[key] == null) continue;
    return inrToPaiseValue(json[key]);
  }
  return 0;
}

DateTime parseJsonDate(dynamic value, {DateTime? fallback}) {
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.parse(value.trim());
  }
  return fallback ?? DateTime.now();
}

String ymd(DateTime date) {
  final d = date.toLocal();
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
