import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:jasp_mobile/app/jasp_app.dart';
import 'package:jasp_mobile/data/controller.dart';
import 'package:jasp_mobile/data/seed.dart';
import 'package:jasp_mobile/data/store.dart';
import 'package:provider/provider.dart';

class _OfflineClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw const SocketException('offline');
  }
}

void main() {
  testWidgets('login then dashboard shows this month, personal vs Roavan', (tester) async {
    final controller = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await controller.bootstrap();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const JaspApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Hi, ${jayan.displayName}'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Personal'), findsWidgets);
    expect(find.text('Roavan'), findsWidgets);

    Finder nav(String label) =>
        find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

    await tester.tap(nav('Expenses'));
    await tester.pumpAndSettle();
    expect(find.text('Search title, merchant, notes'), findsOneWidget);

    await tester.tap(nav('Roavan'));
    await tester.pumpAndSettle();
    expect(find.text('How much each paid'), findsOneWidget);
    expect(find.text('Who owes whom'), findsOneWidget);
    expect(find.text('Add Roavan'), findsOneWidget);
    expect(nav('Trips'), findsNothing);

    await tester.tap(nav('More'));
    await tester.pumpAndSettle();
    expect(find.text('Budgets'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Monthly reports'), findsOneWidget);
    expect(find.text('Receipts inbox'), findsOneWidget);
  });
}
