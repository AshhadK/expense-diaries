import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/home/ui/screens/investments_new.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Add Investment dialog deducts source account', (tester) async {
    final now = DateTime.now();
    final dateStr = DateFormat('dd-MMMM-yyyy').format(now);
    final timeStr = DateFormat('hh:mm a').format(now);

    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      'account_keytest-user': jsonEncode([
        {
          'name': 'Bank Al Habib',
          'logo': 'assets/images/banks/bahl.png',
          'title': 'Salary Cr',
          'amount': 100000,
          'date': dateStr,
          'time': timeStr,
        },
      ]),
      'expense_keytest-user': jsonEncode([]),
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: InvestmentsPage()));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));

    expect(find.text('Add Investment'), findsOneWidget);
    await tester.tap(find.text('Add Investment'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '25000');
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Transfer'));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));

    final prefs = await SharedPreferences.getInstance();
    final stored =
        (jsonDecode(prefs.getString('account_keytest-user') ?? '[]') as List)
            .cast<Map<String, dynamic>>();
    debugPrint('STORED: ${jsonEncode(stored)}');

    final deductions = stored.where(
      (r) =>
          r['name'] == 'Bank Al Habib' &&
          int.tryParse(r['amount'].toString())! < 0,
    );
    expect(deductions.length, 1, reason: 'source deduction row must be stored');

    final credits = stored.where(
      (r) =>
          r['name'] == 'Al Meezan' &&
          (r['amount'] as num).toInt() == 25000,
    );
    expect(credits.length, 1);
  });
}
