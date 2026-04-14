// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../auth/auth.dart';
import '../ui/screens/accounts_page.dart';
import '../ui/screens/cards_page.dart';
import '../ui/screens/expense_page.dart';
import '../ui/screens/investments_new.dart';
import '../ui/screens/savings_page.dart';
import '../ui/screens/profile_page.dart';
import '../ui/screens/statement_page.dart';
import '../ui/screens/search_page.dart';
import '../ui/screens/detailed_accounts_page.dart';
import '../../sync/firebase_auto_sync_service.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

part 'home_event.dart';
part 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc() : super(HomeState()) {
    on<StartAnimationCounter>(startAnimationCounter);
    on<ViewIsObscure>(viewObscure);
    on<OnPageLoadEvents>(onPageLoadEvents);

    // wallet_page_bloc
    on<OnChangedTransferSecondAccount>(onChangedTransferSecondAccount);
    on<OnChangedTransferFirstAccount>(onChangedTransferFirstAccount);
    // on<UpdateTransferAccountEvent>(updateTransferAccountEvent);
    on<AddMultipleAccountEvent>(addMultipleAccountEvent);
    on<OnExchangeAccounts>(onExchangeAccounts);
    on<OnChangedAccountName>(onChangedAccountName);
    on<AddAccountEvent>(addAccountEvent);
    // on<UpdateAccountEvent>(updateAccountEvent);
    on<RemoveAccountEvent>(removeAccountEvent);
    on<DeleteInvestmentAccount>(removeInvestmentEvent);
    on<ShowAccountsEvent>(showAccountsEvent);
    // on<UpdateAllAccountsEvent>(updateAllAccountsEvent);

    // expense_page_bloc
    on<OnChangedExpenseName>(onChangedExpenseName);
    on<AddExpenseEvent>(addExpenseEvent);
    on<UpdateExpenseEvent>(updateExpenseEvent);
    on<RemoveExpenseEvent>(removeExpenseEvent);

    // combined_list
    on<ShowCombinedList>(showCombinedList);

    // cards
    on<AddCardsEvent>(addCardsEvent);
    on<RemoveCardEvent>(removeCardEvent);
    on<ShowCardsList>(showCardsList);

    // savings
    on<AddSavingsAccounts>(addSavingsAccounts);
    on<RemoveSavingsAccount>(removeSavingsAccount);
    on<ShowSavingsAccounts>(showSavingsAccounts);
    on<CalculateSavingsBalance>(calculateSavingsBalance);

    // filtered list
    on<OnChangedFilterStartDate>(onChangedFilterStartDate);
    on<OnChangedFilterEndDate>(onChangedFilterEndDate);
    on<OnChangedFilterType>(onChangedFilterType);
    on<FilteredStatementsEvent>(onFilterStatements);
    on<CreatefilteredExpenseListEvent>(createfilteredExpenseListEvent);
    on<OnChangedFilterSelectedOption>(onChangedFilterSelectedOption);

    // data add
    on<AddListFromData>(addListFromData);

    // search page
    on<InitSearchPage>(_onInitSearchPage);
    on<SearchTransactions>(_onSearchTransactions);
    on<ChangeSearchCategory>(_onChangeSearchCategory);

    // logout
    on<Logout>(logout);

    // backup and restore
    on<OnBackupData>(onBackupData);
    on<OnRestoreData>(onRestoreData);
    on<OnRestoreImportedData>(onRestoreImportedData);
    on<OnChangeConnectivity>(onChangeConnectivity);
    on<OnChangedStatus>(onChangedStatus);
    on<OnExportExcelData>(onExportExcelData);

    // on<RunFunction>(runFunction);
    on<OnChangeExpenseType>(onChangeExpenseType);

    // optimization & pagination
    on<OptimizeStatementLoading>(_optimizeStatementLoading);
    on<OnChangePage>(_onChangePage);
    on<OnNextPage>(_onNextPage);
    on<OnPreviousPage>(_onPreviousPage);
    on<OnLoadStatementData>(_onLoadStatementData);
    on<OnChangeFilterOption>(_onChangeFilterOption);
    on<OnInitStatementPage>(onInitStatementPage);
    on<OnChangedFilterTypeFixed>(_onChangedFilterTypeFixed);

    // accounts payable & receivable
    on<AddPayableEvent>(addPayableEvent);
    on<AddReceivableEvent>(addReceivableEvent);
    on<ShowPayablesReceivablesEvent>(showPayablesReceivablesEvent);
    on<RemovePayableEvent>(removePayableEvent);
    on<RemoveReceivableEvent>(removeReceivableEvent);

    // third-party funds
    on<ShowThirdPartyFundsEvent>(showThirdPartyFundsEvent);
    on<AddThirdPartyFundEvent>(addThirdPartyFundEvent);
    on<ReturnThirdPartyFundEvent>(returnThirdPartyFundEvent);
    on<AddThirdPartyExpenseEvent>(addThirdPartyExpenseEvent);
    on<RemoveThirdPartyLedgerEntryEvent>(removeThirdPartyLedgerEntryEvent);
    on<RemoveThirdPartyPersonEvent>(removeThirdPartyPersonEvent);
  }

  String _string(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final s = value.toString();
    return s.isEmpty ? fallback : s;
  }

  int _int(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  String _mapString(
    Map<String, dynamic> map,
    String key, {
    String fallback = '',
  }) {
    return _string(map[key], fallback: fallback);
  }

  int _mapInt(Map<String, dynamic> map, String key, {int fallback = 0}) {
    return _int(map[key], fallback: fallback);
  }

  bool _isExternalIncomeTitle(String title) {
    return true;
  }

  bool _isInvestmentEntry(Map<String, dynamic> tx) {
    final category = _mapString(tx, 'category').toLowerCase();
    if (category == 'investment') return true;
    final name = _mapString(tx, 'name');
    return name == 'Al Meezan' || name == 'Pak Qatar';
  }

  int _calculateMonthlyExternalIncome(List<Map<String, dynamic>> accounts) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
    final DateFormat dateTimeFormat = DateFormat('dd-MMMM-yyyy hh:mm a');

    final Map<String, Set<String>> negativeByKey = {};
    final Set<String> deletedKeys = {};
    
    for (final tx in accounts) {
      final dateString = _mapString(tx, 'date');
      final timeString = _mapString(tx, 'time');
      if (dateString.isEmpty || timeString.isEmpty) continue;
      final accountName = _mapString(tx, 'name');
      final title = _mapString(tx, 'title');
      
      if (title == 'Deleted' && accountName.isNotEmpty) {
        final deletedAmount = _mapInt(tx, 'deleted_amount');
        if (deletedAmount > 0) {
          final key = '$dateString $timeString|$deletedAmount';
          deletedKeys.add('$accountName|$key');
        } else {
          final amount = _mapInt(tx, 'amount');
          if (amount < 0) {
            final absAmount = amount.abs();
            final key = '$dateString $timeString|$absAmount';
            deletedKeys.add('$accountName|$key');
          }
        }
        continue;
      }

      final amount = _mapInt(tx, 'amount');
      if (amount >= 0) continue;
      if (title == 'Deleted Adjustment') continue;
      
      final absAmount = amount.abs();
      final key = '$dateString $timeString|$absAmount';
      (negativeByKey[key] ??= <String>{}).add(accountName);
    }

    int sum = 0;
    for (final tx in accounts) {
      final amount = _mapInt(tx, 'amount');
      if (amount <= 0) continue;
      
      // Skip investments (Al Meezan and Pak Qatar)
      final name = _mapString(tx, 'name');
      if (name == 'Al Meezan' || name == 'Pak Qatar') continue;
      
      // Skip third party funds
      final txTitle = _mapString(tx, 'title');
      final txTitleLower = txTitle.toLowerCase();
      if (txTitleLower.contains('third party') || txTitleLower.contains('thirdparty') || txTitleLower.contains('3rd party')) continue;
      
      // Skip investment category
      final category = _mapString(tx, 'category').toLowerCase();
      if (category == 'investment' || category == 'third party' || category == 'thirdparty') continue;

      if (txTitle == 'Recovered') continue;

      final dateString = _mapString(tx, 'date');
      final timeString = _mapString(tx, 'time');
      if (dateString.isEmpty || timeString.isEmpty) continue;
      
      DateTime dt;
      try {
        dt = dateTimeFormat.parse('$dateString $timeString');
      } catch (_) {
        continue;
      }
      if (dt.isBefore(monthStart) || dt.isAfter(monthEnd)) continue;

      final key = '$dateString $timeString|$amount';
      final accountName = _mapString(tx, 'name');
      if (accountName.isNotEmpty && deletedKeys.contains('$accountName|$key')) {
        continue;
      }
      
      final negativeAccounts = negativeByKey[key];
      if (negativeAccounts != null && negativeAccounts.isNotEmpty) {
        final isInternalTransfer = negativeAccounts.any(
          (negAccount) => negAccount.isNotEmpty && negAccount != accountName,
        );
        if (isInternalTransfer) continue;
      }

      sum += amount;
    }

    return sum;
  }

  FutureOr<void> viewObscure(
    ViewIsObscure event,
    Emitter<HomeState> emit,
  ) async {
    if (state.isObscure) {
      bool isAuthenticated = await Auth().authenticateViaDeviceCredentials();
      if (isAuthenticated) {
        emit(state.copyWith(isObscure: event.isObscure));
        add(OnPageLoadEvents());
      }
    } else {
      emit(state.copyWith(isObscure: event.isObscure));
    }
  }

  Future<void> animateToValueDouble(
    double balance,
    String valueKey,
    Emitter<HomeState> emit,
  ) async {
    for (double i = 0.0; i <= balance; i += 0.01) {
      await Future.delayed(const Duration(milliseconds: 10));

      switch (valueKey) {
        case 'cashFlowEarnedValue':
          emit(state.copyWith(cashFlowEarnedValue: i));
          break;
        case 'cashFlowSpentValue':
          emit(state.copyWith(cashFlowSpentValue: i));
          break;
        case 'budgetValue':
          emit(state.copyWith(budgetValue: i));
          break;
        case 'debtOwedValue':
          emit(state.copyWith(debtOwedValue: i));
          break;
        case 'debtPaidValue':
          emit(state.copyWith(debtPaidValue: i));
          break;
      }
    }
  }

  Future<void> animateToValueInt(
    int balance,
    String valueKey,
    Emitter<HomeState> emit,
  ) async {
    int incrementValue = balance > 5000 ? 50 : 5;
    for (int i = 0; i <= balance; i += incrementValue) {
      await Future.delayed(const Duration(microseconds: 700));

      switch (valueKey) {
        case 'balance':
          emit(state.copyWith(balanceValue: i));
          break;
        case 'expense':
          emit(state.copyWith(expenseValue: i));
          break;
      }
    }
  }

  FutureOr<void> startAnimationCounter(
    StartAnimationCounter event,
    Emitter<HomeState> emit,
  ) async {
    int totalEarned = state.monthlyExternalIncome;
    
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
    final DateFormat dateTimeFormat = DateFormat('dd-MMMM-yyyy hh:mm a');
    
    int monthlyExpense = 0;
    for (final tx in state.myExpenses) {
      final dateString = _mapString(tx, 'date');
      final timeString = _mapString(tx, 'time');
      if (dateString.isEmpty || timeString.isEmpty) continue;
      
      DateTime dt;
      try {
        dt = dateTimeFormat.parse('$dateString $timeString');
      } catch (_) {
        continue;
      }
      if (dt.isBefore(monthStart) || dt.isAfter(monthEnd)) continue;
      
      monthlyExpense += _mapInt(tx, 'amount');
    }

    if (monthlyExpense != 0 || totalEarned != 0) {
      emit(state.copyWith(balanceValue: state.tempBalance, expenseValue: monthlyExpense));
      
      double earnedRatio = state.salary > 0 ? totalEarned / state.salary : 0;
      double spentRatio = totalEarned > 0 ? monthlyExpense / totalEarned : 0;
      
      await Future.wait([
        animateToValueInt(state.tempBalance, 'balance', emit),
        animateToValueInt(monthlyExpense, 'expense', emit),
        animateToValueDouble(earnedRatio, 'cashFlowEarnedValue', emit),
        animateToValueDouble(
          spentRatio,
          'cashFlowSpentValue',
          emit,
        ),
        animateToValueDouble(
          (state.salary - state.tempBalance) / state.salary,
          'budgetValue',
          emit,
        ),
        animateToValueDouble((417000 - 105000) / 417000, 'debtOwedValue', emit),
        animateToValueDouble(105000 / 417000, 'debtPaidValue', emit),
      ]);

      emit(
        state.copyWith(
          balanceValue: state.tempBalance,
          expenseValue: monthlyExpense,
          cashFlowEarnedValue: earnedRatio,
          cashFlowSpentValue: spentRatio,
        ),
      );
    } else {
      await Future.wait([
        animateToValueDouble(1, 'debtOwedValue', emit),
        animateToValueDouble(105000 / 417000, 'debtPaidValue', emit),
      ]);
    }
  }

  FutureOr<void> onChangedAccountName(
    OnChangedAccountName event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(selectedAccount: event.account));
  }

  FutureOr<void> onChangedTransferFirstAccount(
    OnChangedTransferFirstAccount event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(firstSelectedAccount: event.firstAccount));
  }

  FutureOr<void> onChangedTransferSecondAccount(
    OnChangedTransferSecondAccount event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(secondSelectedAccount: event.secondAccount));
  }

  FutureOr<void> onExchangeAccounts(
    OnExchangeAccounts event,
    Emitter<HomeState> emit,
  ) {
    emit(
      state.copyWith(
        firstSelectedAccount: event.secondAccount,
        secondSelectedAccount: event.firstAccount,
      ),
    );
  }

  FutureOr<void> storeList(List<Map<String, dynamic>> list, String key) async {
    final prefs = await SharedPreferences.getInstance();
    String encodedList = jsonEncode(list);
    await prefs.setString(key, encodedList);
    final uuid = state.uuid.trim();
    if (uuid.isNotEmpty) {
      unawaited(
        FirebaseAutoSyncService.instance.markDirty(uuid: uuid, key: key),
      );
    }
  }

  FutureOr<void> addAccountEvent(
    AddAccountEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
      ..add(event.account);

    await storeList(updatedAccounts, 'account_key${state.uuid}');
    emit(
      state.copyWith(
        myAccounts: updatedAccounts,
        firstSelectedAccount: state.allAccounts.isNotEmpty
            ? _string(state.allAccounts[0]['name'])
            : '',
      ),
    );
  }

  FutureOr<void> removeAccountEvent(
    RemoveAccountEvent event,
    Emitter<HomeState> emit,
  ) async {
    try {
      DateTime currentDateTime = DateTime.now();
      String date = DateFormat('dd-MMMM-yyyy').format(currentDateTime);
      String time = DateFormat('hh:mm a').format(currentDateTime);
      final Map<String, dynamic> removeAccount = event.account;
      final int amount = -_mapInt(removeAccount, 'amount');
      final String name = _mapString(removeAccount, 'name');
      final String logo = _mapString(removeAccount, 'logo');
      final updatedAllAccounts = List<Map<String, dynamic>>.from(
        state.allAccounts,
      )..add({"name": name, "logo": logo});
      add(
        AddAccountEvent(
          account: {
            "name": name,
            "logo": logo,
            "amount": amount,
            "date": date,
            "time": time,
          },
        ),
      );
      emit(state.copyWith(allAccounts: updatedAllAccounts));
      // add(UpdateAllAccountsEvent());
    } catch (e, st) {
      debugPrint('$e\n$st');
    }
  }

  List<Map<String, dynamic>> filterAccounts(
    List<Map<String, dynamic>> allAccounts,
    List<Map<String, dynamic>> myAccounts,
  ) {
    // Create a set of unique identifiers from myAccounts for quick lookup
    final myAccountNames = myAccounts.map((account) => account['name']).toSet();

    // Filter allAccounts to only include items not present in myAccounts
    final filteredAccounts = allAccounts.where((account) {
      return !myAccountNames.contains(account['name']);
    }).toList();

    return filteredAccounts;
  }

  Future<Map<String, List<Map<String, dynamic>>>> aggregateAccountList(
    List<Map<String, dynamic>> list,
  ) async {
    // Create a map to store aggregated data
    final Map<String, Map<String, dynamic>> aggregatedData = {};
    // Create lists to store items based on the aggregated amount
    List<Map<String, dynamic>> firstList = [];
    List<Map<String, dynamic>> secondList = [];

    // Iterate through the list
    for (var item in list) {
      final String name = _mapString(item, 'name');
      if (name.isEmpty) continue;
      final int amount = _mapInt(item, 'amount');

      // Aggregate amounts by name
      if (aggregatedData.containsKey(name)) {
        aggregatedData[name]!['amount'] += amount;
      } else {
        aggregatedData[name] = {
          'name': name,
          'title': _mapString(item, 'title'),
          'amount': amount,
          'logo': _mapString(item, 'logo'),
        };
      }
    }

    // Separate items into firstList and secondList based on the aggregated amount
    for (var aggregatedItem in aggregatedData.values) {
      if (aggregatedItem['amount'] == 0) {
        secondList.add(aggregatedItem);
      } else {
        firstList.add(aggregatedItem);
      }
    }

    // Return both lists in a map
    return {'firstList': firstList, 'secondList': secondList};
  }

  Future<List<Map<String, dynamic>>> aggregateList(
    List<Map<String, dynamic>> list,
  ) async {
    final Map<String, Map<String, dynamic>> aggregatedData = {};

    for (var item in list) {
      final String name = _mapString(item, 'name');
      if (name.isEmpty) continue;
      final int amount = _mapInt(item, 'amount');

      if (aggregatedData.containsKey(name)) {
        aggregatedData[name]!['amount'] += amount;
      } else {
        aggregatedData[name] = {
          'name': name,
          'title': _mapString(item, 'title'),
          'amount': amount,
          'logo': _mapString(item, 'logo'),
        };
      }
    }

    final List<Map<String, dynamic>> aggregatedList = aggregatedData.values
        .toList();
    return aggregatedList;
  }

  FutureOr<void> showAccountsEvent(
    ShowAccountsEvent event,
    Emitter<HomeState> emit,
  ) async {
    int balance = 0;

    List<Map<String, dynamic>> list = await retrieveList(
      'account_key${state.uuid}',
    );

    List<Map<String, dynamic>> expenseList = await retrieveList(
      'expense_key${state.uuid}',
    );

    if (list.isEmpty) {
      emit(
        state.copyWith(
          selectedAccount: state.allAccounts[0]['name'],
          myExpenses: [],
          selectedExpense: state.allExpenses[0]['name'],
          filteredExpenseList: [],
          myAccounts: [],
          aggregatedAccountsList: [],
          tempBalance: 0,
          salary: 0,
          aggregatedInvestmentList: [],
          investmentAccountList: [],
          investmentBalance: 0,
          tempExpenseBalance: 0,
          filterBalance: 0,
        ),
      );
      return;
    }

    if (expenseList.isEmpty) {
      expenseList = []; // Ensure expenseList is initialized
    }

    // expenseList.removeWhere((expense) => expense['name'] == 'Allied Bank');

    // list = removeDuplicates(list);
    // await storeList(list, 'account_key${state.uuid}');
    // expenseList = removeDuplicates(expenseList);
    // await storeList(list, 'account_key${state.uuid}');

    String date = '';
    String endDate = '';
    for (var account in list) {
      if (_mapString(account, 'title') == 'Salary Cr') {
        final salaryDate = _mapString(account, 'date');
        if (salaryDate.isEmpty) continue;
        DateTime accountDate;
        try {
          accountDate = DateFormat('dd-MMMM-yyyy').parse(salaryDate);
        } catch (_) {
          continue;
        }

        String accountDay = DateFormat('dd').format(accountDate);
        String accountMonth = DateFormat('MMMM').format(accountDate);
        String accountYear = DateFormat('yyyy').format(accountDate);

        // Increment the month by 1
        DateTime nextMonthDate = DateTime(
          accountDate.year,
          accountDate.month + 1,
          1,
        );
        String nextMonth = DateFormat('MMMM').format(nextMonthDate);

        // Calculate endDate as the day before the next salary day
        date = "$accountDay-$accountMonth-$accountYear";
        endDate =
            "0${(int.parse(accountDay) - 1)}-$nextMonth-${accountDate.year}";
      }
    }

    List<Map<String, dynamic>> filteredExpenses = expenseList.where((expense) {
      // Assuming the date is stored as a String in the format 'dd-MMMM-yyyy'
      final dateString = _mapString(expense, 'date');
      if (dateString.isEmpty) return false;

      // Parse the date string to a DateTime object
      DateTime expenseDate;
      try {
        expenseDate = DateFormat('dd-MMMM-yyyy').parse(dateString);
      } catch (_) {
        return false;
      }

      // Define the start and end date for the filtering range
      DateTime startDate = DateTime(2024, 8, 9); // 10-August-2024
      DateTime endDate = DateTime(2024, 9, 8); // 9-September-2024

      return expenseDate.isAfter(startDate.subtract(const Duration(days: 1))) &&
          expenseDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();

    final DateFormat dateFormat = DateFormat('dd-MMMM-yyyy');

    final List<Map<String, dynamic>> myInvestments = list
        .where(_isInvestmentEntry)
        .toList();
    final investmentNames = myInvestments
        .map((tx) => _mapString(tx, 'name'))
        .where((name) => name.isNotEmpty)
        .toSet();

    final List<Map<String, dynamic>> myAllAccounts = list.where((account) {
      final name = _mapString(account, 'name');
      return !investmentNames.contains(name);
    }).toList();

    myAllAccounts.sort((a, b) {
      final dateAString = _mapString(a, 'date');
      final dateBString = _mapString(b, 'date');
      final dateA = dateAString.isEmpty
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : dateFormat.parse(dateAString);
      final dateB = dateBString.isEmpty
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : dateFormat.parse(dateBString);
      return dateA.compareTo(dateB);
    });

    myInvestments.sort((a, b) {
      final dateAString = _mapString(a, 'date');
      final dateBString = _mapString(b, 'date');
      final dateA = dateAString.isEmpty
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : dateFormat.parse(dateAString);
      final dateB = dateBString.isEmpty
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : dateFormat.parse(dateBString);
      return dateA.compareTo(dateB);
    });
    int loanBalance;
    loanBalance = await calculateTotalAmount(
      expenseList.where((expense) {
        return expense['name'] == 'Loan';
      }).toList(),
    );

    loanBalance = state.debtPaid + loanBalance;

    int profitBalance = await calculateTotalAmount(
      myInvestments.where((account) {
        return account['title'] == 'Profit';
      }).toList(),
    );
    int salary = await calculateSalary(myAllAccounts);
    int investmentBalance = await calculateTotalAmount(myInvestments);
    int expenseValue = await calculateTotalAmount(filteredExpenses);
    var aggregatedResults = await aggregateAccountList(myAllAccounts);

    // Assign the lists from the result
    List<Map<String, dynamic>> aggregatedAccounts =
        aggregatedResults['firstList']!;

    List<Map<String, dynamic>> aggregatedExpenses = await aggregateList(
      expenseList,
    );
    List<Map<String, dynamic>> aggregatedInvestments = await aggregateList(
      myInvestments,
    );
    List<Map<String, dynamic>> filteredAccounts = filterAccounts(
      state.allAccounts,
      list,
    );
    List<Map<String, dynamic>> sortedAccounts = sortListByName(
      filteredAccounts,
    );
    final updatedAccounts = List<Map<String, dynamic>>.from(sortedAccounts)
      ..addAll(aggregatedResults['secondList']!);
    balance = await calculateTotalAmount(myAllAccounts);
    List<Map<String, dynamic>> sortedAllExpenseList = sortListByName(
      state.allExpenses,
    );
    List<Map<String, dynamic>> sortedMyExpenseList = sortListByName(
      expenseList,
    );
    emit(
      state.copyWith(
        allAccounts: updatedAccounts,
        selectedAccount: updatedAccounts[0]['name'],
        myExpenses: sortedMyExpenseList,
        selectedExpense: sortedAllExpenseList[0]["name"],
        filteredExpenseList: aggregatedExpenses,
        myAccounts: list,
        aggregatedAccountsList: aggregatedAccounts,
        tempBalance: balance,
        salary: salary,
        aggregatedInvestmentList: aggregatedInvestments,
        investmentAccountList: myInvestments,
        investmentBalance: investmentBalance,
        tempExpenseBalance: expenseValue,
        filterBalance: expenseValue,
        startDate: date,
        endDate: endDate,
        profit: profitBalance,
        debtPaid: loanBalance,
      ),
    );

    add(ShowCombinedList());
    add(ShowSavingsAccounts());
    add(StartAnimationCounter());
  }

  List<Map<String, dynamic>> removeDuplicates(List<Map<String, dynamic>> list) {
    Set<String> seen = {};
    List<Map<String, dynamic>> uniqueList = [];

    for (var item in list) {
      String key = item.toString();
      if (!seen.contains(key)) {
        seen.add(key);
        uniqueList.add(item);
      }
    }

    return uniqueList;
  }

  Future<List<Map<String, dynamic>>> retrieveList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    String? encodedList = prefs.getString(key);
    try {
      if (encodedList != null) {
        List<dynamic> decodedList = jsonDecode(encodedList);
        return decodedList.cast<Map<String, dynamic>>();
      }
    } catch (e, st) {
      debugPrint('$e\n$st');
    }
    return [];
  }

  FutureOr<void> onPageLoadEvents(
    OnPageLoadEvents event,
    Emitter<HomeState> emit,
  ) async {
    add(OnChangeConnectivity());
    try {
      final prefs = await SharedPreferences.getInstance();
      String? uid = prefs.getString('token');

      final List<Map<String, dynamic>> userList = await retrieveList(
        "key-user-credentials",
      );

      var user = userList.firstWhere(
        (user) => user['token'] == uid,
        orElse: () => {},
      );

      final fullName = _mapString(user, 'fullName');
      final email = _mapString(user, 'email');
      final fallbackFullName = prefs.getString('current_fullName') ?? '';
      final fallbackEmail = prefs.getString('current_email') ?? '';
      final resolvedFullName = fullName.isEmpty ? fallbackFullName : fullName;
      final resolvedEmail = email.isEmpty ? fallbackEmail : email;
      final firstName = resolvedFullName.trim().isEmpty
          ? ''
          : resolvedFullName.trim().split(' ').first;

      final token = uid ?? '';
      emit(
        state.copyWith(
          uuid: token,
          fullName: resolvedFullName,
          firstName: firstName,
          email: resolvedEmail,
          filterSelectedOption: state.filterOptionsList[0],
          filteredStatementList: state.statementList,
        ),
      );

      if (token.isNotEmpty) {
        unawaited(_startBackgroundRestore(token));
      }

      // add(UpdateAllAccountsEvent());
      add(ShowAccountsEvent());
      add(ShowPayablesReceivablesEvent());
      add(ShowCardsList());
      add(ShowThirdPartyFundsEvent());
    } catch (e, st) {
      debugPrint('$e\n$st');
    }
  }

  Future<void> _startBackgroundRestore(String token) async {
    try {
      await FirebaseAutoSyncService.instance.restoreIfNeeded(uuid: token);
    } catch (_) {}
  }

  List<Map<String, dynamic>> sortListByName(List<Map<String, dynamic>> list) {
    return List<Map<String, dynamic>>.from(list)
      ..sort((a, b) => _mapString(a, 'name').compareTo(_mapString(b, 'name')));
  }

  FutureOr<void> addMultipleAccountEvent(
    AddMultipleAccountEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
      ..add(event.firstAccount)
      ..add(event.secondAccount);

    await storeList(updatedAccounts, 'account_key${state.uuid}');
    emit(state.copyWith(myAccounts: updatedAccounts));
  }

  // expense_methods

  FutureOr<void> onChangedExpenseName(
    OnChangedExpenseName event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(selectedExpense: event.expense));
  }

  Future<void> addExpenseEvent(
    AddExpenseEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedExpenses = List<Map<String, dynamic>>.from(state.myExpenses)
      ..add(event.expense);

    await storeList(updatedExpenses, 'expense_key${state.uuid}');
    emit(state.copyWith(myExpenses: updatedExpenses));
  }

  FutureOr<void> updateExpenseEvent(
    UpdateExpenseEvent event,
    Emitter<HomeState> emit,
  ) {
    state.myExpenses.removeWhere(
      (expense) => expense["name"] == event.expense["name"],
    );
    add(AddExpenseEvent(expense: event.expense));
  }

  FutureOr<void> showCombinedList(
    ShowCombinedList event,
    Emitter<HomeState> emit,
  ) {
    List<Map<String, dynamic>> combinedList = [];

    for (var account in state.myAccounts) {
      combinedList.add({...account, 'type': 'account'});
    }
    for (var expense in state.myExpenses) {
      combinedList.add({...expense, 'type': 'expense'});
    }

    combinedList.sort((a, b) {
      DateTime safeParse(String date, String time) {
        try {
          return DateFormat('dd-MMMM-yyyy hh:mm a').parse('$date $time');
        } catch (e) {
          // fallback to a very old date so it sorts last
          return DateTime(1970);
        }
      }

      if (a['date'] == null || a['time'] == null) return 1;
      if (b['date'] == null || b['time'] == null) return -1;

      DateTime dateTimeA = safeParse(a['date'], a['time']);
      DateTime dateTimeB = safeParse(b['date'], b['time']);

      int dateComparison = dateTimeB.compareTo(dateTimeA);

      if (dateComparison == 0) {
        try {
          dateTimeA = DateFormat('hh:mm a').parse(a['time']);
          dateTimeB = DateFormat('hh:mm a').parse(b['time']);
          return dateTimeA.compareTo(dateTimeB);
        } catch (e) {
          return 0;
        }
      }

      return dateComparison;
    });
    final monthlyExternalIncome = _calculateMonthlyExternalIncome(
      state.myAccounts,
    );
    emit(
      state.copyWith(
        statementList: combinedList,
        filteredStatementList: combinedList,
        monthlyExternalIncome: monthlyExternalIncome,
      ),
    );
  }

  FutureOr<void> removeExpenseEvent(
    RemoveExpenseEvent event,
    Emitter<HomeState> emit,
  ) async {
    try {
      // Get current date and time formatted as needed
      DateTime currentDateTime = DateTime.now();
      String date = DateFormat('dd-MMMM-yyyy').format(currentDateTime);
      String time = DateFormat('hh:mm a').format(currentDateTime);
      List<Map<String, dynamic>> updatedExpenses = List.from(state.myExpenses);

      // Remove the account based on relevant properties
      updatedExpenses.removeWhere(
        (expense) =>
            expense['title'] == event.expense['title'] &&
            expense['amount'] == event.expense['amount'] &&
            expense['date'] == event.expense['date'] &&
            expense['time'] ==
                event.expense['time'], // Add other properties if necessary
      );

      // Update the store
      await storeList(updatedExpenses, 'expense_key${state.uuid}');

      // // Remove the expense from the expenses list
      // updatedMyExpenses.removeWhere((expense) =>
      //     expense['name'] == removeExpense['name'] &&
      //     expense['title'] == removeExpense['title'] &&
      //     expense['amount'] == removeExpense['amount'] &&
      //     expense['date'] == removeExpense['date'] &&
      //     expense['time'] == removeExpense['time']);

      // // Get the amount to be added back to the account
      final int creditAmount = event.expense['amount'];
      final String accountName = event.expense['account'] ?? 'Cash';
      var account = state.myAccounts.firstWhere(
        (element) => element['name'] == accountName,
        orElse: () => state.allAccounts.firstWhere(
          (element) => element['name'] == accountName,
        ),
      );
      // Make sure all necessary variables are defined in the same scope
      final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
        ..add({
          "name":
              event.expense['account'] ??
              'Cash', // Ensure accountName is defined
          "title": 'Recovered',
          "logo":
              account['logo'] ??
              "assets/images/banks/cash.png", // Ensure account has a 'logo' key
          "amount": creditAmount, // Ensure creditAmount is defined
          "balance": account['amount'] != 0
              ? account['amount'] + creditAmount
              : creditAmount,
          "date": date, // Ensure date is defined
          "time": time, // Ensure time is defined
        });

      await storeList(updatedAccounts, 'account_key${state.uuid}');
      // await storeList(updatedMyExpenses, "expense_key${state.uuid}");

      // Update the state with the new expense list
      emit(
        state.copyWith(
          myExpenses: updatedExpenses,
          myAccounts: updatedAccounts,
        ),
      );

      // Store the updated expenses list
    } catch (e) {
      // Improved error message
      print("Error removing expense: ${e.toString()}");
    }
  }

  //cardsList
  Future<FutureOr<void>> addCardsEvent(
    AddCardsEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedCards = List<Map<String, dynamic>>.from(state.cardsList)
      ..add(event.card);

    await storeList(updatedCards, 'cards_key_${state.uuid}');
    emit(state.copyWith(cardsList: updatedCards));
  }

  Future<void> removeCardEvent(
    RemoveCardEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final card = event.card;
    final updatedCards = List<Map<String, dynamic>>.from(state.cardsList)
      ..removeWhere(
        (c) =>
            _mapString(c, 'bank') == _mapString(card, 'bank') &&
            _mapString(c, 'type') == _mapString(card, 'type') &&
            _mapString(c, 'cardNumber') == _mapString(card, 'cardNumber') &&
            _mapString(c, 'validFrom') == _mapString(card, 'validFrom') &&
            _mapString(c, 'validTill') == _mapString(card, 'validTill'),
      );
    await storeList(updatedCards, 'cards_key_${state.uuid}');
    emit(state.copyWith(cardsList: updatedCards));
  }

  Future<FutureOr<void>> showCardsList(
    ShowCardsList event,
    Emitter<HomeState> emit,
  ) async {
    List<Map<String, dynamic>>? list = await retrieveList(
      'cards_key_${state.uuid}',
    );
    emit(state.copyWith(cardsList: list));
  }

  //savings

  Future<FutureOr<void>> addSavingsAccounts(
    AddSavingsAccounts event,
    Emitter<HomeState> emit,
  ) async {
    final updatedSavingAccounts = List<Map<String, dynamic>>.from(
      state.savingsList,
    )..add(event.account);
    removeDuplicates(updatedSavingAccounts);

    await storeList(updatedSavingAccounts, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: updatedSavingAccounts));
  }

  Future<void> removeSavingsAccount(
    RemoveSavingsAccount event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    
    final accountName = _mapString(event.account, 'name');
    if (accountName == 'Al Meezan' || accountName == 'Pak Qatar') {
      return;
    }

    final updatedSavings = List<Map<String, dynamic>>.from(state.savingsList);
    final int index = updatedSavings.indexWhere(
      (item) =>
          _mapString(item, 'name') == _mapString(event.account, 'name') &&
          _mapInt(item, 'amount') == _mapInt(event.account, 'amount') &&
          _mapString(item, 'logo') == _mapString(event.account, 'logo'),
    );

    if (index == -1) return;

    updatedSavings.removeAt(index);
    await storeList(updatedSavings, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: updatedSavings));
    add(CalculateSavingsBalance());
  }

  Future<void> showSavingsAccounts(
    ShowSavingsAccounts event,
    Emitter<HomeState> emit,
  ) async {
    List<Map<String, dynamic>> list = await retrieveList(
      'savings_key_${state.uuid}',
    );
    final DateTime currentDateTime = DateTime.now();
    final String date = DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    final String time = DateFormat('hh:mm a').format(currentDateTime);

    for (final aggregatedItem in state.aggregatedInvestmentList) {
      final name = aggregatedItem['name']?.toString() ?? '';
      if (name.isEmpty) continue;

      final index = list.indexWhere((item) => item['name'] == name);
      if (index != -1) {
        list[index]['amount'] = aggregatedItem['amount'];
        list[index]['logo'] = aggregatedItem['logo'];
        list[index]['date'] = date;
        list[index]['time'] = time;
      } else {
        list.add({
          'name': name,
          'amount': aggregatedItem['amount'],
          'logo': aggregatedItem['logo'],
          'date': date,
          'time': time,
        });
      }
    }

    list = removeDuplicates(list);
    await storeList(list, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: list));
    add(CalculateSavingsBalance());
  }

  FutureOr<void> calculateSavingsBalance(
    CalculateSavingsBalance event,
    Emitter<HomeState> emit,
  ) {
    int balance = 0;

    // Correct iteration to accumulate the balance
    for (int i = 0; i < state.savingsList.length; i++) {
      final account = state.savingsList[i];
      final int amount = account['amount'];

      if (amount != 0) {
        balance += amount;
      }
    }
    emit(state.copyWith(savingsBalance: balance));
    // add(StartAnimationIndicators());
    add(StartAnimationCounter());
  }

  // filtered list
  final DateFormat dateFormat = DateFormat('dd-MMMM-yyyy');
  final DateFormat dateWithoutYear = DateFormat('dd-MMMM');

  FutureOr<void> onChangedFilterSelectedOption(
    OnChangedFilterSelectedOption event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(filterSelectedOption: event.filterOption));
  }

  FutureOr<void> createfilteredExpenseListEvent(
    CreatefilteredExpenseListEvent event,
    Emitter<HomeState> emit,
  ) async {
    DateTime now = DateTime.now();
    int thisYear = now.year;

    String formattedDate = dateFormat.format(now);
    String formattedDateWithoutYear = dateWithoutYear.format(now);
    final String filterOption = state.filterSelectedOption;
    List<Map<String, dynamic>> filteredList = [];
    List<Map<String, dynamic>> allList = [];

    // DateTime startDate = dateFormat.parse(state.startDate);
    // DateTime endDate = dateFormat.parse(state.endDate);

    int totalAmount = 0;
    String expenseDates = '';
    switch (filterOption) {
      case "all":
        allList = event.list;
        break;
      case "daily":
        allList = event.list.where((item) {
          return item['date'] == formattedDate;
        }).toList();
        expenseDates = formattedDateWithoutYear;
        break;
      case "monthly":
        DateTime today = DateTime.now();
        DateTime startDate = DateTime(today.year, today.month, 1);
        DateTime endDate = DateTime(today.year, today.month + 1, 0);

        allList = event.list.where((item) {
          final dateString = _mapString(item, 'date');
          if (dateString.isEmpty) return false;
          DateTime date;
          try {
            date = dateFormat.parse(dateString);
          } catch (_) {
            return false;
          }
          return (date.isAfter(startDate) ||
                  date.isAtSameMomentAs(startDate)) &&
              (date.isBefore(endDate) || date.isAtSameMomentAs(endDate));
        }).toList();

        expenseDates =
            "${dateWithoutYear.format(startDate)}   -   ${dateWithoutYear.format(endDate)}";
        break;

      case "annualy":
        allList = event.list.where((item) {
          final dateString = _mapString(item, 'date');
          if (dateString.isEmpty) return false;
          DateTime date;
          try {
            date = dateFormat.parse(dateString);
          } catch (_) {
            return false;
          }
          return date.year == thisYear;
        }).toList();
        expenseDates = "01-January   -   31-December";
      default:
        allList = event.list;
        break;
    }

    filteredList = await aggregateList(allList);
    totalAmount = await calculateTotalAmount(filteredList);

    emit(
      state.copyWith(
        filteredStatementList: allList,
        filteredStatementListByType: allList,
        filteredExpenseList: filteredList,
        expenseDates: expenseDates,
        filterBalance: totalAmount,
      ),
    );
  }

  void onFilterStatements(
    FilteredStatementsEvent event,
    Emitter<HomeState> emit,
  ) {
    DateTime startDate;
    DateTime endDate;
    try {
      startDate = dateFormat.parse(state.startDate);
      endDate = dateFormat.parse(state.endDate);
    } catch (_) {
      emit(
        state.copyWith(
          filteredStatementList: [],
          filteredStatementListByType: [],
        ),
      );
      return;
    }

    List<Map<String, dynamic>> filteredList = state.statementList.where((
      statement,
    ) {
      final dateString = _mapString(statement, 'date');
      if (dateString.isEmpty) return false;
      DateTime statementDate;
      try {
        statementDate = dateFormat.parse(dateString);
      } catch (_) {
        return false;
      }

      return (statementDate.isAfter(startDate) ||
              statementDate.isAtSameMomentAs(startDate)) &&
          (statementDate.isBefore(endDate) ||
              statementDate.isAtSameMomentAs(endDate));
    }).toList();

    emit(
      state.copyWith(
        filteredStatementList: filteredList,
        filteredStatementListByType: filteredList,
      ),
    );
  }

  FutureOr<void> onChangedFilterStartDate(
    OnChangedFilterStartDate event,
    Emitter<HomeState> emit,
  ) {
    // Define the date format

    emit(state.copyWith(startDate: event.startDate));
  }

  FutureOr<void> onChangedFilterEndDate(
    OnChangedFilterEndDate event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(endDate: event.endDate));
    add(FilteredStatementsEvent());
  }

  FutureOr<void> onChangedFilterType(
    OnChangedFilterType event,
    Emitter<HomeState> emit,
  ) {
    List<Map<String, dynamic>> list;

    switch (event.type) {
      case ("Credits Only"):
        list = state.filteredStatementListByType
            .where((item) => item["amount"] > 0 && item["type"] == 'account')
            .toList();
        break;
      case ("Debits Only"):
        list = state.filteredStatementListByType
            .where((item) => item["type"] == 'expense')
            .toList();
        break;
      case ("All Transactions"):
        list = state.filteredStatementListByType;
        break;
      default:
        list = state.filteredStatementListByType;
        break;
    }

    emit(state.copyWith(type: event.type, filteredStatementList: list));
  }

  Future<FutureOr<void>> addListFromData(
    AddListFromData event,
    Emitter<HomeState> emit,
  ) async {
    // final updatedExpenses = List<Map<String, dynamic>>.from(state.myExpenses)
    //   ..addAll(additionalExpenses);

    // await storeList(updatedExpenses, 'account_key${state.uuid}');
    // SharedPreferences prefs = await SharedPreferences.getInstance();
    // if (prefs.containsKey('account_key${state.uuid}')) {
    //   // Remove the existing data
    //   await prefs.remove('account_key${state.uuid}');
    // }
    // if (prefs.containsKey('expense_key${state.uuid}')) {
    //   // Remove the existing data
    //   await prefs.remove('expense_key${state.uuid}');
    // }

    // await storeList(accountsListAlMeezan, 'account_key${state.uuid}');
    // await storeList(updatedExpenses, 'expense_key${state.uuid}');
  }

  Future<int> calculateTotalAmount(List<Map<String, dynamic>> list) async {
    int balance = 0;

    // Correct iteration to accumulate the balance
    for (int i = 0; i < list.length; i++) {
      final account = list[i];
      final int amount = _mapInt(account, 'amount');

      if (amount != 0) {
        balance += amount;
      }
    }
    return balance;
  }

  Future<int> calculateSalary(List<Map<String, dynamic>> list) async {
    int salary = 0;
    String currentMonth = DateFormat('MMMM').format(DateTime.now());
    String currentYear = DateFormat('yyyy').format(DateTime.now());

    for (var account in list) {
      if (_mapString(account, 'title') == 'Salary Cr') {
        final dateString = _mapString(account, 'date');
        if (dateString.isEmpty) continue;
        DateTime parsedDate;
        try {
          parsedDate = DateFormat('dd-MMMM-yyyy').parse(dateString);
        } catch (_) {
          continue;
        }
        String accountMonth = DateFormat('MMMM').format(parsedDate);
        String accountYear = DateFormat('yyyy').format(parsedDate);

        if (accountMonth == currentMonth && accountYear == currentYear) {
          salary = _mapInt(account, 'amount');
          break;
        }
      }
    }
    return salary;
  }

  Future<bool> connectionStatus() async {
    final List<ConnectivityResult> connectivityResult = await (Connectivity()
        .checkConnectivity());

    if (connectivityResult.contains(ConnectivityResult.mobile)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.wifi)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.ethernet)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.vpn)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.bluetooth)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.other)) {
      return true;
    } else if (connectivityResult.contains(ConnectivityResult.none)) {
      return false;
    } else {
      return false;
    }
  }

  Future<void> deleteCollection(String collectionPath) async {
    FirebaseFirestore firestore = FirebaseFirestore.instance;
    var collection = firestore.collection(collectionPath);
    var snapshots = await collection.get();

    for (var doc in snapshots.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> onBackupData(OnBackupData event, Emitter<HomeState> emit) async {
    if (state.isConnected) {
      try {
        FirebaseFirestore firestore = FirebaseFirestore.instance;
        emit(state.copyWith(status: 'loading', message: 'Backing Data .... '));

        // Retrieve lists from local storage or another source
        List<Map<String, dynamic>> accountsList = await retrieveList(
          'account_key${state.uuid}',
        );
        List<Map<String, dynamic>> expenseList = await retrieveList(
          'expense_key${state.uuid}',
        );
        List<Map<String, dynamic>> savingsList = await retrieveList(
          'savings_key_${state.uuid}',
        );
        List<Map<String, dynamic>> cardsList = await retrieveList(
          'cards_key_${state.uuid}',
        );
        List<Map<String, dynamic>> thirdPartyLedger = await retrieveList(
          'third_party_ledger_key_${state.uuid}',
        );

        if (accountsList.isEmpty &&
            expenseList.isEmpty &&
            savingsList.isEmpty &&
            cardsList.isEmpty &&
            thirdPartyLedger.isEmpty) {
          emit(
            state.copyWith(status: 'error', message: 'Nothing to Backup .... '),
          );
          return;
        }

        // Wait for collection deletion to complete before adding new documents
        if (accountsList.isNotEmpty) {
          await deleteCollection('backup_account_key_${state.uuid}');
          for (var account in accountsList) {
            await firestore
                .collection('backup_account_key_${state.uuid}')
                .add(account);
          }
        }

        if (expenseList.isNotEmpty) {
          await deleteCollection('backup_expenses_key_${state.uuid}');
          for (var expense in expenseList) {
            await firestore
                .collection('backup_expenses_key_${state.uuid}')
                .add(expense);
          }
        }

        if (savingsList.isNotEmpty) {
          await deleteCollection('backup_savings_key_${state.uuid}');
          for (var saving in savingsList) {
            await firestore
                .collection('backup_savings_key_${state.uuid}')
                .add(saving);
          }
        }

        if (cardsList.isNotEmpty) {
          await deleteCollection('backup_cards_key_${state.uuid}');
          for (var card in cardsList) {
            await firestore
                .collection('backup_cards_key_${state.uuid}')
                .add(card);
          }
        }

        if (thirdPartyLedger.isNotEmpty) {
          await deleteCollection('backup_third_party_ledger_key_${state.uuid}');
          for (var entry in thirdPartyLedger) {
            await firestore
                .collection('backup_third_party_ledger_key_${state.uuid}')
                .add(entry);
          }
        }

        emit(
          state.copyWith(
            status: 'success',
            message: 'Data backed up successfully',
          ),
        );
      } catch (e) {
        emit(
          state.copyWith(status: 'error', message: 'Error backing up data: $e'),
        );
      }
    } else {
      emit(state.copyWith(status: 'error', message: 'Connect to internet'));
    }
  }

  Future<String> checkCollections() async {
    try {
      FirebaseFirestore firestore = FirebaseFirestore.instance;
      // Fetch snapshots for each collection
      String accountsCollection = 'backup_account_key_${state.uuid}';
      String expensesCollection = 'backup_expenses_key_${state.uuid}';
      String savingsCollection = 'backup_savings_key_${state.uuid}';
      String cardsCollection = 'backup_cards_key_${state.uuid}';
      String thirdPartyCollection =
          'backup_third_party_ledger_key_${state.uuid}';

      QuerySnapshot accountsSnapshot = await firestore
          .collection(accountsCollection)
          .get();
      QuerySnapshot expensesSnapshot = await firestore
          .collection(expensesCollection)
          .get();
      QuerySnapshot savingsSnapshot = await firestore
          .collection(savingsCollection)
          .get();
      QuerySnapshot cardsSnapshot = await firestore
          .collection(cardsCollection)
          .get();
      QuerySnapshot thirdPartySnapshot = await firestore
          .collection(thirdPartyCollection)
          .get();

      if (accountsSnapshot.docs.isEmpty &&
          expensesSnapshot.docs.isEmpty &&
          savingsSnapshot.docs.isEmpty &&
          cardsSnapshot.docs.isEmpty &&
          thirdPartySnapshot.docs.isEmpty) {
        return 'No Data Found';
      } else {
        return '';
      }
    } catch (e) {
      return 'An error occurred: $e';
    }
  }

  Future<void> onRestoreData(
    OnRestoreData event,
    Emitter<HomeState> emit,
  ) async {
    try {
      emit(state.copyWith(status: 'loading', message: 'Restoring Data .... '));

      // Check collections
      String collectionCheckResult = await checkCollections();

      if (collectionCheckResult.isNotEmpty) {
        emit(state.copyWith(status: 'error', message: collectionCheckResult));
        return;
      }

      // Proceed with restoring data
      FirebaseFirestore firestore = FirebaseFirestore.instance;

      String accountsCollection = 'backup_account_key_${state.uuid}';
      String expensesCollection = 'backup_expenses_key_${state.uuid}';
      String savingsCollection = 'backup_savings_key_${state.uuid}';
      String cardsCollection = 'backup_cards_key_${state.uuid}';
      String thirdPartyCollection =
          'backup_third_party_ledger_key_${state.uuid}';

      QuerySnapshot accountsSnapshot = await firestore
          .collection(accountsCollection)
          .get();
      QuerySnapshot expensesSnapshot = await firestore
          .collection(expensesCollection)
          .get();
      QuerySnapshot savingsSnapshot = await firestore
          .collection(savingsCollection)
          .get();
      QuerySnapshot cardsSnapshot = await firestore
          .collection(cardsCollection)
          .get();
      QuerySnapshot thirdPartySnapshot = await firestore
          .collection(thirdPartyCollection)
          .get();

      List<Map<String, dynamic>> accountsList = accountsSnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
      List<Map<String, dynamic>> expenseList = expensesSnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
      List<Map<String, dynamic>> savingsList = savingsSnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
      List<Map<String, dynamic>> cardsList = cardsSnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
      List<Map<String, dynamic>> thirdPartyLedger = thirdPartySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();

      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey('account_key${state.uuid}')) {
        await prefs.remove('account_key${state.uuid}');
      }
      if (prefs.containsKey('expense_key${state.uuid}')) {
        await prefs.remove('expense_key${state.uuid}');
      }
      if (prefs.containsKey('savings_key_${state.uuid}')) {
        await prefs.remove('savings_key_${state.uuid}');
      }
      if (prefs.containsKey('cards_key_${state.uuid}')) {
        await prefs.remove('cards_key_${state.uuid}');
      }
      if (prefs.containsKey('third_party_ledger_key_${state.uuid}')) {
        await prefs.remove('third_party_ledger_key_${state.uuid}');
      }

      print("before : ${accountsList.length}");

      if (accountsList.isNotEmpty) {
        await storeList(accountsList, "account_key${state.uuid}");
      }
      if (expenseList.isNotEmpty) {
        await storeList(expenseList, "expense_key${state.uuid}");
      }
      if (savingsList.isNotEmpty) {
        await storeList(savingsList, "savings_key_${state.uuid}");
      }
      if (cardsList.isNotEmpty) {
        await storeList(cardsList, "cards_key_${state.uuid}");
      }
      if (thirdPartyLedger.isNotEmpty) {
        final normalized = _recalculateThirdPartyLedgerBalances(
          thirdPartyLedger,
        );
        await storeList(normalized, "third_party_ledger_key_${state.uuid}");
      }

      emit(
        state.copyWith(
          status: 'success',
          message: 'Data restored successfully.',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: 'error', message: 'Error restoring data: $e'),
      );
    }
  }

  Future<void> onRestoreImportedData(
    OnRestoreImportedData event,
    Emitter<HomeState> emit,
  ) async {
    try {
      emit(
        state.copyWith(
          status: 'loading',
          message: 'Restoring Imported Data...',
        ),
      );

      FirebaseFirestore firestore = FirebaseFirestore.instance;

      // Static imported collection names
      String accountsCollection =
          'imported_accounts_20250721_122637_1753082797901';
      String expensesCollection =
          'imported_expenses_20250721_123507_1753083307501';
      // String accountsCollection =
      //     'backup_account_key_YXNoaGFkLmsyQGdtYWlsLmNvbTphc2hoYWRLaGFuMjM=';
      // String expensesCollection =
      //     'backup_expenses_key_YXNoaGFkLmsyQGdtYWlsLmNvbTphc2hoYWRLaGFuMjM=';

      QuerySnapshot accountsSnapshot = await firestore
          .collection(accountsCollection)
          .get();
      QuerySnapshot expensesSnapshot = await firestore
          .collection(expensesCollection)
          .get();

      List<Map<String, dynamic>> accountsList = accountsSnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
      List<Map<String, dynamic>> expenseList = expensesSnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();

      final prefs = await SharedPreferences.getInstance();

      // Remove existing data first
      if (prefs.containsKey('account_key${state.uuid}')) {
        await prefs.remove('account_key${state.uuid}');
      }
      if (prefs.containsKey('expense_key${state.uuid}')) {
        await prefs.remove('expense_key${state.uuid}');
      }

      // Store data if lists are not empty
      if (accountsList.isNotEmpty) {
        await storeList(accountsList, "account_key${state.uuid}");
      }
      if (expenseList.isNotEmpty) {
        await storeList(expenseList, "expense_key${state.uuid}");
      }

      emit(
        state.copyWith(
          status: 'success',
          message: 'Imported data restored successfully.',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: 'error',
          message: 'Error restoring imported data: $e',
        ),
      );
    }
  }

  // Future<void> onRestoreImportedData(
  //   OnRestoreImportedData event,
  //   Emitter<HomeState> emit,
  // ) async {
  //   try {
  //     emit(
  //       state.copyWith(
  //         status: 'loading',
  //         message: 'Restoring Static Data .... ',
  //       ),
  //     );

  //     FirebaseFirestore firestore = FirebaseFirestore.instance;

  //     // Static collection names (hardcoded)
  //     String accountsCollection =
  //         'imported_accounts_20250718_211424_1752855264396';
  //     String expensesCollection =
  //         'imported_expenses_20250718_222542_1752859542189';

  //     // Fetch all snapshots
  //     QuerySnapshot accountsSnapshot = await firestore
  //         .collection(accountsCollection)
  //         .get();
  //     QuerySnapshot expensesSnapshot = await firestore
  //         .collection(expensesCollection)
  //         .get();

  //     // Convert docs to list of maps
  //     List<Map<String, dynamic>> accountsList = accountsSnapshot.docs
  //         .map((doc) => doc.data() as Map<String, dynamic>)
  //         .toList();
  //     List<Map<String, dynamic>> expenseList = expensesSnapshot.docs
  //         .map((doc) => doc.data() as Map<String, dynamic>)
  //         .toList();

  //     final prefs = await SharedPreferences.getInstance();
  //     if (prefs.containsKey('account_key${state.uuid}')) {
  //       await prefs.remove('account_key${state.uuid}');
  //     }
  //     if (prefs.containsKey('expense_key${state.uuid}')) {
  //       await prefs.remove('expense_key${state.uuid}');
  //     }

  //     print("before : ${accountsList.length}");

  //     if (accountsList.isNotEmpty) {
  //       await storeList(accountsList, "account_key${state.uuid}");
  //     }
  //     if (expenseList.isNotEmpty) {
  //       await storeList(expenseList, "expense_key${state.uuid}");
  //     }

  //     emit(
  //       state.copyWith(
  //         status: 'success',
  //         message: 'Static data restored successfully.',
  //       ),
  //     );
  //   } catch (e) {
  //     emit(
  //       state.copyWith(
  //         status: 'error',
  //         message: 'Error restoring static data: $e',
  //       ),
  //     );
  //   }
  // }

  Future<void> onChangeConnectivity(
    OnChangeConnectivity event,
    Emitter<HomeState> emit,
  ) async {
    bool? isConnected = await connectionStatus();
    emit(state.copyWith(isConnected: isConnected));
  }

  FutureOr<void> onChangedStatus(
    OnChangedStatus event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(status: event.status));
  }

  Future<void> logout(Logout event, Emitter<HomeState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('savedAndAuth');
    emit(state.copyWith(uuid: ''));
  }

  FutureOr<void> onChangeExpenseType(
    OnChangeExpenseType event,
    Emitter<HomeState> emit,
  ) {
    String expenseType = '';

    if (event.expenseType == state.expenseType) {
      expenseType = '';
    } else {
      expenseType = event.expenseType;
    }
    List<Map<String, dynamic>> newExpenseListWithType = state
        .filteredStatementList
        .where((expense) => expense['name'] == event.expenseType)
        .toList();

    newExpenseListWithType.sort((b, a) {
      final dateAString = _mapString(a, 'date');
      final dateBString = _mapString(b, 'date');
      final dateA = dateAString.isEmpty
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : dateFormat.parse(dateAString);
      final dateB = dateBString.isEmpty
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : dateFormat.parse(dateBString);
      return dateA.compareTo(dateB);
    });
    emit(
      state.copyWith(
        expenseType: expenseType,
        newExpenseListWithType: newExpenseListWithType,
      ),
    );
  }

  Future<void> removeInvestmentEvent(
    DeleteInvestmentAccount event,
    Emitter<HomeState> emit,
  ) async {
    // Create a copy of myAccounts
    List<Map<String, dynamic>> updatedMyAccounts = List.from(state.myAccounts);

    // Remove the account based on relevant properties
    updatedMyAccounts.removeWhere(
      (account) =>
          account['title'] == event.account['title'] &&
          account['amount'] == event.account['amount'] &&
          account['date'] == event.account['date'] &&
          account['time'] ==
              event.account['time'], // Add other properties if necessary
    );

    // Update the store
    await storeList(updatedMyAccounts, 'account_key${state.uuid}');

    // Create a new investmentAccountList after removal
    List<Map<String, dynamic>> updatedInvestmentList = updatedMyAccounts
        .where((account) => _isInvestmentEntry(account))
        .toList();

    int investmentBalance = await calculateTotalAmount(updatedInvestmentList);

    emit(
      state.copyWith(
        myAccounts: updatedMyAccounts,
        investmentAccountList: updatedInvestmentList,
        investmentBalance: investmentBalance,
      ),
    );
  }

  FutureOr<void> addPayableEvent(
    AddPayableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedPayables = List<Map<String, dynamic>>.from(
      state.accountsPayable,
    )..add(event.payable);

    await storeList(updatedPayables, 'payable_key${state.uuid}');
    emit(state.copyWith(accountsPayable: updatedPayables));
  }

  FutureOr<void> addReceivableEvent(
    AddReceivableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedReceivables = List<Map<String, dynamic>>.from(
      state.accountsReceivable,
    )..add(event.receivable);

    await storeList(updatedReceivables, 'receivable_key${state.uuid}');
    emit(state.copyWith(accountsReceivable: updatedReceivables));
  }

  FutureOr<void> showPayablesReceivablesEvent(
    ShowPayablesReceivablesEvent event,
    Emitter<HomeState> emit,
  ) async {
    List<Map<String, dynamic>> payables = await retrieveList(
      'payable_key${state.uuid}',
    );
    List<Map<String, dynamic>> receivables = await retrieveList(
      'receivable_key${state.uuid}',
    );

    emit(
      state.copyWith(
        accountsPayable: payables,
        accountsReceivable: receivables,
      ),
    );
  }

  FutureOr<void> removePayableEvent(
    RemovePayableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedPayables =
        List<Map<String, dynamic>>.from(state.accountsPayable)..removeWhere(
          (payable) =>
              payable['name'] == event.payable['name'] &&
              payable['amount'] == event.payable['amount'],
        );

    await storeList(updatedPayables, 'payable_key${state.uuid}');
    emit(state.copyWith(accountsPayable: updatedPayables));
  }

  FutureOr<void> removeReceivableEvent(
    RemoveReceivableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedReceivables =
        List<Map<String, dynamic>>.from(state.accountsReceivable)..removeWhere(
          (receivable) =>
              receivable['name'] == event.receivable['name'] &&
              receivable['amount'] == event.receivable['amount'],
        );

    await storeList(updatedReceivables, 'receivable_key${state.uuid}');
    emit(state.copyWith(accountsReceivable: updatedReceivables));
  }

  List<Map<String, dynamic>> _aggregateThirdPartyPeople(
    List<Map<String, dynamic>> ledger,
  ) {
    final Map<String, Map<String, dynamic>> byPerson = {};
    for (final entry in ledger) {
      final person = _mapString(entry, 'person');
      if (person.isEmpty) continue;
      final type = _mapString(entry, 'type');
      final amount = _mapInt(entry, 'amount');

      final existing = byPerson.putIfAbsent(person, () {
        return {
          'name': person,
          'received': 0,
          'spent': 0,
          'returned': 0,
          'balance': 0,
        };
      });

      if (type == 'fund_in') {
        existing['received'] = (existing['received'] as int) + amount;
        existing['balance'] = (existing['balance'] as int) + amount;
      } else if (type == 'expense') {
        existing['spent'] = (existing['spent'] as int) + amount;
        existing['balance'] = (existing['balance'] as int) - amount;
      } else if (type == 'fund_out') {
        existing['returned'] = (existing['returned'] as int) + amount;
        existing['balance'] = (existing['balance'] as int) - amount;
      }
    }

    final list = byPerson.values.toList();
    list.sort((a, b) => _mapString(a, 'name').compareTo(_mapString(b, 'name')));
    return list;
  }

  int _thirdPartyBalanceFor(
    List<Map<String, dynamic>> aggregated,
    String person,
  ) {
    final item = aggregated.firstWhere(
      (p) => _mapString(p, 'name') == person,
      orElse: () => {},
    );
    return item.isEmpty ? 0 : _mapInt(item, 'balance');
  }

  DateTime _safeParseDateTime(String date, String time) {
    try {
      return DateFormat('dd-MMMM-yyyy hh:mm a').parse('$date $time');
    } catch (_) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
  }

  List<Map<String, dynamic>> _recalculateThirdPartyLedgerBalances(
    List<Map<String, dynamic>> ledger,
  ) {
    final copies = ledger.map((e) => Map<String, dynamic>.from(e)).toList();
    final Map<String, List<int>> indexesByPerson = {};
    for (int i = 0; i < copies.length; i++) {
      final person = _mapString(copies[i], 'person');
      if (person.isEmpty) continue;
      (indexesByPerson[person] ??= []).add(i);
    }

    for (final entry in indexesByPerson.entries) {
      final indexes = entry.value;
      indexes.sort((a, b) {
        final aDate = _mapString(copies[a], 'date');
        final aTime = _mapString(copies[a], 'time');
        final bDate = _mapString(copies[b], 'date');
        final bTime = _mapString(copies[b], 'time');
        return _safeParseDateTime(
          aDate,
          aTime,
        ).compareTo(_safeParseDateTime(bDate, bTime));
      });

      int running = 0;
      for (final idx in indexes) {
        final type = _mapString(copies[idx], 'type');
        final amount = _mapInt(copies[idx], 'amount');
        if (type == 'fund_in') {
          running += amount;
        } else if (type == 'expense' || type == 'fund_out') {
          running -= amount;
        }
        copies[idx]['balance'] = running;
      }
    }

    return copies;
  }

  FutureOr<void> showThirdPartyFundsEvent(
    ShowThirdPartyFundsEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) {
      emit(
        state.copyWith(thirdPartyLedger: [], aggregatedThirdPartyPeople: []),
      );
      return;
    }
    final raw = await retrieveList('third_party_ledger_key_${state.uuid}');
    final ledger = _recalculateThirdPartyLedgerBalances(raw);
    final aggregated = _aggregateThirdPartyPeople(ledger);
    emit(
      state.copyWith(
        thirdPartyLedger: ledger,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
  }

  FutureOr<void> addThirdPartyFundEvent(
    AddThirdPartyFundEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final person = event.person.trim();
    if (person.isEmpty || event.amount <= 0) return;

    final DateTime currentDateTime = DateTime.now();
    final String date = (event.date != null && event.date!.trim().isNotEmpty)
        ? event.date!.trim()
        : DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    final String time = DateFormat('hh:mm a').format(currentDateTime);

    final currentBalance = _thirdPartyBalanceFor(
      state.aggregatedThirdPartyPeople,
      person,
    );
    final entry = {
      'person': person,
      'type': 'fund_in',
      'amount': event.amount,
      'title': event.title.trim().isEmpty ? 'Received' : event.title.trim(),
      'category': '',
      'date': date,
      'time': time,
    };

    final updatedRaw = List<Map<String, dynamic>>.from(state.thirdPartyLedger)
      ..add(entry);
    final updated = _recalculateThirdPartyLedgerBalances(updatedRaw);
    await storeList(updated, 'third_party_ledger_key_${state.uuid}');
    final aggregated = _aggregateThirdPartyPeople(updated);
    emit(
      state.copyWith(
        thirdPartyLedger: updated,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
  }

  FutureOr<void> returnThirdPartyFundEvent(
    ReturnThirdPartyFundEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final person = event.person.trim();
    if (person.isEmpty || event.amount <= 0) return;

    final currentBalance = _thirdPartyBalanceFor(
      state.aggregatedThirdPartyPeople,
      person,
    );
    if (currentBalance < event.amount) return;

    final DateTime currentDateTime = DateTime.now();
    final String date = (event.date != null && event.date!.trim().isNotEmpty)
        ? event.date!.trim()
        : DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    final String time = DateFormat('hh:mm a').format(currentDateTime);

    final entry = {
      'person': person,
      'type': 'fund_out',
      'amount': event.amount,
      'title': event.title.trim().isEmpty ? 'Returned' : event.title.trim(),
      'category': '',
      'date': date,
      'time': time,
    };

    final updatedRaw = List<Map<String, dynamic>>.from(state.thirdPartyLedger)
      ..add(entry);
    final updated = _recalculateThirdPartyLedgerBalances(updatedRaw);
    await storeList(updated, 'third_party_ledger_key_${state.uuid}');
    final aggregated = _aggregateThirdPartyPeople(updated);
    emit(
      state.copyWith(
        thirdPartyLedger: updated,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
  }

  FutureOr<void> addThirdPartyExpenseEvent(
    AddThirdPartyExpenseEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final person = event.person.trim();
    if (person.isEmpty || event.amount <= 0) return;

    final currentBalance = _thirdPartyBalanceFor(
      state.aggregatedThirdPartyPeople,
      person,
    );
    if (currentBalance < event.amount) return;

    final DateTime currentDateTime = DateTime.now();
    final String date = (event.date != null && event.date!.trim().isNotEmpty)
        ? event.date!.trim()
        : DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    final String time = DateFormat('hh:mm a').format(currentDateTime);

    final entry = {
      'person': person,
      'type': 'expense',
      'amount': event.amount,
      'title': event.title.trim(),
      'category': event.category.trim(),
      'date': date,
      'time': time,
    };

    final updatedRaw = List<Map<String, dynamic>>.from(state.thirdPartyLedger)
      ..add(entry);
    final updated = _recalculateThirdPartyLedgerBalances(updatedRaw);
    await storeList(updated, 'third_party_ledger_key_${state.uuid}');
    final aggregated = _aggregateThirdPartyPeople(updated);
    emit(
      state.copyWith(
        thirdPartyLedger: updated,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
  }

  FutureOr<void> removeThirdPartyLedgerEntryEvent(
    RemoveThirdPartyLedgerEntryEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final updatedRaw = List<Map<String, dynamic>>.from(state.thirdPartyLedger)
      ..removeWhere(
        (e) =>
            _mapString(e, 'person') == _mapString(event.entry, 'person') &&
            _mapString(e, 'type') == _mapString(event.entry, 'type') &&
            _mapInt(e, 'amount') == _mapInt(event.entry, 'amount') &&
            _mapString(e, 'date') == _mapString(event.entry, 'date') &&
            _mapString(e, 'time') == _mapString(event.entry, 'time') &&
            _mapString(e, 'title') == _mapString(event.entry, 'title') &&
            _mapString(e, 'category') == _mapString(event.entry, 'category'),
      );
    final updated = _recalculateThirdPartyLedgerBalances(updatedRaw);
    await storeList(updated, 'third_party_ledger_key_${state.uuid}');
    final aggregated = _aggregateThirdPartyPeople(updated);
    emit(
      state.copyWith(
        thirdPartyLedger: updated,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
  }

  FutureOr<void> removeThirdPartyPersonEvent(
    RemoveThirdPartyPersonEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final person = event.person.trim();
    if (person.isEmpty) return;
    final updatedRaw = List<Map<String, dynamic>>.from(state.thirdPartyLedger)
      ..removeWhere((e) => _mapString(e, 'person') == person);
    final updated = _recalculateThirdPartyLedgerBalances(updatedRaw);
    await storeList(updated, 'third_party_ledger_key_${state.uuid}');
    final aggregated = _aggregateThirdPartyPeople(updated);
    emit(
      state.copyWith(
        thirdPartyLedger: updated,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
  }

  FutureOr<void> _onInitSearchPage(
    InitSearchPage event,
    Emitter<HomeState> emit,
  ) {
    emit(
      state.copyWith(
        searchResults: [],
        hasSearched: false,
        isSearchLoading: false,
        searchCategory: 'All',
      ),
    );
  }

  FutureOr<void> _onSearchTransactions(
    SearchTransactions event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(isSearchLoading: true));

    try {
      if (event.query.isEmpty) {
        emit(
          state.copyWith(
            searchResults: [],
            hasSearched: false,
            isSearchLoading: false,
          ),
        );
        return;
      }

      final String normalizedQuery = event.query.toLowerCase();
      List<Map<String, dynamic>> results = [];

      // Search in accounts if category is All or Accounts
      if (event.category == 'All' || event.category == 'Accounts') {
        for (var account in state.myAccounts) {
          if ((account['name']?.toString().toLowerCase() ?? '').contains(
                normalizedQuery,
              ) ||
              (account['title']?.toString().toLowerCase() ?? '').contains(
                normalizedQuery,
              )) {
            results.add({...account, 'type': 'account'});
          }
        }
      }

      // Search in expenses if category is All or Expenses
      if (event.category == 'All' || event.category == 'Expenses') {
        for (var expense in state.myExpenses) {
          if ((expense['name']?.toString().toLowerCase() ?? '').contains(
                normalizedQuery,
              ) ||
              (expense['title']?.toString().toLowerCase() ?? '').contains(
                normalizedQuery,
              )) {
            results.add({...expense, 'type': 'expense'});
          }
        }
      }

      // Sort results by date (newest first)
      results.sort((a, b) {
        if (a['date'] == null || a['time'] == null) return 1;
        if (b['date'] == null || b['time'] == null) return -1;

        DateTime dateTimeA = DateFormat(
          'dd-MMMM-yyyy hh:mm a',
        ).parse('${a['date']} ${a['time']}');
        DateTime dateTimeB = DateFormat(
          'dd-MMMM-yyyy hh:mm a',
        ).parse('${b['date']} ${b['time']}');

        return dateTimeB.compareTo(dateTimeA);
      });

      emit(
        state.copyWith(
          searchResults: results,
          hasSearched: true,
          isSearchLoading: false,
        ),
      );
    } catch (e) {
      print("Error searching transactions: $e");
      emit(state.copyWith(isSearchLoading: false, searchResults: []));
    }
  }

  FutureOr<void> _onChangeSearchCategory(
    ChangeSearchCategory event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(searchCategory: event.category));
  }

  FutureOr<void> _optimizeStatementLoading(
    OptimizeStatementLoading event,
    Emitter<HomeState> emit,
  ) async {
    // First emit a loading state
    emit(state.copyWith(status: 'loading', message: 'Loading statements...'));

    try {
      // Process data in chunks to avoid UI freezes
      const int chunkSize = 100; // Adjust based on performance testing
      final List<Map<String, dynamic>> allStatements = state.statementList;
      final int totalItems = allStatements.length;

      for (int i = 0; i < totalItems; i += chunkSize) {
        final int end = (i + chunkSize < totalItems)
            ? i + chunkSize
            : totalItems;
        final List<Map<String, dynamic>> chunk = allStatements.sublist(i, end);

        // Pre-process this chunk
        for (var statement in chunk) {
          // Ensure all required fields exist to avoid null checks later
          statement['type'] = statement['type'] ?? '';
          statement['balance'] = statement['balance'] ?? 0;
        }

        // Allow UI to update between chunks
        await Future.delayed(const Duration(milliseconds: 1));
      }

      // Update the state with optimized data
      emit(
        state.copyWith(
          filteredStatementList: allStatements,
          status: '', // Clear loading status
        ),
      );
    } catch (e) {
      print("Error optimizing statements: $e");
      emit(
        state.copyWith(status: 'error', message: 'Error loading statements'),
      );
    }
  }

  FutureOr<void> _onChangePage(OnChangePage event, Emitter<HomeState> emit) {
    emit(state.copyWith(currentPage: event.page));
  }

  FutureOr<void> _onNextPage(OnNextPage event, Emitter<HomeState> emit) {
    final totalItems = state.filteredStatementList.length;
    final totalPages = (totalItems / state.itemsPerPage).ceil();

    if ((state.currentPage + 1) < totalPages) {
      emit(state.copyWith(currentPage: state.currentPage + 1));
    }
  }

  FutureOr<void> _onPreviousPage(
    OnPreviousPage event,
    Emitter<HomeState> emit,
  ) {
    if (state.currentPage > 0) {
      emit(state.copyWith(currentPage: state.currentPage - 1));
    }
  }

  // Make sure to reset pagination when changing filters
  FutureOr<void> _onChangedFilterOption(
    OnChangedFilterSelectedOption event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(filterSelectedOption: event.filterOption));
    // Reset pagination when changing filters
    emit(
      state.copyWith(
        filterSelectedOption: event.filterOption,
        isLoading: true,
        currentPage: 0, // Reset to first page
      ),
    );
  }

  FutureOr<void> _onLoadStatementData(
    OnLoadStatementData event,
    Emitter<HomeState> emit,
  ) async {
    // First show loading indicator but keep the UI responsive
    emit(state.copyWith(isLoading: true));

    try {
      // If we already have data, filter it for the current month by default
      if (state.statementList.isNotEmpty) {
        // Get current month date range
        final DateTime now = DateTime.now();
        final DateTime firstDayOfMonth = DateTime(now.year, now.month, 1);
        final DateTime lastDayOfMonth = DateTime(now.year, now.month + 1, 0);
        final DateFormat dateFormat = DateFormat('dd-MMMM-yyyy');
        final String formattedStartDate = dateFormat.format(firstDayOfMonth);
        final String formattedEndDate = dateFormat.format(lastDayOfMonth);

        // Filter data for current month
        final filteredData = _filterStatementData(
          state.statementList,
          formattedStartDate,
          formattedEndDate,
          state.type,
        );

        emit(
          state.copyWith(
            filteredStatementList: filteredData,
            startDate: formattedStartDate,
            endDate: formattedEndDate,
            filterSelectedOption: 'monthly',
            currentPage: 0, // Reset to first page
            isLoading: false,
          ),
        );
        return;
      }

      // If we don't have data yet, load it in the background
      add(OnPageLoadEvents());
      emit(state.copyWith(isLoading: false));
    } catch (e) {
      debugPrint("Error loading statement data: $e");
      emit(state.copyWith(isLoading: false));
    }
  }

  FutureOr<void> onInitStatementPage(
    OnInitStatementPage event,
    Emitter<HomeState> emit,
  ) async {
    try {
      DateTime startDate;
      DateTime endDate;
      try {
        startDate = dateFormat.parse(event.startDate);
        endDate = dateFormat.parse(event.endDate);
      } catch (_) {
        emit(state.copyWith(status: 'error', message: 'Invalid date range'));
        return;
      }

      // Filter statement list according to given date range
      final List<Map<String, dynamic>> filteredList = state.statementList.where(
        (statement) {
          final dateString = _mapString(statement, 'date');
          if (dateString.isEmpty) return false;
          DateTime statementDate;
          try {
            statementDate = dateFormat.parse(dateString);
          } catch (_) {
            return false;
          }

          return (statementDate.isAfter(
                startDate.subtract(const Duration(days: 1)),
              ) &&
              statementDate.isBefore(endDate.add(const Duration(days: 1))));
        },
      ).toList();

      emit(
        state.copyWith(
          startDate: event.startDate,
          endDate: event.endDate,
          filterSelectedOption: event.filterType,
          filteredStatementList: filteredList,
        ),
      );
    } catch (e, st) {
      debugPrint('$e\n$st');
      emit(
        state.copyWith(
          status: 'error',
          message: 'Failed to load statement data',
        ),
      );
    }
  }

  FutureOr<void> _onChangeFilterOption(
    OnChangeFilterOption event,
    Emitter<HomeState> emit,
  ) {
    emit(
      state.copyWith(filterSelectedOption: event.filterOption, isLoading: true),
    );

    // For monthly and yearly filters, we'll let the UI handle date selection
    // and just set the state here
    if (event.filterOption == "custom" ||
        event.filterOption == "monthly" ||
        event.filterOption == "yearly") {
      emit(state.copyWith(isLoading: false));
      return null;
    }

    // Update date range based on filter option
    final DateTime now = DateTime.now();
    DateTime startDate;
    DateTime endDate;

    switch (event.filterOption) {
      case "daily":
        startDate = DateTime(now.year, now.month, now.day);
        endDate = startDate;
        break;
      case "weekly":
        // Start from previous Sunday (or today if it's Sunday)
        startDate = now.subtract(Duration(days: now.weekday % 7));
        endDate = startDate.add(const Duration(days: 6));
        break;
      default:
        startDate = DateTime(now.year, now.month, 1);
        endDate = DateTime(now.year, now.month + 1, 0);
    }

    final DateFormat dateFormat = DateFormat('dd-MMMM-yyyy');
    final String formattedStartDate = dateFormat.format(startDate);
    final String formattedEndDate = dateFormat.format(endDate);

    final filteredData = _filterStatementData(
      state.statementList,
      formattedStartDate,
      formattedEndDate,
      state.type,
    );

    emit(
      state.copyWith(
        startDate: formattedStartDate,
        endDate: formattedEndDate,
        filteredStatementList: filteredData,
        isLoading: false,
      ),
    );
  }

  FutureOr<void> _onChangedFilterTypeFixed(
    OnChangedFilterTypeFixed event,
    Emitter<HomeState> emit,
  ) async {
    // First update the type in the state
    emit(state.copyWith(type: event.type));

    // Get the current date range
    final String startDate = state.startDate;
    final String endDate = state.endDate;

    // Get the base list to filter from
    final List<Map<String, dynamic>> baseList = state.statementList;

    // Apply date filter first
    final DateFormat dateFormat = DateFormat('dd-MMMM-yyyy');
    List<Map<String, dynamic>> dateFilteredList = [];

    if (startDate.isNotEmpty && endDate.isNotEmpty) {
      try {
        final DateTime start = dateFormat.parse(startDate);
        final DateTime end = dateFormat.parse(endDate);

        dateFilteredList = baseList.where((statement) {
          try {
            final dateString = _mapString(statement, 'date');
            if (dateString.isEmpty) return false;
            DateTime statementDate = dateFormat.parse(dateString);
            return (statementDate.isAfter(
                  start.subtract(const Duration(days: 1)),
                ) &&
                statementDate.isBefore(end.add(const Duration(days: 1))));
          } catch (e) {
            return false;
          }
        }).toList();
      } catch (e) {
        dateFilteredList = baseList;
      }
    } else {
      dateFilteredList = baseList;
    }

    // Now apply the type filter
    List<Map<String, dynamic>> typeFilteredList;

    switch (event.type) {
      case "Credits Only":
        typeFilteredList = dateFilteredList
            .where((item) => item["amount"] > 0 && item["type"] == 'account')
            .toList();
        break;
      case "Debits Only":
        typeFilteredList = dateFilteredList
            .where(
              (item) =>
                  item["type"] == 'expense' ||
                  (item["amount"] < 0 && item["type"] == 'account'),
            )
            .toList();
        break;
      case "All Transactions":
      default:
        typeFilteredList = dateFilteredList;
        break;
    }

    // Update the state with the filtered list
    emit(
      state.copyWith(
        filteredStatementList: typeFilteredList,
        currentPage: 0, // Reset to first page when filter changes
      ),
    );
  }

  List<Map<String, dynamic>> _filterStatementData(
    List<Map<String, dynamic>> data,
    String startDate,
    String endDate,
    String type,
  ) {
    if (data.isEmpty) return [];

    final DateFormat dateFormat = DateFormat('dd-MMMM-yyyy');
    List<Map<String, dynamic>> filteredData = List.from(data);

    // Filter by date range
    if (startDate.isNotEmpty && endDate.isNotEmpty) {
      try {
        final DateTime start = dateFormat.parse(startDate);
        final DateTime end = dateFormat.parse(endDate);

        filteredData = filteredData.where((transaction) {
          try {
            final DateTime transactionDate = dateFormat.parse(
              transaction['date'],
            );
            return (transactionDate.isAfter(
                  start.subtract(const Duration(days: 1)),
                ) &&
                transactionDate.isBefore(end.add(const Duration(days: 1))));
          } catch (e) {
            return false;
          }
        }).toList();
      } catch (e) {
        // If date parsing fails, return original data
      }
    }

    // Filter by transaction type
    if (type.isNotEmpty && type != 'All Transactions') {
      if (type == 'Credits Only') {
        filteredData = filteredData
            .where((item) => item["amount"] > 0 && item["type"] == 'account')
            .toList();
      } else if (type == 'Debits Only') {
        filteredData = filteredData
            .where(
              (item) =>
                  item["type"] == 'expense' ||
                  (item["amount"] < 0 && item["type"] == 'account'),
            )
            .toList();
      }
    }

    return filteredData;
  }

  Future<void> onExportExcelData(
    OnExportExcelData event,
    Emitter<HomeState> emit,
  ) async {
    try {
      emit(state.copyWith(status: 'loading', message: 'Exporting Excel...'));
      final uuid = state.uuid;
      if (uuid.isEmpty) {
        emit(state.copyWith(status: 'error', message: 'User not logged in!'));
        return;
      }
      // Request storage permission
      if (!(await Permission.storage.request().isGranted)) {
        emit(
          state.copyWith(
            status: 'error',
            message: 'Storage permission denied!',
          ),
        );
        return;
      }
      // Fetch expenses and accounts from local storage
      final expenses = await retrieveList('expense_key$uuid');
      final accounts = await retrieveList('account_key$uuid');
      // Create Excel workbook
      final workbook = xlsio.Workbook();
      // Expenses Sheet
      final expensesSheet = workbook.worksheets[0];
      expensesSheet.name = 'Expenses';
      if (expenses.isNotEmpty) {
        int col = 1;
        expenses[0].keys.forEach((key) {
          expensesSheet.getRangeByIndex(1, col).setText(key);
          col++;
        });
        for (int i = 0; i < expenses.length; i++) {
          int col = 1;
          expenses[i].forEach((key, value) {
            expensesSheet.getRangeByIndex(i + 2, col).setText(value.toString());
            col++;
          });
        }
      } else {
        expensesSheet.getRangeByIndex(1, 1).setText('No Expenses Data');
      }
      // Accounts Sheet
      final accountsSheet = workbook.worksheets.addWithName('Accounts');
      if (accounts.isNotEmpty) {
        int col = 1;
        accounts[0].keys.forEach((key) {
          accountsSheet.getRangeByIndex(1, col).setText(key);
          col++;
        });
        for (int i = 0; i < accounts.length; i++) {
          int col = 1;
          accounts[i].forEach((key, value) {
            accountsSheet.getRangeByIndex(i + 2, col).setText(value.toString());
            col++;
          });
        }
      } else {
        accountsSheet.getRangeByIndex(1, 1).setText('No Accounts Data');
      }
      // Save workbook to bytes
      final List<int> bytes = workbook.saveAsStream();
      workbook.dispose();
      // Get Downloads directory
      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
      } else {
        downloadsDir = await getDownloadsDirectory();
      }
      if (downloadsDir == null) {
        emit(
          state.copyWith(
            status: 'error',
            message: 'Could not find the downloads directory.',
          ),
        );
        return;
      }
      final now = DateTime.now();
      final formattedDate = DateFormat('yyyyMMdd_HHmmss').format(now);
      final file = File(
        '${downloadsDir.path}/ExpenseDiaries_$formattedDate.xlsx',
      );
      await file.writeAsBytes(bytes, flush: true);
      emit(
        state.copyWith(
          status: 'success',
          message: 'Excel file saved to: ${file.path}',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: 'error', message: 'Failed to export Excel: $e'),
      );
    }
  }

  @override
  Future<void> close() async {
    return super.close();
  }
}
