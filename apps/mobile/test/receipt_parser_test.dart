import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jasp_mobile/data/catalog_match.dart';
import 'package:jasp_mobile/data/catalogs.dart';
import 'package:jasp_mobile/features/receipts/data/receipt_parser.dart';
import 'package:jasp_mobile/features/receipts/domain/parsed_receipt.dart';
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
    expect(got.source, ReceiptSource.receipt);
    expect(got.lineItems.map((i) => i.description), containsAll(['Butter Chicken', 'Garlic Naan', 'Mango Lassi']));
    expect(got.lineItems.map((i) => i.amount.paise), [45000, 16000, 12000]);
    expect(got.suggestedCategoryName, 'Dining');
  });

  test('fuel INR fixture', () {
    final got = parser.parse(read('fuel-inr.txt'));
    expect(got.merchant, contains('INDIAN OIL'));
    expect(got.amount?.paise, 204900);
    expect(got.date?.toUtc(), DateTime.utc(2026, 11, 15));
    expect(got.suggestedCategoryName, 'Fuel');
    expect(got.paymentMethodName, 'Cash');
    expect(got.lineItems, isEmpty);
  });

  test('grocery INR fixture', () {
    final got = parser.parse(read('grocery-inr.txt'));
    expect(got.merchant, contains('FRESH MART'));
    expect(got.amount?.paise, 40250);
    expect(got.date?.toUtc(), DateTime.utc(2026, 3, 12));
    expect(got.lineItems, hasLength(3));
    expect(got.suggestedCategoryName, 'Groceries');
  });

  test('GPay UPI screenshot', () {
    final got = parser.parse(read('gpay-upi.txt'));
    expect(got.source, ReceiptSource.upi);
    expect(got.upiApp, 'gpay');
    expect(got.merchant, contains('Cafe Coffee Day'));
    expect(got.amount?.paise, 125000);
    expect(got.date?.toUtc(), DateTime.utc(2026, 12, 1));
    expect(got.paymentMethodName, 'Google Pay');
    expect(got.suggestedCategoryName, 'Dining');
    expect(got.lineItems, isEmpty);
  });

  test('PhonePe UPI screenshot', () {
    final got = parser.parse(read('phonepe-upi.txt'));
    expect(got.source, ReceiptSource.upi);
    expect(got.upiApp, 'phonepe');
    expect(got.merchant, contains('Swiggy'));
    expect(got.amount?.paise, 84900);
    expect(got.date?.toUtc(), DateTime.utc(2026, 12, 1));
    expect(got.paymentMethodName, 'PhonePe');
    expect(got.suggestedCategoryName, 'Dining');
  });

  test('Paytm UPI screenshot', () {
    final got = parser.parse(read('paytm-upi.txt'));
    expect(got.source, ReceiptSource.upi);
    expect(got.upiApp, 'paytm');
    expect(got.merchant, contains('Indian Oil'));
    expect(got.amount?.paise, 32000);
    expect(got.date?.toUtc(), DateTime.utc(2026, 12, 1));
    expect(got.paymentMethodName, 'Paytm');
    expect(got.suggestedCategoryName, 'Fuel');
  });

  test('prefill hook maps parsed fields including category, payment, line items', () {
    final parsed = parser.parse(read('restaurant-inr.txt'));
    final draft = ReceiptPrefillController().fromParsed(parsed, attachmentId: 'att-1');
    expect(draft.amountInr, '766.50');
    expect(draft.merchant, contains('SAFFRON'));
    expect(draft.attachmentId, 'att-1');
    expect(draft.categoryName, 'Dining');
    expect(draft.notes, contains('Butter Chicken'));
    expect(draft.notes, contains('₹450.00'));
  });

  test('UPI prefill notes say paid via the app', () {
    final parsed = parser.parse(read('gpay-upi.txt'));
    final draft = ReceiptPrefillController().fromParsed(parsed);
    expect(draft.paymentMethodName, 'Google Pay');
    expect(draft.notes, contains('Paid via Google Pay'));
  });

  test('catalog match maps UPI apps and Dining/Food aliases', () {
    final gpay = matchCatalog(seededPaymentMethods, paymentLookupNames('Google Pay'));
    expect(gpay?.id, 'pay-gpay');
    final remoteOnlyUpi = [
      const CatalogItem(id: 'uuid-upi', name: 'UPI', iconName: 'qr_code_2'),
    ];
    expect(matchCatalog(remoteOnlyUpi, paymentLookupNames('Google Pay'))?.id, 'uuid-upi');
    final dining = matchCatalog(seededCategories, categoryLookupNames('Dining'));
    expect(dining?.id, 'cat-dining');
    final apiFood = [
      const CatalogItem(id: 'uuid-food', name: 'Food', iconName: 'restaurant'),
    ];
    expect(matchCatalog(apiFood, categoryLookupNames('Dining'))?.id, 'uuid-food');
  });
}
