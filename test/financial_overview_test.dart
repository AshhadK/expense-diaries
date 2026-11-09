import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> row(String name, int amount) => {
  'name': name,
  'amount': amount,
};

void main() {
  test('overview reconciles assets, obligations and net worth', () {
    final state = HomeState(
      tempBalance: 90000,
      aggregatedHeldAccountsList: [
        row('Bank Al Habib', 105000),
        row('Cash', -5000),
      ],
      accountsReceivable: [row('Bilal', 12000), row('Hamza', 3000)],
      accountsPayable: [row('Usman', -20000)],
      investmentBalance: 500000,
      aggregatedThirdPartyPeople: [
        {'name': 'Ali', 'balance': 10000, 'inInvestments': 4000},
        {'name': 'Sara', 'balance': 5000, 'inInvestments': 0},
      ],
    );

    final o = state.financialOverview;

    expect(o.bankAccounts, 100000);
    expect(o.personalCash, 90000);
    expect(o.receivable, 15000);
    expect(o.totalCashAndReceivables, 115000);
    expect(o.investments, 500000);
    expect(o.totalAssets, 615000);

    expect(o.entrustedTotal, 15000);
    expect(o.entrustedInvested, 4000);
    expect(o.entrustedInAccounts, 11000);
    expect(o.personalInvestments, 496000);
    expect(o.payable, 20000);
    expect(o.totalLiabilities, 35000);

    expect(o.netPersonalWorth, 580000);
  });

  test('entrusted money arriving in an account does not change net worth', () {
    final before = HomeState(
      aggregatedHeldAccountsList: [row('Cash', 50000)],
      investmentBalance: 200000,
    ).financialOverview;

    // Ali hands over 10,000: the cash is now in the account, but it is his.
    final after = HomeState(
      aggregatedHeldAccountsList: [row('Cash', 60000)],
      investmentBalance: 200000,
      aggregatedThirdPartyPeople: [
        {'name': 'Ali', 'balance': 10000, 'inInvestments': 0},
      ],
    ).financialOverview;

    expect(after.bankAccounts, before.bankAccounts + 10000);
    expect(after.totalAssets, before.totalAssets + 10000);
    expect(after.totalLiabilities, before.totalLiabilities + 10000);
    expect(after.netPersonalWorth, before.netPersonalWorth);
  });

  test('entrusted money moved into a fund does not change net worth', () {
    final inCash = HomeState(
      aggregatedHeldAccountsList: [row('Cash', 10000)],
      aggregatedThirdPartyPeople: [
        {'name': 'Ali', 'balance': 10000, 'inInvestments': 0},
      ],
    ).financialOverview;

    final inFund = HomeState(
      investmentBalance: 10000,
      aggregatedThirdPartyPeople: [
        {'name': 'Ali', 'balance': 10000, 'inInvestments': 10000},
      ],
    ).financialOverview;

    expect(inFund.personalInvestments, 0);
    expect(inFund.entrustedInAccounts, 0);
    expect(inFund.totalAssets, inCash.totalAssets);
    expect(inFund.netPersonalWorth, inCash.netPersonalWorth);
    expect(inFund.netPersonalWorth, 0);
  });

  test('an empty state owes nothing and is worth nothing', () {
    final o = HomeState().financialOverview;

    expect(o.bankAccounts, 0);
    expect(o.receivable, 0);
    expect(o.investments, 0);
    expect(o.totalAssets, 0);
    expect(o.entrustedTotal, 0);
    expect(o.payable, 0);
    expect(o.totalLiabilities, 0);
    expect(o.netPersonalWorth, 0);
  });

  test('a payable stored positive is still a liability', () {
    final o = HomeState(
      aggregatedHeldAccountsList: [row('Cash', 8000)],
      accountsPayable: [row('Usman', 8000)],
    ).financialOverview;

    expect(o.payable, 8000);
    expect(o.totalLiabilities, 8000);
    expect(o.netPersonalWorth, 0);
  });

  test('string amounts from restored data still total up', () {
    final o = HomeState(
      aggregatedHeldAccountsList: [
        {'name': 'Cash', 'amount': '2500'},
      ],
      accountsReceivable: [
        {'name': 'Bilal', 'amount': 1500.0},
      ],
      aggregatedThirdPartyPeople: [
        {'name': 'Ali', 'balance': '1000', 'inInvestments': '400'},
      ],
    ).financialOverview;

    expect(o.bankAccounts, 2500);
    expect(o.receivable, 1500);
    expect(o.entrustedTotal, 1000);
    expect(o.entrustedInvested, 400);
    expect(o.netPersonalWorth, 3000);
  });
}
