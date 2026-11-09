import 'dart:convert';

import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'investment transfer survives the reload the dialog fires with it',
    () async {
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

      final bloc = HomeBloc();
      bloc.add(OnPageLoadEvents());
      await Future.delayed(const Duration(milliseconds: 500));

      // Exactly what the "Add Investment" dialog submits, back to back.
      bloc.add(
        AddMultipleAccountEvent(
          firstAccount: {
            'name': 'Bank Al Habib',
            'title': 'Transfer to Al Meezan',
            'logo': 'assets/images/banks/bahl.png',
            'amount': -20000,
            'balance': 80000,
            'date': dateStr,
            'time': timeStr,
          },
          secondAccount: {
            'name': 'Al Meezan',
            'title': 'Received from Bank Al Habib',
            'logo': 'assets/images/banks/almeezan.png',
            'amount': 20000,
            'balance': 20000,
            'date': dateStr,
            'time': timeStr,
            'category': 'investment',
          },
        ),
      );
      bloc.add(OnPageLoadEvents());

      await Future.delayed(const Duration(seconds: 2));

      final prefs = await SharedPreferences.getInstance();
      final stored =
          (jsonDecode(prefs.getString('account_keytest-user')!) as List)
              .cast<Map<String, dynamic>>();

      final hasDeduction = stored.any(
        (row) => row['name'] == 'Bank Al Habib' && row['amount'] == -20000,
      );
      final hasDeposit = stored.any(
        (row) => row['name'] == 'Al Meezan' && row['amount'] == 20000,
      );

      print('STORED ROWS: ${stored.length}');
      print('hasDeduction=$hasDeduction hasDeposit=$hasDeposit');
      print('STATE myAccounts=${bloc.state.myAccounts.length}');
      print(
        'STATE investmentAccountList=${bloc.state.investmentAccountList.length}',
      );
      print('STATE investmentBalance=${bloc.state.investmentBalance}');

      expect(hasDeduction, isTrue, reason: 'deduction row was lost from prefs');
      expect(hasDeposit, isTrue, reason: 'deposit row was lost from prefs');
      expect(
        bloc.state.investmentAccountList,
        isNotEmpty,
        reason: 'UI state lost the investment rows',
      );

      await bloc.close();
    },
  );
}
