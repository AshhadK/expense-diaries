import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/home/ui/screens/zakat_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _flags = {
  'recovery_bahl_almeezan_60000_20260922_v2': true,
  'correction_bahl_payables_10500': true,
  'correction_bahl_recovery_60000_20261015': true,
  'correction_bahl_phantom_60000_20261015_v3': true,
  'correction_bahl_phantom_60000_20261015_v4': true,
  'correction_pakqatar_inout_10000_v6': true,
};

void main() {
  testWidgets('Zakat page finds the nisab year and reports 2.5%',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      ..._flags,
      'zakat_gold_rate_test-user': 200000.0,
      'zakat_silver_rate_test-user': 2500.0,
      'account_keytest-user': jsonEncode([
        {
          'name': 'Cash',
          'logo': 'assets/images/banks/cash.png',
          'title': 'Opening',
          'amount': 2000000,
          'date': '01-January-2024',
          'time': '10:00 AM',
        },
      ]),
      'expense_keytest-user': jsonEncode([]),
      'savings_key_test-user': jsonEncode([
        {
          'id': 'g1',
          'name': 'Gold',
          'logo': 'assets/images/banks/gold.png',
          'title': 'Gold',
          'holdingType': 'gold',
          'grams': 10,
          'karat': 24,
          'amount': 0,
          'date': '01-January-2024',
          'time': '10:00 AM',
        },
      ]),
      'payable_keytest-user': jsonEncode([
        {
          'name': 'Bilal',
          'amount': -500000,
          'category': 'payable',
          'date': '01-January-2024',
          'time': '10:00 AM',
        },
      ]),
      'receivable_keytest-user': jsonEncode([]),
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: ZakatPage()));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));

    // Cash 2,000,000 + gold 10g 24K at 200,000/g - payable 500,000
    expect(find.text('Rs. 2,000,000'), findsWidgets);
    expect(find.text('Rs. 3,500,000'), findsWidgets);
    expect(find.text('Zakat payable'), findsOneWidget);
    expect(find.text('Rs. 87,500'), findsWidgets);
    expect(find.text('Rs. 1,530,900'), findsWidgets);
    expect(find.text('24K gold / gram'), findsOneWidget);

    // Let the auto-sync debounce timer that storeList leaves behind fire.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  });

  testWidgets('Zakat page asks for a rate when none is stored', (tester) async {
    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      ..._flags,
      'account_keytest-user': jsonEncode([]),
      'expense_keytest-user': jsonEncode([]),
      'savings_key_test-user': jsonEncode([]),
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: ZakatPage()));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));

    expect(
      find.text('Set the gold and silver rate to work out nisab.'),
      findsOneWidget,
    );
    expect(find.text('Below nisab'), findsOneWidget);
  });
}
