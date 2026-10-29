import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The September 2026 recovery pass force-added a Bank Al Habib Rs. 60,000
// deduction whose investment credit was later stripped, leaving the account at
// -55,100 instead of 4,900. v4 removes only that orphan row.
const String _phantomV4Key = 'correction_bahl_phantom_60000_20261015_v4';

Map<String, dynamic> _bahl(
  String title,
  int amount,
  String date, {
  String time = '09:00 AM',
}) => {
  'name': 'Bank Al Habib',
  'logo': 'assets/images/banks/bahl.png',
  'title': title,
  'amount': amount,
  'balance': 0,
  'date': date,
  'time': time,
};

Map<String, dynamic> _alMeezan(int amount, String date) => {
  'name': 'Al Meezan',
  'logo': 'assets/images/banks/almeezan.png',
  'title': 'Received from Bank Al Habib',
  'amount': amount,
  'balance': 0,
  'date': date,
  'time': '04:12 PM',
  'category': 'investment',
};

final Map<String, dynamic> _phantom = _bahl(
  'Transfer to Al Meezan',
  -60000,
  '22-September-2026',
  time: '04:10 PM',
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  // HomeBloc checks connectivity on construction, which has no plugin
  // implementation under test.
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  Future<void> seed(List<Map<String, dynamic>> rows) async {
    SharedPreferences.setMockInitialValues({
      'token': 'phantom-user',
      'account_keyphantom-user': jsonEncode(rows),
      'expense_keyphantom-user': jsonEncode([]),
      'payable_keyphantom-user': jsonEncode([]),
      'receivable_keyphantom-user': jsonEncode([]),
      'recovery_bahl_almeezan_60000_20260922_v2': true,
      'correction_bahl_payables_10500': true,
      'correction_bahl_recovery_60000_20261015': true,
      'correction_bahl_phantom_60000_20261015_v3': true,
    });
  }

  Future<int> reloadAndGetBahl() async {
    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await Future.delayed(const Duration(milliseconds: 600));
    final amount = bloc.state.aggregatedAccountsList.firstWhere(
      (a) => a['name'] == 'Bank Al Habib',
      orElse: () => {'amount': null},
    )['amount'];
    bloc.close();
    return amount as int;
  }

  Future<List<Map<String, dynamic>>> storedRows() async {
    final prefs = await SharedPreferences.getInstance();
    return (jsonDecode(prefs.getString('account_keyphantom-user') ?? '[]')
            as List)
        .cast<Map<String, dynamic>>();
  }

  test(
    'removes the orphan deduction that left Bank Al Habib at -55,100',
    () async {
      await seed([
        _bahl('Salary Cr', 64900, '01-September-2026'),
        _bahl('Rent', -60000, '05-September-2026'),
        _phantom,
      ]);

      expect(await reloadAndGetBahl(), 4900);

      final rows = await storedRows();
      expect(rows.length, 2);
      expect(rows.map((r) => r['title']), containsAll(['Salary Cr', 'Rent']));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(_phantomV4Key), isTrue);
    },
  );

  test('a second load changes nothing', () async {
    await seed([
      _bahl('Salary Cr', 64900, '01-September-2026'),
      _bahl('Rent', -60000, '05-September-2026'),
      _phantom,
    ]);

    expect(await reloadAndGetBahl(), 4900);
    expect(await reloadAndGetBahl(), 4900);
    expect((await storedRows()).length, 2);
  });

  test('keeps a deduction whose investment deposit shares the day', () async {
    await seed([
      _bahl('Salary Cr', 100000, '01-September-2026'),
      _phantom,
      _alMeezan(60000, '22-September-2026'),
    ]);

    expect(await reloadAndGetBahl(), 40000);
    expect((await storedRows()).length, 3);
  });

  test('skips when two orphan deductions share the 22nd', () async {
    await seed([
      _bahl('Salary Cr', 64900, '01-September-2026'),
      _phantom,
      _bahl(
        'Duplicate transfer',
        -60000,
        '22-September-2026',
        time: '04:11 PM',
      ),
    ]);

    expect(await reloadAndGetBahl(), -55100);
    expect((await storedRows()).length, 3);
  });
}
