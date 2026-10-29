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
      {
        'name': 'Pak Qatar',
        'logo': 'assets/images/banks/pakqatar.png',
        'title': 'Received from Bank Al Habib',
        'amount': 200000,
        'date': dateStr,
        'time': timeStr,
        'category': 'investment',
      },
    ];

Future<List<Map<String, dynamic>>> _stored() async {
  final prefs = await SharedPreferences.getInstance();
  return (jsonDecode(prefs.getString('account_keytest-user') ?? '[]') as List)
      .cast<Map<String, dynamic>>();
}

void main() {
  testWidgets('Add Investment from the Pak Qatar tab credits Pak Qatar',
      (tester) async {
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

    await tester.tap(find.widgetWithText(Tab, 'Pak Qatar'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.tap(find.text('Add Investment'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.enterText(find.byType(TextField).last, '25000');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Transfer'));
    await tester.pumpAndSettle(const Duration(milliseconds: 1200));

    final rows = await _stored();
    debugPrint('=== ADD FROM PAK QATAR TAB ===');
    for (final r in rows) {
      debugPrint('  ${r['name']} | ${r['title']} | ${r['amount']}');
    }
    final pakQatarCredit = rows.any((r) =>
        r['name'] == 'Pak Qatar' && (r['amount'] as num).toInt() == 25000);
    final alMeezanCredit = rows.any((r) =>
        r['name'] == 'Al Meezan' && (r['amount'] as num).toInt() == 25000);
    debugPrint('pakQatarCredit=$pakQatarCredit alMeezanCredit=$alMeezanCredit');
    expect(pakQatarCredit, isTrue,
        reason: 'money was credited to the wrong fund');
  });

  testWidgets('Withdraw from the Pak Qatar tab debits Pak Qatar',
      (tester) async {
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

    await tester.tap(find.widgetWithText(Tab, 'Pak Qatar'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.tap(find.text('Withdraw'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    await tester.enterText(find.byType(TextField).last, '30000');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Transfer'));
    await tester.pumpAndSettle(const Duration(milliseconds: 1200));

    final rows = await _stored();
    debugPrint('=== WITHDRAW FROM PAK QATAR TAB ===');
    for (final r in rows) {
      debugPrint('  ${r['name']} | ${r['title']} | ${r['amount']}');
    }
    final pakQatarDebit = rows.any((r) =>
        r['name'] == 'Pak Qatar' && (r['amount'] as num).toInt() == -30000);
    final alMeezanDebit = rows.any((r) =>
        r['name'] == 'Al Meezan' && (r['amount'] as num).toInt() == -30000);
    debugPrint('pakQatarDebit=$pakQatarDebit alMeezanDebit=$alMeezanDebit');
    expect(pakQatarDebit, isTrue,
        reason: 'money was withdrawn from the wrong fund');
  });
}
