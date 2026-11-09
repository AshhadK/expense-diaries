import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Pak Qatar showed Rs. 460,000 invested and Rs. 140,000 withdrawn because
// Rs. 10,000 left the fund on 06-April-2026 and went straight back in on
// 07-April-2026. v6 removes that round trip without moving any balance.
const String _v6Key = 'correction_pakqatar_inout_10000_v6';

const String _inStamp = '07-April-2026';
const String _outStamp = '06-April-2026';
const String _stampTime = '04:10 PM';

Map<String, dynamic> _fund(
  String title,
  int amount,
  String date, {
  String time = _stampTime,
}) => {
  'name': 'Pak Qatar',
  'logo': 'assets/images/banks/pq.png',
  'title': title,
  'amount': amount,
  'balance': 0,
  'date': date,
  'time': time,
  'category': 'investment',
};

Map<String, dynamic> _bahl(
  String title,
  int amount,
  String date, {
  String time = _stampTime,
}) => {
  'name': 'Bank Al Habib',
  'logo': 'assets/images/banks/bahl.png',
  'title': title,
  'amount': amount,
  'balance': 0,
  'date': date,
  'time': time,
};

final List<Map<String, dynamic>> _ledger = [
  _bahl('Salary Cr', 500000, '01-April-2026', time: '09:00 AM'),
  _fund('Received from Bank Al Habib', 200000, '15-April-2026'),
  _bahl('Transfer to Pak Qatar', -200000, '15-April-2026'),
  _fund('Received from Bank Al Habib', 250000, '20-August-2026'),
  _bahl('Transfer to Pak Qatar', -250000, '20-August-2026'),
  _fund('Withdrawal', -100000, '05-May-2026'),
  _fund('Withdrawal', -30000, '10-June-2026'),
  // The stray round trip: out on 06-April, back in on 07-April.
  _fund('Withdrawal', -10000, _outStamp),
  _bahl('Received from Pak Qatar', 10000, _outStamp),
  _fund('Received from Bank Al Habib', 10000, _inStamp),
  _bahl('Transfer to Pak Qatar', -10000, _inStamp),
];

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
      'token': 'pq-user',
      'account_keypq-user': jsonEncode(rows),
      'expense_keypq-user': jsonEncode([]),
      'payable_keypq-user': jsonEncode([]),
      'receivable_keypq-user': jsonEncode([]),
      'recovery_bahl_almeezan_60000_20260922_v2': true,
      'correction_bahl_payables_10500': true,
      'correction_bahl_recovery_60000_20261015': true,
      'correction_bahl_phantom_60000_20261015_v3': true,
      'correction_bahl_phantom_60000_20261015_v4': true,
      'correction_mom_payable_16000': true,
    });
  }

  Future<String> load() async {
    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await Future.delayed(const Duration(milliseconds: 600));
    final message = bloc.state.message;
    bloc.close();
    return message;
  }

  Future<List<Map<String, dynamic>>> storedRows() async {
    final prefs = await SharedPreferences.getInstance();
    return (jsonDecode(prefs.getString('account_keypq-user') ?? '[]') as List)
        .cast<Map<String, dynamic>>();
  }

  int gross(List<Map<String, dynamic>> rows, {required bool deposits}) {
    var total = 0;
    for (final row in rows) {
      if (row['name'] != 'Pak Qatar') continue;
      final title = (row['title'] ?? '').toString().toLowerCase();
      if (title == 'profit' || title == 'loss') continue;
      final amount = int.parse(row['amount'].toString());
      if (deposits && amount > 0) total += amount;
      if (!deposits && amount < 0) total -= amount;
    }
    return total;
  }

  int balanceOf(List<Map<String, dynamic>> rows, String name) => rows
      .where((row) => row['name'] == name)
      .fold(0, (total, row) => total + int.parse(row['amount'].toString()));

  List<Map<String, dynamic>> withoutStrayPair() => _ledger
      .where((row) => row['date'] != _outStamp && row['date'] != _inStamp)
      .toList();

  test('drops the round trip from both gross figures', () async {
    expect(gross(_ledger, deposits: true), 460000);
    expect(gross(_ledger, deposits: false), 140000);

    await seed(_ledger);
    expect(await load(), startsWith('v6 FIXED'));

    final rows = await storedRows();
    expect(gross(rows, deposits: true), 450000);
    expect(gross(rows, deposits: false), 130000);
    expect(balanceOf(rows, 'Pak Qatar'), 320000);
    expect(balanceOf(rows, 'Bank Al Habib'), 50000);
    expect(rows.length, _ledger.length - 4);
  });

  test('runs once', () async {
    await seed(_ledger);
    await load();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(_v6Key), isTrue);

    await load();
    expect((await storedRows()).length, _ledger.length - 4);
  });

  test('removes the pair when its counterpart rows are already gone', () async {
    final orphaned = withoutStrayPair()
      ..add(_fund('Withdrawal', -10000, _outStamp))
      ..add(_fund('Received from Bank Al Habib', 10000, _inStamp));
    await seed(orphaned);
    expect(await load(), startsWith('v6 FIXED'));

    final rows = await storedRows();
    expect(gross(rows, deposits: true), 450000);
    expect(gross(rows, deposits: false), 130000);
    expect(balanceOf(rows, 'Bank Al Habib'), 50000);
    expect(rows.length, orphaned.length - 2);
  });

  test('skips when only one counterpart row is left', () async {
    await seed(
      _ledger
          .where(
            (row) =>
                !(row['name'] == 'Bank Al Habib' && row['date'] == _outStamp),
          )
          .toList(),
    );
    expect(await load(), contains('only one side'));

    final rows = await storedRows();
    expect(rows.length, _ledger.length - 1);
    expect(gross(rows, deposits: true), 460000);
  });

  test('skips when two Rs. 10,000 deposits share 07-April', () async {
    await seed([
      ..._ledger,
      _fund('Received from Bank Al Habib', 10000, _inStamp, time: '05:00 PM'),
    ]);
    expect(await load(), contains('v6 skipped'));

    final rows = await storedRows();
    expect(rows.length, _ledger.length + 1);
    expect(gross(rows, deposits: true), 470000);
  });

  test('skips when the money stayed out for longer than a day', () async {
    await seed([
      ..._ledger.where(
        (row) => !(row['date'] == _inStamp && row['name'] == 'Pak Qatar'),
      ),
      _fund('Received from Bank Al Habib', 10000, '09-April-2026'),
    ]);
    expect(await load(), contains('v6 skipped'));

    final rows = await storedRows();
    expect(gross(rows, deposits: true), 460000);
    expect(gross(rows, deposits: false), 140000);
  });
}
