import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      'name': 'Al Meezan',
      'logo': 'assets/images/banks/almeezan.png',
      'title': 'Investment In',
      'amount': 3000,
      'date': '02-January-2026',
      'time': '10:00 AM',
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
  ]),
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

  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  test(
    'marking entrusted money invested labels it without moving cash',
    () async {
      SharedPreferences.setMockInitialValues(seedData('memo-user'));

      final bloc = HomeBloc();
      bloc.add(OnPageLoadEvents());
      await Future.delayed(const Duration(milliseconds: 800));
      bloc.add(ShowAccountsEvent());
      await Future.delayed(const Duration(milliseconds: 800));

      final prefs = await SharedPreferences.getInstance();
      final accountsBefore = prefs.getString('account_keymemo-user');

      Map<String, dynamic> ali() => bloc.state.aggregatedThirdPartyPeople
          .firstWhere((p) => p['name'] == 'Ali');

      bloc.add(
        MarkThirdPartyInvestmentEvent(
          person: 'Ali',
          amount: 3000,
          type: 'invest',
          fund: 'Al Meezan',
          date: '02-January-2026',
        ),
      );
      await Future.delayed(const Duration(milliseconds: 400));

      // The owed total is untouched: the money only changed location.
      expect(ali()['balance'], 5000);
      expect(ali()['inInvestments'], 3000);
      expect(ali()['cashHeld'], 2000);

      // No account row was written, so no balance moved anywhere.
      expect(prefs.getString('account_keymemo-user'), accountsBefore);
      expect(bloc.state.aggregatedHeldAccountsList.first['amount'], 105000);

      final ledger =
          jsonDecode(prefs.getString('third_party_ledger_key_memo-user')!)
              as List;
      final memo =
          ledger.lastWhere((e) => (e as Map)['type'] == 'invest') as Map;
      expect(memo['fund'], 'Al Meezan');
      expect(memo['account'], '');

      bloc.add(
        MarkThirdPartyInvestmentEvent(
          person: 'Ali',
          amount: 1000,
          type: 'redeem',
          fund: 'Al Meezan',
          date: '03-January-2026',
        ),
      );
      await Future.delayed(const Duration(milliseconds: 400));

      expect(ali()['balance'], 5000);
      expect(ali()['inInvestments'], 2000);
      expect(ali()['cashHeld'], 3000);
      expect(prefs.getString('account_keymemo-user'), accountsBefore);

      await bloc.close();
    },
  );
}
