import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/home/ui/screens/investments_new.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _flags = {
  'recovery_bahl_almeezan_60000_20260922_v2': true,
  'correction_bahl_payables_10500': true,
  'correction_bahl_recovery_60000_20261015': true,
  'correction_bahl_phantom_60000_20261015_v3': true,
  'correction_bahl_phantom_60000_20261015_v4': true,
  'correction_mom_payable_16000': true,
  'correction_pakqatar_inout_10000_v6': true,
};

List<Map<String, dynamic>> _row(String date) => [
  {
    'name': 'Al Meezan',
    'logo': 'assets/images/banks/almeezan.png',
    'title': 'Received from Bank Al Habib',
    'amount': 100000,
    'date': date,
    'time': '10:00 AM',
    'category': 'investment',
  },
];

void main() {
  testWidgets('fiscal year option groups Jul-Jun entries into one FY', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      ..._flags,
      'account_keytest-user': jsonEncode([
        ..._row('15-September-2025'),
        ..._row('20-February-2026'),
        ..._row('05-August-2024'),
      ]),
      'expense_keytest-user': jsonEncode([]),
      'savings_key_test-user': jsonEncode([]),
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: InvestmentsPage()));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));

    // calendar mode keeps the plain year headers
    expect(find.text('2025'), findsOneWidget);
    expect(find.text('FY 2025-26'), findsNothing);

    await tester.tap(find.text('Fiscal Year'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    // Sep 2025 and Feb 2026 both belong to FY 2025-26
    expect(find.text('2025'), findsNothing);
    expect(find.text('FY 2025-26'), findsOneWidget);
    expect(find.text('FY 2024-25'), findsOneWidget);
    expect(find.text('FY 2026-27'), findsNothing);

    await tester.tap(find.text('FY 2025-26'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    // fiscal months carry their own calendar year label
    expect(find.text('September 2025'), findsOneWidget);
    expect(find.text('February 2026'), findsOneWidget);

    await tester.tap(find.byKey(const Key('2025-9')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Rs. 100,000'), findsWidgets);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('2025'), findsOneWidget);
    expect(find.text('FY 2025-26'), findsNothing);
  });
}
