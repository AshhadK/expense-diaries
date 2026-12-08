import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/home/ui/screens/holdings_page.dart';
import 'package:flutter_expense_app/home/ui/screens/savings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  void mockPrefs(List<Map<String, dynamic>> savings) {
    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      'recovery_bahl_almeezan_60000_20260922_v2': true,
      'correction_bahl_payables_10500': true,
      'account_keytest-user': jsonEncode([
        {
          'name': 'Cash',
          'logo': 'assets/images/banks/cash.png',
          'amount': 100000,
          'title': 'Opening',
          'date': '01-January-2026',
          'time': '10:00 am',
        },
      ]),
      'expense_keytest-user': jsonEncode([]),
      'savings_key_test-user': jsonEncode(savings),
    });
  }

  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(0.75)),
            child: page,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 800));
  }

  testWidgets('holdings page tabs between gold and BC without a total tab', (
    tester,
  ) async {
    mockPrefs([]);
    await pump(tester, const HoldingsPage(initialTab: 1));

    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('BC'), findsOneWidget);
    expect(find.text('No committees yet'), findsOneWidget);

    await tester.tap(find.text('Gold'));
    await tester.pumpAndSettle();
    expect(find.text('No gold yet'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('savings shows both add buttons when no holding exists', (
    tester,
  ) async {
    mockPrefs([]);
    await pump(tester, const SavingsPage());
    expect(find.text('Add Gold'), findsOneWidget);
    expect(find.text('Add BC'), findsOneWidget);
    expect(find.text('Gold'), findsNothing);
    expect(find.text('Committee'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('add gold button hides once a gold holding exists', (
    tester,
  ) async {
    mockPrefs([
      {
        'id': 'g1',
        'name': 'Gold',
        'logo': 'assets/images/banks/gold.png',
        'holdingType': 'gold',
        'grams': 10.0,
        'karat': 24,
        'weightUnit': 'gram',
        'buyingPricePkr': 250000,
        'amount': 250000,
      },
    ]);
    await pump(tester, const SavingsPage());
    expect(find.text('Add Gold'), findsNothing);
    expect(find.text('Add BC'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('both add buttons hide once gold and BC exist', (tester) async {
    mockPrefs([
      {
        'id': 'g1',
        'name': 'Gold',
        'logo': 'assets/images/banks/gold.png',
        'holdingType': 'gold',
        'grams': 10.0,
        'karat': 24,
        'weightUnit': 'gram',
        'buyingPricePkr': 250000,
        'amount': 250000,
      },
      {
        'id': 'c1',
        'name': 'Office Committee',
        'logo': 'assets/images/banks/committee.png',
        'holdingType': 'bc',
        'monthlyAmount': 10000,
        'totalMonths': 10,
        'payoutMonth': 4,
        'startDate': '01-January-2026',
        'amount': 0,
        'entries': [],
      },
    ]);
    await pump(tester, const SavingsPage());
    expect(find.text('Add Gold'), findsNothing);
    expect(find.text('Add BC'), findsNothing);
    expect(find.text('Committee'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}
