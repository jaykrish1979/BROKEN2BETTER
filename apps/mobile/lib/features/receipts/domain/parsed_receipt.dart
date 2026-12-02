import 'money_inr.dart';

enum ReceiptSource { receipt, upi }

class ReceiptConfidence {
  const ReceiptConfidence({
    required this.amount,
    required this.merchant,
    required this.date,
    this.category = 0,
    this.payment = 0,
  });

  final double amount;
  final double merchant;
  final double date;
  final double category;
  final double payment;

  Map<String, double> toJson() => {
        'amount': amount,
        'merchant': merchant,
        'date': date,
        'category': category,
        'payment': payment,
      };
}

class ReceiptLineItem {
  const ReceiptLineItem({
    required this.description,
    required this.amount,
    this.quantity,
  });

  final String description;
  final MoneyInr amount;
  final int? quantity;

  Map<String, dynamic> toJson() => {
        'description': description,
        'amountInr': amount.rupees,
        'amountPaise': amount.paise,
        if (quantity != null) 'quantity': quantity,
      };

  String get noteLine {
    final qty = quantity == null ? '' : ' x$quantity';
    return '$description$qty  ${amount.label}';
  }
}

/// One visual row of OCR text, optionally with a bounding box.
class OcrTextLine {
  const OcrTextLine({
    required this.text,
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get midY => (top + bottom) / 2;
  double get midX => (left + right) / 2;
}

class ParsedReceipt {
  const ParsedReceipt({
    required this.rawText,
    this.merchant,
    this.amount,
    this.date,
    required this.confidence,
    this.source = ReceiptSource.receipt,
    this.upiApp,
    this.paymentMethodName,
    this.suggestedCategoryName,
    this.lineItems = const [],
    this.enginePass = 'mlkit',
  });

  final String rawText;
  final String? merchant;
  final MoneyInr? amount;
  final DateTime? date;
  final ReceiptConfidence confidence;
  final ReceiptSource source;
  final String? upiApp;
  final String? paymentMethodName;
  final String? suggestedCategoryName;
  final List<ReceiptLineItem> lineItems;
  final String enginePass;

  ParsedReceipt copyWith({
    String? rawText,
    String? merchant,
    MoneyInr? amount,
    DateTime? date,
    ReceiptConfidence? confidence,
    ReceiptSource? source,
    String? upiApp,
    String? paymentMethodName,
    String? suggestedCategoryName,
    List<ReceiptLineItem>? lineItems,
    String? enginePass,
  }) {
    return ParsedReceipt(
      rawText: rawText ?? this.rawText,
      merchant: merchant ?? this.merchant,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      confidence: confidence ?? this.confidence,
      source: source ?? this.source,
      upiApp: upiApp ?? this.upiApp,
      paymentMethodName: paymentMethodName ?? this.paymentMethodName,
      suggestedCategoryName: suggestedCategoryName ?? this.suggestedCategoryName,
      lineItems: lineItems ?? this.lineItems,
      enginePass: enginePass ?? this.enginePass,
    );
  }
}

class OcrRawResult {
  const OcrRawResult({
    required this.rawText,
    required this.engine,
    this.lines = const [],
  });

  final String rawText;
  final String engine;
  final List<OcrTextLine> lines;
}
