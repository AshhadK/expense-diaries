import 'package:flutter_expense_app/analytics/analytics_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> tx({
  required String name,
  required int amount,
  String title = '',
  String? category,
  required String date,
  required String time,
  int? deletedAmount,
}) {
  return {
    'name': name,
    'logo': 'assets/images/banks/cash.png',
    'title': title,
    'amount': amount,
    if (category != null) 'category': category,
    'date': date,
    'time': time,
    if (deletedAmount != null) 'deleted_amount': deletedAmount,
  };
}

Map<String, dynamic> expense({
  required String name,
  required int amount,
  required String account,
  required String date,
  required String time,
  String title = '',
}) {
  return {
    'name': name,
    'title': title.isEmpty ? name : title,
    'amount': amount,
    'account': account,
    'date': date,
    'time': time,
  };
}

void main() {
  final now = DateTime(2026, 10, 15);

  group('monthly overview calculations', () {
    test('net savings and savings rate follow the specification example', () {
      // Income = 10, Expenses = 7, Investments = 3
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 10,
            title: 'Salary Cr',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: -3,
            title: 'Transfer to Al Meezan',
            date: '06-October-2026',
            time: '10:00 AM',
          ),
          tx(
            name: 'Al Meezan',
            amount: 3,
            title: 'Received from Cash',
            category: 'investment',
            date: '06-October-2026',
            time: '10:00 AM',
          ),
        ],
        expenses: [
          expense(
            name: 'Junk Food',
            amount: 7,
            account: 'Cash',
            date: '07-October-2026',
            time: '01:00 PM',
          ),
        ],
      );

      final result = AnalyticsCalculator.compute(data, now);
      final october = result.months.last;

      expect(october.income, 10, reason: 'salary is the only external income');
      expect(october.expenses, 7);
      expect(
        october.investments,
        3,
        reason: 'tracked separately from expenses',
      );
      expect(october.netSavings, 3, reason: 'income - expenses');
      expect(october.savingsRate, closeTo(30.0, 0.001));
    });

    test('transfers between personal accounts are not income or expenses', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 1000,
            title: 'Salary Cr',
            date: '04-October-2026',
            time: '08:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: -500,
            title: 'Transfer to Bank Al Habib',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Bank Al Habib',
            amount: 500,
            title: 'Received from Cash',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
        ],
        expenses: [],
      );

      final result = AnalyticsCalculator.compute(data, now);
      final october = result.months.last;

      expect(
        october.income,
        1000,
        reason: 'only the salary counts, not the transfer',
      );
      expect(october.expenses, 0);
      expect(
        result.position.cashBalance,
        1000,
        reason: 'cash moved between own accounts',
      );
    });

    test('investment contributions are not double counted in net worth', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 1000,
            title: 'Salary Cr',
            date: '01-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: -300,
            title: 'Transfer to Al Meezan',
            date: '02-October-2026',
            time: '10:00 AM',
          ),
          tx(
            name: 'Al Meezan',
            amount: 300,
            title: 'Received from Cash',
            category: 'investment',
            date: '02-October-2026',
            time: '10:00 AM',
          ),
        ],
        expenses: [],
      );

      final result = AnalyticsCalculator.compute(data, now);

      expect(result.position.cashBalance, 700);
      expect(result.position.investmentValue, 300);
      expect(result.position.totalAssets, 1000);
      expect(
        result.position.netWorth,
        1000,
        reason: 'moving cash into savings must not change net worth',
      );
    });

    test(
      'investment withdrawals are not income and reduce savings balance',
      () {
        final data = AnalyticsRawData(
          accounts: [
            tx(
              name: 'Cash',
              amount: 1000,
              title: 'Salary Cr',
              date: '01-September-2026',
              time: '09:00 AM',
            ),
            tx(
              name: 'Cash',
              amount: -400,
              title: 'Transfer to Al Meezan',
              date: '02-September-2026',
              time: '10:00 AM',
            ),
            tx(
              name: 'Al Meezan',
              amount: 400,
              title: 'Received from Cash',
              category: 'investment',
              date: '02-September-2026',
              time: '10:00 AM',
            ),
            tx(
              name: 'Al Meezan',
              amount: -150,
              title: 'Withdrawal',
              category: 'investment',
              date: '05-October-2026',
              time: '11:00 AM',
            ),
            tx(
              name: 'Cash',
              amount: 150,
              title: 'Received from Al Meezan',
              date: '05-October-2026',
              time: '11:00 AM',
            ),
          ],
          expenses: [],
        );

        final result = AnalyticsCalculator.compute(data, now);
        final september = result.months.first;
        final october = result.months.last;

        expect(september.investments, 400);
        expect(october.investments, -150);
        expect(
          october.income,
          0,
          reason: 'withdrawal paired with the investment debit',
        );
        expect(october.investmentWithdrawals, 150);
        expect(september.savingsBalanceEnd, 400);
        expect(october.savingsBalanceEnd, 250);
        expect(result.position.cashBalance, 750);
        expect(result.position.investmentValue, 250);
      },
    );

    test('investment profit grows savings without creating income', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 1000,
            title: 'Salary Cr',
            date: '01-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: -200,
            title: 'Transfer to Pak Qatar',
            date: '02-October-2026',
            time: '10:00 AM',
          ),
          tx(
            name: 'Pak Qatar',
            amount: 200,
            title: 'Received from Cash',
            category: 'investment',
            date: '02-October-2026',
            time: '10:00 AM',
          ),
          tx(
            name: 'Pak Qatar',
            amount: 50,
            title: 'Profit',
            category: 'investment',
            date: '03-October-2026',
            time: '10:00 AM',
          ),
        ],
        expenses: [],
      );

      final result = AnalyticsCalculator.compute(data, now);
      final october = result.months.last;

      expect(october.income, 1000);
      expect(october.investments, 250);
      expect(october.investmentProfitLoss, 50);
      expect(result.position.investmentValue, 250);
      expect(
        result.position.netWorth,
        1050,
        reason: '800 cash + 250 investment value',
      );
    });
  });

  group('historical analytics', () {
    test('months are bucketed and cumulative totals are correct', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 500,
            title: 'Salary Cr',
            date: '05-August-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: 600,
            title: 'Salary Cr',
            date: '05-September-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: 700,
            title: 'Salary Cr',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
        ],
        expenses: [
          expense(
            name: 'Junk Food',
            amount: 100,
            account: 'Cash',
            date: '06-August-2026',
            time: '01:00 PM',
          ),
          expense(
            name: 'Medical',
            amount: 200,
            account: 'Cash',
            date: '06-September-2026',
            time: '01:00 PM',
          ),
          expense(
            name: 'Top Up',
            amount: 300,
            account: 'Cash',
            date: '06-October-2026',
            time: '01:00 PM',
          ),
        ],
      );

      final result = AnalyticsCalculator.compute(data, now);

      expect(result.months.length, 3, reason: 'Aug, Sep, Oct 2026');
      expect(result.months.map((m) => m.key).toList(), [
        '2026-08',
        '2026-09',
        '2026-10',
      ]);
      expect(result.allTime.income, 1800);
      expect(result.allTime.expenses, 600);
      expect(result.allTime.netSavings, 1200);
      expect(result.allTime.savingsRate, closeTo(66.666, 0.01));
      expect(result.allTime.monthsTracked, 3);
      expect(result.allTime.firstTransactionDate, DateTime(2026, 8, 5, 9, 0));
    });

    test('expense categories aggregate within a date range', () {
      final data = AnalyticsRawData(
        expenses: [
          expense(
            name: 'Junk Food',
            amount: 100,
            account: 'Cash',
            date: '05-September-2026',
            time: '01:00 PM',
          ),
          expense(
            name: 'Junk Food',
            amount: 150,
            account: 'Cash',
            date: '20-September-2026',
            time: '02:00 PM',
          ),
          expense(
            name: 'Medical',
            amount: 300,
            account: 'Cash',
            date: '05-October-2026',
            time: '01:00 PM',
          ),
        ],
      );

      final septemberOnly = AnalyticsCalculator.expenseCategories(
        data,
        DateTime(2026, 9, 1),
        DateTime(2026, 9, 30, 23, 59, 59),
      );

      expect(septemberOnly.length, 1);
      expect(septemberOnly.first.name, 'Junk Food');
      expect(septemberOnly.first.amount, 250);
    });
  });

  group('data quality handling', () {
    test('entries with missing dates are excluded from history but counted '
        'in balances', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 250,
            title: 'Bonus',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
          {
            'name': 'Cash',
            'title': 'Old deposit',
            'amount': 500,
            // no date / time
          },
        ],
        expenses: [],
      );

      final result = AnalyticsCalculator.compute(data, now);
      final october = result.months.last;

      expect(october.income, 250);
      expect(result.position.cashBalance, 750);
      expect(result.allTime.income, 250);
    });

    test('unparseable dates do not crash the calculation', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 250,
            title: 'Bonus',
            date: 'not-a-date',
            time: '09:00 AM',
          ),
        ],
        expenses: [
          expense(
            name: 'Junk Food',
            amount: 50,
            account: 'Cash',
            date: '31-February-2026',
            time: '01:00 PM',
          ),
        ],
      );

      final result = AnalyticsCalculator.compute(data, now);
      expect(result.months, isNotEmpty);
      expect(result.position.cashBalance, 250);
    });

    test('deleted deposits are excluded from income via deletion markers', () {
      // Mirrors DetailedAccountsPage._deleteDeposit: the original entry
      // stays, a 'Deleted Adjustment' negates the balance and a 'Deleted'
      // marker records what was removed.
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 800,
            title: 'Freelance',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: -800,
            title: 'Deleted Adjustment',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: 0,
            title: 'Deleted',
            deletedAmount: 800,
            date: '05-October-2026',
            time: '09:00 AM',
          ),
        ],
        expenses: [],
      );

      final result = AnalyticsCalculator.compute(data, now);
      expect(
        result.months,
        isEmpty,
        reason: 'the only dated activity was the deleted deposit',
      );
      expect(result.allTime.income, 0);
      expect(
        result.position.cashBalance,
        0,
        reason: 'the adjustment negates the deleted deposit',
      );
    });

    test('recovered and reversal entries are not income', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 100,
            title: 'Recovered',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: 60,
            title: 'Reversal from Al Meezan (deleted)',
            date: '06-October-2026',
            time: '09:30 AM',
          ),
          tx(
            name: 'Al Meezan',
            amount: -60,
            title: 'Reversal to Cash (deleted)',
            category: 'investment',
            date: '06-October-2026',
            time: '09:30 AM',
          ),
        ],
        expenses: [],
      );

      final result = AnalyticsCalculator.compute(data, now);
      expect(result.months.last.income, 0);
    });

    test('loan out and repayment do not affect income or expenses', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 1000,
            title: 'Salary',
            date: '04-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: -500,
            title: 'Loan to Ali',
            category: 'loan',
            date: '05-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: 500,
            title: 'Loan repayment from Ali',
            category: 'loan',
            date: '06-October-2026',
            time: '09:00 AM',
          ),
        ],
        expenses: [],
      );

      final result = AnalyticsCalculator.compute(data, now);
      expect(
        result.allTime.income,
        1000,
        reason: 'only the salary is income; the loan repayment is not',
      );
      expect(
        result.allTime.expenses,
        0,
        reason: 'lending money is not an expense',
      );
      expect(result.position.cashBalance, 1000);
    });

    test('empty data yields an empty month list without crashing', () {
      final result = AnalyticsCalculator.compute(const AnalyticsRawData(), now);
      expect(result.months, isEmpty);
      expect(result.position.hasAnyData, false);
      expect(result.position.netWorth, 0);
    });
  });

  group('financial position', () {
    test('payables, receivables and third party funds feed net worth', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Cash',
            amount: 1000,
            title: 'Salary Cr',
            date: '01-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Cash',
            amount: 300,
            title: 'Third Party In - Ali',
            category: 'third_party',
            date: '02-October-2026',
            time: '10:00 AM',
          ),
        ],
        savings: [
          {'name': 'Gold', 'amount': 500, 'logo': 'gold.png'},
        ],
        payables: [
          {'name': 'Utility bill', 'amount': 200},
        ],
        receivables: [
          {'name': 'Ahmed', 'amount': 400},
        ],
        thirdPartyLedger: [
          {'person': 'Ali', 'type': 'fund_in', 'amount': 300},
          {'person': 'Sara', 'type': 'fund_in', 'amount': 100},
          {'person': 'Sara', 'type': 'fund_out', 'amount': 150},
        ],
      );

      final position = AnalyticsCalculator.compute(data, now).position;

      // Third party cash is excluded from the personal cash balance.
      expect(position.cashBalance, 1000);
      expect(position.otherSavings, 500);
      expect(position.receivables, 400);
      expect(position.payables, 200);
      expect(
        position.thirdPartyHeld,
        300,
        reason: 'Ali 300 held; Sara returned more than given',
      );
      expect(
        position.thirdPartyOwedToYou,
        50,
        reason: 'Sara owes 50 after returning more than given',
      );
      expect(position.totalAssets, 1950);
      expect(position.totalLiabilities, 500);
      expect(position.netWorth, 1450);
    });

    test('investment breakdown splits Al Meezan and Pak Qatar', () {
      final data = AnalyticsRawData(
        accounts: [
          tx(
            name: 'Al Meezan',
            amount: 500,
            title: 'Received from Cash',
            category: 'investment',
            date: '01-October-2026',
            time: '09:00 AM',
          ),
          tx(
            name: 'Pak Qatar',
            amount: 300,
            title: 'Received from Cash',
            category: 'investment',
            date: '02-October-2026',
            time: '09:00 AM',
          ),
        ],
        savings: [
          {'name': 'Gold', 'amount': 150, 'logo': 'gold.png'},
        ],
      );

      final breakdown = AnalyticsCalculator.investmentBreakdown(data);
      final byName = {for (final s in breakdown) s.name: s.amount};

      expect(byName['Al Meezan'], 500);
      expect(byName['Pak Qatar'], 300);
      expect(byName['Gold'], 150);
    });
  });
}
