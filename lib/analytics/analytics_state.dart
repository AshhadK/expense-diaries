part of 'analytics_bloc.dart';

enum AnalyticsStatus { initial, loading, loaded, empty, error }

class AnalyticsState {
  final AnalyticsStatus status;
  final AnalyticsFilter filter;
  final String? selectedMonthKey;
  final PeriodStats overview;
  final List<MonthStats> months;
  final AllTimeTotals allTime;
  final FinancialPosition position;
  final List<CategorySlice> expenseCategories;
  final List<InvestmentSlice> investmentBreakdown;
  final MonthDetail? monthDetail;
  final String errorMessage;
  final bool hasUndatedTransactions;

  const AnalyticsState({
    this.status = AnalyticsStatus.initial,
    this.filter = AnalyticsFilter.thisMonth,
    this.selectedMonthKey,
    this.overview = const PeriodStats(label: 'This Month'),
    this.months = const [],
    this.allTime = const AllTimeTotals(),
    this.position = const FinancialPosition(),
    this.expenseCategories = const [],
    this.investmentBreakdown = const [],
    this.monthDetail,
    this.errorMessage = '',
    this.hasUndatedTransactions = false,
  });

  bool get isMonthSelected => selectedMonthKey != null;

  AnalyticsState copyWith({
    AnalyticsStatus? status,
    AnalyticsFilter? filter,
    String? selectedMonthKey,
    bool clearSelectedMonth = false,
    PeriodStats? overview,
    List<MonthStats>? months,
    AllTimeTotals? allTime,
    FinancialPosition? position,
    List<CategorySlice>? expenseCategories,
    List<InvestmentSlice>? investmentBreakdown,
    MonthDetail? monthDetail,
    bool clearMonthDetail = false,
    String? errorMessage,
    bool? hasUndatedTransactions,
  }) {
    return AnalyticsState(
      status: status ?? this.status,
      filter: filter ?? this.filter,
      selectedMonthKey: clearSelectedMonth
          ? null
          : selectedMonthKey ?? this.selectedMonthKey,
      overview: overview ?? this.overview,
      months: months ?? this.months,
      allTime: allTime ?? this.allTime,
      position: position ?? this.position,
      expenseCategories: expenseCategories ?? this.expenseCategories,
      investmentBreakdown: investmentBreakdown ?? this.investmentBreakdown,
      monthDetail: clearMonthDetail ? null : monthDetail ?? this.monthDetail,
      errorMessage: errorMessage ?? this.errorMessage,
      hasUndatedTransactions:
          hasUndatedTransactions ?? this.hasUndatedTransactions,
    );
  }
}
