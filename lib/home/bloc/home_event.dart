part of 'home_bloc.dart';

abstract class HomeEvent {}

class HomeInitial extends HomeEvent {}

class StartAnimationIndicators extends HomeEvent {}

class StartAnimationCounter extends HomeEvent {}

class ViewIsObscure extends HomeEvent {
  final bool isObscure;
  ViewIsObscure({required this.isObscure});
}

class ViewSalaryObscure extends HomeEvent {
  final bool isSalaryObscure;
  ViewSalaryObscure({required this.isSalaryObscure});
}

class OnChangedAccountName extends HomeEvent {
  final String account;
  OnChangedAccountName({required this.account});
}

class OnChangedTransferFirstAccount extends HomeEvent {
  final String firstAccount;

  OnChangedTransferFirstAccount({required this.firstAccount});
}

class OnChangedTransferSecondAccount extends HomeEvent {
  final String secondAccount;

  OnChangedTransferSecondAccount({required this.secondAccount});
}

class OnExchangeAccounts extends HomeEvent {
  final String firstAccount;
  final String secondAccount;

  OnExchangeAccounts({required this.firstAccount, required this.secondAccount});
}

class AddAccountEvent extends HomeEvent {
  final Map<String, dynamic> account;
  AddAccountEvent({required this.account});
}

class AddMultipleAccountEvent extends HomeEvent {
  final Map<String, dynamic> firstAccount;
  final Map<String, dynamic> secondAccount;

  AddMultipleAccountEvent({
    required this.firstAccount,
    required this.secondAccount,
  });
}

class UpdateTransferAccountEvent extends HomeEvent {
  final Map<String, dynamic> firstAccount;
  final Map<String, dynamic> secondAccount;

  UpdateTransferAccountEvent({
    required this.firstAccount,
    required this.secondAccount,
  });
}

class RemoveAccountEvent extends HomeEvent {
  final Map<String, dynamic> account;
  RemoveAccountEvent({required this.account});
}

class DeleteInvestmentAccount extends HomeEvent {
  final Map<String, dynamic> account;
  DeleteInvestmentAccount(this.account);
}

class DeleteDatedEntriesEvent extends HomeEvent {
  final String date;
  DeleteDatedEntriesEvent({required this.date});
}

class RestoreDatedEntriesEvent extends HomeEvent {
  final String date;
  RestoreDatedEntriesEvent({required this.date});
}

class UpdateInvestmentEvent extends HomeEvent {
  final Map<String, dynamic> originalEntry;
  final int updatedAmount;
  final String? updatedTitle;
  final String? updatedDate;
  final String? updatedTime;

  UpdateInvestmentEvent({
    required this.originalEntry,
    required this.updatedAmount,
    this.updatedTitle,
    this.updatedDate,
    this.updatedTime,
  });
}

class UpdateAccountTransactionEvent extends HomeEvent {
  final Map<String, dynamic> originalEntry;
  final int updatedAmount;
  final String? updatedTitle;
  final String? updatedDate;
  final String? updatedTime;

  UpdateAccountTransactionEvent({
    required this.originalEntry,
    required this.updatedAmount,
    this.updatedTitle,
    this.updatedDate,
    this.updatedTime,
  });
}

class ShowAccountsEvent extends HomeEvent {}

class OnPageLoadEvents extends HomeEvent {}

// class UpdateAllAccountsEvent extends HomeEvent {}

// expense _ events

class OnChangedExpenseName extends HomeEvent {
  final String expense;
  OnChangedExpenseName({required this.expense});
}

class OnExchangeExpenses extends HomeEvent {
  final String firstExpense;
  final String secondExpense;
  OnExchangeExpenses({required this.firstExpense, required this.secondExpense});
}

class AddExpenseEvent extends HomeEvent {
  final Map<String, dynamic> expense;
  AddExpenseEvent({required this.expense});
}

class UpdateExpenseEvent extends HomeEvent {
  final Map<String, dynamic> originalExpense;
  final Map<String, dynamic> updatedExpense;
  UpdateExpenseEvent({
    required this.originalExpense,
    required this.updatedExpense,
  });
}

class RemoveExpenseEvent extends HomeEvent {
  final Map<String, dynamic> expense;
  RemoveExpenseEvent({required this.expense});
}

class UpdateAllExpensesEvent extends HomeEvent {}

// combined

class ShowCombinedList extends HomeEvent {}

// cards
class AddCardsEvent extends HomeEvent {
  final Map<String, dynamic> card;
  AddCardsEvent({required this.card});
}

class RemoveCardEvent extends HomeEvent {
  final Map<String, dynamic> card;
  RemoveCardEvent({required this.card});
}

class ShowCardsList extends HomeEvent {}

//savings

class AddSavingsAccounts extends HomeEvent {
  final Map<String, dynamic> account;
  AddSavingsAccounts({required this.account});
}

class RemoveSavingsAccount extends HomeEvent {
  final Map<String, dynamic> account;
  RemoveSavingsAccount({required this.account});
}

class ShowSavingsAccounts extends HomeEvent {}

class CalculateSavingsBalance extends HomeEvent {}

class ConvertHoldingToPkr extends HomeEvent {
  final String savingsId;
  final double? goldRatePkrPerGram24k;

  ConvertHoldingToPkr({required this.savingsId, this.goldRatePkrPerGram24k});
}

class CreateGoldHolding extends HomeEvent {
  final double grams;
  final String weightUnit;
  final int karat;
  final double buyingPricePkr;
  final double sellingRate24kPerGramPkr;
  final String date;

  CreateGoldHolding({
    required this.grams,
    required this.weightUnit,
    required this.karat,
    required this.buyingPricePkr,
    required this.sellingRate24kPerGramPkr,
    required this.date,
  });
}

class UpdateGoldHolding extends HomeEvent {
  final String savingsId;
  final double grams;
  final String? weightUnit;
  final int karat;
  final double buyingRate24kPerGramPkr;
  final double? buyingPricePkr;
  final double sellingRate24kPerGramPkr;
  final String? date;

  /// Set only by the live rate fetch: null keeps the stored stamp, '' drops it.
  final String? rateFetchedAt;

  UpdateGoldHolding({
    required this.savingsId,
    required this.grams,
    this.weightUnit,
    required this.karat,
    required this.buyingRate24kPerGramPkr,
    this.buyingPricePkr,
    required this.sellingRate24kPerGramPkr,
    this.date,
    this.rateFetchedAt,
  });
}

class UpdateAllGoldRates extends HomeEvent {
  final double rupeesPer24kGram;
  final String fetchedAt;

  UpdateAllGoldRates({required this.rupeesPer24kGram, required this.fetchedAt});
}

class CreateCommittee extends HomeEvent {
  final String name;
  final int monthlyAmount;
  final int totalMonths;
  final int payoutMonth;
  final String startDate;

  CreateCommittee({
    required this.name,
    required this.monthlyAmount,
    required this.totalMonths,
    required this.payoutMonth,
    required this.startDate,
  });
}

class UpdateCommitteePlan extends HomeEvent {
  final String savingsId;
  final String name;
  final int monthlyAmount;
  final int totalMonths;
  final int payoutMonth;
  final String startDate;

  UpdateCommitteePlan({
    required this.savingsId,
    required this.name,
    required this.monthlyAmount,
    required this.totalMonths,
    required this.payoutMonth,
    required this.startDate,
  });
}

class AddCommitteeContribution extends HomeEvent {
  final String savingsId;
  final int amount;
  final String accountName;
  final String accountLogo;
  final String date;

  AddCommitteeContribution({
    required this.savingsId,
    required this.amount,
    required this.accountName,
    required this.accountLogo,
    required this.date,
  });
}

class AddCommitteePayout extends HomeEvent {
  final String savingsId;
  final int amount;
  final String accountName;
  final String accountLogo;
  final String date;

  AddCommitteePayout({
    required this.savingsId,
    required this.amount,
    required this.accountName,
    required this.accountLogo,
    required this.date,
  });
}

class WithdrawFromSavings extends HomeEvent {
  final Map<String, dynamic> savingsAccount;
  final int amount;
  final String targetAccountName;
  final String? title;
  final String? date;

  WithdrawFromSavings({
    required this.savingsAccount,
    required this.amount,
    required this.targetAccountName,
    this.title,
    this.date,
  });
}

// filtered lists

class OnChangedFilterStartDate extends HomeEvent {
  final String startDate;
  OnChangedFilterStartDate({required this.startDate});
}

class OnChangedFilterEndDate extends HomeEvent {
  final String endDate;
  OnChangedFilterEndDate({required this.endDate});
}

class OnChangedFilterType extends HomeEvent {
  final String type;

  OnChangedFilterType({required this.type});
}

class FilteredStatementsEvent extends HomeEvent {}

class CreatefilteredExpenseListEvent extends HomeEvent {
  final List<Map<String, dynamic>> list;
  CreatefilteredExpenseListEvent({required this.list});
}

class OnChangedFilterSelectedOption extends HomeEvent {
  final String filterOption;

  OnChangedFilterSelectedOption({required this.filterOption});
}

class OnChangeConnectivity extends HomeEvent {}

class OnBackupData extends HomeEvent {}

class OnRestoreData extends HomeEvent {}

class OnRestoreImportedData extends HomeEvent {}
//data add

class AddListFromData extends HomeEvent {}

class Logout extends HomeEvent {}

class OnChangedStatus extends HomeEvent {
  final String status;

  OnChangedStatus({required this.status});
}

class OnChangedDailyBackup extends HomeEvent {}

class RunFunction {
  final Future<void> Function() function;

  RunFunction({required this.function});
}

class OnChangeExpenseType extends HomeEvent {
  final String expenseType;
  OnChangeExpenseType({required this.expenseType});
}

class OnChangeInvestmentMonth extends HomeEvent {
  final String month;
  OnChangeInvestmentMonth({required this.month});
}

// New event for optimizing statement loading
class OptimizeStatementLoading extends HomeEvent {}

// New events for statement page
class OnInitStatementPage extends HomeEvent {
  final String startDate;
  final String endDate;
  final String filterType;

  OnInitStatementPage({
    required this.startDate,
    required this.endDate,
    required this.filterType,
  });
}

class OnLoadStatementData extends HomeEvent {}

class OnRefreshStatementData extends HomeEvent {}

class OnChangeFilterOption extends HomeEvent {
  final String filterOption;

  OnChangeFilterOption({required this.filterOption});
}

// Pagination events
class OnChangePage extends HomeEvent {
  final int page;
  OnChangePage({required this.page});
}

class OnNextPage extends HomeEvent {}

class OnPreviousPage extends HomeEvent {}

class SearchTransactions extends HomeEvent {
  final String query;
  final String category;

  SearchTransactions({required this.query, required this.category});
}

class ChangeSearchCategory extends HomeEvent {
  final String category;

  ChangeSearchCategory({required this.category});
}

class InitSearchPage extends HomeEvent {}

class OnChangedFilterTypeFixed extends HomeEvent {
  final String type;

  OnChangedFilterTypeFixed({required this.type});
}

class AddPayableEvent extends HomeEvent {
  final Map<String, dynamic> payable;
  final Map<String, dynamic>? account;
  AddPayableEvent({required this.payable, this.account});
}

class AddReceivableEvent extends HomeEvent {
  final Map<String, dynamic> receivable;
  final Map<String, dynamic>? account;
  AddReceivableEvent({required this.receivable, this.account});
}

class PayPayableEvent extends HomeEvent {
  final Map<String, dynamic> payable;
  final Map<String, dynamic> account;
  final int amount;
  PayPayableEvent({
    required this.payable,
    required this.account,
    required this.amount,
  });
}

class CollectReceivableEvent extends HomeEvent {
  final Map<String, dynamic> receivable;
  final Map<String, dynamic> account;
  final int amount;
  CollectReceivableEvent({
    required this.receivable,
    required this.account,
    required this.amount,
  });
}

class ShowPayablesReceivablesEvent extends HomeEvent {}

class RemovePayableEvent extends HomeEvent {
  final Map<String, dynamic> payable;
  RemovePayableEvent({required this.payable});
}

class RemoveReceivableEvent extends HomeEvent {
  final Map<String, dynamic> receivable;
  RemoveReceivableEvent({required this.receivable});
}

class ShowThirdPartyFundsEvent extends HomeEvent {}

class AddThirdPartyFundEvent extends HomeEvent {
  final String person;
  final int amount;
  final String title;
  final String? date;
  final String accountName;
  AddThirdPartyFundEvent({
    required this.person,
    required this.amount,
    this.title = '',
    this.date,
    this.accountName = 'Cash',
  });
}

class ReturnThirdPartyFundEvent extends HomeEvent {
  final String person;
  final int amount;
  final String title;
  final String? date;
  final String accountName;
  ReturnThirdPartyFundEvent({
    required this.person,
    required this.amount,
    this.title = '',
    this.date,
    this.accountName = 'Cash',
  });
}

class AddThirdPartyExpenseEvent extends HomeEvent {
  final String person;
  final int amount;
  final String title;
  final String category;
  final String? date;
  final String accountName;
  AddThirdPartyExpenseEvent({
    required this.person,
    required this.amount,
    required this.title,
    required this.category,
    this.date,
    this.accountName = 'Cash',
  });
}

/// Moves entrusted money between the person's cash bucket and their money
/// parked in an investment fund. [type] is 'invest' or 'redeem'.
class MarkThirdPartyInvestmentEvent extends HomeEvent {
  final String person;
  final int amount;
  final String type;
  final String fund;
  final String title;
  final String? date;
  MarkThirdPartyInvestmentEvent({
    required this.person,
    required this.amount,
    required this.type,
    required this.fund,
    this.title = '',
    this.date,
  });
}

class RemoveThirdPartyLedgerEntryEvent extends HomeEvent {
  final Map<String, dynamic> entry;
  RemoveThirdPartyLedgerEntryEvent({required this.entry});
}

class UpdateThirdPartyLedgerEntryEvent extends HomeEvent {
  final Map<String, dynamic> originalEntry;
  final Map<String, dynamic> updatedEntry;
  UpdateThirdPartyLedgerEntryEvent({
    required this.originalEntry,
    required this.updatedEntry,
  });
}

class RemoveThirdPartyPersonEvent extends HomeEvent {
  final String person;
  RemoveThirdPartyPersonEvent({required this.person});
}

class LoadAccountsEvent extends HomeEvent {}

class OnExportExcelData extends HomeEvent {}
