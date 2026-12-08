import 'dart:convert';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The demo account lives under its own token, so it never reads or writes the
/// owner's real lists. It is never added to the credential list and never
/// synced to Firebase.
const String demoAccountToken = 'demo-account-v1';
const String demoAccountEmail = 'demo@expensediaries.app';
const String demoAccountName = 'Ahmed Raza';

const int _seedVersion = 1;
const String _seedVersionKey = 'demo_seed_version';
const String _seedGeneratedKey = 'demo_seed_generated_at';
const int _refreshAfterDays = 30;

bool isDemoAccount(String token) => token.trim() == demoAccountToken;

/// Seeds (or refreshes) the demo lists. Data is regenerated when the seed
/// version changes or when the previous seed is older than [_refreshAfterDays]
/// so "this month" always has activity, no matter when the demo is shown.
Future<void> ensureDemoAccount() async {
  final prefs = await SharedPreferences.getInstance();
  final seededVersion = prefs.getInt(_seedVersionKey);
  final generatedAt = DateTime.tryParse(
    prefs.getString(_seedGeneratedKey) ?? '',
  );
  final hasData = prefs.containsKey('account_key$demoAccountToken');
  final isStale =
      generatedAt == null ||
      DateTime.now().difference(generatedAt).inDays >= _refreshAfterDays;
  if (hasData && seededVersion == _seedVersion && !isStale) return;

  final seed = _DemoSeed(DateTime.now());
  await seed.write(prefs);
  await prefs.setInt(_seedVersionKey, _seedVersion);
  await prefs.setString(_seedGeneratedKey, DateTime.now().toIso8601String());
}

class _DemoSeed {
  _DemoSeed(DateTime today)
    : _today = DateTime(today.year, today.month, today.day) {
    _start = DateTime(_today.year, _today.month - 11, 1);
    _build();
  }

  static const String _bahl = 'assets/images/banks/bahl.png';
  static const String _cash = 'assets/images/banks/cash.png';
  static const String _jazz = 'assets/images/banks/jazzcash.png';
  static const String _alMeezan = 'assets/images/banks/almeezan.png';
  static const String _pakQatar = 'assets/images/banks/pakqatar.png';
  static const String _meezanBank = 'assets/images/banks/meezanbank.png';
  static const String _gold = 'assets/images/banks/gold.png';
  static const String _committee = 'assets/images/banks/committee.png';

  static const double _gramsPerTola = 11.6638038;

  static const Map<String, String> _expenseLogos = {
    'Junk Food': 'assets/images/expenses/eating-out.png',
    'Miscellaneous': 'assets/images/expenses/misc.png',
    'Bike Expense': 'assets/images/expenses/bike-expense.png',
    'Top Up': 'assets/images/expenses/mobile-top-up-white.png',
    'Medical': 'assets/images/expenses/doctor-white.png',
    'Apparel': 'assets/images/expenses/apparel.png',
    'Membership': 'assets/images/expenses/gym-white.png',
    'Beneficiary': 'assets/images/expenses/beneficiary.png',
    'Sadqa': 'assets/images/expenses/sadqa.png',
    'Indoor Games': 'assets/images/expenses/football-white.png',
  };

  final DateTime _today;
  late final DateTime _start;
  final Random _random = Random(20261119);

  final List<Map<String, dynamic>> _accounts = [];
  final List<Map<String, dynamic>> _expenses = [];
  final List<Map<String, dynamic>> _payables = [];
  final List<Map<String, dynamic>> _receivables = [];
  final List<Map<String, dynamic>> _thirdParty = [];
  final List<Map<String, dynamic>> _committeeEntries = [];

  final List<DateTime> _accountStamps = [];
  final List<DateTime> _expenseStamps = [];

  static final DateFormat _dateFormat = DateFormat('dd-MMMM-yyyy');
  static final DateFormat _timeFormat = DateFormat('hh:mm a');

  String _date(DateTime day) => _dateFormat.format(day);
  String _time(int hour, int minute) =>
      _timeFormat.format(DateTime(2000, 1, 1, hour, minute));
  DateTime _at(DateTime day, int hour, int minute) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  int _between(int min, int max) => min + _random.nextInt(max - min + 1);

  String _logoFor(String name) {
    switch (name) {
      case 'Bank Al Habib':
        return _bahl;
      case 'Jazz Cash':
        return _jazz;
      case 'Al Meezan':
        return _alMeezan;
      case 'Pak Qatar':
        return _pakQatar;
      case 'Meezan Bank':
        return _meezanBank;
      default:
        return _cash;
    }
  }

  void _tx({
    required String name,
    required String title,
    required int amount,
    required DateTime day,
    required int hour,
    int minute = 0,
    String? category,
    Map<String, dynamic> extra = const {},
  }) {
    final row = <String, dynamic>{
      'name': name,
      'logo': _logoFor(name),
      'title': title,
      'amount': amount,
      'date': _date(day),
      'time': _time(hour, minute),
    };
    if (category != null) row['category'] = category;
    row.addAll(extra);
    _accounts.add(row);
    _accountStamps.add(_at(day, hour, minute));
  }

  void _transfer({
    required String from,
    required String to,
    required int amount,
    required DateTime day,
    required int hour,
    required int minute,
  }) {
    _tx(
      name: from,
      title: 'Transfer to $to',
      amount: -amount,
      day: day,
      hour: hour,
      minute: minute,
    );
    _tx(
      name: to,
      title: 'Received from $from',
      amount: amount,
      day: day,
      hour: hour,
      minute: minute,
    );
  }

  void _expense({
    required String category,
    required String title,
    required int amount,
    required String account,
    required DateTime day,
    required int hour,
    required int minute,
  }) {
    _tx(
      name: account,
      title: category,
      amount: -amount,
      day: day,
      hour: hour,
      minute: minute,
    );
    _expenses.add(<String, dynamic>{
      'title': title,
      'account': account,
      'logo': _expenseLogos[category] ?? 'assets/images/expenses/misc.png',
      'name': category,
      'amount': amount,
      'date': _date(day),
      'time': _time(hour, minute),
    });
    _expenseStamps.add(_at(day, hour, minute));
  }

  List<int> _pickDays(int count, int lastDay) {
    if (lastDay < 2) return const [];
    final days = <int>{};
    var tries = 0;
    while (days.length < count && tries < 60) {
      days.add(_between(2, lastDay));
      tries++;
    }
    final list = days.toList()..sort();
    return list;
  }

  DateTime _monthsAgo(int months, int day) {
    final month = DateTime(_today.year, _today.month - months, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    return DateTime(month.year, month.month, min(day, daysInMonth));
  }

  void _build() {
    _tx(
      name: 'Bank Al Habib',
      title: 'Opening Balance',
      amount: 80000,
      day: _start,
      hour: 9,
      minute: 5,
      category: 'transfer',
    );

    for (var index = 0; index < 12; index++) {
      final start = DateTime(_start.year, _start.month + index, 1);
      final isCurrent = start.year == _today.year && start.month == _today.month;
      final daysInMonth = DateTime(start.year, start.month + 1, 0).day;
      final lastDay = isCurrent ? _today.day - 1 : daysInMonth;
      if (lastDay < 1) continue;

      bool has(int day) => day <= lastDay;
      DateTime day(int value) => DateTime(start.year, start.month, value);

      if (has(5)) {
        _tx(
          name: 'Bank Al Habib',
          title: 'Salary Cr',
          amount: index < 6 ? 155000 : 175000,
          day: day(5),
          hour: 9,
          minute: 15,
          category: 'income',
        );
      }

      if (has(7)) {
        _tx(
          name: 'Bank Al Habib',
          title: 'House Rent',
          amount: -38000,
          day: day(7),
          hour: 10,
          minute: 20,
          category: 'rent',
        );
      }

      if (has(8)) {
        _expense(
          category: 'Beneficiary',
          title: 'Family support',
          amount: 15000,
          account: 'Bank Al Habib',
          day: day(8),
          hour: 11,
          minute: 10,
        );
      }

      if (has(10)) {
        _tx(
          name: 'Jazz Cash',
          title: 'Utilities',
          amount: -_between(11000, 16000),
          day: day(10),
          hour: 12,
          minute: 25,
          category: 'utilities',
        );
      }

      if (has(14)) {
        _expense(
          category: 'Membership',
          title: 'Gym membership',
          amount: 3000,
          account: 'Bank Al Habib',
          day: day(14),
          hour: 18,
          minute: 5,
        );
      }

      if (has(15)) {
        _transfer(
          from: 'Bank Al Habib',
          to: 'Jazz Cash',
          amount: 18000,
          day: day(15),
          hour: 11,
          minute: 30,
        );
      }

      if (has(18)) {
        final when = day(18);
        _tx(
          name: 'Bank Al Habib',
          title: 'ATM Withdrawal',
          amount: -25000,
          day: when,
          hour: 17,
          minute: 20,
          category: 'transfer',
        );
        _tx(
          name: 'Cash',
          title: 'ATM Cash',
          amount: 25000,
          day: when,
          hour: 17,
          minute: 20,
          category: 'transfer',
        );
      }

      if (index <= 9 && has(6)) {
        _transfer(
          from: 'Bank Al Habib',
          to: 'Al Meezan',
          amount: 20000,
          day: day(6),
          hour: 10,
          minute: 40,
        );
      }

      if (index >= 6 && has(12)) {
        final when = day(12);
        _tx(
          name: 'Bank Al Habib',
          title: 'BC - Family Committee',
          amount: -10000,
          day: when,
          hour: 10,
          minute: 0,
          category: 'bc',
        );
        _committeeEntries.add(<String, dynamic>{
          'type': 'contribution',
          'amount': 10000,
          'date': _date(when),
          'account': 'Bank Al Habib',
        });
      }

      final groceryTitles = const [
        'Groceries - Imtiaz',
        'Groceries - Metro',
        'Sabzi Mandi',
        'Kirana Store',
      ];
      final groceryDays = _pickDays(4, lastDay);
      for (var i = 0; i < groceryDays.length; i++) {
        _expense(
          category: 'Miscellaneous',
          title: groceryTitles[i % groceryTitles.length],
          amount: _between(2500, 7500),
          account: i % 4 == 3 ? 'Bank Al Habib' : 'Cash',
          day: day(groceryDays[i]),
          hour: _between(17, 20),
          minute: _between(0, 59),
        );
      }

      final diningTitles = const [
        'Biryani dinner',
        'Cafe with friends',
        'Pizza night',
        'Lunch outing',
      ];
      final diningDays = _pickDays(_between(2, 4), lastDay);
      for (var i = 0; i < diningDays.length; i++) {
        final accounts = const ['Bank Al Habib', 'Cash', 'Jazz Cash'];
        _expense(
          category: 'Junk Food',
          title: diningTitles[i % diningTitles.length],
          amount: _between(1200, 4500),
          account: accounts[i % accounts.length],
          day: day(diningDays[i]),
          hour: _between(19, 22),
          minute: _between(0, 59),
        );
      }

      final fuelDays = _pickDays(3, lastDay);
      for (var i = 0; i < fuelDays.length; i++) {
        _expense(
          category: 'Bike Expense',
          title: i.isEven ? 'Fuel - PSO' : 'Fuel - Shell',
          amount: _between(3000, 5000),
          account: 'Bank Al Habib',
          day: day(fuelDays[i]),
          hour: _between(8, 18),
          minute: _between(0, 59),
        );
      }

      final topUpDays = _pickDays(_between(1, 2), lastDay);
      for (final value in topUpDays) {
        _expense(
          category: 'Top Up',
          title: 'Mobile top-up',
          amount: _between(500, 1500),
          account: 'Jazz Cash',
          day: day(value),
          hour: _between(12, 21),
          minute: _between(0, 59),
        );
      }

      final miscDays = _pickDays(_between(0, 2), lastDay);
      for (final value in miscDays) {
        _expense(
          category: 'Miscellaneous',
          title: 'Household items',
          amount: _between(500, 3000),
          account: 'Cash',
          day: day(value),
          hour: _between(10, 19),
          minute: _between(0, 59),
        );
      }

      if (index % 3 == 0 && has(17)) {
        _expense(
          category: 'Medical',
          title: 'Pharmacy',
          amount: _between(2000, 8000),
          account: 'Bank Al Habib',
          day: day(17),
          hour: 16,
          minute: 15,
        );
      }

      if (index.isEven && has(22)) {
        _expense(
          category: 'Apparel',
          title: 'Clothing',
          amount: _between(5000, 15000),
          account: 'Bank Al Habib',
          day: day(22),
          hour: 15,
          minute: 45,
        );
      }

      if (index % 3 == 1 && has(21)) {
        _expense(
          category: 'Sadqa',
          title: 'Sadqa',
          amount: _between(1000, 3000),
          account: 'Cash',
          day: day(21),
          hour: 13,
          minute: 10,
        );
      }

      if (index % 4 == 2 && has(19)) {
        _expense(
          category: 'Indoor Games',
          title: 'Futsal booking',
          amount: _between(1000, 2500),
          account: 'Bank Al Habib',
          day: day(19),
          hour: 20,
          minute: 30,
        );
      }
    }

    final receivableDate = _monthsAgo(3, 12);
    _tx(
      name: 'Bank Al Habib',
      title: 'Receivable booked - Hamza',
      amount: -15000,
      day: receivableDate,
      hour: 14,
      minute: 5,
      category: 'receivable',
    );
    _receivables.add(<String, dynamic>{
      'id': 'demo-receivable-hamza',
      'name': 'Hamza',
      'amount': 15000,
      'category': 'receivable',
      'date': _date(receivableDate),
      'time': _time(14, 5),
      'account': 'Bank Al Habib',
      'accountLogo': _bahl,
    });

    final payableDate = _monthsAgo(2, 16);
    _tx(
      name: 'Bank Al Habib',
      title: 'Payable booked - Usman',
      amount: 30000,
      day: payableDate,
      hour: 16,
      minute: 22,
      category: 'payable',
    );
    _payables.add(<String, dynamic>{
      'id': 'demo-payable-usman',
      'name': 'Usman',
      'amount': -30000,
      'category': 'payable',
      'date': _date(payableDate),
      'time': _time(16, 22),
      'account': 'Bank Al Habib',
      'accountLogo': _bahl,
    });

    final thirdPartyIn = _monthsAgo(6, 9);
    _tx(
      name: 'Bank Al Habib',
      title: 'Third Party In - Uncle Faisal',
      amount: 100000,
      day: thirdPartyIn,
      hour: 10,
      minute: 35,
      category: 'third_party',
      extra: const {
        'third_party_person': 'Uncle Faisal',
        'third_party_type': 'fund_in',
      },
    );
    _thirdParty.add(<String, dynamic>{
      'person': 'Uncle Faisal',
      'type': 'fund_in',
      'amount': 100000,
      'title': 'Received',
      'category': '',
      'date': _date(thirdPartyIn),
      'time': _time(10, 35),
      'account': 'Bank Al Habib',
    });

    final thirdPartyInvest = _monthsAgo(5, 11);
    _thirdParty.add(<String, dynamic>{
      'person': 'Uncle Faisal',
      'type': 'invest',
      'amount': 30000,
      'title': 'Invested in Al Meezan',
      'category': 'investment',
      'date': _date(thirdPartyInvest),
      'time': _time(12, 50),
      'fund': 'Al Meezan',
    });

    final thirdPartyOut = _monthsAgo(2, 20);
    _tx(
      name: 'Bank Al Habib',
      title: 'Third Party Out - Uncle Faisal',
      amount: -20000,
      day: thirdPartyOut,
      hour: 17,
      minute: 12,
      category: 'third_party',
      extra: const {
        'third_party_person': 'Uncle Faisal',
        'third_party_type': 'fund_out',
      },
    );
    _thirdParty.add(<String, dynamic>{
      'person': 'Uncle Faisal',
      'type': 'fund_out',
      'amount': 20000,
      'title': 'Returned',
      'category': '',
      'date': _date(thirdPartyOut),
      'time': _time(17, 12),
      'account': 'Bank Al Habib',
    });

    final thirdPartyExpense = _monthsAgo(1, 8);
    _tx(
      name: 'Bank Al Habib',
      title: 'Third Party Expense - Uncle Faisal',
      amount: -5000,
      day: thirdPartyExpense,
      hour: 19,
      minute: 40,
      category: 'third_party',
      extra: const {
        'third_party_person': 'Uncle Faisal',
        'third_party_type': 'expense',
      },
    );
    _thirdParty.add(<String, dynamic>{
      'person': 'Uncle Faisal',
      'type': 'expense',
      'amount': 5000,
      'title': 'Groceries',
      'category': 'Miscellaneous',
      'date': _date(thirdPartyExpense),
      'time': _time(19, 40),
      'account': 'Bank Al Habib',
    });

    final pakQatarIn = _monthsAgo(9, 21);
    _transfer(
      from: 'Bank Al Habib',
      to: 'Pak Qatar',
      amount: 60000,
      day: pakQatarIn,
      hour: 13,
      minute: 15,
    );

    final pakQatarOut = _monthsAgo(4, 17);
    _tx(
      name: 'Pak Qatar',
      title: 'Withdrawal',
      amount: -15000,
      day: pakQatarOut,
      hour: 12,
      minute: 8,
      category: 'investment',
    );
    _tx(
      name: 'Bank Al Habib',
      title: 'Received from Pak Qatar',
      amount: 15000,
      day: pakQatarOut,
      hour: 12,
      minute: 8,
      category: 'investment',
    );

    final firstProfit = _monthsAgo(7, 28);
    _tx(
      name: 'Al Meezan',
      title: 'Profit',
      amount: 9400,
      day: firstProfit,
      hour: 9,
      minute: 30,
      category: 'investment',
    );

    final secondProfit = _monthsAgo(1, 28);
    _tx(
      name: 'Al Meezan',
      title: 'Profit',
      amount: 11300,
      day: secondProfit,
      hour: 9,
      minute: 30,
      category: 'investment',
    );

    _sortAndBalance();
  }

  void _sortAndBalance() {
    final accountOrder = List<int>.generate(_accounts.length, (i) => i);
    accountOrder.sort((a, b) {
      final compare = _accountStamps[a].compareTo(_accountStamps[b]);
      return compare != 0 ? compare : a.compareTo(b);
    });
    final sortedAccounts = [for (final i in accountOrder) _accounts[i]];
    _accounts
      ..clear()
      ..addAll(sortedAccounts);

    final running = <String, int>{};
    for (final row in _accounts) {
      final name = row['name'] as String;
      final amount = row['amount'] as int;
      running[name] = (running[name] ?? 0) + amount;
      row['balance'] = running[name];
    }

    final expenseOrder = List<int>.generate(_expenses.length, (i) => i);
    expenseOrder.sort((a, b) {
      final compare = _expenseStamps[a].compareTo(_expenseStamps[b]);
      return compare != 0 ? compare : a.compareTo(b);
    });
    final sortedExpenses = [for (final i in expenseOrder) _expenses[i]];
    _expenses
      ..clear()
      ..addAll(sortedExpenses);

    var total = 0;
    for (final row in _expenses) {
      total += row['amount'] as int;
      row['balance'] = total;
    }
  }

  Map<String, dynamic> _goldRow() {
    const karat = 22;
    const sellingRate = 27500.0;
    const buyingPrice = 360000.0;
    final grams = 1.5 * _gramsPerTola;
    final pureGrams = grams * (karat / 24);
    final buyingRate = buyingPrice / pureGrams;
    final boughtOn = _monthsAgo(8, 5);
    return <String, dynamic>{
      'id': 'demo-gold-1',
      'name': 'Gold',
      'logo': _gold,
      'title': 'Gold',
      'holdingType': 'gold',
      'grams': grams,
      'weightUnit': 'tola',
      'karat': karat,
      'buyingPricePkr': buyingPrice,
      'buyingRate24kPerGramPkr': buyingRate,
      'goldRate24kPerGramPkr': sellingRate,
      'goldRateFetchedAt': _today
          .subtract(const Duration(days: 1))
          .toIso8601String(),
      'date': _date(boughtOn),
      'time': _time(12, 30),
      'amount': (pureGrams * sellingRate).round(),
    };
  }

  Map<String, dynamic> _committeeRow() {
    final startedOn = _monthsAgo(6, 12);
    final amount = _committeeEntries.fold<int>(
      0,
      (sum, entry) => sum + (entry['amount'] as int),
    );
    return <String, dynamic>{
      'id': 'demo-bc-1',
      'name': 'Family Committee',
      'logo': _committee,
      'title': 'Family Committee',
      'holdingType': 'bc',
      'monthlyAmount': 10000,
      'totalMonths': 10,
      'payoutMonth': 9,
      'startDate': _date(startedOn),
      'amount': amount,
      'entries': _committeeEntries,
      'date': _date(_today),
      'time': _time(10, 0),
    };
  }

  List<Map<String, dynamic>> _cards() {
    return [
      <String, dynamic>{
        'bank': 'Bank Al Habib',
        'logo': _bahl,
        'type': 'Visa Debit',
        'cardNumber': '4234567890123456',
        'validFrom': '01/24',
        'validTill': '01/29',
      },
      <String, dynamic>{
        'bank': 'Meezan Bank',
        'logo': _meezanBank,
        'type': 'Mastercard',
        'cardNumber': '5312345678901234',
        'validFrom': '05/25',
        'validTill': '05/30',
      },
    ];
  }

  Future<void> _put(
    SharedPreferences prefs,
    String key,
    List<Map<String, dynamic>> rows,
  ) async {
    await prefs.setString(key, jsonEncode(rows));
  }

  Future<void> write(SharedPreferences prefs) async {
    await _put(prefs, 'account_key$demoAccountToken', _accounts);
    await _put(prefs, 'expense_key$demoAccountToken', _expenses);
    await _put(prefs, 'savings_key_$demoAccountToken', [
      _goldRow(),
      _committeeRow(),
    ]);
    await _put(prefs, 'cards_key_$demoAccountToken', _cards());
    await _put(prefs, 'payable_key$demoAccountToken', _payables);
    await _put(prefs, 'receivable_key$demoAccountToken', _receivables);
    await _put(
      prefs,
      'third_party_ledger_key_$demoAccountToken',
      _thirdParty,
    );

    // A previous build may have queued the demo token for Firebase; clear it so
    // the fake data never leaves the device.
    for (final key in [
      'auto_sync_dirty_$demoAccountToken',
      'auto_restore_pending_$demoAccountToken',
      'auto_restore_done_$demoAccountToken',
    ]) {
      await prefs.remove(key);
    }
  }
}
