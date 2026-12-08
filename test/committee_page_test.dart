import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/home/ui/screens/committee_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<List<Map<String, dynamic>>> readStored(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> pumpPage(WidgetTester tester) async {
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
      'savings_key_test-user': jsonEncode([]),
    });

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
            child: const CommitteePage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 800));
  }

  testWidgets('committee plan saves, then a contribution moves cash into it', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(find.text('No committees yet'), findsOneWidget);

    await tester.tap(find.text('Add Committee'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'Office Committee');
    await tester.enterText(fields.at(1), '10,000');
    await tester.enterText(fields.at(2), '10');
    await tester.enterText(fields.at(3), '4');
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('Add')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 800));

    expect(find.text('Office Committee'), findsOneWidget);
    var committees = (await readStored('savings_key_test-user'))
        .where((row) => row['holdingType'] == 'bc')
        .toList();
    expect(committees, hasLength(1));
    expect(committees.single['monthlyAmount'], 10000);
    expect(committees.single['totalMonths'], 10);
    expect(committees.single['payoutMonth'], 4);
    expect(committees.single['amount'], 0);

    await tester.tap(find.text('Office Committee'));
    await tester.pumpAndSettle();
    expect(find.text('Add amount'), findsOneWidget);
    await tester.tap(find.text('Add amount'));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));

    committees = (await readStored('savings_key_test-user'))
        .where((row) => row['holdingType'] == 'bc')
        .toList();
    expect(committees.single['amount'], 10000);
    final entries = committees.single['entries'] as List;
    expect(entries, hasLength(1));
    expect((entries.single as Map)['type'], 'contribution');
    expect((entries.single as Map)['amount'], 10000);

    final accounts = await readStored('account_keytest-user');
    final bcRow = accounts.firstWhere((row) => row['category'] == 'bc');
    expect(bcRow['name'], 'Cash');
    expect(bcRow['amount'], -10000);
    expect(bcRow['title'], 'BC - Office Committee');

    await tester.pump(const Duration(seconds: 3));
  });
}
