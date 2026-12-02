import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:jasp_mobile/data/controller.dart';
import 'package:jasp_mobile/data/models.dart';
import 'package:jasp_mobile/data/seed.dart';
import 'package:jasp_mobile/data/store.dart';

class _OfflineClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw const SocketException('offline');
  }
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

  test('local login seeds demo snapshot and filters personal vs shared', () async {
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    await app.login(email: jayan.email, password: demoPassword);
    expect(app.session?.user.id, jayan.id);
    expect(app.usingRemote, isFalse);
    expect(app.expenses, isNotEmpty);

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
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    await app.login(email: jayan.email, password: demoPassword);
    final fuel = app.visibleExpenses(const ExpenseFilters(query: 'indian oil'));
    expect(fuel, isNotEmpty);
    final luxury = app.visibleExpenses(const ExpenseFilters(necessity: Necessity.luxury));
    expect(luxury.every((e) => e.necessity == Necessity.luxury), isTrue);
  });

  test('date range and payment filters', () async {
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    await app.login(email: jayan.email, password: demoPassword);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final ranged = app.visibleExpenses(ExpenseFilters(from: monthStart, to: now));
    expect(ranged, isNotEmpty);
    final upi = app.visibleExpenses(const ExpenseFilters(paymentMethodId: 'pay-upi'));
    expect(upi.every((e) => e.paymentMethodId == 'pay-upi'), isTrue);
  });

  test('mileage km × rate and closeable monthly report', () async {
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    await app.login(email: jayan.email, password: demoPassword);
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
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    await app.login(email: jayan.email, password: demoPassword);
    expect(app.nets().values.any((v) => v != 0), isTrue);
    await app.settleUp();
    expect(app.nets().values.every((v) => v == 0), isTrue);
  });

  test('wrong password fails', () async {
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    expect(
      () => app.login(email: jayan.email, password: 'nope'),
      throwsA(isA<Exception>()),
    );
  });
}
