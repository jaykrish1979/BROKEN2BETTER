import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:jasp_mobile/data/controller.dart';
import 'package:jasp_mobile/data/models.dart';
import 'package:jasp_mobile/data/seed.dart';
import 'package:jasp_mobile/data/store.dart';
import 'package:jasp_mobile/features/auth/auth_rules.dart';


class _OfflineClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw const SocketException('offline');
  }
}

Future<JaspController> _app({bool seedExpenses = false}) async {
  final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
  await app.bootstrap();
  await app.login(pin: jayanPin);
  if (seedExpenses) {
    app.snapshot = demoSnapshot(now: DateTime.now());
  }
  return app;
}

void main() {
  test('default API is jasp.roavan.in; retired Droplet URL is remapped', () {
    expect(const AppSettings().apiBaseUrl, kDefaultApiBaseUrl);
    expect(kDefaultApiBaseUrl, 'https://jasp.roavan.in/v1');
    expect(
      AppSettings.fromJson({'apiBaseUrl': 'http://168.144.30.44:3000/v1'}).apiBaseUrl,
      kDefaultApiBaseUrl,
    );
  });

  test('gmail and PIN rules', () {
    expect(isGmailAddress('jayan.raghavan@gmail.com'), isTrue);
    expect(isGmailAddress('jayan@jasp.local'), isFalse);
    expect(isValidPin('2468'), isTrue);
    expect(isValidPin('12'), isFalse);
  });

  test('PIN login does not insert dummy expenses', () async {
    final app = await _app();
    expect(app.session?.user.id, jayan.id);
    expect(app.usingRemote, isFalse);
    expect(app.expenses, isEmpty);
  });

  test('local login filters personal vs shared when expenses exist', () async {
    final app = await _app(seedExpenses: true);
    expect(app.session?.user.id, jayan.id);

    final personal = app.visibleExpenses(const ExpenseFilters(kind: ExpenseKind.personal));
    expect(personal.every((e) => e.kind == ExpenseKind.personal && e.ownerId == jayan.id), isTrue);

    final shared = app.visibleExpenses(const ExpenseFilters(sharedOnly: true));
    expect(shared.every((e) => e.kind == ExpenseKind.shared), isTrue);
    expect(shared, isNotEmpty);

    expect(app.roavanExpenses.every((e) => e.kind == ExpenseKind.shared), isTrue);
    expect(app.roavanExpenses, isNotEmpty);
    expect(app.roavanExpenses.any((e) => e.kind == ExpenseKind.personal), isFalse);
    expect(app.visibleExpenses().any((e) => e.kind == ExpenseKind.personal), isTrue);
    expect(app.visibleExpenses().any((e) => e.kind == ExpenseKind.shared), isTrue);
    expect(app.roavanPaidTotals()[jayan.id], greaterThan(0));
    expect(app.roavanPaidTotals()[shinoj.id], greaterThan(0));
  });

  test('search and necessity filters', () async {
    final app = await _app(seedExpenses: true);
    final fuel = app.visibleExpenses(const ExpenseFilters(query: 'indian oil'));
    expect(fuel, isNotEmpty);
    final luxury = app.visibleExpenses(const ExpenseFilters(necessity: Necessity.luxury));
    expect(luxury.every((e) => e.necessity == Necessity.luxury), isTrue);
  });

  test('date range and payment filters', () async {
    final app = await _app(seedExpenses: true);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final ranged = app.visibleExpenses(ExpenseFilters(from: monthStart, to: now));
    expect(ranged, isNotEmpty);
    final upi = app.visibleExpenses(const ExpenseFilters(paymentMethodId: 'pay-upi'));
    expect(upi.every((e) => e.paymentMethodId == 'pay-upi'), isTrue);
  });

  test('mileage km × rate and closeable monthly report', () async {
    final app = await _app();
    final saved = await app.saveExpense(
      Expense(
        id: app.newId(),
        title: 'Office run',
        amountPaise: 12000,
        kind: ExpenseKind.personal,
        necessity: Necessity.necessary,
        categoryId: 'cat-mileage',
        paymentMethodId: 'pay-cash',
        spentAt: DateTime.now(),
        ownerId: jayan.id,
        paidByUserId: jayan.id,
        splitMethod: SplitMethod.equal,
        participants: [ExpenseParticipant(userId: jayan.id, sharePaise: 12000)],
        createdAt: DateTime.now(),
        distanceKm: 10,
        ratePaisePerKm: 1200,
      ),
    );
    expect(saved.distanceKm, 10);
    expect(saved.amountPaise, 12000);

    final now = DateTime.now();
    final closed = await app.closeMonth(year: now.year, month: now.month, kind: ExpenseKind.personal);
    expect(closed.isClosed, isTrue);
    expect(app.closedReport(year: now.year, month: now.month, kind: ExpenseKind.personal), isNotNull);
  });

  test('settle up clears Roavan nets', () async {
    final app = await _app(seedExpenses: true);
    expect(app.nets().values.any((v) => v != 0), isTrue);
    await app.settleUp();
    expect(app.nets().values.every((v) => v == 0), isTrue);
  });

  test('wrong PIN fails', () async {
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    expect(
      () => app.login(pin: '0000'),
      throwsA(isA<Exception>()),
    );
  });

  test('each member PIN must be unique', () async {
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    expect(
      () => app.register(
        email: 'shinoj.partner@gmail.com',
        displayName: 'Shinoj',
        pin: jayanPin,
      ),
      throwsA(isA<Exception>()),
    );
    await app.register(
      email: 'shinoj.partner@gmail.com',
      displayName: 'Shinoj',
      pin: '8642',
    );
    expect(app.session?.user.email, 'shinoj.partner@gmail.com');
    await app.logout();
    await app.login(pin: jayanPin);
    expect(app.session?.user.id, jayan.id);
  });

  test('pull-to-refresh refetches expenses from jasp.roavan.in', () async {
    final httpClient = _LiveClient();
    final app = JaspController(store: MemoryStore(), httpClient: httpClient);
    await app.bootstrap();
    await app.login(pin: jayanPin);
    expect(app.usingRemote, isTrue);
    expect(app.expenses, isNotEmpty);
    expect(app.expenses.first.title, 'Live tiffin');
    expect(app.visibleExpenses().every((e) => e.kind != ExpenseKind.personal || e.ownerId == jayan.id), isTrue);

    httpClient.expenseTitle = 'After refresh';
    await app.refreshFromRemote();
    expect(app.expenses.single.title, 'After refresh');
    expect(
      httpClient.gets.where((u) => u.host == 'jasp.roavan.in' && u.path.endsWith('/expenses')),
      isNotEmpty,
    );
  });
}

class _LiveClient extends http.BaseClient {
  String expenseTitle = 'Live tiffin';
  final gets = <Uri>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    gets.add(request.url);
    final path = request.url.path;
    Object payload = <dynamic>[];
    if (path.endsWith('/auth/pin-login')) {
      payload = {
        'accessToken': 'tok',
        'refreshToken': 'ref',
        'user': jayan.toJson(),
      };
    } else if (path.endsWith('/expenses')) {
      payload = {
        'items': [
          {
            'id': 'exp-live',
            'merchant': expenseTitle,
            'amountInr': '120.00',
            'visibility': 'personal',
            'ownerId': jayan.id,
            'paidByUserId': jayan.id,
            'occurredOn': '2026-12-03',
            'createdAt': '2026-12-03T00:00:00.000Z',
            'participants': [
              {'userId': jayan.id, 'shareAmountInr': '120.00', 'percentage': '100.0000', 'shares': '1.0000'},
            ],
          },
        ],
        'total': 1,
        'page': 1,
        'limit': 100,
      };
    }
    final bytes = utf8.encode(jsonEncode(payload));
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable([bytes]),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}
