import 'package:flutter_expense_app/custom_widgets/custom_convert_to_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

Map<String, dynamic> _entry({
  required String type,
  required int amount,
  required DateTime date,
  required int balance,
  String title = '',
  String category = '',
  String account = 'Cash',
}) {
  return {
    'person': 'Ali Raza',
    'type': type,
    'amount': amount,
    'title': title,
    'category': category,
    'date': DateFormat('dd-MMMM-yyyy').format(date),
    'time': DateFormat('hh:mm a').format(date),
    'account': account,
    'balance': balance,
  };
}

void main() {
  final now = DateTime.now();
  final lastMonth = DateTime(now.year, now.month - 1, 12, 18, 30);

  final entries = [
    _entry(
      type: 'fund_in',
      amount: 10000,
      date: lastMonth,
      balance: 10000,
      title: 'Received',
    ),
    _entry(
      type: 'expense',
      amount: 3000,
      date: lastMonth.add(const Duration(days: 2)),
      balance: 7000,
      title: 'Groceries',
      category: 'Food',
    ),
    _entry(
      type: 'fund_in',
      amount: 2500,
      date: DateTime(now.year, now.month, 3, 9, 15),
      balance: 9500,
      title: 'Received',
    ),
    _entry(
      type: 'fund_out',
      amount: 5000,
      date: DateTime(now.year, now.month, 5, 20, 45),
      balance: 4500,
      title: 'Returned',
    ),
  ];

  test('builds a full history statement', () async {
    final bytes = await buildThirdPartyStatementPdf(
      person: 'Ali Raza',
      entries: entries,
      overallBalance: 4500,
      fullHistory: true,
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.lengthInBytes, greaterThan(1000));
  });

  test('full history carries more rows than the single month scope', () async {
    final full = await buildThirdPartyStatementPdf(
      person: 'Ali Raza',
      entries: entries,
      overallBalance: 4500,
      fullHistory: true,
    );
    final month = await buildThirdPartyStatementPdf(
      person: 'Ali Raza',
      entries: entries,
      overallBalance: 4500,
      fullHistory: false,
    );

    expect(full.lengthInBytes, greaterThan(month.lengthInBytes));
  });

  test('a month with no records still builds', () async {
    final bytes = await buildThirdPartyStatementPdf(
      person: 'Ali Raza',
      entries: [
        _entry(type: 'fund_in', amount: 500, date: lastMonth, balance: 500),
      ],
      overallBalance: 500,
      fullHistory: false,
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test(
    'entries with unparsable dates are skipped instead of crashing',
    () async {
      final bytes = await buildThirdPartyStatementPdf(
        person: 'Ali Raza',
        entries: [
          {'person': 'Ali Raza', 'type': 'fund_in', 'amount': 700, 'date': ''},
          ...entries,
        ],
        overallBalance: 4500,
        fullHistory: true,
      );

      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    },
  );
}
