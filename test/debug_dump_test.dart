import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/analytics/ui/analytics_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('debug dump', (tester) async {
    final now = DateTime.now();
    final dateFormat = DateFormat('dd-MMMM-yyyy');
    String thisMonth(int day) =>
        dateFormat.format(DateTime(now.year, now.month, day));

    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      'account_keytest-user': jsonEncode([
        {
          'name': 'Cash',
          'title': 'Salary Cr',
          'amount': 10000,
          'date': thisMonth(1),
          'time': '09:00 AM',
        },
        {
          'name': 'Cash',
          'title': 'Transfer to Al Meezan',
          'amount': -2000,
          'date': thisMonth(5),
          'time': '10:00 AM',
        },
        {
          'name': 'Al Meezan',
          'title': 'Received from Cash',
          'amount': 2000,
          'category': 'investment',
          'date': thisMonth(5),
          'time': '10:00 AM',
        },
      ]),
      'expense_keytest-user': jsonEncode([
        {
          'name': 'Junk Food',
          'title': 'Junk Food',
          'amount': 3000,
          'account': 'Cash',
          'date': thisMonth(7),
          'time': '02:00 PM',
        },
      ]),
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 1920);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });

    await tester.pumpWidget(const MaterialApp(home: AnalyticsPage()));
    await tester.pumpAndSettle();

    final texts = find
        .byWidgetPredicate((w) => w is Text)
        .evaluate()
        .map((e) => (e.widget as Text).data ?? '')
        .where((t) => t.contains('Rs') || t.toUpperCase().contains('WORTH'))
        .toList();
    // ignore: avoid_print
    debugPrint('FOUND TEXTS: $texts');
    expect(true, isTrue);
  });
}
