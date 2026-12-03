import 'package:flutter_test/flutter_test.dart';
import 'package:jasp_mobile/data/api/jasp_api.dart';
import 'package:jasp_mobile/data/api/api_client.dart';
import 'package:jasp_mobile/data/models.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  test('live GET /expenses envelope maps amountInr, merchant, occurredOn', () {
    const liveRow = {
      'id': '4a0a3f7d-5da8-42aa-974c-8cd2dd4edf07',
      'ownerId': '11111111-1111-4111-8111-111111111111',
      'paidByUserId': '11111111-1111-4111-8111-111111111111',
      'tripId': '55555555-5555-4555-8555-555555555551',
      'categoryId': '33333333-3333-4333-8333-333333333330',
      'paymentMethodId': '44444444-4444-4444-8444-444444444441',
      'visibility': 'shared',
      'splitMethod': 'equal',
      'necessity': 'necessary',
      'amountInr': '5170.00',
      'currency': 'INR',
      'merchant': 'Permit Fee - Venugopal',
      'note': null,
      'occurredOn': '2026-12-02',
      'createdAt': '2026-12-03T08:20:53.486Z',
      'updatedAt': '2026-12-03T08:20:53.486Z',
      'deletedAt': null,
      'participants': [
        {
          'id': '5d1ab477-4879-4718-bd1e-4b52b461bf3c',
          'expenseId': '4a0a3f7d-5da8-42aa-974c-8cd2dd4edf07',
          'userId': '11111111-1111-4111-8111-111111111111',
          'shareAmountInr': '2585.00',
          'percentage': '50.0000',
          'shares': '1.0000',
        },
        {
          'id': 'dc850f1b-d288-40c0-815b-b419c92525b4',
          'expenseId': '4a0a3f7d-5da8-42aa-974c-8cd2dd4edf07',
          'userId': '22222222-2222-4222-8222-222222222222',
          'shareAmountInr': '2585.00',
          'percentage': '50.0000',
          'shares': '1.0000',
        },
      ],
    };

    final e = Expense.fromJson(Map<String, dynamic>.from(liveRow));
    expect(e.title, 'Permit Fee - Venugopal');
    expect(e.merchant, 'Permit Fee - Venugopal');
    expect(e.amountPaise, 517000);
    expect(e.kind, ExpenseKind.shared);
    expect(e.spentAt.year, 2026);
    expect(e.spentAt.month, 12);
    expect(e.spentAt.day, 2);
    expect(e.participants, hasLength(2));
    expect(e.participants.first.sharePaise, 258500);
    expect(e.participants.first.percent, 50);
    expect(e.participants.first.shares, 1);
  });

  test('JaspApi unwraps {items,total,page,limit} and keeps all rows', () async {
    final client = _EnvelopeClient();
    final api = JaspApi(ApiClient(client: client, baseUrl: 'https://jasp.roavan.in/v1'));
    final rows = await api.expenses();
    expect(rows, hasLength(12));
    expect(rows.first.title, isNotEmpty);
    expect(rows.every((e) => e.amountPaise > 0), isTrue);
    expect(rows.every((e) => e.spentAt.year >= 2026), isTrue);
  });
}

class _EnvelopeClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final items = List.generate(12, (i) {
      return {
        'id': 'exp-$i',
        'ownerId': '11111111-1111-4111-8111-111111111111',
        'paidByUserId': '11111111-1111-4111-8111-111111111111',
        'visibility': 'shared',
        'amountInr': '${(i + 1) * 100}.00',
        'merchant': 'Live merchant $i',
        'occurredOn': '2026-12-02',
        'createdAt': '2026-12-03T08:20:53.486Z',
        'participants': const [],
      };
    });
    final bytes = utf8.encode(jsonEncode({
      'items': items,
      'total': 12,
      'page': 1,
      'limit': 100,
    }));
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable([bytes]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}
