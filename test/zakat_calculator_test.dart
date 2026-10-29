import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_expense_app/zakat/zakat_calculator.dart';

// Silver at Rs 2,500/g -> nisab 1,530,900. Gold at Rs 200,000/g -> 17,496,000.
// The lower of the two is the operative Hanafi threshold.
const _silver = 2500.0;
const _gold = 200000.0;

ZakatResult _evaluate(List<ZakatRow> rows, {required DateTime today}) =>
    computeZakat(
      rows: rows,
      goldRate24kPerGramPkr: _gold,
      silverRatePerGramPkr: _silver,
      today: today,
    );

ZakatRow _row(
  DateTime date,
  int amount, [
  ZakatBucket bucket = ZakatBucket.cash,
]) => ZakatRow(date: date, amount: amount, bucket: bucket);

void main() {
  test('nisab year completes 354 days after wealth first reaches nisab', () {
    final result = _evaluate([
      _row(DateTime(2025, 1, 1), 2000000),
    ], today: DateTime(2026, 1, 1));

    expect(result.nisabPkr, closeTo(1530900, 1));
    expect(result.nisabReachedOn, DateTime(2025, 1, 1));
    expect(result.dueDate, DateTime(2025, 12, 21));
    expect(result.isObligatory, isTrue);
    expect(result.completedYears, 1);
    expect(result.balanceOnDueDate, 2000000);
    expect(result.zakatDue, 50000);
  });

  test('no zakat while the lunar year is still running', () {
    final result = _evaluate([
      _row(DateTime(2025, 10, 1), 2000000),
    ], today: DateTime(2026, 1, 1));

    expect(result.isObligatory, isFalse);
    expect(result.isPendingYear, isTrue);
    expect(result.dueDate, DateTime(2026, 9, 20));
    expect(result.daysToDue, 262);
    expect(result.zakatDue, 0);
  });

  test('wealth below nisab never starts a year', () {
    final result = _evaluate([
      _row(DateTime(2025, 1, 1), 100000),
    ], today: DateTime(2026, 1, 1));

    expect(result.nisabReachedOn, isNull);
    expect(result.isObligatory, isFalse);
    expect(result.zakatDue, 0);
  });

  test('a year only counts when nisab also holds on the anniversary', () {
    final result = _evaluate([
      _row(DateTime(2025, 1, 1), 2000000),
      _row(DateTime(2025, 6, 1), -1900000),
      _row(DateTime(2025, 12, 25), 1900000),
    ], today: DateTime(2026, 6, 1));

    // nisab was gone on 20-Dec-2025, so haawl restarts from the next rise.
    expect(result.nisabReachedOn, DateTime(2025, 12, 25));
    expect(result.dueDate, DateTime(2026, 12, 14));
    expect(result.isPendingYear, isTrue);
    expect(result.isObligatory, isFalse);
  });

  test('later anniversaries keep rolling while nisab holds', () {
    final result = _evaluate([
      _row(DateTime(2023, 1, 1), 2000000),
    ], today: DateTime(2026, 1, 1));

    expect(result.completedYears, 3);
    expect(result.dueDate, DateTime(2023, 12, 21));
    expect(result.lastDueDate, DateTime(2025, 11, 28));
    expect(result.zakatDue, 50000);
  });

  test('gold, currency, receivables and payables all feed the balance', () {
    final rows = readZakatRows(
      accountRows: [
        {'name': 'Cash', 'amount': 500000, 'date': '01-January-2025'},
        {'name': 'Al Meezan', 'amount': 999999, 'date': '01-January-2025'},
        {
          'name': 'Sada Pay',
          'amount': 400000,
          'date': '01-January-2025',
          'category': 'third_party',
        },
      ],
      investmentRows: [
        {'name': 'Al Meezan', 'amount': 1000000, 'date': '01-January-2025'},
      ],
      savingsRows: [
        {
          'name': 'Gold',
          'holdingType': 'gold',
          'grams': 10,
          'karat': 24,
          'amount': 0,
          'date': '01-January-2025',
        },
        {
          'name': 'Pounds',
          'holdingType': 'fx',
          'units': 100,
          'pkrRate': 300,
          'amount': 0,
          'date': '01-January-2025',
        },
        {'name': 'Al Meezan', 'amount': 1000000, 'date': '01-January-2025'},
      ],
      receivableRows: [
        {'name': 'Ali', 'amount': 200000, 'date': '01-January-2025'},
      ],
      payableRows: [
        {'name': 'Bilal', 'amount': -100000, 'date': '01-January-2025'},
      ],
      goldRate24kPerGramPkr: _gold,
    );

    final buckets = totalsByBucket(rows);
    expect(buckets[ZakatBucket.cash], 500000);
    expect(buckets[ZakatBucket.investment], 1000000);
    expect(buckets[ZakatBucket.gold], 2000000);
    expect(buckets[ZakatBucket.currency], 30000);
    expect(buckets[ZakatBucket.savings], 0);
    expect(buckets[ZakatBucket.receivable], 200000);
    expect(buckets[ZakatBucket.payable], -100000);

    final result = _evaluate(rows, today: DateTime(2026, 1, 1));
    expect(result.netNow, 3630000);
    expect(result.zakatDue, 90750);
  });
}
