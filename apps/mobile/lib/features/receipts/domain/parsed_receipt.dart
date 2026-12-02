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
}

class OcrRawResult {
  const OcrRawResult({required this.rawText, required this.engine});

  final String rawText;
  final String engine;
}
