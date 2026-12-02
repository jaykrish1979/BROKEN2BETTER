import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jasp_mobile/features/receipts/data/scripted_ocr_engine.dart';
import 'package:jasp_mobile/features/receipts/presentation/receipt_capture_screen.dart';

void main() {
  const restaurant = '''
TAX INVOICE
SAFFRON KITCHEN
Date: 01/12/2026
Butter Chicken        450.00
Grand Total           766.50
Amount Payable  Rs. 766.50
''';

  testWidgets('review shows raw OCR and mapped fields for edit before save', (tester) async {
    await tester.pumpWidget(
      ReceiptCaptureHarness(
        engine: ScriptedOcrEngine(restaurant),
        initialRawText: restaurant,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mapped fields'), findsOneWidget);
    final amount = tester.widget<TextField>(find.widgetWithText(TextField, 'Amount INR'));
    expect(amount.controller?.text, '766.50');
    expect(find.widgetWithText(TextField, 'Merchant'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Amount INR'), '700.00');
    expect(find.text('700.00'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -800));
    await tester.pumpAndSettle();
    expect(find.text('Raw OCR text'), findsOneWidget);
  });
}
