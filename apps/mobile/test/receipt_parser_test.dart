import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jasp_mobile/features/receipts/data/receipt_parser.dart';
import 'package:jasp_mobile/features/receipts/presentation/receipt_prefill.dart';

void main() {
  final parser = ReceiptParser();
  final fixtures = Directory('../../testdata/receipts');

  String read(String name) => File('${fixtures.path}/$name').readAsStringSync();

  test('restaurant INR fixture', () {
    final got = parser.parse(read('restaurant-inr.txt'));
    expect(got.merchant, contains('SAFFRON KITCHEN'));
    expect(got.amount?.paise, 76650);
    expect(got.date?.toUtc(), DateTime.utc(2026, 12, 1));
  });

  test('fuel INR fixture', () {
    final got = parser.parse(read('fuel-inr.txt'));
    expect(got.merchant, contains('INDIAN OIL'));
    expect(got.amount?.paise, 204900);
    expect(got.date?.toUtc(), DateTime.utc(2026, 11, 15));
  });

  test('grocery INR fixture', () {
    final got = parser.parse(read('grocery-inr.txt'));
    expect(got.merchant, contains('FRESH MART'));
    expect(got.amount?.paise, 40250);
    expect(got.date?.toUtc(), DateTime.utc(2026, 3, 12));
  });

  test('prefill hook maps parsed fields', () {
    final parsed = parser.parse(read('restaurant-inr.txt'));
    final draft = ReceiptPrefillController().fromParsed(parsed, attachmentId: 'att-1');
    expect(draft.amountInr, '766.50');
    expect(draft.merchant, contains('SAFFRON'));
    expect(draft.attachmentId, 'att-1');
  });
}
