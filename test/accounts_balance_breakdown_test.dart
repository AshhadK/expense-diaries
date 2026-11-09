import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_expense_app/custom_widgets/custom_expense.dart';
import 'package:flutter_expense_app/custom_widgets/custom_transfer.dart';
import 'package:flutter_expense_app/custom_widgets/custom_widgets.dart';
import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_expense_app/home/ui/screens/accounts_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bank Al Habib holds own salary plus one entrusted deposit; Cash holds only
/// entrusted spending; the two investment funds carry large balances.
Map<String, Object> seedData(String uuid) => {
  'token': uuid,
  'account_key$uuid': jsonEncode([
    {
      'name': 'Bank Al Habib',
      'logo': 'assets/images/banks/bahl.png',
      'title': 'Salary Cr',
      'amount': 100000,
      'date': '01-January-2026',
      'time': '09:00 AM',
    },
    {
      'name': 'Bank Al Habib',
      'logo': 'assets/images/banks/bahl.png',
      'title': 'Third Party In - Ali',
      'category': 'third_party',
      'amount': 5000,
      'date': '01-January-2026',
      'time': '09:05 AM',
    },
    {
      'name': 'Cash',
      'logo': 'assets/images/banks/cash.png',
      'title': 'Third Party Expense - Ali',
      'category': 'third_party',
      'amount': -40000,
      'date': '02-January-2026',
      'time': '10:00 AM',
    },
    {
      'name': 'Al Meezan',
      'logo': 'assets/images/banks/almeezan.png',
      'title': 'Investment In',
      'amount': 500000,
      'date': '01-January-2026',
      'time': '09:00 AM',
    },
    {
      'name': 'Pak Qatar',
      'logo': 'assets/images/banks/pakqatar.png',
      'title': 'Investment In',
      'amount': 320000,
      'date': '01-January-2026',
      'time': '09:00 AM',
    },
  ]),
  'expense_key$uuid': jsonEncode([]),
  'payable_key$uuid': jsonEncode([]),
  'receivable_key$uuid': jsonEncode([]),
  'third_party_ledger_key_$uuid': jsonEncode([
    {
      'person': 'Ali',
      'type': 'fund_in',
      'amount': 5000,
      'title': 'Received',
      'category': '',
      'date': '01-January-2026',
      'time': '09:05 AM',
      'account': 'Bank Al Habib',
    },
    {
      'person': 'Ali',
      'type': 'expense',
      'amount': 40000,
      'title': 'Paid on his behalf',
      'category': '',
      'date': '02-January-2026',
      'time': '10:00 AM',
      'account': 'Cash',
    },
  ]),
  // One-off data corrections must not rewrite the fixture.
  'recovery_bahl_almeezan_60000_20260922_v2': true,
  'correction_bahl_payables_10500': true,
  'correction_bahl_recovery_60000_20261015': true,
  'correction_bahl_phantom_60000_20261015_v3': true,
  'correction_bahl_phantom_60000_20261015_v4': true,
  'correction_mom_payable_16000': true,
  'correction_pakqatar_inout_10000_v6': true,
};

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  // HomeBloc checks connectivity on construction, which has no plugin
  // implementation under test.
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  testWidgets('balance shows the total and splits own vs entrusted money', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(seedData('ui-user'));

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: AccountsPage()));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    // Own money only: Bank Al Habib's salary row.
    expect(find.text('My Money'), findsOneWidget);
    expect(find.text('Rs. 100000'), findsOneWidget);
    expect(find.text('Entrusted Funds'), findsOneWidget);
    // Every account holding entrusted money gets a card, so the cards add up
    // to the total: 105,000 + -40,000 = 65,000.
    expect(find.text('Rs. 105000'), findsOneWidget);
    expect(find.text('Rs. -40000'), findsOneWidget);
    // The cards are the bank section; Total Cash carries their sum, and there
    // are no receivables here so it matches: 105,000 + -40,000 = 65,000.
    expect(find.text('Total Cash'), findsOneWidget);
    expect(find.text('Rs. 65000'), findsOneWidget);
    expect(find.text('Rs. -35000'), findsAtLeastNWidgets(1));
    expect(find.text('Total in Bank'), findsNothing);
    expect(find.text('Entrusted Funds Total'), findsNothing);

    // Investment funds are not accounts, so they never get a card, but their
    // current value is an asset line of the overview.
    expect(find.text('Al Meezan'), findsNothing);
    expect(find.text('Pak Qatar'), findsNothing);
    expect(find.text('Investments'), findsOneWidget);
    expect(find.text('Rs. 820000'), findsOneWidget);
    expect(find.text('Total Assets'), findsOneWidget);
    expect(find.text('Rs. 885000'), findsOneWidget);
    expect(find.text('Net Personal Worth'), findsOneWidget);
    // 885,000 of assets less the -35,000 Ali owes back.
    expect(find.text('Rs. 920000'), findsOneWidget);
  });

  testWidgets('entrusted money parked in a fund still counts as owed', (
    tester,
  ) async {
    // Ali gave 1,000 into Cash and 800 of it later went to Al Meezan through
    // ordinary entries, so only 200 of his money is physically left.
    SharedPreferences.setMockInitialValues({
      'token': 'invested-user',
      'account_keyinvested-user': jsonEncode([
        {
          'name': 'Bank Al Habib',
          'logo': 'assets/images/banks/bahl.png',
          'title': 'Salary Cr',
          'amount': 100000,
          'date': '01-January-2026',
          'time': '09:00 AM',
        },
        {
          'name': 'Cash',
          'logo': 'assets/images/banks/cash.png',
          'title': 'Third Party In - Ali',
          'category': 'third_party',
          'amount': 1000,
          'date': '01-January-2026',
          'time': '09:05 AM',
        },
        {
          'name': 'Cash',
          'logo': 'assets/images/banks/cash.png',
          'title': 'Transfer to Al Meezan',
          'amount': -800,
          'date': '02-January-2026',
          'time': '10:00 AM',
        },
        {
          'name': 'Al Meezan',
          'logo': 'assets/images/banks/almeezan.png',
          'title': 'Investment In',
          'amount': 800,
          'date': '02-January-2026',
          'time': '10:00 AM',
        },
      ]),
      'expense_keyinvested-user': jsonEncode([]),
      'payable_keyinvested-user': jsonEncode([]),
      'receivable_keyinvested-user': jsonEncode([]),
      'third_party_ledger_key_invested-user': jsonEncode([
        {
          'person': 'Ali',
          'type': 'fund_in',
          'amount': 1000,
          'title': 'Received',
          'category': '',
          'date': '01-January-2026',
          'time': '09:05 AM',
          'account': 'Cash',
        },
        {
          'person': 'Ali',
          'type': 'invest',
          'amount': 800,
          'title': 'Invested',
          'category': '',
          'date': '02-January-2026',
          'time': '10:00 AM',
          'account': '',
          'fund': 'Al Meezan',
        },
      ]),
      'recovery_bahl_almeezan_60000_20260922_v2': true,
      'correction_bahl_payables_10500': true,
      'correction_bahl_recovery_60000_20261015': true,
      'correction_bahl_phantom_60000_20261015_v3': true,
      'correction_bahl_phantom_60000_20261015_v4': true,
      'correction_mom_payable_16000': true,
      'correction_pakqatar_inout_10000_v6': true,
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: AccountsPage()));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    // All 1,000 is still owed even though 800 left the accounts: the entrusted
    // line, Ali's card and Total Liabilities all show it.
    expect(find.text('Rs. 1000'), findsNWidgets(3));
    expect(find.text('In Accounts / Investments'), findsOneWidget);
    expect(find.text('Rs. 200 / Rs. 800'), findsOneWidget);
    expect(find.text('In Investments Rs. 800'), findsOneWidget);
    // The whole 800 in Al Meezan is Ali's, so none of it is personal, and the
    // 1,000 owed is subtracted once as a liability, not from the asset lines.
    expect(find.text('Personal / Entrusted'), findsOneWidget);
    expect(find.text('Rs. 0 / Rs. 800'), findsOneWidget);
    expect(find.text('Total Assets'), findsOneWidget);
    expect(find.text('Rs. 101000'), findsOneWidget);
    expect(find.text('Net Personal Worth'), findsOneWidget);
    // Bank Al Habib's card and the net worth happen to be the same figure.
    expect(find.text('Rs. 100000'), findsNWidgets(2));
  });

  test('transfer pickers never offer the investment funds', () async {
    SharedPreferences.setMockInitialValues(seedData('picker-user'));

    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await Future.delayed(const Duration(milliseconds: 800));
    bloc.add(ShowAccountsEvent());
    await Future.delayed(const Duration(milliseconds: 800));

    Set<String> namesOf(List<Map<String, dynamic>> rows) =>
        rows.map((row) => row['name']?.toString() ?? '').toSet();

    expect(
      namesOf(bloc.state.transferAccountOptions),
      contains('Bank Al Habib'),
    );
    expect(
      namesOf(bloc.state.transferAccountOptions),
      isNot(contains('Al Meezan')),
    );
    expect(
      namesOf(bloc.state.transferAccountOptions),
      isNot(contains('Pak Qatar')),
    );

    expect(
      namesOf(bloc.state.aggregatedAccountsList),
      isNot(contains('Al Meezan')),
    );
    expect(namesOf(bloc.state.aggregatedHeldAccountsList), {
      'Bank Al Habib',
      'Cash',
    });

    // Cash in an account is interchangeable: the pickers offer the whole
    // balance, own + entrusted, while the ledger still tracks whose it is.
    int amountOf(String name) =>
        (bloc.state.transferAccountOptions.firstWhere(
              (a) => a['name'] == name,
            )['amount']
            as int);
    expect(amountOf('Bank Al Habib'), 105000);
    expect(amountOf('Cash'), -40000);

    await bloc.close();
  });

  testWidgets('a negative transfer amount moves money the signed way', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'token': 'neg-user',
      'account_keyneg-user': jsonEncode([
        {
          'name': 'Bank Al Habib',
          'logo': 'assets/images/banks/bahl.png',
          'title': 'Opening',
          'amount': 50,
          'date': '01-January-2026',
          'time': '09:00 AM',
        },
        {
          'name': 'Allied Bank',
          'logo': 'assets/images/banks/abl.png',
          'title': 'Overdrawn',
          'amount': -20,
          'date': '01-January-2026',
          'time': '09:00 AM',
        },
      ]),
      'expense_keyneg-user': jsonEncode([]),
      'payable_keyneg-user': jsonEncode([]),
      'receivable_keyneg-user': jsonEncode([]),
      'recovery_bahl_almeezan_60000_20260922_v2': true,
      'correction_bahl_payables_10500': true,
      'correction_bahl_recovery_60000_20261015': true,
      'correction_bahl_phantom_60000_20261015_v3': true,
      'correction_bahl_phantom_60000_20261015_v4': true,
      'correction_mom_payable_16000': true,
      'correction_pakqatar_inout_10000_v6': true,
    });

    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await tester.pump(const Duration(milliseconds: 900));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TransferWidget(homeBloc: bloc, transferType: 'transfer'),
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    await tester.enterText(find.byType(TextField).last, '-20');

    final transferButton = find.widgetWithText(ElevatedButton, 'Transfer');
    await tester.ensureVisible(transferButton);
    await tester.pump();
    await tester.tap(transferButton);
    // The tap writes through the bloc, which reloads the whole screen.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 3));
    }

    final prefs = await SharedPreferences.getInstance();
    final rows = (jsonDecode(prefs.getString('account_keyneg-user')!) as List)
        .cast<Map<String, dynamic>>();
    final added = rows.skip(2).toList();

    // Bank Al Habib gains the 20 it was owed and Allied Bank takes the -20.
    expect(added.map((r) => r['amount']), [20, -20]);
    expect(added[0]['name'], 'Bank Al Habib');
    expect(added[1]['name'], 'Allied Bank');
    expect(added[1]['title'], 'Received from Bank Al Habib');
  });

  testWidgets('an account whose balance nets to zero no longer exists', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'token': 'zero-user',
      'account_keyzero-user': jsonEncode([
        {
          'name': 'Cash',
          'logo': 'assets/images/banks/cash.png',
          'title': 'Salary Cr',
          'amount': 5000,
          'date': '01-January-2026',
          'time': '09:00 AM',
        },
        {
          'name': 'Naya Pay',
          'logo': 'assets/images/banks/nayapay.png',
          'title': 'Overdrawn',
          'amount': -800,
          'date': '01-January-2026',
          'time': '09:00 AM',
        },
        // Own money plus an equal entrusted withdrawal: nothing is left in the
        // account even though the own figure is still positive.
        {
          'name': 'Habib Bank',
          'logo': 'assets/images/banks/hbl.png',
          'title': 'Salary Cr',
          'amount': 1000,
          'date': '01-January-2026',
          'time': '09:00 AM',
        },
        {
          'name': 'Habib Bank',
          'logo': 'assets/images/banks/hbl.png',
          'title': 'Third Party Expense - Ali',
          'category': 'third_party',
          'amount': -1000,
          'date': '01-January-2026',
          'time': '09:05 AM',
        },
      ]),
      'expense_keyzero-user': jsonEncode([]),
      'payable_keyzero-user': jsonEncode([]),
      'receivable_keyzero-user': jsonEncode([]),
      'third_party_ledger_key_zero-user': jsonEncode([]),
      'recovery_bahl_almeezan_60000_20260922_v2': true,
      'correction_bahl_payables_10500': true,
      'correction_bahl_recovery_60000_20261015': true,
      'correction_bahl_phantom_60000_20261015_v3': true,
      'correction_bahl_phantom_60000_20261015_v4': true,
      'correction_mom_payable_16000': true,
      'correction_pakqatar_inout_10000_v6': true,
    });

    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await tester.pump(const Duration(milliseconds: 900));

    Set<String> pickerNames() {
      final chips = tester.widgetList<GestureDetector>(
        find.descendant(
          of: find.byType(ModeSelecterWidget),
          matching: find.byType(GestureDetector),
        ),
      );
      return chips
          .map(
            (chip) => (chip.key as ValueKey<dynamic>).value['name'] as String,
          )
          .toSet();
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: AddExpenseWidget(homeBloc: bloc)),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(pickerNames(), {'Cash', 'Naya Pay'});
    expect(
      bloc.state.aggregatedAccountsList.map((a) => a['name']),
      contains('Habib Bank'),
    );
    expect(
      bloc.state.transferAccountOptions.map((a) => a['name']),
      isNot(contains('Habib Bank')),
    );
  });
}
