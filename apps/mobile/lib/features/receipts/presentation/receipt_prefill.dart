import '../domain/parsed_receipt.dart';

/// Fields the expense form should receive.
class ExpensePrefill {
  const ExpensePrefill({
    this.amountInr,
    this.merchant,
    this.date,
    this.attachmentId,
    this.rawText,
    this.categoryName,
    this.paymentMethodName,
    this.notes,
    this.source,
    this.upiApp,
  });

  final String? amountInr;
  final String? merchant;
  final DateTime? date;
  final String? attachmentId;
  final String? rawText;
  final String? categoryName;
  final String? paymentMethodName;
  final String? notes;
  final ReceiptSource? source;
  final String? upiApp;

  ExpensePrefill copyWith({
    String? amountInr,
    String? merchant,
    DateTime? date,
    String? attachmentId,
    String? rawText,
    String? categoryName,
    String? paymentMethodName,
    String? notes,
    ReceiptSource? source,
    String? upiApp,
  }) {
    return ExpensePrefill(
      amountInr: amountInr ?? this.amountInr,
      merchant: merchant ?? this.merchant,
      date: date ?? this.date,
      attachmentId: attachmentId ?? this.attachmentId,
      rawText: rawText ?? this.rawText,
      categoryName: categoryName ?? this.categoryName,
      paymentMethodName: paymentMethodName ?? this.paymentMethodName,
      notes: notes ?? this.notes,
      source: source ?? this.source,
      upiApp: upiApp ?? this.upiApp,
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
      categoryName: parsed.suggestedCategoryName,
      paymentMethodName: parsed.paymentMethodName,
      notes: formatPrefillNotes(parsed),
      source: parsed.source,
      upiApp: parsed.upiApp,
    );
  }

  static String? formatPrefillNotes(ParsedReceipt parsed) {
    final lines = <String>[];
    if (parsed.source == ReceiptSource.upi && parsed.paymentMethodName != null) {
      lines.add('Paid via ${parsed.paymentMethodName}');
    }
    for (final item in parsed.lineItems) {
      final qty = item.quantity == null ? '' : ' x${item.quantity}';
      lines.add('${item.description}$qty  ${item.amount.label}');
    }
    if (lines.isEmpty) return null;
    return lines.join('\n');
  }
}
