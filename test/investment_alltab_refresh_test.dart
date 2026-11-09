import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/home/ui/screens/investments_new.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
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

List<Map<String, dynamic>> _seed(String dateStr, String timeStr) => [
  {
    'name': 'Bank Al Habib',
    'logo': 'assets/images/banks/bahl.png',
    'title': 'Salary Cr',
    'amount': 500000,
    'date': dateStr,
    'time': timeStr,
  },
  {
    'name': 'Al Meezan',
    'logo': 'assets/images/banks/almeezan.png',
    'title': 'Received from Bank Al Habib',
    'amount': 100000,
    'date': dateStr,
    'time': timeStr,
    'category': 'investment',
  },
];

void main() {
  testWidgets('Add Investment on All tab shows the new entry in the list', (
    tester,
  ) async {
    final now = DateTime.now();
    final dateStr = DateFormat('dd-MMMM-yyyy').format(now);
    final timeStr = DateFormat('hh:mm a').format(now);

    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      ..._flags,
      'account_keytest-user': jsonEncode(_seed(dateStr, timeStr)),
      'expense_keytest-user': jsonEncode([]),
      'savings_key_test-user': jsonEncode([]),
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: InvestmentsPage()));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));

    await tester.tap(find.text('Add Investment'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextField).last, '25000');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Transfer'));
    await tester.pumpAndSettle(const Duration(milliseconds: 1500));

    // expand the current year, then the current month
    await tester.tap(find.byKey(Key('year-${now.year}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(Key('${now.year}-${now.month}')));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    final prefs = await SharedPreferences.getInstance();
    final rows =
        (jsonDecode(prefs.getString('account_keytest-user') ?? '[]') as List)
            .cast<Map<String, dynamic>>();
    debugPrint('=== ALL TAB ADD: STORED ===');
    for (final r in rows) {
      debugPrint('  ${r['name']} | ${r['title']} | ${r['amount']}');
    }

    final credits = rows.where(
      (r) => r['name'] == 'Al Meezan' && (r['amount'] as num).toInt() == 25000,
    );
    debugPrint('stored 25000 credits = ${credits.length}');

    debugPrint(
      'UI shows "Rs. 25,000": '
      '${find.text('Rs. 25,000').evaluate().length}',
    );
    debugPrint(
      'UI shows Received from Bank Al Habib x '
      '${find.textContaining('Received from Bank Al Habib').evaluate().length}',
    );

    expect(credits.length, 1, reason: 'exactly one new deposit must be stored');
    expect(
      find.text('Rs. 25,000'),
      findsWidgets,
      reason: 'the new entry must be visible without reopening the page',
    );
  });
}
