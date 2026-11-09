import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  // HomeBloc checks connectivity on construction, which has no plugin
  // implementation under test.
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  test(
    'payables and receivables move cash without touching income or expenses',
    () async {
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
        'payable_keytest-user': jsonEncode([]),
        'receivable_keytest-user': jsonEncode([]),
        'correction_mom_payable_16000': true,
      });

      Future<void> reload(HomeBloc bloc) async {
        bloc.add(OnPageLoadEvents());
        await Future.delayed(const Duration(milliseconds: 500));
      }

      int cashOf(HomeBloc bloc) =>
          bloc.state.aggregatedAccountsList.firstWhere(
                (a) => a['name'] == 'Cash',
              )['amount']
              as int;

      Future<List<Map<String, dynamic>>> stored(String key) async {
        final prefs = await SharedPreferences.getInstance();
        return (jsonDecode(prefs.getString(key) ?? '[]') as List)
            .cast<Map<String, dynamic>>();
      }

      final bloc = HomeBloc();
      await reload(bloc);
      expect(cashOf(bloc), 10000);

      final cash = bloc.state.aggregatedAccountsList.firstWhere(
        (a) => a['name'] == 'Cash',
      );

      final payable = {
        'id': 'payable-1',
        'name': 'Ali',
        'amount': -5000,
        'category': 'payable',
        'date': dateStr,
        'time': timeStr,
      };
      bloc.add(AddPayableEvent(payable: payable, account: cash));
      await reload(bloc);

      expect(cashOf(bloc), 15000, reason: 'a payable booking credits cash');
      var accountRows = await stored('account_keytest-user');
      final booked = accountRows.firstWhere(
        (r) => r['title'] == 'Payable booked - Ali',
      );
      expect(booked['name'], 'Cash');
      expect(booked['amount'], 5000);
      expect(booked['category'], 'payable');

      // Partial payment keeps the entry with the remaining outstanding amount.
      bloc.add(PayPayableEvent(payable: payable, account: cash, amount: 2000));
      await reload(bloc);

      expect(cashOf(bloc), 13000);
      var payables = await stored('payable_keytest-user');
      expect(payables.length, 1);
      expect(payables.single['amount'], -3000);
      expect(payables.single['id'], 'payable-1');

      // Overpayment is rejected and changes nothing.
      bloc.add(
        PayPayableEvent(payable: payables.single, account: cash, amount: 4000),
      );
      await reload(bloc);
      expect(cashOf(bloc), 13000);
      payables = await stored('payable_keytest-user');
      expect(payables.single['amount'], -3000);

      // Zero is rejected too.
      bloc.add(
        PayPayableEvent(payable: payables.single, account: cash, amount: 0),
      );
      await reload(bloc);
      expect(cashOf(bloc), 13000);

      // Paying the remainder removes the entry.
      bloc.add(
        PayPayableEvent(payable: payables.single, account: cash, amount: 3000),
      );
      await reload(bloc);
      expect(cashOf(bloc), 10000);
      expect(await stored('payable_keytest-user'), isEmpty);

      final receivable = {
        'id': 'receivable-1',
        'name': 'Ahmed',
        'amount': 4000,
        'category': 'receivable',
        'date': dateStr,
        'time': timeStr,
      };
      bloc.add(AddReceivableEvent(receivable: receivable, account: cash));
      await reload(bloc);
      expect(cashOf(bloc), 6000, reason: 'a receivable booking debits cash');

      bloc.add(
        CollectReceivableEvent(
          receivable: receivable,
          account: cash,
          amount: 1500,
        ),
      );
      await reload(bloc);
      expect(cashOf(bloc), 7500);
      var receivables = await stored('receivable_keytest-user');
      expect(receivables.single['amount'], 2500);

      bloc.add(
        CollectReceivableEvent(
          receivable: receivables.single,
          account: cash,
          amount: 2500,
        ),
      );
      await reload(bloc);
      expect(cashOf(bloc), 10000);
      expect(await stored('receivable_keytest-user'), isEmpty);

      // Deleting an unsettled payable hands back the cash it credited.
      final owed = {...payable, 'id': 'payable-2', 'amount': -500};
      bloc.add(AddPayableEvent(payable: owed, account: cash));
      await reload(bloc);
      expect(cashOf(bloc), 10500);

      bloc.add(RemovePayableEvent(payable: owed));
      await reload(bloc);
      expect(cashOf(bloc), 10000, reason: 'delete reverses the booking');
      expect(await stored('payable_keytest-user'), isEmpty);
      accountRows = await stored('account_keytest-user');
      final removed = accountRows.firstWhere(
        (r) => r['title'] == 'Payable removed - Ali',
      );
      expect(removed['name'], 'Cash');
      expect(removed['amount'], -500);
      expect(removed['category'], 'payable');

      // Same for a receivable: deleting it returns the cash it debited.
      final owedToMe = {...receivable, 'id': 'receivable-2', 'amount': 700};
      bloc.add(AddReceivableEvent(receivable: owedToMe, account: cash));
      await reload(bloc);
      expect(cashOf(bloc), 9300);

      bloc.add(RemoveReceivableEvent(receivable: owedToMe));
      await reload(bloc);
      expect(cashOf(bloc), 10000);
      expect(await stored('receivable_keytest-user'), isEmpty);

      // A loan row never booked cash through this path, so deleting it must
      // leave the balance alone.
      final loanPayable = {
        'name': 'Bilal',
        'amount': -900,
        'category': 'loan',
        'date': dateStr,
        'time': timeStr,
      };
      bloc.add(AddPayableEvent(payable: loanPayable));
      await reload(bloc);
      expect(cashOf(bloc), 10000);
      bloc.add(RemovePayableEvent(payable: loanPayable));
      await reload(bloc);
      expect(cashOf(bloc), 10000);
      expect(await stored('payable_keytest-user'), isEmpty);

      accountRows = await stored('account_keytest-user');
      for (final row in accountRows) {
        if ('${row['title']}'.contains('Ali') ||
            '${row['title']}'.contains('Ahmed')) {
          expect(row['category'], isNot(''), reason: 'ledger rows stay tagged');
        }
      }

      // The salary is the only income; AR/AP movements never count.
      expect(bloc.state.monthlyExternalIncome, 10000);

      // A fresh bloc reads the same persisted state.
      final reopened = HomeBloc();
      await reload(reopened);
      expect(cashOf(reopened), 10000);
      expect(reopened.state.accountsPayable, isEmpty);
      expect(reopened.state.accountsReceivable, isEmpty);

      bloc.close();
      reopened.close();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'adding the same name again merges into one entry instead of duplicating',
    () async {
      final now = DateTime.now();
      final dateStr = DateFormat('dd-MMMM-yyyy').format(now);
      final timeStr = DateFormat('hh:mm a').format(now);

      SharedPreferences.setMockInitialValues({
        'token': 'merge-user',
        'account_keymerge-user': jsonEncode([
          {
            'name': 'Cash',
            'logo': 'assets/images/banks/cash.png',
            'title': 'Salary Cr',
            'amount': 10000,
            'date': dateStr,
            'time': timeStr,
          },
        ]),
        'expense_keymerge-user': jsonEncode([]),
        'payable_keymerge-user': jsonEncode([]),
        'receivable_keymerge-user': jsonEncode([]),
        'correction_mom_payable_16000': true,
      });

      Future<void> reload(HomeBloc bloc) async {
        bloc.add(OnPageLoadEvents());
        await Future.delayed(const Duration(milliseconds: 500));
      }

      int cashOf(HomeBloc bloc) =>
          bloc.state.aggregatedAccountsList.firstWhere(
                (a) => a['name'] == 'Cash',
              )['amount']
              as int;

      Map<String, dynamic> entry(String name, int amount, String category) => {
        'id': '$name-$amount',
        'name': name,
        'amount': amount,
        'category': category,
        'date': dateStr,
        'time': timeStr,
      };

      final bloc = HomeBloc();
      await reload(bloc);
      final cash = bloc.state.aggregatedAccountsList.firstWhere(
        (a) => a['name'] == 'Cash',
      );

      bloc.add(
        AddPayableEvent(payable: entry('Ali', -500, 'payable'), account: cash),
      );
      await reload(bloc);
      // Same person, different spelling/casing, still one merged row.
      bloc.add(
        AddPayableEvent(
          payable: entry(' ali ', -300, 'payable'),
          account: cash,
        ),
      );
      await reload(bloc);

      expect(cashOf(bloc), 10800, reason: 'both bookings credited cash');
      expect(bloc.state.accountsPayable.length, 1);
      expect(bloc.state.accountsPayable.single['name'], 'Ali');
      expect(bloc.state.accountsPayable.single['amount'], -800);

      // A loan to the same person is a different category and stays separate.
      bloc.add(AddPayableEvent(payable: entry('Ali', -200, 'loan')));
      await reload(bloc);
      expect(bloc.state.accountsPayable.length, 2);

      // Receivables merge the same way with positive amounts.
      bloc.add(
        AddReceivableEvent(
          receivable: entry('Sara', 400, 'receivable'),
          account: cash,
        ),
      );
      await reload(bloc);
      bloc.add(
        AddReceivableEvent(
          receivable: entry('Sara', 250, 'receivable'),
          account: cash,
        ),
      );
      await reload(bloc);

      expect(bloc.state.accountsReceivable.length, 1);
      expect(bloc.state.accountsReceivable.single['amount'], 650);
      expect(cashOf(bloc), 10150);

      // Each booking still got its own ledger row.
      final prefs = await SharedPreferences.getInstance();
      final rows =
          (jsonDecode(prefs.getString('account_keymerge-user') ?? '[]') as List)
              .cast<Map<String, dynamic>>();
      expect(
        rows
            .where((r) => '${r['title']}'.startsWith('Payable booked -'))
            .length,
        2,
      );
      expect(
        rows.where((r) => r['title'] == 'Receivable booked - Sara').length,
        2,
      );

      // Deleting the merged payable hands back the full merged amount.
      bloc.add(RemovePayableEvent(payable: bloc.state.accountsPayable.first));
      await reload(bloc);
      expect(cashOf(bloc), 9350, reason: 'delete reverses 800 to cash');

      bloc.close();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'deleting a payable booked before the account was recorded still reverses it',
    () async {
      final now = DateTime.now();
      final dateStr = DateFormat('dd-MMMM-yyyy').format(now);
      final timeStr = DateFormat('hh:mm a').format(now);

      SharedPreferences.setMockInitialValues({
        'token': 'legacy-user',
        'account_keylegacy-user': jsonEncode([
          {
            'name': 'Cash',
            'logo': 'assets/images/banks/cash.png',
            'title': 'Salary Cr',
            'amount': 10000,
            'date': dateStr,
            'time': timeStr,
          },
          {
            'name': 'Cash',
            'logo': 'assets/images/banks/cash.png',
            'title': 'Payable booked - Ali',
            'amount': 500,
            'category': 'payable',
            'date': dateStr,
            'time': timeStr,
          },
        ]),
        'expense_keylegacy-user': jsonEncode([]),
        'payable_keylegacy-user': jsonEncode([
          {
            'name': 'Ali',
            'amount': -500,
            'category': 'payable',
            'date': dateStr,
            'time': timeStr,
          },
        ]),
        'receivable_keylegacy-user': jsonEncode([]),
        'correction_mom_payable_16000': true,
      });

      final bloc = HomeBloc();
      bloc.add(OnPageLoadEvents());
      await Future.delayed(const Duration(milliseconds: 500));

      int cashOf() =>
          bloc.state.aggregatedAccountsList.firstWhere(
                (a) => a['name'] == 'Cash',
              )['amount']
              as int;
      expect(cashOf(), 10500);

      bloc.add(
        RemovePayableEvent(
          payable: {'name': 'Ali', 'amount': -500, 'category': 'payable'},
        ),
      );
      bloc.add(OnPageLoadEvents());
      await Future.delayed(const Duration(milliseconds: 500));

      expect(cashOf(), 10000);
      expect(bloc.state.accountsPayable, isEmpty);
      expect(bloc.state.monthlyExternalIncome, 10000);

      final prefs = await SharedPreferences.getInstance();
      final rows =
          (jsonDecode(prefs.getString('account_keylegacy-user') ?? '[]')
                  as List)
              .cast<Map<String, dynamic>>();
      final reversal = rows.firstWhere(
        (r) => r['title'] == 'Payable removed - Ali',
      );
      expect(reversal['name'], 'Cash');
      expect(reversal['amount'], -500);

      bloc.close();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'one-off correction clears the 10,500 of payables left booked in Bank Al Habib',
    () async {
      final now = DateTime.now();
      final dateStr = DateFormat('dd-MMMM-yyyy').format(now);
      final timeStr = DateFormat('hh:mm a').format(now);

      Map<String, dynamic> booked(String person, int amount) => {
        'name': 'Bank Al Habib',
        'logo': 'assets/images/banks/bahl.png',
        'title': 'Payable booked - $person',
        'amount': amount,
        'category': 'payable',
        'date': dateStr,
        'time': timeStr,
      };

      SharedPreferences.setMockInitialValues({
        'token': 'bahl-user',
        'account_keybahl-user': jsonEncode([
          booked('Ali', 10000),
          booked('Owais', 500),
          {
            'name': 'Bank Al Habib',
            'logo': 'assets/images/banks/bahl.png',
            'title': 'Salary Cr',
            'amount': 2000,
            'date': dateStr,
            'time': timeStr,
          },
        ]),
        'expense_keybahl-user': jsonEncode([]),
        'payable_keybahl-user': jsonEncode([
          {'name': 'Ali', 'amount': -10000, 'category': 'payable'},
          {'name': 'Owais', 'amount': -500, 'category': 'payable'},
          {'name': 'Sami', 'amount': -250, 'category': 'payable'},
        ]),
        'receivable_keybahl-user': jsonEncode([]),
        'correction_mom_payable_16000': true,
      });

      final bloc = HomeBloc();
      bloc.add(OnPageLoadEvents());
      await Future.delayed(const Duration(milliseconds: 800));

      final prefs = await SharedPreferences.getInstance();
      final rows =
          (jsonDecode(prefs.getString('account_keybahl-user') ?? '[]') as List)
              .cast<Map<String, dynamic>>();
      final correction = rows.firstWhere(
        (r) => r['title'] == 'Payables reversed',
      );
      expect(correction['name'], 'Bank Al Habib');
      expect(correction['amount'], -10500);
      expect(correction['category'], 'payable');

      final net = rows
          .where(
            (r) =>
                '${r['title']}'.startsWith('Payable booked - ') ||
                r['title'] == 'Payables reversed',
          )
          .fold<int>(0, (sum, r) => sum + (r['amount'] as int));
      expect(net, 0, reason: 'the credited cash is fully handed back');

      final payables =
          (jsonDecode(prefs.getString('payable_keybahl-user') ?? '[]') as List)
              .cast<Map<String, dynamic>>();
      expect(payables.map((p) => p['name']), ['Sami']);

      bloc.close();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
