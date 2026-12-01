import 'money_inr.dart';

class ReceiptConfidence {
  const ReceiptConfidence({
    required this.amount,
    required this.merchant,
    required this.date,
  });

  final double amount;
  final double merchant;
  final double date;

  Map<String, double> toJson() => {
        'amount': amount,
        'merchant': merchant,
        'date': date,
      };
}

class ParsedReceipt {
  const ParsedReceipt({
    required this.rawText,
    this.merchant,
    this.amount,
    this.date,
    required this.confidence,
  });

  final String rawText;
  final String? merchant;
  final MoneyInr? amount;
  final DateTime? date;
  final ReceiptConfidence confidence;
}

class OcrRawResult {
  const OcrRawResult({required this.rawText, required this.engine});

  final String rawText;
  final String engine;
}
