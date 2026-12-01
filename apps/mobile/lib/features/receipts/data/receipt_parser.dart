import '../domain/money_inr.dart';
import '../domain/parsed_receipt.dart';

/// On-device INR heuristics. Keep in lockstep with
/// apps/api/src/ocr/receipt-text.parser.ts
class ReceiptParser {
  static final _totalHint = RegExp(
    r'\b(grand\s*total|net\s*amount|amount\s*payable|amount\s*due|total\s*amount|total)\b',
    caseSensitive: false,
  );
  static final _rupeeHint = RegExp(r'₹|\brs\.?\b|\binr\b', caseSensitive: false);
  static final _skipMerchant = RegExp(
    r'\b(tax\s*invoice|invoice|bill\s*no|gstin|gst|cin|phone|tel|mobile|cash|card|total|thank|date|time|address|pincode|subtotal|cgst|sgst|igst|customer\s*copy|original|duplicate|rate\/l|volume|vehicle|product|you\s*saved)\b',
    caseSensitive: false,
  );
  static final _dateNumeric = RegExp(r'\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\b');
  static final _dateNamed = RegExp(
    r'\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{2,4})\b',
    caseSensitive: false,
  );
  static final _amount = RegExp(
    r'(?:₹|Rs\.?|INR)?\s*([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]+)(?:\.(\d{1,2}))?',
    caseSensitive: false,
  );

  static const _months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  ParsedReceipt parse(String rawText) {
    final amount = _extractAmount(rawText);
    final merchant = _extractMerchant(rawText);
    final date = _extractDate(rawText);
    return ParsedReceipt(
      rawText: rawText,
      merchant: merchant.$1,
      amount: amount.$1,
      date: date.$1,
      confidence: ReceiptConfidence(
        amount: amount.$2,
        merchant: merchant.$2,
        date: date.$2,
      ),
    );
  }

  (MoneyInr?, double) _extractAmount(String text) {
    MoneyInr? best;
    var bestScore = -1e9;
    for (final line in text.split(RegExp(r'\r?\n'))) {
      for (final match in _amount.allMatches(line)) {
        final paise = _toPaise(match.group(1)!, match.group(2));
        if (paise == null || paise < 100) continue;
        if (_isYearLike(paise)) continue;
        var score = paise / 100000;
        if (_totalHint.hasMatch(line)) score += 12;
        if (_rupeeHint.hasMatch(line)) score += 3;
        if (RegExp(r'\b(subtotal|cgst|sgst|igst|cess|discount|you\s*saved)\b', caseSensitive: false)
            .hasMatch(line)) {
          score -= 8;
        }
        if (score > bestScore) {
          bestScore = score;
          best = MoneyInr(paise);
        }
      }
    }
    if (best == null) return (null, 0);
    final confidence = bestScore >= 12 ? 0.92 : bestScore >= 3 ? 0.75 : 0.55;
    return (best, confidence);
  }

  (String?, double) _extractMerchant(String text) {
    final lines = text.split(RegExp(r'\r?\n')).map((l) => l.trim()).where((l) => l.isNotEmpty);
    for (final line in lines) {
      final welcome = RegExp(r'^welcome\s+to\s+(.+)$', caseSensitive: false).firstMatch(line);
      if (welcome != null && _looksLikeMerchant(welcome.group(1)!)) {
        return (welcome.group(1)!.trim(), 0.9);
      }
    }
    var i = 0;
    for (final line in lines) {
      if (i++ >= 8) break;
      if (_looksLikeMerchant(line)) {
        return (line.replaceAll(RegExp(r'\s+'), ' '), 0.72);
      }
    }
    return (null, 0);
  }

  (DateTime?, double) _extractDate(String text) {
    final named = _parseNamedDate(text);
    if (named != null) return (named, 0.86);
    final numeric = _parseNumericDate(text);
    if (numeric != null) return (numeric, 0.8);
    return (null, 0);
  }

  bool _looksLikeMerchant(String line) {
    final trimmed = line.trim();
    if (trimmed.length < 3) return false;
    if (_skipMerchant.hasMatch(trimmed)) return false;
    if (_dateNumeric.hasMatch(trimmed) || _dateNamed.hasMatch(trimmed)) return false;
    if (!RegExp(r'[A-Za-z]{3,}').hasMatch(trimmed)) return false;
    return true;
  }

  int? _toPaise(String rupees, String? fraction) {
    final whole = int.tryParse(rupees.replaceAll(',', ''));
    if (whole == null || whole > 10000000) return null;
    final frac = (fraction ?? '00').padRight(2, '0').substring(0, 2);
    final p = int.tryParse(frac);
    if (p == null) return null;
    return whole * 100 + p;
  }

  bool _isYearLike(int paise) {
    if (paise % 100 != 0) return false;
    final rupees = paise ~/ 100;
    return rupees >= 2000 && rupees <= 2035;
  }

  int? _year(int year) {
    if (year < 100) return year >= 70 ? 1900 + year : 2000 + year;
    if (year < 2000 || year > 2035) return null;
    return year;
  }

  DateTime? _iso(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime.utc(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) return null;
    return dt;
  }

  DateTime? _parseNumericDate(String raw) {
    final m = _dateNumeric.firstMatch(raw);
    if (m == null) return null;
    final a = int.parse(m.group(1)!);
    final b = int.parse(m.group(2)!);
    final year = _year(int.parse(m.group(3)!));
    if (year == null) return null;
    if (a > 12) return _iso(year, b, a);
    if (b > 12) return _iso(year, a, b);
    return _iso(year, b, a);
  }

  DateTime? _parseNamedDate(String raw) {
    final m = _dateNamed.firstMatch(raw);
    if (m == null) return null;
    final day = int.parse(m.group(1)!);
    final month = _months[m.group(2)!.substring(0, 3).toLowerCase()];
    final year = _year(int.parse(m.group(3)!));
    if (month == null || year == null) return null;
    return _iso(year, month, day);
  }
}
