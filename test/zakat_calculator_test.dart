import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_expense_app/zakat/zakat_calculator.dart';

// Gold at Rs 200,000/g -> gold nisab 87.48 g = 17,496,000.
const _gold = 200000.0;

// Silver at Rs 100,000/tola -> silver nisab 52.5 tola = 5,250,000.
const _silver = 100000.0;

ZakatResult _evaluate(List<ZakatRow> rows, {required DateTime today}) =>
    computeZakat(
      rows: rows,
      goldRate24kPerGramPkr: _gold,
      silverRatePerTolaPkr: _silver,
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
      _row(DateTime(2025, 1, 1), 20000000),
    ], today: DateTime(2026, 1, 1));

    expect(result.silverNisabPkr, closeTo(5250000, 1));
    expect(result.goldNisabPkr, closeTo(17496000, 1));
    expect(result.nisabReachedOn, DateTime(2025, 1, 1));
    expect(result.dueDate, DateTime(2025, 12, 21));
    expect(result.isObligatory, isTrue);
    expect(result.completedYears, 1);
    expect(result.balanceOnDueDate, 20000000);
    expect(result.zakatDue, 500000);
  });

  test('no zakat while the lunar year is still running', () {
    final result = _evaluate([
      _row(DateTime(2025, 10, 1), 20000000),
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

  test('silver nisab counts wealth that is below the gold nisab', () {
    final result = _evaluate([
      _row(DateTime(2025, 1, 1), 10000000),
    ], today: DateTime(2026, 1, 1));

    expect(result.silverNisabPkr, lessThan(result.goldNisabPkr));
    expect(result.nisabReachedOn, DateTime(2025, 1, 1));
    expect(result.isObligatory, isTrue);
    expect(result.zakatDue, 250000);
  });

  test('cash and gold are combined to find the day nisab is reached', () {
    final result = _evaluate([
      _row(DateTime(2025, 1, 1), 3000000),
      _row(DateTime(2025, 3, 1), 3000000, ZakatBucket.gold),
    ], today: DateTime(2025, 4, 1));

    // Cash alone stayed below 5,250,000; gold on 1-Mar pushed it over.
    expect(result.goldCashNow, 6000000);
    expect(result.nisabReachedOn, DateTime(2025, 3, 1));
    expect(result.dueDate, DateTime(2026, 2, 18));
    expect(result.isPendingYear, isTrue);
  });

  test('a year only counts when nisab also holds on the anniversary', () {
    final result = _evaluate([
      _row(DateTime(2025, 1, 1), 20000000),
      _row(DateTime(2025, 6, 1), -19900000),
      _row(DateTime(2025, 12, 25), 19900000),
    ], today: DateTime(2026, 6, 1));

    // nisab was gone on 21-Dec-2025, so hawl restarts from the next rise.
    expect(result.nisabReachedOn, DateTime(2025, 12, 25));
    expect(result.dueDate, DateTime(2026, 12, 14));
    expect(result.isPendingYear, isTrue);
    expect(result.isObligatory, isFalse);
  });

  test('later anniversaries keep rolling while nisab holds', () {
    final result = _evaluate([
      _row(DateTime(2023, 1, 1), 20000000),
    ], today: DateTime(2026, 1, 1));

    expect(result.completedYears, 3);
    expect(result.dueDate, DateTime(2023, 12, 21));
    expect(result.lastDueDate, DateTime(2025, 11, 28));
    expect(result.zakatDue, 500000);
  });

  test('gold, currency, receivables and payables all feed the balance', () {
    final rows = readZakatRows(
      accountRows: [
        {'name': 'Cash', 'amount': 5000000, 'date': '01-January-2025'},
        {'name': 'Al Meezan', 'amount': 9999990, 'date': '01-January-2025'},
        {
          'name': 'Sada Pay',
          'amount': 4000000,
          'date': '01-January-2025',
          'category': 'third_party',
        },
      ],
      investmentRows: [
        {'name': 'Al Meezan', 'amount': 10000000, 'date': '01-January-2025'},
      ],
      savingsRows: [
        {
          'name': 'Gold',
          'holdingType': 'gold',
          'grams': 100,
          'karat': 24,
          'amount': 0,
          'date': '01-January-2025',
        },
        {
          'name': 'Pounds',
          'holdingType': 'fx',
          'units': 1000,
          'pkrRate': 300,
          'amount': 0,
          'date': '01-January-2025',
        },
        {'name': 'Al Meezan', 'amount': 10000000, 'date': '01-January-2025'},
      ],
      receivableRows: [
        {'name': 'Ali', 'amount': 2000000, 'date': '01-January-2025'},
      ],
      payableRows: [
        {'name': 'Bilal', 'amount': -1000000, 'date': '01-January-2025'},
      ],
      goldRate24kPerGramPkr: _gold,
    );

    final buckets = totalsByBucket(rows);
    expect(buckets[ZakatBucket.cash], 5000000);
    expect(buckets[ZakatBucket.investment], 10000000);
    expect(buckets[ZakatBucket.gold], 20000000);
    expect(buckets[ZakatBucket.currency], 300000);
    expect(buckets[ZakatBucket.savings], 0);
    expect(buckets[ZakatBucket.receivable], 2000000);
    expect(buckets[ZakatBucket.payable], -1000000);

    final result = _evaluate(rows, today: DateTime(2026, 1, 1));
    expect(result.goldCashNow, 25300000);
    expect(result.nisabReachedOn, DateTime(2025, 1, 1));
    expect(result.netNow, 36300000);
    expect(result.zakatDue, 907500);
  });
}
