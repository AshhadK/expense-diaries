import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/analytics/ui/analytics_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime.now();
  final dateFormat = DateFormat('dd-MMMM-yyyy');

  String thisMonth(int day, {int monthOffset = 0}) =>
      dateFormat.format(DateTime(now.year, now.month + monthOffset, day));

  Map<String, dynamic> tx(
    String name,
    int amount,
    String title, {
    String? category,
    required String date,
    required String time,
  }) => {
    'name': name,
    'logo': 'assets/images/banks/cash.png',
    'title': title,
    'amount': amount,
    if (category != null) 'category': category,
    'date': date,
    'time': time,
  };

  Map<String, dynamic> expense(String name, int amount, String date) => {
    'name': name,
    'title': name,
    'amount': amount,
    'account': 'Cash',
    'date': date,
    'time': '02:00 PM',
  };

  Future<void> seedPreferences(
    List<Map<String, dynamic>> accounts,
    List<Map<String, dynamic>> expenses,
  ) async {
    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      'account_keytest-user': jsonEncode(accounts),
      'expense_keytest-user': jsonEncode(expenses),
      'savings_key_test-user': jsonEncode([]),
      'payable_keytest-user': jsonEncode([]),
      'receivable_keytest-user': jsonEncode([]),
      'third_party_ledger_key_test-user': jsonEncode([]),
    });
  }

  // Tall viewport so most of the lazily built page is rendered.
  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 1920);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    await tester.pumpWidget(const MaterialApp(home: AnalyticsPage()));
    await tester.pumpAndSettle();
  }

  final accounts = <Map<String, dynamic>>[
    tx('Cash', 10000, 'Salary Cr', date: thisMonth(1), time: '09:00 AM'),
    tx(
      'Cash',
      -2000,
      'Transfer to Al Meezan',
      date: thisMonth(5),
      time: '10:00 AM',
    ),
    tx(
      'Al Meezan',
      2000,
      'Received from Cash',
      category: 'investment',
      date: thisMonth(5),
      time: '10:00 AM',
    ),
    tx(
      'Cash',
      5000,
      'Salary Cr',
      date: thisMonth(3, monthOffset: -1),
      time: '09:00 AM',
    ),
  ];

  final expenses = <Map<String, dynamic>>[
    expense('Junk Food', 3000, thisMonth(7)),
  ];

  group('AnalyticsPage', () {
    testWidgets('shows the monthly overview from real transactions', (
      tester,
    ) async {
      await seedPreferences(accounts, expenses);
      await pumpPage(tester);

      expect(find.text('THIS MONTH'), findsOneWidget);
      // Net savings hero: 10,000 - 3,000 = 7,000 (70% of income).
      expect(find.text('+ Rs 7,000'), findsOneWidget);
      expect(find.text('70.0%'), findsOneWidget);
      // Metric tiles. Income and investment values also appear in the
      // position card, so at least two occurrences are expected.
      expect(find.text('Rs 10,000'), findsAtLeastNWidgets(2));
      expect(find.text('Rs 3,000'), findsOneWidget);
      expect(find.text('Rs 2,000'), findsAtLeastNWidgets(2));
    });

    testWidgets('shows the current financial position and net worth', (
      tester,
    ) async {
      await seedPreferences(accounts, expenses);
      await pumpPage(tester);

      expect(find.text('CURRENT FINANCIAL POSITION'), findsOneWidget);
      expect(find.text('NET WORTH'), findsOneWidget);
      // 8,000 cash + 2,000 savings; the transfer cancels out.
      expect(find.text('Rs 10,000'), findsAtLeastNWidgets(2));
      expect(find.text('Cash & bank balances'), findsOneWidget);
      expect(find.text('Investments (Al Meezan + Pak Qatar)'), findsOneWidget);
    });

    testWidgets('date filters rescope the overview', (tester) async {
      await seedPreferences(accounts, expenses);
      await pumpPage(tester);

      await tester.tap(find.text('Last Month'));
      await tester.pumpAndSettle();

      // Only last month's salary is in range.
      expect(find.text('LAST MONTH'), findsOneWidget);
      expect(find.text('Rs 5,000'), findsOneWidget);
      expect(find.text('Rs 0'), findsAtLeastNWidgets(1));

      await tester.tap(find.text('All Time'));
      await tester.pumpAndSettle();

      expect(find.text('ALL TIME'), findsOneWidget);
      expect(find.text('+ Rs 12,000'), findsOneWidget);
      expect(find.text('Rs 15,000'), findsOneWidget);
    });

    testWidgets('selecting a month shows its detailed breakdown', (
      tester,
    ) async {
      await seedPreferences(accounts, expenses);
      await pumpPage(tester);

      await tester.tap(find.text('Last 3 Months'));
      await tester.pumpAndSettle();

      final monthLabel = DateFormat(
        'MMMM yyyy',
      ).format(DateTime(now.year, now.month));
      // The history section lives below the fold of the scrolling page.
      await tester.dragUntilVisible(
        find.text(monthLabel),
        find.byType(ListView).first,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(monthLabel));
      await tester.pumpAndSettle();

      // The detail card renders near the top of the page.
      await tester.dragUntilVisible(
        find.text(monthLabel.toUpperCase()),
        find.byType(ListView).first,
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();

      expect(find.text('MONTH BREAKDOWN'), findsOneWidget);
      expect(find.text(monthLabel.toUpperCase()), findsOneWidget);
      expect(find.text('Top expense categories'), findsOneWidget);
      expect(find.text('Junk Food'), findsOneWidget);
      expect(find.text('Savings balance at month end'), findsOneWidget);

      // Tapping the same month again clears the selection.
      await tester.dragUntilVisible(
        find.text(monthLabel),
        find.byType(ListView).first,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(monthLabel));
      await tester.pumpAndSettle();
      expect(find.text('MONTH BREAKDOWN'), findsNothing);
    });

    testWidgets('shows an empty state when there is no data', (tester) async {
      await seedPreferences([], []);
      await pumpPage(tester);

      expect(find.text('No financial data yet'), findsOneWidget);
      expect(find.text('THIS MONTH'), findsNothing);
    });
  });
}
