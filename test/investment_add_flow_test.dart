import 'dart:convert';

import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('adding an investment deducts the source account balance', () async {
    final now = DateTime.now();
    final dateStr = DateFormat('dd-MMMM-yyyy').format(now);
    final timeStr = DateFormat('hh:mm a').format(now);

    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      'account_keytest-user': jsonEncode([
        {
          'name': 'Cash',
          'logo': 'assets/images/banks/cash.png',
          'title': 'Salary Cr',
          'amount': 10000,
          'date': dateStr,
          'time': timeStr,
        },
      ]),
      'expense_keytest-user': jsonEncode([]),
    });

    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await Future.delayed(const Duration(milliseconds: 500));

    expect(bloc.state.aggregatedAccountsList, isNotEmpty);
    final cashBefore =
        bloc.state.aggregatedAccountsList.firstWhere(
              (a) => a['name'] == 'Cash',
            )['amount']
            as int;
    expect(cashBefore, 10000);

    // This is exactly what the "Add Investment" dialog submits:
    // a paired deduction row (source) + credit row (investment).
    bloc.add(
      AddMultipleAccountEvent(
        firstAccount: {
          'name': 'Cash',
          'title': 'Transfer to Al Meezan',
          'logo': 'assets/images/banks/cash.png',
          'amount': -2000,
          'balance': cashBefore - 2000,
          'date': dateStr,
          'time': timeStr,
        },
        secondAccount: {
          'name': 'Al Meezan',
          'title': 'Received from Cash',
          'logo': 'assets/images/banks/almeezan.png',
          'amount': 2000,
          'balance': 2000,
          'date': dateStr,
          'time': timeStr,
          'category': 'investment',
        },
      ),
    );
    bloc.add(OnPageLoadEvents());
    await Future.delayed(const Duration(milliseconds: 500));

    final prefs = await SharedPreferences.getInstance();
    final stored =
        (jsonDecode(prefs.getString('account_keytest-user')!) as List)
            .cast<Map<String, dynamic>>();

    // ignore: avoid_print
    print('STORED ROWS: ${jsonEncode(stored)}');

    final cashAfter = bloc.state.aggregatedAccountsList.firstWhere(
      (a) => a['name'] == 'Cash',
      orElse: () => {'amount': null},
    )['amount'];
    // ignore => print
    print('CASH AFTER (accounts page): $cashAfter');
    print('TOTAL BALANCE (balanceValue): ${bloc.state.balanceValue}');
    print(
      'INVESTMENT LIST: ${jsonEncode(bloc.state.aggregatedInvestmentList)}',
    );
    print('INVESTMENT BALANCE: ${bloc.state.investmentBalance}');

    expect(cashAfter, 8000, reason: 'source account must reflect deduction');
    expect(bloc.state.investmentBalance, 2000);

    bloc.close();
  });
}
