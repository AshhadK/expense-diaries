import 'package:intl/intl.dart';

import 'analytics_models.dart';

class AnalyticsRawData {
  final List<Map<String, dynamic>> accounts;
  final List<Map<String, dynamic>> expenses;
  final List<Map<String, dynamic>> savings;
  final List<Map<String, dynamic>> payables;
  final List<Map<String, dynamic>> receivables;
  final List<Map<String, dynamic>> thirdPartyLedger;

  const AnalyticsRawData({
    this.accounts = const [],
    this.expenses = const [],
    this.savings = const [],
    this.payables = const [],
    this.receivables = const [],
    this.thirdPartyLedger = const [],
  });

  bool get hasTransactions =>
      accounts.isNotEmpty || expenses.isNotEmpty || savings.isNotEmpty;
}

class AnalyticsCalculator {
  static const Set<String> investmentAccountNames = {'Al Meezan', 'Pak Qatar'};

  static final DateFormat _dateTimeFormat = DateFormat('dd-MMMM-yyyy hh:mm a');

  static String _str(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;
    final s = value.toString();
    return s.isEmpty ? fallback : s;
  }

  static int _int(dynamic value, [int fallback = 0]) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static bool _isInvestmentAccount(String name) =>
      investmentAccountNames.contains(name);

  // Mirrors HomeBloc._isThirdPartyAccountEntry.
  static bool _isThirdPartyRelated(Map<String, dynamic> tx) {
    final category = _str(tx['category']).toLowerCase();
    if (category == 'third party' ||
        category == 'thirdparty' ||
        category == 'third_party') {
      return true;
    }
    final title = _str(tx['title']).toLowerCase();
    return title.contains('third party') ||
        title.contains('thirdparty') ||
        title.contains('3rd party');
  }

  // Entries written when an investment record is deleted; they restore
  // balances and are never genuine income.
  static bool _isReversalEntry(String title) {
    final t = title.toLowerCase();
    return t.contains('reversal') || t.contains('(deleted)');
  }

  static bool _isProfitLossTitle(String title) {
    final t = title.trim().toLowerCase();
    return t == 'profit' || t == 'loss';
  }

  static DateTime? _parseTxDateTime(Map<String, dynamic> tx) {
    final date = _str(tx['date']);
    final time = _str(tx['time']);
    if (date.isEmpty || time.isEmpty) return null;
    try {
      return _dateTimeFormat.parse('$date $time');
    } catch (_) {
      return null;
    }
  }

  /// Computes the full analytics dataset: one bucket per month from the first
  /// dated transaction through [now], all-time totals, the current financial
  /// position, all-time expense categories and the current investment split.
  static AnalyticsData compute(AnalyticsRawData data, DateTime now) {
    final Map<String, _MonthBucket> buckets = {};
    _MonthBucket bucketFor(DateTime dt) =>
        buckets.putIfAbsent(monthKeyOf(dt.year, dt.month), () {
          return _MonthBucket(dt.year, dt.month);
        });

    // Paired-negative index and deletion markers, mirroring
    // HomeBloc._calculateMonthlyExternalIncome: a positive entry that has a
    // matching negative entry (same date, time and amount) on a different
    // account is an internal transfer, not income.
    final Map<String, Set<String>> negativeByKey = {};
    final Set<String> deletedKeys = {};

    for (final tx in data.accounts) {
      final title = _str(tx['title']);
      final accountName = _str(tx['name']);
      final dt = _parseTxDateTime(tx);
      final amount = _int(tx['amount']);
      if (dt == null) continue;

      if (title == 'Deleted' && accountName.isNotEmpty) {
        final deletedAmount = _int(tx['deleted_amount']);
        final markerAmount = deletedAmount > 0
            ? deletedAmount
            : (amount < 0 ? amount.abs() : 0);
        if (markerAmount > 0) {
          deletedKeys.add('$accountName|${_stampKey(dt)}|$markerAmount');
        }
        continue;
      }

      if (amount >= 0) continue;
      if (title == 'Deleted Adjustment') continue;

      (negativeByKey[_stampKey(dt)] ??= <String>{}).add(accountName);
    }

    final List<DateTime> datedEntries = [];

    for (final tx in data.accounts) {
      final amount = _int(tx['amount']);
      final accountName = _str(tx['name']);
      final title = _str(tx['title']);
      final category = _str(tx['category']).toLowerCase();
      final dt = _parseTxDateTime(tx);
      if (dt != null) datedEntries.add(dt);

      if (_isInvestmentAccount(accountName)) {
        if (dt == null) continue;
        final bucket = bucketFor(dt);
        bucket.investmentFlow += amount;
        if (_isProfitLossTitle(title)) {
          bucket.investmentProfitLoss += amount;
        } else if (amount > 0) {
          bucket.investmentDeposits += amount;
        } else if (title == 'Withdrawal') {
          bucket.investmentWithdrawals += amount.abs();
        }
        continue;
      }

      if (amount <= 0) continue;

      // Income candidates: external money coming in. The same exclusion
      // rules as the existing income calculation are applied.
      if (_isThirdPartyRelated(tx)) continue;
      if (category == 'investment') continue;
      if (category == 'loan') continue;
      if (category == 'bc') continue;
      if (category == 'payable' || category == 'receivable') continue;
      if (title == 'Recovered') continue;
      if (_isReversalEntry(title)) continue;
      if (dt == null) continue;

      final key = _stampKey(dt);
      if (accountName.isNotEmpty &&
          deletedKeys.contains('$accountName|$key|$amount')) {
        continue;
      }

      final negativeAccounts = negativeByKey[key];
      if (negativeAccounts != null && negativeAccounts.isNotEmpty) {
        final isInternalTransfer = negativeAccounts.any(
          (negAccount) => negAccount.isNotEmpty && negAccount != accountName,
        );
        if (isInternalTransfer) continue;
      }

      bucketFor(dt).income += amount;
    }

    for (final expense in data.expenses) {
      final dt = _parseTxDateTime(expense);
      if (dt != null) datedEntries.add(dt);
      if (dt == null) continue;
      final bucket = bucketFor(dt);
      bucket.expenses += _int(expense['amount']);
      bucket.expenseCount += 1;
    }

    // Savings (Al Meezan + Pak Qatar) balance at the end of each month.
    final investmentEntries = <_DatedAmount>[];
    for (final tx in data.accounts) {
      if (!_isInvestmentAccount(_str(tx['name']))) continue;
      investmentEntries.add(
        _DatedAmount(_parseTxDateTime(tx), _int(tx['amount'])),
      );
    }
    investmentEntries.sort((a, b) {
      final aDt = a.dt;
      final bDt = b.dt;
      if (aDt == null && bDt == null) return 0;
      if (aDt == null) return 1;
      if (bDt == null) return -1;
      return aDt.compareTo(bDt);
    });
    final Map<String, int> savingsAtMonthEnd = {};
    int runningSavings = 0;
    for (final e in investmentEntries) {
      final dt = e.dt;
      if (dt == null) continue;
      runningSavings += e.amount;
      savingsAtMonthEnd[monthKeyOf(dt.year, dt.month)] = runningSavings;
    }

    final int currentSavingsBalance = investmentEntries.fold<int>(
      0,
      (sum, e) => sum + e.amount,
    );

    final currentMonthKey = monthKeyOf(now.year, now.month);
    final sortedBucketKeys = buckets.keys.toList()..sort();
    final months = <MonthStats>[];
    if (sortedBucketKeys.isNotEmpty) {
      final firstKey = sortedBucketKeys.first;
      final firstYear = int.parse(firstKey.substring(0, 4));
      final firstMonth = int.parse(firstKey.substring(5, 7));
      var cursor = DateTime(firstYear, firstMonth, 1);
      final endOfMonthList = DateTime(now.year, now.month, 1);
      while (!cursor.isAfter(endOfMonthList)) {
        final key = monthKeyOf(cursor.year, cursor.month);
        final bucket = buckets[key];
        final isCurrentMonth = key == currentMonthKey;
        final savingsEnd = isCurrentMonth
            ? currentSavingsBalance
            : (savingsAtMonthEnd[key] ?? _lastKnown(savingsAtMonthEnd, key));
        months.add(
          MonthStats(
            year: cursor.year,
            month: cursor.month,
            income: bucket?.income ?? 0,
            expenses: bucket?.expenses ?? 0,
            investments: bucket?.investmentFlow ?? 0,
            investmentDeposits: bucket?.investmentDeposits ?? 0,
            investmentWithdrawals: bucket?.investmentWithdrawals ?? 0,
            investmentProfitLoss: bucket?.investmentProfitLoss ?? 0,
            savingsBalanceEnd: savingsEnd,
          ),
        );
        cursor = DateTime(cursor.year, cursor.month + 1, 1);
      }
    }

    int totalIncome = 0;
    int totalExpenses = 0;
    int totalInvestments = 0;
    int monthsTracked = 0;
    for (final m in months) {
      totalIncome += m.income;
      totalExpenses += m.expenses;
      totalInvestments += m.investments;
      if (m.hasActivity) monthsTracked++;
    }

    DateTime? firstTxDate;
    DateTime? lastTxDate;
    for (final dt in datedEntries) {
      if (firstTxDate == null || dt.isBefore(firstTxDate)) firstTxDate = dt;
      if (lastTxDate == null || dt.isAfter(lastTxDate)) lastTxDate = dt;
    }

    final position = _computePosition(data);

    return AnalyticsData(
      months: months,
      allTime: AllTimeTotals(
        income: totalIncome,
        expenses: totalExpenses,
        investments: totalInvestments,
        monthsTracked: monthsTracked,
        firstTransactionDate: firstTxDate,
        lastTransactionDate: lastTxDate,
      ),
      position: position,
      expenseCategoriesAllTime: expenseCategories(
        data,
        DateTime(1900),
        DateTime(2999),
      ),
      investmentBreakdown: investmentBreakdown(data),
    );
  }

  static int _lastKnown(Map<String, int> savingsAtMonthEnd, String key) {
    int? last;
    for (final entry in savingsAtMonthEnd.entries) {
      if (entry.key.compareTo(key) <= 0) last = entry.value;
    }
    return last ?? 0;
  }

  static String _stampKey(DateTime dt) => _dateTimeFormat.format(dt);

  /// Expense categories between [start] and [end] (inclusive), sorted by
  /// amount descending.
  static List<CategorySlice> expenseCategories(
    AnalyticsRawData data,
    DateTime start,
    DateTime end,
  ) {
    final Map<String, int> byCategory = {};
    for (final expense in data.expenses) {
      final dt = _parseTxDateTime(expense);
      if (dt == null) continue;
      if (dt.isBefore(start) || dt.isAfter(end)) continue;
      final name = _str(expense['name']);
      if (name.isEmpty) continue;
      byCategory[name] = (byCategory[name] ?? 0) + _int(expense['amount']);
    }
    final slices = byCategory.entries
        .map((e) => CategorySlice(name: e.key, amount: e.value))
        .toList();
    slices.sort((a, b) => b.amount.compareTo(a.amount));
    return slices;
  }

  /// Top expense categories for a single month.
  static MonthDetail monthDetail(AnalyticsRawData data, MonthStats stats) {
    final start = DateTime(stats.year, stats.month, 1);
    final end = DateTime(stats.year, stats.month + 1, 0, 23, 59, 59, 999);
    final categories = expenseCategories(data, start, end).take(6).toList();
    var expenseCount = 0;
    for (final expense in data.expenses) {
      final dt = _parseTxDateTime(expense);
      if (dt == null) continue;
      if (dt.isBefore(start) || dt.isAfter(end)) continue;
      expenseCount++;
    }
    return MonthDetail(
      stats: stats,
      topExpenseCategories: categories,
      expenseCount: expenseCount,
    );
  }

  /// Current value split across savings/investment holdings. Al Meezan and
  /// Pak Qatar balances come from account transactions; other savings
  /// holdings (e.g. gold / fx) come from the savings list.
  static List<InvestmentSlice> investmentBreakdown(AnalyticsRawData data) {
    final Map<String, int> byName = {};
    for (final tx in data.accounts) {
      final name = _str(tx['name']);
      if (!_isInvestmentAccount(name)) continue;
      byName[name] = (byName[name] ?? 0) + _int(tx['amount']);
    }
    for (final item in data.savings) {
      final name = _str(item['name']);
      if (name.isEmpty || _isInvestmentAccount(name)) continue;
      byName[name] = (byName[name] ?? 0) + _int(item['amount']);
    }
    final slices = byName.entries
        .map((e) => InvestmentSlice(name: e.key, amount: e.value))
        .toList();
    slices.sort((a, b) => b.amount.compareTo(a.amount));
    return slices;
  }

  static FinancialPosition _computePosition(AnalyticsRawData data) {
    int cashBalance = 0;
    int investmentValue = 0;
    for (final tx in data.accounts) {
      final name = _str(tx['name']);
      final amount = _int(tx['amount']);
      if (_isInvestmentAccount(name)) {
        investmentValue += amount;
      } else if (!_isThirdPartyRelated(tx)) {
        cashBalance += amount;
      }
    }

    int otherSavings = 0;
    for (final item in data.savings) {
      final name = _str(item['name']);
      if (_isInvestmentAccount(name)) continue;
      otherSavings += _int(item['amount']);
    }

    int receivables = 0;
    for (final item in data.receivables) {
      receivables += _int(item['amount']);
    }

    int payables = 0;
    for (final item in data.payables) {
      // Payables are stored as negative amounts; liabilities are reported as
      // positive magnitudes so they can net against assets.
      payables += _int(item['amount']).abs();
    }

    // Third-party funds: money held on behalf of other people is a
    // liability; a negative per-person balance means they owe you.
    final Map<String, int> thirdPartyByPerson = {};
    for (final entry in data.thirdPartyLedger) {
      final person = _str(entry['person']);
      if (person.isEmpty) continue;
      final type = _str(entry['type']);
      final amount = _int(entry['amount']);
      if (type == 'fund_in') {
        thirdPartyByPerson[person] = (thirdPartyByPerson[person] ?? 0) + amount;
      } else if (type == 'expense' || type == 'fund_out') {
        thirdPartyByPerson[person] = (thirdPartyByPerson[person] ?? 0) - amount;
      }
    }
    int thirdPartyHeld = 0;
    int thirdPartyOwedToYou = 0;
    for (final balance in thirdPartyByPerson.values) {
      if (balance > 0) {
        thirdPartyHeld += balance;
      } else if (balance < 0) {
        thirdPartyOwedToYou += balance.abs();
      }
    }

    return FinancialPosition(
      cashBalance: cashBalance,
      investmentValue: investmentValue,
      otherSavings: otherSavings,
      receivables: receivables,
      thirdPartyOwedToYou: thirdPartyOwedToYou,
      payables: payables,
      thirdPartyHeld: thirdPartyHeld,
      hasAnyData: data.hasTransactions,
    );
  }
}

class _MonthBucket {
  final int year;
  final int month;
  int income = 0;
  int expenses = 0;
  int expenseCount = 0;
  int investmentFlow = 0;
  int investmentDeposits = 0;
  int investmentWithdrawals = 0;
  int investmentProfitLoss = 0;

  _MonthBucket(this.year, this.month);
}

class _DatedAmount {
  final DateTime? dt;
  final int amount;

  const _DatedAmount(this.dt, this.amount);
}
