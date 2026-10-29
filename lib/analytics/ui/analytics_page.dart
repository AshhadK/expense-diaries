import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../constants/constants.dart';
import '../analytics_bloc.dart';
import '../analytics_models.dart';
import 'analytics_charts.dart';
import 'analytics_widgets.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  final AnalyticsBloc analyticsBloc = AnalyticsBloc();

  @override
  void initState() {
    super.initState();
    analyticsBloc.add(AnalyticsLoadStarted());
  }

  @override
  void dispose() {
    analyticsBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: white,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "ANALYTICS",
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: primaryColor,
        onRefresh: () async {
          analyticsBloc.add(AnalyticsRefreshRequested());
        },
        child: BlocBuilder<AnalyticsBloc, AnalyticsState>(
          bloc: analyticsBloc,
          builder: (context, state) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              children: [
                if (state.status == AnalyticsStatus.initial ||
                    state.status == AnalyticsStatus.loading)
                  const _LoadingView(),
                if (state.status == AnalyticsStatus.error)
                  _ErrorView(
                    message: state.errorMessage,
                    onRetry: () =>
                        analyticsBloc.add(AnalyticsLoadStarted()),
                  ),
                if (state.status == AnalyticsStatus.empty)
                  const _EmptyView(),
                if (state.status == AnalyticsStatus.loaded) ...[
                  FilterChipsRow(
                    selected: state.filter,
                    onChanged: (filter) => analyticsBloc.add(
                      AnalyticsFilterChanged(filter: filter),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (state.hasUndatedTransactions)
                    const InfoBanner(
                      message:
                          'Some transactions have missing dates. They are '
                          'included in current balances but excluded from '
                          'monthly history.',
                    ),
                  OverviewCard(
                    overview: state.overview,
                    isMonthSelected: state.isMonthSelected,
                    onClearSelection: () => analyticsBloc.add(
                      AnalyticsMonthSelected(),
                    ),
                  ),
                  if (state.monthDetail != null)
                    MonthDetailCard(detail: state.monthDetail!),
                  PositionCard(position: state.position),
                  _buildIncomeExpenseSection(state),
                  _buildSavingsTrendSection(state),
                  _buildExpenseCategoriesSection(state),
                  _buildInvestmentSection(state),
                  _buildHistorySection(state),
                  const SizedBox(height: 30),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildIncomeExpenseSection(AnalyticsState state) {
    final months = state.months;
    final hasData = months.any(
      (m) => m.income != 0 || m.expenses != 0,
    );
    return SectionCard(
      heading: 'Income vs Expenses',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ChartLegend(
            items: [
              (label: 'Income', color: Color(0xFF16BA26)),
              (label: 'Expenses', color: Color(0xFFFF4A4A)),
            ],
          ),
          const SizedBox(height: 6),
          if (hasData)
            IncomeExpenseChart(
              months: months,
              onMonthTap: _onMonthTap,
            )
          else
            const ChartPlaceholder(
              message: 'No income or expenses recorded for this period yet',
            ),
          const SizedBox(height: 6),
          const Text(
            'Tap a month for its breakdown',
            style: TextStyle(fontSize: 10, color: Colors.black38),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsTrendSection(AnalyticsState state) {
    final months = state.months;
    final hasData = months.any(
      (m) => m.savingsBalanceEnd != 0 || m.netSavings != 0,
    );
    return SectionCard(
      heading: 'Savings Trend',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ChartLegend(
            items: [
              (label: 'Savings balance (Al Meezan + Pak Qatar)',
                  color: Color(0xFF3159B6)),
              (label: 'Net savings per month', color: Color(0xFF16BA26)),
            ],
          ),
          const SizedBox(height: 6),
          if (hasData)
            SavingsTrendChart(
              months: months,
              onMonthTap: _onMonthTap,
            )
          else
            const ChartPlaceholder(
              message: 'No savings activity recorded yet',
            ),
          const SizedBox(height: 6),
          const Text(
            'Tap a month for its breakdown',
            style: TextStyle(fontSize: 10, color: Colors.black38),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseCategoriesSection(AnalyticsState state) {
    final categories = state.expenseCategories;
    final slices = <({String name, int amount, Color color})>[];
    for (var i = 0; i < categories.length; i++) {
      slices.add((
        name: categories[i].name,
        amount: categories[i].amount,
        color: chartPalette[i % chartPalette.length],
      ));
    }
    final total = slices.fold<int>(0, (sum, s) => sum + s.amount);

    return SectionCard(
      heading: 'Expense Categories',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (total > 0)
            DonutChart(
              centerLabel: 'Spent',
              centerValue: total,
              slices: slices,
            )
          else
            const ChartPlaceholder(
              message: 'No expenses recorded for this period yet',
            ),
        ],
      ),
    );
  }

  Widget _buildInvestmentSection(AnalyticsState state) {
    final breakdown = state.investmentBreakdown;
    final slices = <({String name, int amount, Color color})>[];
    for (var i = 0; i < breakdown.length; i++) {
      slices.add((
        name: breakdown[i].name,
        amount: breakdown[i].amount,
        color: chartPalette[i % chartPalette.length],
      ));
    }
    final total = state.position.investmentValue + state.position.otherSavings;

    return SectionCard(
      heading: 'Investments & Savings',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (slices.isNotEmpty && total > 0)
            DonutChart(
              centerLabel: 'Value',
              centerValue: total,
              slices: slices,
            )
          else
            const ChartPlaceholder(
              message: 'No savings or investments recorded yet',
            ),
          const SizedBox(height: 6),
          const Text(
            'Current value of Al Meezan, Pak Qatar and other savings holdings',
            style: TextStyle(fontSize: 10, color: Colors.black38),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(AnalyticsState state) {
    final monthsDesc = state.months.reversed.toList();
    return SectionCard(
      heading: 'Monthly History',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (monthsDesc.isEmpty)
            const ChartPlaceholder(
              message: 'No dated transactions available',
            )
          else
            ...monthsDesc.map(
              (m) => GestureDetector(
                onTap: () => _onMonthTap(m),
                child: HistoryMonthRow(
                  month: m,
                  isSelected: m.key == state.selectedMonthKey,
                ),
              ),
            ),
          const SizedBox(height: 10),
          AllTimeFooter(allTime: state.allTime),
        ],
      ),
    );
  }

  void _onMonthTap(MonthStats month) {
    final state = analyticsBloc.state;
    if (state.selectedMonthKey == month.key) {
      analyticsBloc.add(AnalyticsMonthSelected());
    } else {
      analyticsBloc.add(AnalyticsMonthSelected(monthKey: month.key));
    }
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 400,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 70,
              height: 70,
              child: CircularProgressIndicator(
                color: primaryColor,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Crunching your numbers...',
              style: TextStyle(
                color: Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 400,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: errorRed, size: 54),
              const SizedBox(height: 16),
              Text(
                message.isEmpty ? 'Something went wrong' : message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: white,
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 500,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.insights_outlined, color: textGrey, size: 60),
              const SizedBox(height: 16),
              Text(
                'No financial data yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: secondaryColor,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Add accounts, deposits or expenses and your analytics '
                'will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.black45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
