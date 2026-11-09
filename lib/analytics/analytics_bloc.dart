import 'package:bloc/bloc.dart';
import 'package:intl/intl.dart';

import 'analytics_calculator.dart';
import 'analytics_models.dart';
import 'analytics_repository.dart';

part 'analytics_event.dart';
part 'analytics_state.dart';

class AnalyticsBloc extends Bloc<AnalyticsEvent, AnalyticsState> {
  final AnalyticsRepository repository;

  AnalyticsRawData? _rawData;
  AnalyticsData? _data;

  AnalyticsBloc({this.repository = const AnalyticsRepository()})
    : super(const AnalyticsState()) {
    on<AnalyticsLoadStarted>(_onLoadStarted);
    on<AnalyticsRefreshRequested>(_onRefreshRequested);
    on<AnalyticsFilterChanged>(_onFilterChanged);
    on<AnalyticsMonthSelected>(_onMonthSelected);
  }

  @override
  void add(AnalyticsEvent event) {
    if (isClosed) return;
    super.add(event);
  }

  Future<void> _onLoadStarted(
    AnalyticsLoadStarted event,
    Emitter<AnalyticsState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AnalyticsStatus.loading,
        errorMessage: '',
        clearMonthDetail: true,
        clearSelectedMonth: true,
      ),
    );
    await _loadAndEmit(emit);
  }

  Future<void> _onRefreshRequested(
    AnalyticsRefreshRequested event,
    Emitter<AnalyticsState> emit,
  ) async {
    await _loadAndEmit(emit);
  }

  Future<void> _loadAndEmit(Emitter<AnalyticsState> emit) async {
    try {
      final uuid = await repository.currentUuid();
      final rawData = await repository.load(uuid);
      _rawData = rawData;
      _data = AnalyticsCalculator.compute(rawData, DateTime.now());

      if (!rawData.hasTransactions) {
        emit(
          state.copyWith(
            status: AnalyticsStatus.empty,
            errorMessage: '',
            clearMonthDetail: true,
            clearSelectedMonth: true,
          ),
        );
        return;
      }

      emit(_buildDerivedState());
    } catch (e) {
      emit(
        state.copyWith(
          status: AnalyticsStatus.error,
          errorMessage: 'Could not load analytics data. Please try again.',
        ),
      );
    }
  }

  AnalyticsState _buildDerivedState({AnalyticsFilter? filter}) {
    final data = _data;
    final rawData = _rawData;
    if (data == null || rawData == null) {
      return state.copyWith(status: AnalyticsStatus.empty);
    }

    final effectiveFilter = filter ?? state.filter;
    final now = DateTime.now();
    final range = _rangeFor(effectiveFilter, now, data);
    final monthsInRange = data.months
        .where((m) => _monthWithin(m, range))
        .toList(growable: false);

    int income = 0;
    int expenses = 0;
    int investments = 0;
    for (final m in monthsInRange) {
      income += m.income;
      expenses += m.expenses;
      investments += m.investments;
    }

    final categories = AnalyticsCalculator.expenseCategories(
      rawData,
      range.start,
      range.end,
    );

    return state.copyWith(
      status: AnalyticsStatus.loaded,
      filter: effectiveFilter,
      overview: PeriodStats(
        label: effectiveFilter.label,
        income: income,
        expenses: expenses,
        investments: investments,
        monthsCovered: monthsInRange.length,
      ),
      months: monthsInRange,
      allTime: data.allTime,
      position: data.position,
      expenseCategories: categories,
      investmentBreakdown: data.investmentBreakdown,
      hasUndatedTransactions: _hasUndatedTransactions(rawData),
      errorMessage: '',
      clearMonthDetail: true,
      clearSelectedMonth: true,
    );
  }

  Future<void> _onFilterChanged(
    AnalyticsFilterChanged event,
    Emitter<AnalyticsState> emit,
  ) async {
    if (event.filter == state.filter && _data != null) return;
    if (_data == null || _rawData == null) {
      emit(state.copyWith(filter: event.filter));
      return;
    }
    emit(_buildDerivedState(filter: event.filter));
  }

  Future<void> _onMonthSelected(
    AnalyticsMonthSelected event,
    Emitter<AnalyticsState> emit,
  ) async {
    final data = _data;
    final rawData = _rawData;
    if (data == null || rawData == null) return;

    final monthKey = event.monthKey;
    if (monthKey == null) {
      emit(
        state.copyWith(
          clearSelectedMonth: true,
          clearMonthDetail: true,
          overview: PeriodStats(
            label: state.filter.label,
            income: state.months.fold<int>(0, (s, m) => s + m.income),
            expenses: state.months.fold<int>(0, (s, m) => s + m.expenses),
            investments: state.months.fold<int>(0, (s, m) => s + m.investments),
            monthsCovered: state.months.length,
          ),
        ),
      );
      return;
    }

    final month = data.months.where((m) => m.key == monthKey).toList();
    if (month.isEmpty) return;
    final stats = month.first;

    emit(
      state.copyWith(
        selectedMonthKey: monthKey,
        overview: PeriodStats(
          label: DateFormat(
            'MMMM yyyy',
          ).format(DateTime(stats.year, stats.month)),
          income: stats.income,
          expenses: stats.expenses,
          investments: stats.investments,
          monthsCovered: 1,
        ),
        monthDetail: AnalyticsCalculator.monthDetail(rawData, stats),
      ),
    );
  }

  ({DateTime start, DateTime end}) _rangeFor(
    AnalyticsFilter filter,
    DateTime now,
    AnalyticsData data,
  ) {
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
    switch (filter) {
      case AnalyticsFilter.thisMonth:
        return (start: DateTime(now.year, now.month, 1), end: endOfMonth);
      case AnalyticsFilter.lastMonth:
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        return (
          start: lastMonth,
          end: DateTime(now.year, now.month, 0, 23, 59, 59, 999),
        );
      case AnalyticsFilter.last3Months:
        return (start: DateTime(now.year, now.month - 2, 1), end: endOfMonth);
      case AnalyticsFilter.thisYear:
        return (start: DateTime(now.year, 1, 1), end: endOfMonth);
      case AnalyticsFilter.allTime:
        final first = data.allTime.firstTransactionDate;
        return (
          start: DateTime(
            first?.year ?? now.year,
            first?.month ?? now.month,
            1,
          ),
          end: endOfMonth,
        );
    }
  }

  bool _monthWithin(MonthStats m, ({DateTime start, DateTime end}) range) {
    final monthStart = DateTime(m.year, m.month, 1);
    return !monthStart.isBefore(
          DateTime(range.start.year, range.start.month, 1),
        ) &&
        !monthStart.isAfter(DateTime(range.end.year, range.end.month, 1));
  }

  bool _hasUndatedTransactions(AnalyticsRawData rawData) {
    bool undated(List<Map<String, dynamic>> list) => list.any((tx) {
      final date = tx['date']?.toString() ?? '';
      final time = tx['time']?.toString() ?? '';
      if (date.isEmpty || time.isEmpty) return true;
      try {
        DateFormat('dd-MMMM-yyyy hh:mm a').parse('$date $time');
        return false;
      } catch (_) {
        return true;
      }
    });

    return undated(rawData.accounts) || undated(rawData.expenses);
  }
}
