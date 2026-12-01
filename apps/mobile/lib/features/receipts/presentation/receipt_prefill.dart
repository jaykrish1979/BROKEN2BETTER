import '../domain/parsed_receipt.dart';

/// Fields the expense form (not in this slice) should receive.
class ExpensePrefill {
  const ExpensePrefill({
    this.amountInr,
    this.merchant,
    this.date,
    this.attachmentId,
    this.rawText,
  });

  final String? amountInr;
  final String? merchant;
  final DateTime? date;
  final String? attachmentId;
  final String? rawText;

  ExpensePrefill copyWith({
    String? amountInr,
    String? merchant,
    DateTime? date,
    String? attachmentId,
    String? rawText,
  }) {
    return ExpensePrefill(
      amountInr: amountInr ?? this.amountInr,
      merchant: merchant ?? this.merchant,
      date: date ?? this.date,
      attachmentId: attachmentId ?? this.attachmentId,
      rawText: rawText ?? this.rawText,
    );
  }
}

class ReceiptPrefillController {
  ExpensePrefill fromParsed(ParsedReceipt parsed, {String? attachmentId}) {
    return ExpensePrefill(
      amountInr: parsed.amount?.rupees,
      merchant: parsed.merchant,
      date: parsed.date,
      attachmentId: attachmentId,
      rawText: parsed.rawText,
    );
  }
}
