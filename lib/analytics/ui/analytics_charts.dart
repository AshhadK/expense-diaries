import 'dart:math' as math;

import 'package:flutter/material.dart';
// intl also exports a TextDirection enum; hide it so Flutter's wins.
import 'package:intl/intl.dart' hide TextDirection;

import '../../constants/constants.dart';
import '../analytics_models.dart';

const List<Color> chartPalette = [
  Color(0xFF3159B6), // primary blue
  Color(0xFF16BA26), // success green
  Color(0xFFFF4A4A), // error red
  Color(0xFFFFC72D), // amber
  Color(0xFF8E44AD), // purple
  Color(0xFF00ACC1), // teal
  Color(0xFFFF577F), // pink
  Color(0xFF4CAF50), // light green
  Color(0xFFFF9800), // orange
  Color(0xFF607D8B), // blue grey
];

final NumberFormat _rsFormat = NumberFormat('#,##0');

String formatRs(int value) => 'Rs ${_rsFormat.format(value)}';

String formatRsSigned(int value) =>
    value >= 0 ? '+ Rs ${_rsFormat.format(value)}' : '- Rs ${_rsFormat.format(value.abs())}';

String formatCompact(int value) {
  final abs = value.abs();
  if (abs >= 10000000) return '${(value / 10000000).toStringAsFixed(1)}Cr';
  if (abs >= 100000) return '${(value / 100000).toStringAsFixed(1)}L';
  if (abs >= 1000) return '${(value / 1000).toStringAsFixed(abs >= 10000 ? 0 : 1)}k';
  return '$value';
}

String monthShortLabel(MonthStats month) =>
    DateFormat('MMM').format(DateTime(month.year, month.month));

String monthFullLabel(MonthStats month) =>
    DateFormat('MMMM yyyy').format(DateTime(month.year, month.month));

String _percent(double? rate) =>
    rate == null ? '—' : '${rate.toStringAsFixed(1)}%';

/// Grouped bar chart comparing monthly income and expenses.
class IncomeExpenseChart extends StatelessWidget {
  final List<MonthStats> months;
  final ValueChanged<MonthStats>? onMonthTap;

  const IncomeExpenseChart({super.key, required this.months, this.onMonthTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: onMonthTap == null
            ? null
            : (details) => _handleTap(context, details.localPosition),
        child: CustomPaint(
          painter: _IncomeExpensePainter(months),
          size: Size.infinite,
        ),
      ),
    );
  }

  void _handleTap(BuildContext context, Offset position) {
    if (months.isEmpty) return;
    final RenderBox box = context.findRenderObject()! as RenderBox;
    final width = box.size.width;
    final labelArea = 44.0;
    final slot = (width - labelArea) / months.length;
    if (slot <= 0) return;
    final index = ((position.dx - labelArea) / slot).floor();
    if (index >= 0 && index < months.length) {
      onMonthTap!(months[index]);
    }
  }
}

class _IncomeExpensePainter extends CustomPainter {
  final List<MonthStats> months;

  _IncomeExpensePainter(this.months);

  @override
  void paint(Canvas canvas, Size size) {
    final labelArea = 44.0;
    final chartWidth = size.width - labelArea;
    final topPadding = 18.0;
    final bottomPadding = 22.0;
    final chartHeight = size.height - topPadding - bottomPadding;

    int maxValue = 0;
    for (final m in months) {
      if (m.income > maxValue) maxValue = m.income;
      if (m.expenses > maxValue) maxValue = m.expenses;
    }
    if (maxValue <= 0) maxValue = 1;

    final gridPaint = Paint()
      ..color = lightGrey.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    final labelStyle = const TextStyle(
      fontSize: 9,
      color: Colors.black54,
      fontWeight: FontWeight.w500,
    );

    // Grid lines + y labels.
    for (int i = 0; i <= 3; i++) {
      final y = topPadding + chartHeight * (1 - i / 3);
      canvas.drawLine(
        Offset(labelArea, y),
        Offset(size.width, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: formatCompact((maxValue * i / 3).round()),
          style: labelStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: labelArea - 6);
      tp.paint(canvas, Offset(labelArea - tp.width - 4, y - tp.height / 2));
    }

    final slot = chartWidth / months.length;
    final barWidth = slot * 0.26;
    final labelStride = months.length <= 8
        ? 1
        : (months.length / 7).ceil();

    for (int i = 0; i < months.length; i++) {
      final m = months[i];
      final center = labelArea + slot * (i + 0.5);

      void drawBar(int value, Color color, double offset) {
        if (value <= 0) return;
        final h = chartHeight * value / maxValue;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            center + offset - barWidth / 2,
            topPadding + chartHeight - h,
            barWidth,
            h,
          ),
          const Radius.circular(3),
        );
        canvas.drawRRect(rect, Paint()..color = color);
      }

      drawBar(m.income, const Color(0xFF16BA26), -barWidth * 0.58);
      drawBar(m.expenses, const Color(0xFFFF4A4A), barWidth * 0.58);

      if (i % labelStride == 0 || i == months.length - 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: monthShortLabel(m),
            style: labelStyle,
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(center - tp.width / 2, size.height - bottomPadding + 6),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _IncomeExpensePainter oldDelegate) =>
      oldDelegate.months != months;
}

/// Savings trend: cumulative savings balance (Al Meezan + Pak Qatar) drawn as
/// a line on top, monthly net savings as bars below.
class SavingsTrendChart extends StatelessWidget {
  final List<MonthStats> months;
  final ValueChanged<MonthStats>? onMonthTap;

  const SavingsTrendChart({super.key, required this.months, this.onMonthTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: onMonthTap == null
            ? null
            : (details) => _handleTap(context, details.localPosition),
        child: CustomPaint(
          painter: _SavingsTrendPainter(months),
          size: Size.infinite,
        ),
      ),
    );
  }

  void _handleTap(BuildContext context, Offset position) {
    if (months.isEmpty) return;
    final RenderBox box = context.findRenderObject()! as RenderBox;
    final width = box.size.width;
    final labelArea = 44.0;
    final slot = (width - labelArea) / months.length;
    if (slot <= 0) return;
    final index = ((position.dx - labelArea) / slot).floor();
    if (index >= 0 && index < months.length) {
      onMonthTap!(months[index]);
    }
  }
}

class _SavingsTrendPainter extends CustomPainter {
  final List<MonthStats> months;

  _SavingsTrendPainter(this.months);

  @override
  void paint(Canvas canvas, Size size) {
    if (months.isEmpty) return;
    final labelArea = 44.0;
    final chartWidth = size.width - labelArea;
    final lineAreaHeight = size.height * 0.52;
    final barAreaHeight = size.height - lineAreaHeight - 24;
    final labelStyle = const TextStyle(
      fontSize: 9,
      color: Colors.black54,
      fontWeight: FontWeight.w500,
    );

    int balanceMax = 0;
    int netMaxAbs = 0;
    bool hasNegativeNet = false;
    for (final m in months) {
      if (m.savingsBalanceEnd > balanceMax) balanceMax = m.savingsBalanceEnd;
      final absNet = m.netSavings.abs();
      if (absNet > netMaxAbs) netMaxAbs = absNet;
      if (m.netSavings < 0) hasNegativeNet = true;
    }
    if (balanceMax <= 0) balanceMax = 1;
    if (netMaxAbs <= 0) netMaxAbs = 1;

    // Zero baseline for the bar area: bottom when all values are positive.
    final zeroLine = hasNegativeNet
        ? lineAreaHeight + barAreaHeight * 0.7
        : lineAreaHeight + barAreaHeight;

    final gridPaint = Paint()
      ..color = lightGrey.withValues(alpha: 0.6)
      ..strokeWidth = 1;

    // Top section: cumulative savings balance line.
    canvas.drawLine(
      Offset(labelArea, lineAreaHeight),
      Offset(size.width, lineAreaHeight),
      gridPaint,
    );
    final tpMax = TextPainter(
      text: TextSpan(text: formatCompact(balanceMax), style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: labelArea - 6);
    tpMax.paint(canvas, Offset(labelArea - tpMax.width - 4, 2));

    final slot = chartWidth / months.length;
    final lineColor = chartPalette[0];
    final path = Path();
    final points = <Offset>[];
    for (int i = 0; i < months.length; i++) {
      final m = months[i];
      final x = labelArea + slot * (i + 0.5);
      final h = lineAreaHeight * m.savingsBalanceEnd / balanceMax;
      final y = lineAreaHeight - h;
      points.add(Offset(x, y));
    }
    if (points.isNotEmpty) {
      path.moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      final linePaint = Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, linePaint);
      final last = points.last;
      canvas.drawCircle(
        last,
        7,
        Paint()..color = lineColor.withValues(alpha: 0.22),
      );
      canvas.drawCircle(last, 4, Paint()..color = lineColor);
    }

    // Bottom section: monthly net savings bars.
    canvas.drawLine(
      Offset(labelArea, zeroLine),
      Offset(size.width, zeroLine),
      gridPaint,
    );

    final barWidth = slot * 0.42;
    final labelStride = months.length <= 8
        ? 1
        : (months.length / 7).ceil();

    for (int i = 0; i < months.length; i++) {
      final m = months[i];
      final center = labelArea + slot * (i + 0.5);
      if (m.netSavings != 0) {
        final h = (zeroLine - lineAreaHeight) * m.netSavings.abs() / netMaxAbs;
        final color = m.netSavings >= 0
            ? const Color(0xFF16BA26)
            : const Color(0xFFFF4A4A);
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            center - barWidth / 2,
            m.netSavings >= 0 ? zeroLine - h : zeroLine,
            barWidth,
            h,
          ),
          const Radius.circular(3),
        );
        canvas.drawRRect(rect, Paint()..color = color);
      }

      if (i % labelStride == 0 || i == months.length - 1) {
        final tp = TextPainter(
          text: TextSpan(text: monthShortLabel(m), style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(center - tp.width / 2, size.height - tp.height - 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SavingsTrendPainter oldDelegate) =>
      oldDelegate.months != months;
}

/// Donut chart with a legend; used for expense categories and the investment
/// breakdown.
class DonutChart extends StatelessWidget {
  final String centerLabel;
  final int centerValue;
  final List<({String name, int amount, Color color})> slices;

  const DonutChart({
    super.key,
    required this.centerLabel,
    required this.centerValue,
    required this.slices,
  });

  @override
  Widget build(BuildContext context) {
    final positive = slices.where((s) => s.amount > 0).toList();
    final total = positive.fold<int>(0, (sum, s) => sum + s.amount);

    return Column(
      children: [
        SizedBox(
          height: 190,
          child: CustomPaint(
            painter: _DonutPainter(
              slices: positive,
              total: total,
              centerLabel: centerLabel,
              centerValue: centerValue,
            ),
            size: Size.infinite,
          ),
        ),
        const SizedBox(height: 8),
        ...positive.map((s) {
          final share = total > 0 ? s.amount / total * 100 : 0.0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: s.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  '${formatRs(s.amount)}  (${share.toStringAsFixed(1)}%)',
                  style: TextStyle(
                    fontSize: 12,
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<({String name, int amount, Color color})> slices;
  final int total;
  final String centerLabel;
  final int centerValue;

  _DonutPainter({
    required this.slices,
    required this.total,
    required this.centerLabel,
    required this.centerValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.height / 2 - 8;
    final innerRadius = radius * 0.62;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (total <= 0) {
      final paint = Paint()
        ..color = lightGrey.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius - innerRadius;
      canvas.drawCircle(center, (radius + innerRadius) / 2, paint);
    } else {
      double startAngle = -math.pi / 2;
      for (final s in slices) {
        final sweep = s.amount / total * 2 * math.pi;
        final paint = Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius - innerRadius
          ..strokeCap = StrokeCap.butt;
        canvas.drawArc(rect, startAngle + 0.015, sweep - 0.03, false, paint);
        startAngle += sweep;
      }
    }

    void centerText(String text, double dy, TextStyle style) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2 + dy));
    }

    centerText(
      centerLabel,
      -14,
      const TextStyle(fontSize: 11, color: Colors.black54),
    );
    centerText(
      centerValue >= 100000
          ? formatCompact(centerValue)
          : _rsFormat.format(centerValue),
      4,
      TextStyle(
        fontSize: 17,
        color: primaryColor,
        fontWeight: FontWeight.w700,
      ),
    );
    centerText(
      'Rs',
      22,
      const TextStyle(fontSize: 10, color: Colors.black54),
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.slices != slices ||
      oldDelegate.total != total ||
      oldDelegate.centerValue != centerValue;
}

class ChartLegend extends StatelessWidget {
  final List<({String label, Color color})> items;

  const ChartLegend({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: items
          .map(
            (item) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: item.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }
}

String percentLabel(double? rate) => _percent(rate);
