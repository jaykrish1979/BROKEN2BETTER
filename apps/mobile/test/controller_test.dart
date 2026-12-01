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

  test('wrong password fails', () async {
    final app = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await app.bootstrap();
    expect(
      () => app.login(email: jayan.email, password: 'nope'),
      throwsA(isA<Exception>()),
    );
  });
}
