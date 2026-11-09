import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Mom's Rs. 16,000 is an old debt whose cash already sits in the balances, so
// the payable is booked without a cash row and without a booking account.
const String _flagKey = 'correction_mom_payable_16000';
const String _token = 'mom-user';

List<Map<String, dynamic>> _ledger() => [
  {
    'name': 'Cash',
    'logo': 'assets/images/banks/cash.png',
    'title': 'Opening',
    'amount': 100000,
    'balance': 0,
    'date': '01-January-2026',
    'time': '09:00 AM',
  },
];

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  Future<void> seed({List<Map<String, dynamic>>? payables}) async {
    SharedPreferences.setMockInitialValues({
      'token': _token,
      'account_key$_token': jsonEncode(_ledger()),
      'expense_key$_token': jsonEncode([]),
      'payable_key$_token': jsonEncode(payables ?? []),
      'receivable_key$_token': jsonEncode([]),
      'recovery_bahl_almeezan_60000_20260922_v2': true,
      'correction_bahl_payables_10500': true,
      'correction_bahl_recovery_60000_20261015': true,
      'correction_bahl_phantom_60000_20261015_v3': true,
      'correction_bahl_phantom_60000_20261015_v4': true,
      'correction_pakqatar_inout_10000_v6': true,
    });
  }

  Future<void> load() async {
    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await Future.delayed(const Duration(milliseconds: 600));
    bloc.close();
    await Future.delayed(const Duration(milliseconds: 2200));
  }

  Future<List<Map<String, dynamic>>> stored(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return (jsonDecode(prefs.getString('$key$_token') ?? '[]') as List)
        .cast<Map<String, dynamic>>();
  }

  Future<int> cashBalance() async {
    final rows = await stored('account_key');
    return rows.fold<int>(
      0,
      (total, row) => total + int.parse(row['amount'].toString()),
    );
  }

  test('books the payable without touching the account balance', () async {
    await seed();
    await load();

    final payables = await stored('payable_key');
    expect(payables.length, 1);
    final payable = payables.single;
    expect(payable['name'], 'Mom');
    expect(payable['amount'], -16000);
    expect(payable['category'], 'payable');
    expect(
      payable.containsKey('account'),
      isFalse,
      reason: 'no booked account',
    );

    expect(await cashBalance(), 100000);
    expect((await stored('account_key')).length, 1);
  });

  test('runs once and leaves an existing Mom payable alone', () async {
    await seed();
    await load();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(_flagKey), isTrue);

    await load();
    expect((await stored('payable_key')).length, 1);

    await seed(
      payables: [
        {
          'id': '9',
          'name': 'Mom',
          'amount': -4000,
          'category': 'payable',
          'account': 'Cash',
          'date': '01-January-2026',
          'time': '09:00 AM',
        },
      ],
    );
    await load();
    final payables = await stored('payable_key');
    expect(payables.length, 1);
    expect(payables.single['amount'], -4000, reason: 'nothing is folded in');
  });

  test('deleting the memo payable hands no cash back', () async {
    await seed();
    await load();
    final payable = (await stored('payable_key')).single;

    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await Future.delayed(const Duration(milliseconds: 400));
    bloc.add(RemovePayableEvent(payable: payable));
    await Future.delayed(const Duration(milliseconds: 400));
    bloc.close();
    await Future.delayed(const Duration(milliseconds: 2200));

    expect(await cashBalance(), 100000);
    expect((await stored('account_key')).length, 1);
  });
}
