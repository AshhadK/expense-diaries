import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/ui/screens/detailed_accounts_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  testWidgets(
    'settled payables and collected receivables stop showing as deposits',
    (tester) async {
      final now = DateTime.now();
      final dateStr = DateFormat('dd-MMMM-yyyy').format(now);
      final timeStr = DateFormat('hh:mm a').format(now);

      Map<String, dynamic> row(
        String title,
        int amount,
        String category,
        String time,
      ) => {
        'name': 'Cash',
        'logo': 'assets/images/banks/cash.png',
        'title': title,
        'amount': amount,
        'category': category,
        'date': dateStr,
        'time': time,
      };

      SharedPreferences.setMockInitialValues({
        'token': 'test-user',
        'account_keytest-user': jsonEncode([
          row('Salary Cr', 10000, 'income', timeStr),
          row('Payable booked - Ali', 2500, 'payable', '01:00 PM'),
          row('Paid to Ali', -2500, 'payable', '02:00 PM'),
          row('Payable booked - Bilal', 4000, 'payable', '03:00 PM'),
          row('Paid to Bilal', -1500, 'payable', '04:00 PM'),
          row('Receivable booked - Usman', -3000, 'receivable', '05:00 PM'),
          row('Received from Usman', 3000, 'receivable', '06:00 PM'),
          row('Receivable booked - Tariq', -5000, 'receivable', '07:00 PM'),
          row('Received from Tariq', 2000, 'receivable', '08:00 PM'),
        ]),
        'expense_keytest-user': jsonEncode([]),
        'payable_keytest-user': jsonEncode([]),
        'receivable_keytest-user': jsonEncode([]),
      });

      await tester.pumpWidget(const MaterialApp(home: DetailedAccountsPage()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Payable booked - Ali'), findsNothing);
      expect(find.text('Paid to Ali'), findsNothing);
      expect(find.text('Payable booked - Bilal'), findsOneWidget);
      expect(find.text('Received from Usman'), findsNothing);
      expect(find.text('Received from Tariq'), findsNothing);
      expect(find.text('Salary Cr'), findsOneWidget);
      expect(find.text('+ Rs. 14000'), findsOneWidget);
    },
  );
}
