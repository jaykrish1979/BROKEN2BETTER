import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:jasp_mobile/app/jasp_app.dart';
import 'package:jasp_mobile/data/controller.dart';
import 'package:jasp_mobile/data/seed.dart';
import 'package:jasp_mobile/data/store.dart';
import 'package:jasp_mobile/ui/logout_button.dart';
import 'package:provider/provider.dart';

class _OfflineClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw const SocketException('offline');
  }
}

void main() {
  testWidgets('PIN login then dashboard shows this month, personal vs Roavan', (tester) async {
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
    await tester.enterText(find.byType(TextFormField).first, jayanPin);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Hi, ${jayan.displayName}'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsWidgets);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Personal'), findsWidgets);
    expect(find.text('Roavan'), findsWidgets);

    Finder nav(String label) =>
        find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

    await tester.tap(nav('Expenses'));
    await tester.pumpAndSettle();
    expect(find.text('Search title, merchant, notes'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsWidgets);

    await tester.tap(nav('Roavan'));
    await tester.pumpAndSettle();
    expect(find.text('How much each paid'), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsWidgets);
    expect(find.text('Who owes whom'), findsOneWidget);
    expect(find.text('Add Roavan'), findsOneWidget);
    expect(nav('Trips'), findsNothing);

    await tester.tap(nav('More'));
    await tester.pumpAndSettle();
    expect(find.text('Budgets'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Monthly reports'), findsOneWidget);
    expect(find.text('Receipts inbox'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('Settings Log out returns to PIN sign-in', (tester) async {
    final controller = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await controller.bootstrap();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const JaspApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, jayanPin);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Log out'), findsWidgets);
    await tester.tap(find.byType(LogoutButton));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('registration asks for Gmail username and a unique PIN', (tester) async {
    final controller = JaspController(store: MemoryStore(), httpClient: _OfflineClient());
    await controller.bootstrap();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const JaspApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Register'), findsWidgets);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Jayan');
    await tester.enterText(fields.at(1), 'jayan.raghavan@gmail.com');
    await tester.enterText(fields.at(2), 'JaspPhase1!');
    await tester.enterText(fields.at(3), '8642');
    await tester.enterText(fields.at(4), '8642');
    await tester.tap(find.text('Create account').last);
    await tester.pumpAndSettle();

    expect(find.text('Hi, Jayan'), findsOneWidget);
    expect(controller.expenses, isEmpty);
  });
}
