import 'package:flutter/foundation.dart';

enum AnalyticsFilter { thisMonth, lastMonth, last3Months, thisYear, allTime }

extension AnalyticsFilterX on AnalyticsFilter {
  String get label {
    switch (this) {
      case AnalyticsFilter.thisMonth:
        return 'This Month';
      case AnalyticsFilter.lastMonth:
        return 'Last Month';
      case AnalyticsFilter.last3Months:
        return 'Last 3 Months';
      case AnalyticsFilter.thisYear:
        return 'This Year';
      case AnalyticsFilter.allTime:
        return 'All Time';
    }
  }
}

String monthKeyOf(int year, int month) => '$year-${month.toString().padLeft(2, '0')}';

class MonthStats {
  final int year;
  final int month;
  final int income;
  final int expenses;
  final int investments;
  final int investmentDeposits;
  final int investmentWithdrawals;
  final int investmentProfitLoss;
  final int savingsBalanceEnd;

  const MonthStats({
    required this.year,
    required this.month,
    this.income = 0,
    this.expenses = 0,
    this.investments = 0,
    this.investmentDeposits = 0,
    this.investmentWithdrawals = 0,
    this.investmentProfitLoss = 0,
    this.savingsBalanceEnd = 0,
  });

  String get key => monthKeyOf(year, month);

  int get netSavings => income - expenses;

  double? get savingsRate => income > 0 ? (netSavings / income) * 100 : null;

  bool get hasActivity =>
      income != 0 || expenses != 0 || investments != 0;

  MonthStats copyWith({
    int? income,
    int? expenses,
    int? investments,
    int? investmentDeposits,
    int? investmentWithdrawals,
    int? investmentProfitLoss,
    int? savingsBalanceEnd,
  }) {
    return MonthStats(
      year: year,
      month: month,
      income: income ?? this.income,
      expenses: expenses ?? this.expenses,
      investments: investments ?? this.investments,
      investmentDeposits: investmentDeposits ?? this.investmentDeposits,
      investmentWithdrawals: investmentWithdrawals ?? this.investmentWithdrawals,
      investmentProfitLoss: investmentProfitLoss ?? this.investmentProfitLoss,
      savingsBalanceEnd: savingsBalanceEnd ?? this.savingsBalanceEnd,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MonthStats &&
          other.year == year &&
          other.month == month &&
          other.income == income &&
          other.expenses == expenses &&
          other.investments == investments &&
          other.investmentDeposits == investmentDeposits &&
          other.investmentWithdrawals == investmentWithdrawals &&
          other.investmentProfitLoss == investmentProfitLoss &&
          other.savingsBalanceEnd == savingsBalanceEnd;

  @override
  int get hashCode => Object.hash(
        year,
        month,
        income,
        expenses,
        investments,
        investmentDeposits,
        investmentWithdrawals,
        investmentProfitLoss,
        savingsBalanceEnd,
      );
}

class PeriodStats {
  final String label;
  final int income;
  final int expenses;
  final int investments;
  final int monthsCovered;

  const PeriodStats({
    required this.label,
    this.income = 0,
    this.expenses = 0,
    this.investments = 0,
    this.monthsCovered = 0,
  });

  int get netSavings => income - expenses;

  double? get savingsRate => income > 0 ? (netSavings / income) * 100 : null;
}

class AllTimeTotals {
  final int income;
  final int expenses;
  final int investments;
  final int monthsTracked;
  final DateTime? firstTransactionDate;
  final DateTime? lastTransactionDate;

  const AllTimeTotals({
    this.income = 0,
    this.expenses = 0,
    this.investments = 0,
    this.monthsTracked = 0,
    this.firstTransactionDate,
    this.lastTransactionDate,
  });

  int get netSavings => income - expenses;

  double? get savingsRate => income > 0 ? (netSavings / income) * 100 : null;
}

class CategorySlice {
  final String name;
  final int amount;
  final String? logo;

  const CategorySlice({required this.name, required this.amount, this.logo});

  double shareOf(int total) => total > 0 ? amount / total : 0;
}

class InvestmentSlice {
  final String name;
  final int amount;
  final String? logo;

  const InvestmentSlice({required this.name, required this.amount, this.logo});
}

class FinancialPosition {
  final int cashBalance;
  final int investmentValue;
  final int otherSavings;
  final int receivables;
  final int thirdPartyOwedToYou;
  final int payables;
  final int thirdPartyHeld;
  final bool hasAnyData;

  const FinancialPosition({
    this.cashBalance = 0,
    this.investmentValue = 0,
    this.otherSavings = 0,
    this.receivables = 0,
    this.thirdPartyOwedToYou = 0,
    this.payables = 0,
    this.thirdPartyHeld = 0,
    this.hasAnyData = false,
  });

  int get totalAssets =>
      cashBalance + investmentValue + otherSavings + receivables + thirdPartyOwedToYou;

  int get totalLiabilities => payables + thirdPartyHeld;

  int get netWorth => totalAssets - totalLiabilities;
}

class MonthDetail {
  final MonthStats stats;
  final List<CategorySlice> topExpenseCategories;
  final int expenseCount;

  const MonthDetail({
    required this.stats,
    this.topExpenseCategories = const [],
    this.expenseCount = 0,
  });
}

@immutable
class AnalyticsData {
  final List<MonthStats> months;
  final AllTimeTotals allTime;
  final FinancialPosition position;
  final List<CategorySlice> expenseCategoriesAllTime;
  final List<InvestmentSlice> investmentBreakdown;

  const AnalyticsData({
    required this.months,
    required this.allTime,
    required this.position,
    required this.expenseCategoriesAllTime,
    required this.investmentBreakdown,
  });
}
