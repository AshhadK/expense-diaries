import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../constants/constants.dart';
import '../analytics_models.dart';
import 'analytics_charts.dart';

class SectionCard extends StatelessWidget {
  final String heading;
  final Widget child;
  final EdgeInsets padding;

  const SectionCard({
    super.key,
    required this.heading,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 18),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              heading.toUpperCase(),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: primaryColor,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class FilterChipsRow extends StatelessWidget {
  final AnalyticsFilter selected;
  final ValueChanged<AnalyticsFilter> onChanged;

  const FilterChipsRow({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: AnalyticsFilter.values.map((filter) {
          final isSelected = filter == selected;
          return GestureDetector(
            onTap: () => onChanged(filter),
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? primaryColor : white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? primaryColor : lightGrey,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: primaryColor.withValues(alpha: 0.35),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : const [],
              ),
              child: Text(
                filter.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? white : Colors.black54,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    color: white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OverviewCard extends StatelessWidget {
  final PeriodStats overview;
  final bool isMonthSelected;
  final VoidCallback? onClearSelection;

  const OverviewCard({
    super.key,
    required this.overview,
    this.isMonthSelected = false,
    this.onClearSelection,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final tileWidth = (width - 72) / 2;
    final netSavings = overview.netSavings;
    final rate = overview.savingsRate;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryColor, secondaryColor],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(34),
                ),
                child: Text(
                  overview.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    color: white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              if (isMonthSelected)
                GestureDetector(
                  onTap: onClearSelection,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close, color: white, size: 16),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'NET SAVINGS',
            style: TextStyle(
              fontSize: 11,
              color: white.withValues(alpha: 0.8),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  formatRsSigned(netSavings),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 30,
                    color: white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: rate == null
                      ? Colors.white24
                      : (rate >= 0 ? successGreen : errorRed),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  rate == null ? 'No income' : '${rate.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Savings rate = net savings / income',
            style: TextStyle(
              fontSize: 10,
              color: white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: tileWidth,
                child: MetricTile(
                  label: 'Income',
                  value: formatRs(overview.income),
                  icon: Icons.trending_up,
                  color: successGreen,
                ),
              ),
              SizedBox(
                width: tileWidth,
                child: MetricTile(
                  label: 'Expenses',
                  value: formatRs(overview.expenses),
                  icon: Icons.trending_down,
                  color: errorRed,
                ),
              ),
              SizedBox(
                width: tileWidth,
                child: MetricTile(
                  label: 'Investments',
                  value: formatRs(overview.investments),
                  icon: Icons.savings,
                  color: const Color(0xFFFFC72D),
                ),
              ),
              SizedBox(
                width: tileWidth,
                child: MetricTile(
                  label: 'Months',
                  value: '${overview.monthsCovered}',
                  icon: Icons.calendar_month,
                  color: const Color(0xFF00ACC1),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PositionRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isLiability;

  const _PositionRow({
    required this.label,
    required this.value,
    required this.icon,
    this.isLiability = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            icon,
            size: 17,
            color: isLiability ? errorRed : successGreen,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              color: isLiability ? errorRed : primaryColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class PositionCard extends StatelessWidget {
  final FinancialPosition position;

  const PositionCard({super.key, required this.position});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      heading: 'Current Financial Position',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Text(
                  'NET WORTH',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatRs(position.netWorth),
                  style: TextStyle(
                    fontSize: 26,
                    color: primaryColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Assets ${formatRs(position.totalAssets)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: successGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Liabilities ${formatRs(position.totalLiabilities)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: errorRed,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Assets',
            style: TextStyle(
              fontSize: 11,
              color: Colors.black54,
              fontWeight: FontWeight.w700,
            ),
          ),
          _PositionRow(
            label: 'Cash & bank balances',
            value: formatRs(position.cashBalance),
            icon: Icons.account_balance_wallet,
          ),
          _PositionRow(
            label: 'Investments (Al Meezan + Pak Qatar)',
            value: formatRs(position.investmentValue),
            icon: Icons.savings,
          ),
          if (position.otherSavings != 0)
            _PositionRow(
              label: 'Other savings holdings',
              value: formatRs(position.otherSavings),
              icon: Icons.monetization_on_outlined,
            ),
          if (position.receivables != 0)
            _PositionRow(
              label: 'Receivables (owed to you)',
              value: formatRs(position.receivables),
              icon: Icons.call_received,
            ),
          if (position.thirdPartyOwedToYou != 0)
            _PositionRow(
              label: 'Third-party funds owed to you',
              value: formatRs(position.thirdPartyOwedToYou),
              icon: Icons.groups,
            ),
          const SizedBox(height: 6),
          const Text(
            'Liabilities',
            style: TextStyle(
              fontSize: 11,
              color: Colors.black54,
              fontWeight: FontWeight.w700,
            ),
          ),
          _PositionRow(
            label: 'Payables (you owe)',
            value: formatRs(position.payables),
            icon: Icons.receipt_long,
            isLiability: true,
          ),
          if (position.thirdPartyHeld != 0)
            _PositionRow(
              label: 'Third-party funds held',
              value: formatRs(position.thirdPartyHeld),
              icon: Icons.groups,
              isLiability: true,
            ),
        ],
      ),
    );
  }
}

class ChartPlaceholder extends StatelessWidget {
  final String message;

  const ChartPlaceholder({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      width: double.infinity,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart, color: textGrey, size: 34),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.black45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class HistoryMonthRow extends StatelessWidget {
  final MonthStats month;
  final bool isSelected;

  const HistoryMonthRow({
    super.key,
    required this.month,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final rate = month.savingsRate;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected ? lightBlue : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? primaryColor : lightGrey.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  monthFullLabel(month),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: secondaryColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: rate == null
                      ? Colors.black12
                      : (rate >= 0 ? successGreen : errorRed),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  rate == null ? 'No income' : '${rate.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 10,
                    color: white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'In',
                  value: formatCompact(month.income),
                  color: successGreen,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Out',
                  value: formatCompact(month.expenses),
                  color: errorRed,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Inv',
                  value: formatCompact(month.investments),
                  color: const Color(0xFFFFC72D),
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Net',
                  value: formatCompact(month.netSavings),
                  color: primaryColor,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Saved',
                  value: formatCompact(month.savingsBalanceEnd),
                  color: const Color(0xFF00ACC1),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 9, color: Colors.black38),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class AllTimeFooter extends StatelessWidget {
  final AllTimeTotals allTime;

  const AllTimeFooter({super.key, required this.allTime});

  @override
  Widget build(BuildContext context) {
    final DateFormat dateFormat = DateFormat('dd-MMM-yyyy');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: secondaryColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ALL TIME',
            style: TextStyle(
              fontSize: 12,
              color: white,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          _footerRow('Total income', formatRs(allTime.income)),
          _footerRow('Total expenses', formatRs(allTime.expenses)),
          _footerRow('Total investments', formatRs(allTime.investments)),
          _footerRow('Total net savings', formatRsSigned(allTime.netSavings)),
          _footerRow(
            'Average savings rate',
            allTime.savingsRate == null
                ? 'No income recorded'
                : '${allTime.savingsRate!.toStringAsFixed(1)}%',
          ),
          _footerRow('Months with activity', '${allTime.monthsTracked}'),
          if (allTime.firstTransactionDate != null)
            _footerRow(
              'Tracking since',
              dateFormat.format(allTime.firstTransactionDate!),
            ),
        ],
      ),
    );
  }

  Widget _footerRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: white.withValues(alpha: 0.75),
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class MonthDetailCard extends StatelessWidget {
  final MonthDetail detail;

  const MonthDetailCard({super.key, required this.detail});

  @override
  Widget build(BuildContext context) {
    final stats = detail.stats;
    return SectionCard(
      heading: 'Month Breakdown',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_month, color: primaryColor, size: 16),
              const SizedBox(width: 6),
              Text(
                monthFullLabel(stats),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _detailRow('Income', formatRs(stats.income), successGreen),
          _detailRow('Expenses', formatRs(stats.expenses), errorRed),
          _detailRow(
            'Net savings (income - expenses)',
            formatRsSigned(stats.netSavings),
            primaryColor,
          ),
          _detailRow(
            'Savings rate',
            stats.savingsRate == null
                ? 'No income recorded'
                : '${stats.savingsRate!.toStringAsFixed(1)}%',
            primaryColor,
          ),
          Divider(height: 22, color: lightGrey),
          _detailRow(
            'Invested (net)',
            formatRsSigned(stats.investments),
            const Color(0xFFFFC72D),
          ),
          if (stats.investmentDeposits != 0)
            _detailRow(
              '  Deposits into savings',
              formatRs(stats.investmentDeposits),
              Colors.black54,
            ),
          if (stats.investmentWithdrawals != 0)
            _detailRow(
              '  Withdrawals from savings',
              formatRs(stats.investmentWithdrawals),
              Colors.black54,
            ),
          if (stats.investmentProfitLoss != 0)
            _detailRow(
              '  Profit / loss',
              formatRsSigned(stats.investmentProfitLoss),
              stats.investmentProfitLoss >= 0 ? successGreen : errorRed,
            ),
          _detailRow(
            'Savings balance at month end',
            formatRs(stats.savingsBalanceEnd),
            const Color(0xFF00ACC1),
          ),
          if (detail.topExpenseCategories.isNotEmpty) ...[
            Divider(height: 22, color: lightGrey),
            const Text(
              'Top expense categories',
              style: TextStyle(
                fontSize: 11,
                color: Colors.black54,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            ...detail.topExpenseCategories.map(
              (c) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.name,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    Text(
                      formatRs(c.amount),
                      style: TextStyle(
                        fontSize: 12,
                        color: primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '${detail.expenseCount} expense '
            '${detail.expenseCount == 1 ? 'transaction' : 'transactions'} '
            'recorded this month',
            style: TextStyle(fontSize: 10.5, color: Colors.black45),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class InfoBanner extends StatelessWidget {
  final String message;

  const InfoBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6DE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFC72D)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 16, color: Color(0xFFB7791F)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF7B5E12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
