import 'package:flutter_test/flutter_test.dart';
import 'package:jasp_mobile/data/api/jasp_api.dart';
import 'package:jasp_mobile/data/api/api_client.dart';
import 'package:jasp_mobile/data/controller.dart';
import 'package:jasp_mobile/data/models.dart';
import 'package:jasp_mobile/data/money.dart';
import 'package:jasp_mobile/data/store.dart';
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

  test('jsonDecode of live Nest numeric strings never throws', () {
    final decoded = jsonDecode(_liveExpenseJson) as Map<String, dynamic>;
    final e = Expense.fromJson(decoded);
    expect(e.amountPaise, 517000);
    expect(e.participants.first.sharePaise, 258500);
    expect(e.participants.first.percent, 50);
    expect(e.participants.first.shares, 1);
    expect(e.distanceKm, 12.5);
    expect(e.ratePaisePerKm, 1800);
  });

  test('string-or-num parsers never throw on decimals or garbage', () {
    expect(asInt('1.0000'), 1);
    expect(asInt(1.0000), 1);
    expect(asDouble('50.0000'), 50);
    expect(asDouble(50), 50);
    expect(inrToPaiseValue('5170.00'), 517000);
    expect(inrToPaiseValue(5170), 517000);
    expect(asInt('nope'), isNull);
    expect(asDouble(''), isNull);
    expect(inrToPaiseValue('not-a-number'), 0);
    expect(inrToPaiseValue(null), 0);
  });

  test('budget settlement recurring receipt report parse INR/count strings', () {
    final budget = Budget.fromJson({
      'id': 'b1',
      'ownerId': 'u1',
      'amountInr': '25000.00',
      'month': '12',
      'year': '2026',
      'visibility': 'personal',
    });
    expect(budget.limitPaise, 2500000);
    expect(budget.month, 12);
    expect(budget.year, 2026);

    final settlement = Settlement.fromJson({
      'id': 's1',
      'fromUserId': 'u1',
      'toUserId': 'u2',
      'amountInr': '383.25',
      'settledAt': '2026-12-03T08:20:53.486Z',
    });
    expect(settlement.amountPaise, 38325);

    final recurring = RecurringTemplate.fromJson({
      'id': 'r1',
      'ownerId': 'u1',
      'paidByUserId': 'u1',
      'amountInr': '1850.50',
      'interval': 'monthly',
      'nextRunOn': '2026-12-10',
      'visibility': 'personal',
    });
    expect(recurring.amountPaise, 185050);

    final receipt = ReceiptInboxItem.fromJson({
      'id': 'a1',
      'filename': 'bill.jpg',
      'createdAt': '2026-12-03T08:20:53.486Z',
      'amountInr': '766.50',
    });
    expect(receipt.amountPaise, 76650);

    final report = MonthlyReport.fromJson({
      'id': 'm1',
      'visibility': 'shared',
      'year': '2026',
      'month': '12',
      'status': 'open',
      'snapshot': {'count': '12', 'totalInr': '314369.00'},
    });
    expect(report.year, 2026);
    expect(report.month, 12);
    expect(asInt(report.snapshot['count']), 12);
  });

  test('remote login hydrates all live expenses with string amounts', () async {
    final app = JaspController(store: MemoryStore(), httpClient: _LiveHydrateClient());
    await app.bootstrap();
    await app.login(email: 'jayan@jasp.local', password: 'JaspPhase1!');
    expect(app.usingRemote, isTrue);
    expect(app.expenses, hasLength(12));
    expect(app.expenses.every((e) => e.amountPaise > 0), isTrue);
    expect(app.expenses.first.participants, isNotEmpty);
    expect(app.visibleExpenses(), hasLength(12));
  });
}

const _liveExpenseJson = '''
{
  "id": "4a0a3f7d-5da8-42aa-974c-8cd2dd4edf07",
  "ownerId": "11111111-1111-4111-8111-111111111111",
  "paidByUserId": "11111111-1111-4111-8111-111111111111",
  "tripId": "55555555-5555-4555-8555-555555555551",
  "categoryId": "33333333-3333-4333-8333-333333333330",
  "paymentMethodId": "44444444-4444-4444-8444-444444444441",
  "visibility": "shared",
  "splitMethod": "equal",
  "necessity": "necessary",
  "amountInr": "5170.00",
  "currency": "INR",
  "merchant": "Permit Fee - Venugopal",
  "note": null,
  "occurredOn": "2026-12-02",
  "createdAt": "2026-12-03T08:20:53.486Z",
  "distanceKm": "12.50",
  "rateInrPerKm": "18.00",
  "participants": [
    {
      "id": "5d1ab477-4879-4718-bd1e-4b52b461bf3c",
      "expenseId": "4a0a3f7d-5da8-42aa-974c-8cd2dd4edf07",
      "userId": "11111111-1111-4111-8111-111111111111",
      "shareAmountInr": "2585.00",
      "percentage": "50.0000",
      "shares": "1.0000"
    }
  ]
}
''';

class _LiveHydrateClient extends http.BaseClient {
  static const _jayan = '11111111-1111-4111-8111-111111111111';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    Object? payload;
    var status = 200;
    if (path.endsWith('/auth/login')) {
      payload = {
        'accessToken': 'tok',
        'refreshToken': 'ref',
        'user': {'id': _jayan, 'email': 'jayan@jasp.local', 'displayName': 'Jayan'},
      };
    } else if (path.endsWith('/users')) {
      payload = [
        {'id': _jayan, 'email': 'jayan@jasp.local', 'displayName': 'Jayan'},
        {
          'id': '22222222-2222-4222-8222-222222222222',
          'email': 'shinoj@jasp.local',
          'displayName': 'Shinoj',
        },
      ];
    } else if (path.endsWith('/categories')) {
      payload = [
        {'id': '33333333-3333-4333-8333-333333333330', 'name': 'Other', 'icon': 'more_horiz'},
      ];
    } else if (path.endsWith('/payment-methods')) {
      payload = [
        {'id': '44444444-4444-4444-8444-444444444441', 'name': 'UPI', 'kind': 'upi'},
      ];
    } else if (path.contains('/expenses')) {
      payload = {
        'items': List.generate(12, (i) {
          return {
            'id': 'exp-$i',
            'ownerId': _jayan,
            'paidByUserId': _jayan,
            'visibility': 'shared',
            'amountInr': '${(i + 1) * 100}.00',
            'merchant': 'Live merchant $i',
            'occurredOn': '2026-12-02',
            'createdAt': '2026-12-03T08:20:53.486Z',
            'participants': [
              {
                'userId': _jayan,
                'shareAmountInr': '${((i + 1) * 50)}.00',
                'percentage': '50.0000',
                'shares': '1.0000',
              },
            ],
          };
        }),
        'total': 12,
        'page': 1,
        'limit': 20,
      };
    } else {
      status = 404;
      payload = {'message': 'not found', 'statusCode': 404};
    }
    final bytes = utf8.encode(jsonEncode(payload));
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable([bytes]),
      status,
      headers: {'content-type': 'application/json'},
    );
  }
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
