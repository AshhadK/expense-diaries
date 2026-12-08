import 'package:flutter_expense_app/zakat/zakat_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('committee contributions and payout count by movement date', () {
    const goldRate = 200000.0;

    final rows = readZakatRows(
      accountRows: const [],
      investmentRows: const [],
      savingsRows: [
        {
          'name': 'Office Committee',
          'holdingType': 'bc',
          'amount': 200000,
          'date': '01-January-2025',
          'entries': [
            {
              'type': 'contribution',
              'amount': 100000,
              'date': '01-January-2025',
            },
            {
              'type': 'contribution',
              'amount': 100000,
              'date': '01-February-2025',
            },
            {
              'type': 'payout',
              'amount': 1000000,
              'date': '01-March-2025',
            },
          ],
        },
      ],
      receivableRows: const [],
      payableRows: const [],
      goldRate24kPerGramPkr: goldRate,
    );

    expect(totalsByBucket(rows)[ZakatBucket.bc], -800000);

    final series = buildSeries(eventsFromRows(rows));
    expect(series.balanceOn(DateTime(2025, 1, 1)), 100000);
    expect(series.balanceOn(DateTime(2025, 2, 1)), 200000);
    expect(series.balanceOn(DateTime(2025, 3, 1)), -800000);
  });
}
