import '../domain/money_inr.dart';
import '../domain/parsed_receipt.dart';

/// On-device INR / UPI heuristics. Keep in lockstep with
/// apps/api/src/ocr/receipt-text.parser.ts
///
/// Never invents amounts: a number must appear in the text with currency,
/// a total/paid label, or a money decimal. Line items are not summed.
class ReceiptParser {
  static final _totalHint = RegExp(
    r'\b(grand\s*tota[l1]|net\s*amount|amount\s*payab[l1]e|amount\s*due|total\s*amount|tota[l1]|paid\s+successfully|you\s+paid|paid)\b',
    caseSensitive: false,
  );
  static final _strongTotal = RegExp(
    r'\b(grand\s*tota[l1]|net\s*amount|amount\s*payab[l1]e|amount\s*due|total\s*amount)\b',
    caseSensitive: false,
  );
  static final _rupeeHint = RegExp(r'₹|\brs\.?\b|\binr\b', caseSensitive: false);
  static final _skipMerchant = RegExp(
    r'\b(tax\s*invoice|invoice|bill\s*no|gstin|gst|cin|phone|tel|mobile|cash|card|total|thank|date|time|address|pincode|subtotal|cgst|sgst|igst|customer\s*copy|original|duplicate|rate\/l|volume|vehicle|product|you\s*saved|google\s*pay|\bgpay\b|phone\s*pe|paytm|bhim|upi|transaction|successful|completed|powered\s*by|order\s*id|ref\s*no|utr|rrn|debited|credited|from|paid\s+to|paid\s+from|paid\s+successfully|payment\s+successful|hdfc|icici|\bsbi\b|axis|kotak|yes\s*bank|welcome\s+to)\b',
    caseSensitive: false,
  );
  static final _dateNumeric = RegExp(r'\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\b');
  static final _dateNamed = RegExp(
    r'\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{2,4})\b',
    caseSensitive: false,
  );
  static final _dateNamedMd = RegExp(
    r'\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{1,2}),?\s+(\d{2,4})\b',
    caseSensitive: false,
  );
  static final _dateIso = RegExp(r'\b(20\d{2})-(\d{2})-(\d{2})\b');
  static final _currencyAmount = RegExp(
    r'(?:₹|Rs\.?\s*|INR\s+)\s*([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]+)(?:\.(\d{1,2}))?',
    caseSensitive: false,
  );
  static final _decimalAmount = RegExp(
    r'\b([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]{1,7})\.(\d{2})\b',
  );
  static final _groupedAmount = RegExp(
    r'\b([0-9]{1,3}(?:,[0-9]{2,3})+)\b',
  );
  static final _lineItem = RegExp(
    r'^(.+?)\s+(?:₹|Rs\.?\s*|INR\s*)?([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]+)\.(\d{2})$',
    caseSensitive: false,
  );
  static final _qty = RegExp(r'(?:\s+x\s*(\d+)|\s+(\d+)\s*x)\s*$', caseSensitive: false);
  static final _txnLine = RegExp(
    r'\b(transaction\s*id|upi\s*ref|ref\s*no|order\s*id|utr|rrn|upi\s*id|upi\s+transaction)\b',
    caseSensitive: false,
  );
  static final _skipAmountLine = RegExp(
    r'\b(gstin|bill\s*no|invoice\s*no|vehicle|rate\/l|rate\s*per|volume|pincode|phone|tel|mobile|cin)\b',
    caseSensitive: false,
  );
  static final _penaltyAmount = RegExp(
    r'\b(subtotal|cgst|sgst|igst|cess|discount|you\s*saved|round\s*off)\b',
    caseSensitive: false,
  );
  static final _skipLineItem = RegExp(
    r'\b(grand\s*tota[l1]|net\s*amount|amount\s*payab[l1]e|amount\s*due|total\s*amount|subtotal|cgst|sgst|igst|cess|discount|you\s*saved|tax|gst|round\s*off|rate\/l|volume|invoice|bill\s*no|gstin)\b',
    caseSensitive: false,
  );
  static final _upiAppGpay = RegExp(r'google\s*pay|\bgpay\b|\bg\s*pay\b', caseSensitive: false);
  static final _upiAppPhonepe = RegExp(r'phone\s*pe|\bphonepe\b', caseSensitive: false);
  static final _upiAppPaytm = RegExp(r'\bpaytm\b', caseSensitive: false);
  static final _upiChrome = RegExp(
    r'\b(transaction\s+successful|paid\s+successfully|payment\s+successful|powered\s+by\s+upi|upi\s+transaction|paid\s+to|paid\s+from|debited\s+from)\b',
    caseSensitive: false,
  );
  static final _paidToSameLine = RegExp(r'(?:paid\s+to|payment\s+to)\s+(.+)$', caseSensitive: false);
  static final _toLabel = RegExp(r'^(paid\s+to|payment\s+to|to)$', caseSensitive: false);
  static final _upiId = RegExp(r'@|xxxx', caseSensitive: false);
  static final _percent = RegExp(r'\d+(?:\.\d+)?\s*%');
  static final _longDigits = RegExp(r'\d{10,}');
  static final _gstin = RegExp(r'\b\d{2}[A-Z]{5}\d{4}[A-Z]', caseSensitive: false);
  static final _time = RegExp(r'\b\d{1,2}:\d{2}\b');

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

  static const _categoryRules = <(String, List<String>)>[
    ('Fuel', [r'\b(petrol|diesel|fuel|indian\s*oil|iocl|hpcl|bpcl|filling\s*station|gas\s*station)\b']),
    (
      'Dining',
      [
        r'\b(restaurant|kitchen|cafe|coffee|pizza|burger|dhaba|biryani|swiggy|zomato|dining|food\s*court|lassi|naan|dosa)\b',
      ]
    ),
    ('Groceries', [r'\b(mart|supermarket|grocery|grocer|bigbasket|dmart|atta|vegetables?|milk|fresh)\b']),
    ('Transport', [r'\b(uber|ola|rapido|metro|irctc|railway|bus|cab|auto\s*rickshaw)\b']),
    ('Hotel', [r'\b(hotel|resort|inn|lodge|oyo|airbnb)\b']),
    ('Health', [r'\b(pharmacy|medical|hospital|clinic|apollo|1mg|pharmeasy)\b']),
    ('Entertainment', [r'\b(movie|pvr|inox|netflix|bookmyshow|concert)\b']),
    ('Bills & utilities', [r'\b(electricity|broadband|airtel|jio|bsnl|recharge|utility|utilities)\b']),
    ('Travel', [r'\b(flight|indigo|air\s*india|makemytrip|goibibo|airline)\b']),
    ('Education', [r'\b(school|college|udemy|byju|tuition|course)\b']),
    ('Shopping', [r'\b(amazon|flipkart|myntra|ajio|mall|store|boutique|shopping)\b']),
  ];

  ParsedReceipt parse(String rawText, {List<OcrTextLine>? lines}) {
    final sourceLines = _sourceLines(rawText, lines);
    final blob = sourceLines.map((l) => l.text).join('\n');
    final upiApp = _detectUpiApp(blob);
    final isUpi = upiApp != null || _upiChrome.hasMatch(blob);
    final amount = _extractAmount(sourceLines, isUpi: isUpi);
    final merchant = isUpi ? _extractUpiMerchant(sourceLines) : _extractMerchant(sourceLines);
    final date = _extractDate(blob);
    final payment = _extractPaymentMethod(blob, upiApp: upiApp, isUpi: isUpi);
    final lineItems = isUpi ? const <ReceiptLineItem>[] : _extractLineItems(sourceLines, amount.$1);
    final category = _suggestCategory(
      merchant: merchant.$1,
      lineItems: lineItems,
      rawText: blob,
    );
    return ParsedReceipt(
      rawText: blob.trim().isEmpty ? rawText : blob,
      merchant: merchant.$1,
      amount: amount.$1,
      date: date.$1,
      source: isUpi ? ReceiptSource.upi : ReceiptSource.receipt,
      upiApp: upiApp,
      paymentMethodName: payment.$1,
      suggestedCategoryName: category.$1,
      lineItems: lineItems,
      confidence: ReceiptConfidence(
        amount: amount.$2,
        merchant: merchant.$2,
        date: date.$2,
        payment: payment.$2,
        category: category.$2,
      ),
    );
  }

  List<OcrTextLine> _sourceLines(String rawText, List<OcrTextLine>? lines) {
    if (lines != null && lines.isNotEmpty) return lines;
    return [
      for (final line in rawText.split(RegExp(r'\r?\n')))
        if (line.trim().isNotEmpty) OcrTextLine(text: line.trim()),
    ];
  }

  String? _detectUpiApp(String text) {
    if (_upiAppGpay.hasMatch(text)) return 'gpay';
    if (_upiAppPhonepe.hasMatch(text)) return 'phonepe';
    if (_upiAppPaytm.hasMatch(text)) return 'paytm';
    return null;
  }

  (MoneyInr?, double) _extractAmount(List<OcrTextLine> lines, {required bool isUpi}) {
    final maxBottom = lines.fold<double>(0, (m, l) => l.bottom > m ? l.bottom : m);
    final maxRight = lines.fold<double>(0, (m, l) => l.right > m ? l.right : m);
    MoneyInr? best;
    var bestScore = -1e9;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final text = line.text;
      if (_skipAmountLine.hasMatch(text) || _txnLine.hasMatch(text) || _gstin.hasMatch(text)) {
        continue;
      }
      final matches = _amountMatches(text, isUpi: isUpi);
      for (final hit in matches) {
        var score = 0.0;
        if (hit.hasCurrency) score += 5;
        if (hit.hasDecimal || hit.hasGrouping) score += 2;
        if (_strongTotal.hasMatch(text)) {
          score += 16;
        } else if (_totalHint.hasMatch(text)) {
          score += 10;
        }
        if (isUpi && text.trim().length <= 18 && hit.hasCurrency) score += 6;
        if (_penaltyAmount.hasMatch(text) || _percent.hasMatch(text)) score -= 14;
        if (maxBottom > 0 && line.bottom >= maxBottom * 0.62) score += 2;
        if (maxRight > 0 && line.left >= maxRight * 0.45) score += 1;
        if (i >= (lines.length * 0.55).floor()) score += 1;
        if (score > bestScore) {
          bestScore = score;
          best = MoneyInr(hit.paise);
        }
      }
    }
    // Evidence gate: do not return a number that merely appeared in the dump.
    if (best == null || bestScore < 6) return (null, 0);
    final confidence = bestScore >= 16 ? 0.94 : bestScore >= 10 ? 0.82 : 0.7;
    return (best, isUpi && bestScore >= 12 ? 0.95 : confidence);
  }

  List<_AmountHit> _amountMatches(String line, {required bool isUpi}) {
    final hits = <_AmountHit>[];
    void add(RegExp pattern, {required bool currency, required bool decimal, required bool grouping}) {
      for (final match in pattern.allMatches(line)) {
        final paise = _toPaise(match.group(1)!, match.groupCount >= 2 ? match.group(2) : null);
        if (paise == null) continue;
        if (_isYearLike(paise)) continue;
        if (paise < 100) continue;
        final lexeme = match.group(0)!;
        if (_longDigits.hasMatch(lexeme.replaceAll(RegExp(r'[^\d]'), '')) && !lexeme.contains('.') && !lexeme.contains(',')) {
          continue;
        }
        hits.add(_AmountHit(paise: paise, hasCurrency: currency, hasDecimal: decimal, hasGrouping: grouping));
      }
    }

    add(_currencyAmount, currency: true, decimal: true, grouping: true);
    // Decimal money without a rupee glyph, but never a time (18:42) or percent.
    final withoutTime = line.replaceAll(_time, ' ');
    for (final match in _decimalAmount.allMatches(withoutTime)) {
      if (_percent.hasMatch(match.group(0)!)) continue;
      final paise = _toPaise(match.group(1)!, match.group(2));
      if (paise == null || paise < 100 || _isYearLike(paise)) continue;
      hits.add(_AmountHit(paise: paise, hasCurrency: _rupeeHint.hasMatch(line), hasDecimal: true, hasGrouping: match.group(1)!.contains(',')));
    }
    if (isUpi) {
      for (final match in _groupedAmount.allMatches(line)) {
        if (match.group(0)!.contains('.')) continue;
        final paise = _toPaise(match.group(1)!, null);
        if (paise == null || paise < 100 || _isYearLike(paise)) continue;
        hits.add(_AmountHit(paise: paise, hasCurrency: _rupeeHint.hasMatch(line), hasDecimal: false, hasGrouping: true));
      }
    }
    if (_strongTotal.hasMatch(line) || (isUpi && _totalHint.hasMatch(line))) {
      for (final match in RegExp(r'\b([0-9]{1,7})\b').allMatches(line)) {
        final paise = _toPaise(match.group(1)!, null);
        if (paise == null || paise < 100 || _isYearLike(paise)) continue;
        hits.add(
          _AmountHit(
            paise: paise,
            hasCurrency: _rupeeHint.hasMatch(line),
            hasDecimal: false,
            hasGrouping: false,
          ),
        );
      }
    }
    return hits;
  }

  (String?, double) _extractMerchant(List<OcrTextLine> lines) {
    for (final line in lines) {
      final welcome = RegExp(r'^welcome\s+to\s+(.+)$', caseSensitive: false).firstMatch(line.text);
      if (welcome != null && _looksLikeMerchant(welcome.group(1)!)) {
        return (welcome.group(1)!.trim(), 0.9);
      }
    }
    var i = 0;
    for (final line in lines) {
      if (i++ >= 8) break;
      if (_looksLikeMerchant(line.text)) {
        return (line.text.replaceAll(RegExp(r'\s+'), ' '), 0.72);
      }
    }
    return (null, 0);
  }

  (String?, double) _extractUpiMerchant(List<OcrTextLine> lines) {
    for (final line in lines) {
      final paidTo = _paidToSameLine.firstMatch(line.text);
      if (paidTo != null && _looksLikeMerchant(paidTo.group(1)!)) {
        return (paidTo.group(1)!.trim().replaceAll(RegExp(r'\s+'), ' '), 0.93);
      }
    }
    for (var i = 0; i < lines.length; i++) {
      if (_toLabel.hasMatch(lines[i].text)) {
        for (var j = i + 1; j < lines.length && j <= i + 3; j++) {
          if (_looksLikeMerchant(lines[j].text)) {
            return (lines[j].text.replaceAll(RegExp(r'\s+'), ' '), 0.9);
          }
        }
      }
    }
    for (final line in lines) {
      if (_looksLikeMerchant(line.text)) {
        return (line.text.replaceAll(RegExp(r'\s+'), ' '), 0.7);
      }
    }
    return (null, 0);
  }

  (DateTime?, double) _extractDate(String text) {
    DateTime? labeled;
    for (final line in text.split(RegExp(r'\r?\n'))) {
      if (!RegExp(r'\bdate\b', caseSensitive: false).hasMatch(line)) continue;
      labeled = _parseNamedDate(line) ?? _parseNamedDateMd(line) ?? _parseIsoDate(line) ?? _parseNumericDate(line);
      if (labeled != null) return (labeled, 0.9);
    }
    final named = _parseNamedDate(text);
    if (named != null) return (named, 0.86);
    final namedMd = _parseNamedDateMd(text);
    if (namedMd != null) return (namedMd, 0.84);
    final iso = _parseIsoDate(text);
    if (iso != null) return (iso, 0.88);
    final numeric = _parseNumericDate(text);
    if (numeric != null) return (numeric, 0.8);
    return (null, 0);
  }

  (String?, double) _extractPaymentMethod(String text, {String? upiApp, required bool isUpi}) {
    switch (upiApp) {
      case 'gpay':
        return ('Google Pay', 0.95);
      case 'phonepe':
        return ('PhonePe', 0.95);
      case 'paytm':
        return ('Paytm', 0.95);
    }
    if (isUpi || RegExp(r'\bupi\b', caseSensitive: false).hasMatch(text)) {
      return ('UPI', 0.85);
    }
    if (RegExp(r'\bdebit\s*card\b', caseSensitive: false).hasMatch(text)) {
      return ('Debit card', 0.8);
    }
    if (RegExp(r'\b(credit\s*card|visa|mastercard|rupay)\b', caseSensitive: false).hasMatch(text)) {
      return ('Credit card', 0.78);
    }
    if (RegExp(r'\bcash\b', caseSensitive: false).hasMatch(text)) {
      return ('Cash', 0.8);
    }
    if (RegExp(r'\b(net\s*banking|netbanking)\b', caseSensitive: false).hasMatch(text)) {
      return ('Net banking', 0.8);
    }
    return (null, 0);
  }

  List<ReceiptLineItem> _extractLineItems(List<OcrTextLine> lines, MoneyInr? total) {
    final items = <ReceiptLineItem>[];
    for (final row in lines) {
      final line = row.text.trim();
      if (line.isEmpty) continue;
      if (_skipLineItem.hasMatch(line) || _txnLine.hasMatch(line)) continue;
      final match = _lineItem.firstMatch(line);
      if (match == null) continue;
      var description = match.group(1)!.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (description.length < 2) continue;
      if (!RegExp(r'[A-Za-z]{2,}').hasMatch(description)) continue;
      if (_skipMerchant.hasMatch(description) && !_looksLikeItemDescription(description)) {
        continue;
      }
      final paise = _toPaise(match.group(2)!, match.group(3));
      if (paise == null || paise < 100) continue;
      if (total != null && paise > total.paise) continue;
      int? quantity;
      final qty = _qty.firstMatch(description);
      if (qty != null) {
        quantity = int.tryParse(qty.group(1) ?? qty.group(2) ?? '');
        description = description.substring(0, qty.start).trim();
      }
      items.add(ReceiptLineItem(description: description, amount: MoneyInr(paise), quantity: quantity));
    }
    if (items.length == 1 && total != null && items.first.amount.paise == total.paise) {
      return const [];
    }
    return items;
  }

  bool _looksLikeItemDescription(String description) {
    return RegExp(r'\b(chicken|naan|lassi|milk|atta|tomato|bread|rice|dal|tea|coffee)\b', caseSensitive: false)
        .hasMatch(description);
  }

  (String?, double) _suggestCategory({
    required String? merchant,
    required List<ReceiptLineItem> lineItems,
    required String rawText,
  }) {
    final blob = [
      merchant ?? '',
      ...lineItems.map((i) => i.description),
      rawText,
    ].join('\n');
    for (final rule in _categoryRules) {
      for (final pattern in rule.$2) {
        if (RegExp(pattern, caseSensitive: false).hasMatch(blob)) {
          return (rule.$1, 0.8);
        }
      }
    }
    return (null, 0);
  }

  bool _looksLikeMerchant(String line) {
    final trimmed = line.trim();
    if (trimmed.length < 3 || trimmed.length > 80) return false;
    if (_skipMerchant.hasMatch(trimmed)) return false;
    if (_dateNumeric.hasMatch(trimmed) || _dateNamed.hasMatch(trimmed) || _dateNamedMd.hasMatch(trimmed)) {
      return false;
    }
    if (_upiId.hasMatch(trimmed)) return false;
    if (_gstin.hasMatch(trimmed)) return false;
    if (!RegExp(r'[A-Za-z]{3,}').hasMatch(trimmed)) return false;
    if (RegExp(r'^(to|from|paid|success|successful|completed|thank you)$', caseSensitive: false).hasMatch(trimmed)) {
      return false;
    }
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

  DateTime? _parseNamedDateMd(String raw) {
    final m = _dateNamedMd.firstMatch(raw);
    if (m == null) return null;
    final month = _months[m.group(1)!.substring(0, 3).toLowerCase()];
    final day = int.parse(m.group(2)!);
    final year = _year(int.parse(m.group(3)!));
    if (month == null || year == null) return null;
    return _iso(year, month, day);
  }

  DateTime? _parseIsoDate(String raw) {
    final m = _dateIso.firstMatch(raw);
    if (m == null) return null;
    return _iso(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
  }
}

class _AmountHit {
  const _AmountHit({
    required this.paise,
    required this.hasCurrency,
    required this.hasDecimal,
    required this.hasGrouping,
  });

  final int paise;
  final bool hasCurrency;
  final bool hasDecimal;
  final bool hasGrouping;
}
