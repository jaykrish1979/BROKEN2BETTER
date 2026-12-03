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

/// Live Nest sends INR as a numeric string (`"5170.00"`), not `amount` paise.
int inrToPaiseValue(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value * 100;
  if (value is num) return (value * 100).round();
  if (value is String) {
    final cleaned = value.replaceAll(',', '').replaceAll('₹', '').trim();
    if (cleaned.isEmpty) return 0;
    final n = num.tryParse(cleaned);
    if (n == null) return 0;
    return (n * 100).round();
  }
  return 0;
}

int paiseFromJson(Map<String, dynamic> json, {String inrKey = 'amountInr', String paiseKey = 'amountPaise'}) {
  final paise = json[paiseKey];
  if (paise is int) return paise;
  if (paise is num) return paise.round();
  if (json.containsKey(inrKey) && json[inrKey] != null) {
    return inrToPaiseValue(json[inrKey]);
  }
  if (json.containsKey('amount') && json['amount'] != null) {
    return inrToPaiseValue(json['amount']);
  }
  if (paise is String) return inrToPaiseValue(paise);
  return 0;
}

int? asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return num.tryParse(value.trim())?.round();
  return null;
}

double? asDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return num.tryParse(value.trim())?.toDouble();
  return null;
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
