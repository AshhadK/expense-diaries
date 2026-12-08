import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_expense_app/demo/demo_mode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late List<Map<String, dynamic>> accounts;
  late List<Map<String, dynamic>> expenses;
  late List<Map<String, dynamic>> savings;
  late List<Map<String, dynamic>> payables;
  late List<Map<String, dynamic>> receivables;
  late List<Map<String, dynamic>> thirdParty;

  List<Map<String, dynamic>> readList(String key) {
    final raw = prefs.getString(key);
    expect(raw, isNotNull, reason: 'missing $key');
    return (jsonDecode(raw!) as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await ensureDemoAccount();
    prefs = await SharedPreferences.getInstance();
    accounts = readList('account_key$demoAccountToken');
    expenses = readList('expense_key$demoAccountToken');
    savings = readList('savings_key_$demoAccountToken');
    payables = readList('payable_key$demoAccountToken');
    receivables = readList('receivable_key$demoAccountToken');
    thirdParty = readList('third_party_ledger_key_$demoAccountToken');
  });

  int amountOf(Map<String, dynamic> row) => row['amount'] as int;

  test('seeds a year of data under the demo token only', () {
    expect(isDemoAccount(demoAccountToken), isTrue);
    expect(isDemoAccount('real-token'), isFalse);
    expect(accounts.length, greaterThan(250));
    expect(expenses.length, greaterThan(150));

    final salaries = accounts.where((row) => row['title'] == 'Salary Cr');
    final expected = DateTime.now().day >= 6 ? 12 : 11;
    expect(salaries.length, expected);
    expect(salaries.map(amountOf).reduce((a, b) => a > b ? a : b), 175000);
  });

  test('every expense has its matching account debit', () {
    for (final expense in expenses) {
      final debit = -(amountOf(expense));
      final matched = accounts.any(
        (row) =>
            row['name'] == expense['account'] &&
            row['date'] == expense['date'] &&
            row['time'] == expense['time'] &&
            amountOf(row) == debit,
      );
      expect(
        matched,
        isTrue,
        reason: 'no debit for ${expense['title']} ${expense['date']}',
      );
    }
  });

  test('running balances match the sum of account rows', () {
    final running = <String, int>{};
    for (final row in accounts) {
      final name = row['name'] as String;
      running[name] = (running[name] ?? 0) + amountOf(row);
      expect(row['balance'], running[name], reason: 'balance for $name');
    }

    for (final name in ['Bank Al Habib', 'Cash', 'Jazz Cash', 'Al Meezan']) {
      expect(running[name], greaterThan(0), reason: '$name should be funded');
    }
  });

  test('payables and receivables carry their booked cash rows', () {
    expect(payables, hasLength(1));
    expect(amountOf(payables.single), -30000);
    expect(
      accounts.any(
        (row) =>
            row['title'] == 'Payable booked - Usman' && amountOf(row) == 30000,
      ),
      isTrue,
    );

    expect(receivables, hasLength(1));
    expect(amountOf(receivables.single), 15000);
    expect(
      accounts.any(
        (row) =>
            row['title'] == 'Receivable booked - Hamza' && amountOf(row) == -15000,
      ),
      isTrue,
    );
  });

  test('entrusted cash matches the ledger balance', () {
    final movements = accounts
        .where((row) => row['category'] == 'third_party')
        .fold<int>(0, (sum, row) => sum + amountOf(row));
    final received = thirdParty
        .where((row) => row['type'] == 'fund_in')
        .fold<int>(0, (sum, row) => sum + amountOf(row));
    final returned = thirdParty
        .where((row) => row['type'] == 'fund_out')
        .fold<int>(0, (sum, row) => sum + amountOf(row));
    final spent = thirdParty
        .where((row) => row['type'] == 'expense')
        .fold<int>(0, (sum, row) => sum + amountOf(row));

    expect(movements, 75000);
    expect(received - returned - spent, movements);
  });

  test('gold and committee are present and self-consistent', () {
    final gold = savings.firstWhere((row) => row['holdingType'] == 'gold');
    expect(gold['grams'], greaterThan(0));
    expect(amountOf(gold), greaterThan(400000));

    final committee = savings.firstWhere((row) => row['holdingType'] == 'bc');
    final entries = (committee['entries'] as List).cast<Map>();
    expect(entries, isNotEmpty);
    expect(
      amountOf(committee),
      entries.fold<int>(0, (sum, entry) => sum + (entry['amount'] as int)),
    );
    final contributions = accounts
        .where((row) => row['category'] == 'bc')
        .fold<int>(0, (sum, row) => sum - amountOf(row));
    expect(contributions, amountOf(committee));
  });

  test('does not reseed while data is fresh', () async {
    final before = prefs.getString('account_key$demoAccountToken');
    await ensureDemoAccount();
    expect(prefs.getString('account_key$demoAccountToken'), before);
  });
}
