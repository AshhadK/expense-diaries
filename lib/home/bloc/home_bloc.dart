// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../auth/auth.dart';
import '../../analytics/ui/analytics_page.dart';
import '../ui/screens/accounts_page.dart';
import '../ui/screens/expense_page.dart';
import '../ui/screens/investments_new.dart';
import '../ui/screens/savings_page.dart';
import '../ui/screens/zakat_page.dart';
import '../ui/screens/statement_page.dart';
import '../ui/screens/search_page.dart';
import '../ui/screens/detailed_accounts_page.dart';
import '../../sync/firebase_auto_sync_service.dart';
import '../../demo/demo_mode.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

part 'home_event.dart';
part 'home_state.dart';

/// Funds that live on the Investments tab and are never transferable accounts.
const Set<String> kInvestmentFundNames = {'Al Meezan', 'Pak Qatar'};

/// Entrusted ledger rows that record where the owner's money is sitting rather
/// than moving it: they never write an account row, so cash is untouched.
const Set<String> kThirdPartyMemoTypes = {'invest', 'redeem'};

/// Where the removed rows of a dated bulk delete are parked so the delete can
/// be undone. [listKey] is 'accounts' or 'expenses'.
String datedEntriesUndoKey(String date, String listKey) =>
    'undo_delete_${date}_$listKey';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc() : super(HomeState()) {
    on<StartAnimationCounter>(startAnimationCounter);
    on<ViewIsObscure>(viewObscure);
    on<ViewSalaryObscure>(viewSalaryObscure);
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
    on<DeleteDatedEntriesEvent>(deleteDatedEntriesEvent);
    on<RestoreDatedEntriesEvent>(restoreDatedEntriesEvent);
    on<UpdateInvestmentEvent>(updateInvestmentEvent);
    on<UpdateAccountTransactionEvent>(updateAccountTransactionEvent);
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
    on<ConvertHoldingToPkr>(_convertHoldingToPkr);
    on<CreateGoldHolding>(_createGoldHolding);
    on<UpdateGoldHolding>(_updateGoldHolding);
    on<UpdateAllGoldRates>(_updateAllGoldRates);
    on<CreateCommittee>(_createCommittee);
    on<UpdateCommitteePlan>(_updateCommitteePlan);
    on<AddCommitteeContribution>(_committeeContribution);
    on<AddCommitteePayout>(_committeePayout);
    on<WithdrawFromSavings>(_withdrawFromSavings);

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
    on<PayPayableEvent>(payPayableEvent);
    on<CollectReceivableEvent>(collectReceivableEvent);
    on<ShowPayablesReceivablesEvent>(showPayablesReceivablesEvent);
    on<RemovePayableEvent>(removePayableEvent);
    on<RemoveReceivableEvent>(removeReceivableEvent);

    // third-party funds
    on<ShowThirdPartyFundsEvent>(showThirdPartyFundsEvent);
    on<AddThirdPartyFundEvent>(addThirdPartyFundEvent);
    on<ReturnThirdPartyFundEvent>(returnThirdPartyFundEvent);
    on<AddThirdPartyExpenseEvent>(addThirdPartyExpenseEvent);
    on<MarkThirdPartyInvestmentEvent>(markThirdPartyInvestmentEvent);
    on<RemoveThirdPartyLedgerEntryEvent>(removeThirdPartyLedgerEntryEvent);
    on<UpdateThirdPartyLedgerEntryEvent>(updateThirdPartyLedgerEntryEvent);
    on<RemoveThirdPartyPersonEvent>(removeThirdPartyPersonEvent);
  }

  @override
  void add(HomeEvent event) {
    if (isClosed) return;
    super.add(event);
  }

  Future<Map<String, dynamic>?> _fetchJson(Uri uri) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _convertHoldingToPkr(
    ConvertHoldingToPkr event,
    Emitter<HomeState> emit,
  ) async {
    final bool connected = await connectionStatus();
    if (!connected) {
      emit(state.copyWith(status: 'error', message: 'Connect to internet'));
      return;
    }

    final List<Map<String, dynamic>> updated = List<Map<String, dynamic>>.from(
      state.savingsList,
    );
    final int index = updated.indexWhere(
      (item) => _mapString(item, 'id') == event.savingsId,
    );
    if (index == -1) return;

    final item = Map<String, dynamic>.from(updated[index]);
    final holdingType = _mapString(item, 'holdingType');

    if (holdingType == 'fx') {
      final currency = _mapString(item, 'currency');
      final double unitsRaw = item['units'] is num
          ? (item['units'] as num).toDouble()
          : double.tryParse(item['units']?.toString() ?? '') ?? 0.0;
      if (currency.isEmpty || unitsRaw <= 0) return;

      final uri = Uri.parse('https://open.er-api.com/v6/latest/$currency');
      final json = await _fetchJson(uri);
      final rates = json?['rates'];
      final pkrRate = rates is Map
          ? (rates['PKR'] is num
                ? (rates['PKR'] as num).toDouble()
                : double.tryParse(rates['PKR']?.toString() ?? ''))
          : null;
      if (pkrRate == null || pkrRate <= 0) {
        emit(state.copyWith(status: 'error', message: 'Rate fetch failed'));
        return;
      }

      final pkrValue = (unitsRaw * pkrRate).round();
      item['amount'] = pkrValue;
      item['pkrRate'] = pkrRate;
      item['convertedAt'] = DateTime.now().toIso8601String();
      updated[index] = item;
    } else if (holdingType == 'gold') {
      final double gramsRaw = item['grams'] is num
          ? (item['grams'] as num).toDouble()
          : double.tryParse(item['grams']?.toString() ?? '') ?? 0.0;
      final int karatRaw = item['karat'] is int
          ? item['karat'] as int
          : int.tryParse(item['karat']?.toString() ?? '') ?? 0;
      final double rate24k = event.goldRatePkrPerGram24k ?? 0.0;
      if (gramsRaw <= 0 || karatRaw <= 0 || rate24k <= 0) return;

      final pureGrams = gramsRaw * (karatRaw / 24.0);
      final pkrValue = (pureGrams * rate24k).round();
      item['amount'] = pkrValue;
      item['goldRate24kPerGramPkr'] = rate24k;
      item['convertedAt'] = DateTime.now().toIso8601String();
      updated[index] = item;
    } else {
      return;
    }

    final unique = removeDuplicates(updated);
    await storeList(unique, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: unique, status: 'success', message: ''));
    add(CalculateSavingsBalance());
  }

  static double _goldPureGrams(double grams, int karat) =>
      grams * (karat / 24.0);

  Map<String, dynamic> _goldHoldingFields({
    required double grams,
    required String weightUnit,
    required int karat,
    required double buyingPricePkr,
    required double sellingRate24kPerGramPkr,
    required String date,
  }) {
    final pureGrams = _goldPureGrams(grams, karat);
    final buyingRate = pureGrams > 0 ? buyingPricePkr / pureGrams : 0.0;
    return {
      'grams': grams,
      'weightUnit': weightUnit,
      'karat': karat,
      'buyingPricePkr': buyingPricePkr,
      'buyingRate24kPerGramPkr': buyingRate,
      'goldRate24kPerGramPkr': sellingRate24kPerGramPkr,
      'date': date,
      'amount': sellingRate24kPerGramPkr > 0
          ? (pureGrams * sellingRate24kPerGramPkr).round()
          : buyingPricePkr.round(),
    };
  }

  bool _goldInputValid(double grams, String weightUnit, int karat) {
    if (grams <= 0) return false;
    if (weightUnit != 'g' && weightUnit != 'tola') return false;
    return karat > 0 && karat <= 24;
  }

  /// Gold is reachable with no holding yet: the first save creates the row.
  Future<void> _createGoldHolding(
    CreateGoldHolding event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    if (!_goldInputValid(event.grams, event.weightUnit, event.karat)) return;

    final now = DateTime.now();
    final account =
        <String, dynamic>{
          'id': now.microsecondsSinceEpoch.toString(),
          'name': 'Gold',
          'logo': 'assets/images/banks/gold.png',
          'title': 'Gold',
          'holdingType': 'gold',
          'time': DateFormat('hh:mm a').format(now),
        }..addAll(
          _goldHoldingFields(
            grams: event.grams,
            weightUnit: event.weightUnit,
            karat: event.karat,
            buyingPricePkr: event.buyingPricePkr,
            sellingRate24kPerGramPkr: event.sellingRate24kPerGramPkr,
            date: event.date,
          ),
        );

    final updated = List<Map<String, dynamic>>.from(state.savingsList)
      ..add(account);
    final unique = removeDuplicates(updated);

    await storeList(unique, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: unique));
    add(CalculateSavingsBalance());
  }

  /// Rates are quoted for 24K, so the holding is scaled by its own purity.
  /// Savings carries what the gold would fetch today, not what it cost.
  Future<void> _updateGoldHolding(
    UpdateGoldHolding event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    if (event.grams <= 0 || event.karat <= 0 || event.karat > 24) return;

    final updated = List<Map<String, dynamic>>.from(state.savingsList);
    final index = updated.indexWhere(
      (item) => _mapString(item, 'id') == event.savingsId,
    );
    if (index == -1) return;

    final item = Map<String, dynamic>.from(updated[index]);
    if (_mapString(item, 'holdingType') != 'gold') return;

    final grams = event.grams;
    final karat = event.karat;
    final weightUnit = event.weightUnit ?? _mapString(item, 'weightUnit');
    final sellingRate = event.sellingRate24kPerGramPkr;
    final buyingPrice =
        event.buyingPricePkr ??
        _mapNum(item, 'buyingPricePkr') ??
        _goldPureGrams(grams, karat) * event.buyingRate24kPerGramPkr;

    item.addAll(
      _goldHoldingFields(
        grams: grams,
        weightUnit: weightUnit.isEmpty ? 'g' : weightUnit,
        karat: karat,
        buyingPricePkr: buyingPrice,
        sellingRate24kPerGramPkr: sellingRate,
        date: event.date ?? _mapString(item, 'date'),
      ),
    );

    final rateFetchedAt =
        event.rateFetchedAt ?? _mapString(item, 'goldRateFetchedAt');
    if (rateFetchedAt.isEmpty) {
      item.remove('goldRateFetchedAt');
    } else {
      item['goldRateFetchedAt'] = rateFetchedAt;
    }

    updated[index] = item;

    await storeList(updated, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: updated));
    add(CalculateSavingsBalance());
  }

  Future<void> _updateAllGoldRates(
    UpdateAllGoldRates event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty || event.rupeesPer24kGram <= 0) return;

    final updated = List<Map<String, dynamic>>.from(state.savingsList);
    var changed = false;
    for (var index = 0; index < updated.length; index++) {
      final item = updated[index];
      if (_mapString(item, 'holdingType') != 'gold') continue;
      final grams = _mapNum(item, 'grams') ?? 0.0;
      final karat = _mapInt(item, 'karat');
      if (grams <= 0 || karat <= 0) continue;

      updated[index] = Map<String, dynamic>.from(item)
        ..['goldRate24kPerGramPkr'] = event.rupeesPer24kGram
        ..['goldRateFetchedAt'] = event.fetchedAt
        ..['amount'] = (_goldPureGrams(grams, karat) * event.rupeesPer24kGram)
            .round();
      changed = true;
    }
    if (!changed) return;

    await storeList(updated, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: updated));
    add(CalculateSavingsBalance());
  }

  /// Committee ledger entries are stored positive with their direction in
  /// `type`; the row's `amount` is the net cash still tied up in the pot.
  int _committeeEntryValue(Map<String, dynamic> entry) {
    final magnitude = _mapInt(entry, 'amount').abs();
    return _mapString(entry, 'type') == 'payout' ? -magnitude : magnitude;
  }

  Future<void> _saveCommittees(
    List<Map<String, dynamic>> updated,
    Emitter<HomeState> emit,
  ) async {
    final unique = removeDuplicates(updated);
    await storeList(unique, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: unique));
    add(CalculateSavingsBalance());
  }

  /// The committee page can open before the home load finishes, so the stored
  /// list is the source of truth and state is only a fallback.
  Future<List<Map<String, dynamic>>> _savingsBase() async {
    final stored = await retrieveList('savings_key_${state.uuid}');
    return stored.isNotEmpty ? stored : state.savingsList;
  }

  Future<void> _createCommittee(
    CreateCommittee event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final name = event.name.trim();
    if (name.isEmpty || event.monthlyAmount <= 0 || event.totalMonths <= 0) {
      return;
    }
    if (event.payoutMonth < 1 || event.payoutMonth > event.totalMonths) return;

    final now = DateTime.now();
    final committee =
        <String, dynamic>{
          'id': now.microsecondsSinceEpoch.toString(),
          'name': name,
          'logo': 'assets/images/banks/committee.png',
          'title': name,
          'holdingType': 'bc',
          'monthlyAmount': event.monthlyAmount,
          'totalMonths': event.totalMonths,
          'payoutMonth': event.payoutMonth,
          'startDate': event.startDate,
          'amount': 0,
          'entries': <Map<String, dynamic>>[],
          'date': DateFormat('dd-MMMM-yyyy').format(now),
          'time': DateFormat('hh:mm a').format(now),
        };

    await _saveCommittees([...await _savingsBase(), committee], emit);
  }

  Future<void> _updateCommitteePlan(
    UpdateCommitteePlan event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final name = event.name.trim();
    if (name.isEmpty || event.monthlyAmount <= 0 || event.totalMonths <= 0) {
      return;
    }
    if (event.payoutMonth < 1 || event.payoutMonth > event.totalMonths) return;

    final updated = List<Map<String, dynamic>>.from(await _savingsBase());
    final index = updated.indexWhere(
      (item) =>
          _mapString(item, 'id') == event.savingsId &&
          _mapString(item, 'holdingType') == 'bc',
    );
    if (index == -1) return;

    final committee = Map<String, dynamic>.from(updated[index])
      ..['name'] = name
      ..['title'] = name
      ..['monthlyAmount'] = event.monthlyAmount
      ..['totalMonths'] = event.totalMonths
      ..['payoutMonth'] = event.payoutMonth
      ..['startDate'] = event.startDate;
    updated[index] = committee;

    await _saveCommittees(updated, emit);
  }

  Future<void> _recordCommitteeEntry(
    Emitter<HomeState> emit, {
    required String savingsId,
    required int amount,
    required String accountName,
    required String accountLogo,
    required String date,
    required bool payout,
  }) async {
    if (state.uuid.isEmpty || amount <= 0 || accountName.isEmpty) return;

    final updated = List<Map<String, dynamic>>.from(await _savingsBase());
    final index = updated.indexWhere(
      (item) =>
          _mapString(item, 'id') == savingsId &&
          _mapString(item, 'holdingType') == 'bc',
    );
    if (index == -1) return;

    final committee = Map<String, dynamic>.from(updated[index]);
    final entries = <Map<String, dynamic>>[
      for (final entry in (committee['entries'] as List? ?? const []))
        if (entry is Map) Map<String, dynamic>.from(entry),
    ];
    final now = DateTime.now();
    final stamp = date.trim().isEmpty
        ? DateFormat('dd-MMMM-yyyy').format(now)
        : date.trim();

    entries.add({
      'type': payout ? 'payout' : 'contribution',
      'amount': amount,
      'date': stamp,
      'account': accountName,
    });
    committee['entries'] = entries;
    committee['amount'] = entries.fold<int>(
      0,
      (total, entry) => total + _committeeEntryValue(entry),
    );
    updated[index] = committee;

    await _saveCommittees(updated, emit);

    add(
      AddAccountEvent(
        account: {
          'name': accountName,
          'logo': accountLogo,
          'title':
              '${payout ? 'BC payout' : 'BC'} - ${_mapString(committee, 'name')}',
          'amount': payout ? amount : -amount,
          'category': 'bc',
          'date': stamp,
          'time': DateFormat('hh:mm a').format(now),
        },
      ),
    );
  }

  Future<void> _committeeContribution(
    AddCommitteeContribution event,
    Emitter<HomeState> emit,
  ) => _recordCommitteeEntry(
    emit,
    savingsId: event.savingsId,
    amount: event.amount,
    accountName: event.accountName,
    accountLogo: event.accountLogo,
    date: event.date,
    payout: false,
  );

  Future<void> _committeePayout(
    AddCommitteePayout event,
    Emitter<HomeState> emit,
  ) => _recordCommitteeEntry(
    emit,
    savingsId: event.savingsId,
    amount: event.amount,
    accountName: event.accountName,
    accountLogo: event.accountLogo,
    date: event.date,
    payout: true,
  );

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

  double? _mapNum(Map<String, dynamic> map, String key) {
    final raw = map[key];
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '');
  }

  bool _isInvestmentEntry(Map<String, dynamic> tx) {
    return kInvestmentFundNames.contains(_mapString(tx, 'name'));
  }

  bool _isInvestmentProfitLossEntry(Map<String, dynamic> tx) {
    final title = _mapString(tx, 'title').trim().toLowerCase();
    return title == 'profit' || title == 'loss';
  }

  bool _isThirdPartyAccountEntry(Map<String, dynamic> tx) {
    final category = _mapString(tx, 'category').toLowerCase();
    if (category == 'third party' ||
        category == 'thirdparty' ||
        category == 'third_party') {
      return true;
    }
    final title = _mapString(tx, 'title').toLowerCase();
    if (title.contains('third party') ||
        title.contains('thirdparty') ||
        title.contains('3rd party')) {
      return true;
    }
    return false;
  }

  Map<String, dynamic> _accountMetaForName(String name) {
    final fromAll = state.allAccounts.firstWhere(
      (a) => _mapString(a, 'name') == name,
      orElse: () => const {},
    );
    if (fromAll.isNotEmpty) return fromAll;
    return const {'name': 'Cash', 'logo': 'assets/images/banks/cash.png'};
  }

  void _addThirdPartyAccountMovement({
    required String person,
    required String accountName,
    required int amount,
    required String title,
    required String thirdPartyType,
    required String date,
    required String time,
  }) {
    final meta = _accountMetaForName(accountName);
    add(
      AddAccountEvent(
        account: {
          'name': accountName,
          'logo': _mapString(meta, 'logo').isEmpty
              ? 'assets/images/banks/cash.png'
              : _mapString(meta, 'logo'),
          'amount': amount,
          'title': title,
          'category': 'third_party',
          'third_party_person': person,
          'third_party_type': thirdPartyType,
          'date': date,
          'time': time,
        },
      ),
    );
  }

  Future<void> _syncThirdPartyLedgerToAccounts(
    List<Map<String, dynamic>> ledger,
  ) async {
    if (state.uuid.isEmpty) return;
    final accounts = await retrieveList('account_key${state.uuid}');
    final updated = accounts
        .where((tx) => !_isThirdPartyAccountEntry(tx))
        .map((tx) => Map<String, dynamic>.from(tx))
        .toList();

    for (final entry in ledger) {
      final person = _mapString(entry, 'person');
      final type = _mapString(entry, 'type');
      final date = _mapString(entry, 'date');
      final time = _mapString(entry, 'time');
      final accountName = _mapString(entry, 'account', fallback: 'Cash');
      final amountRaw = _mapInt(entry, 'amount');
      if (person.isEmpty || type.isEmpty || date.isEmpty || time.isEmpty) {
        continue;
      }
      if (kThirdPartyMemoTypes.contains(type)) continue;
      final signedAmount = type == 'fund_in' ? amountRaw : -amountRaw.abs();

      final meta = _accountMetaForName(accountName);
      updated.add({
        'name': accountName,
        'logo': _mapString(meta, 'logo').isEmpty
            ? 'assets/images/banks/cash.png'
            : _mapString(meta, 'logo'),
        'amount': signedAmount,
        'title': type == 'fund_in'
            ? 'Third Party In - $person'
            : type == 'fund_out'
            ? 'Third Party Out - $person'
            : 'Third Party Expense - $person',
        'category': 'third_party',
        'third_party_person': person,
        'third_party_type': type,
        'date': date,
        'time': time,
      });
    }

    await storeList(updated, 'account_key${state.uuid}');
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
      if (txTitleLower.contains('third party') ||
          txTitleLower.contains('thirdparty') ||
          txTitleLower.contains('3rd party')) {
        continue;
      }

      // Skip investment category
      final category = _mapString(tx, 'category').toLowerCase();
      if (category == 'investment' ||
          category == 'third party' ||
          category == 'thirdparty' ||
          category == 'loan' ||
          category == 'bc' ||
          category == 'payable' ||
          category == 'receivable') {
        continue;
      }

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

  FutureOr<void> viewSalaryObscure(
    ViewSalaryObscure event,
    Emitter<HomeState> emit,
  ) async {
    if (state.isSalaryObscure) {
      bool isAuthenticated = await Auth().authenticateViaDeviceCredentials();
      if (isAuthenticated) {
        emit(state.copyWith(isSalaryObscure: event.isSalaryObscure));
      }
    } else {
      emit(state.copyWith(isSalaryObscure: event.isSalaryObscure));
    }
  }

  Future<void> animateToValueDouble(
    double balance,
    String valueKey,
    Emitter<HomeState> emit,
  ) async {
    final double target = balance.isFinite ? balance.clamp(0.0, 1.0) : 0.0;
    const int steps = 20;
    for (int step = 1; step <= steps; step++) {
      await Future.delayed(const Duration(milliseconds: 8));
      final double i = target * (step / steps);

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
    if (balance <= 0) return;
    const int steps = 24;
    for (int step = 1; step <= steps; step++) {
      await Future.delayed(const Duration(milliseconds: 4));
      final int i = ((balance * step) / steps).round();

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

    final double earnedRatio = state.salary > 0
        ? totalEarned / state.salary
        : 0;
    final double spentRatio = totalEarned > 0
        ? monthlyExpense / totalEarned
        : 0;
    final double budgetRatio = state.salary > 0
        ? (state.salary - state.tempBalance) / state.salary
        : 0;

    emit(
      state.copyWith(
        balanceValue: state.tempBalance,
        expenseValue: monthlyExpense,
        cashFlowEarnedValue: earnedRatio,
        cashFlowSpentValue: spentRatio,
        budgetValue: budgetRatio,
      ),
    );

    if (monthlyExpense != 0 || totalEarned != 0) {
      final List<Future<void>> animations = [
        animateToValueDouble(earnedRatio, 'cashFlowEarnedValue', emit),
        animateToValueDouble(spentRatio, 'cashFlowSpentValue', emit),
        animateToValueDouble(budgetRatio, 'budgetValue', emit),
        animateToValueDouble((417000 - 105000) / 417000, 'debtOwedValue', emit),
        animateToValueDouble(105000 / 417000, 'debtPaidValue', emit),
      ];

      if (state.tempBalance > 0) {
        animations.add(animateToValueInt(state.tempBalance, 'balance', emit));
      }
      if (monthlyExpense > 0) {
        animations.add(animateToValueInt(monthlyExpense, 'expense', emit));
      }

      await Future.wait(animations);

      emit(
        state.copyWith(
          balanceValue: state.tempBalance,
          expenseValue: monthlyExpense,
          cashFlowEarnedValue: earnedRatio,
          cashFlowSpentValue: spentRatio,
          budgetValue: budgetRatio,
        ),
      );
    } else {
      await Future.wait([
        animateToValueDouble(1, 'debtOwedValue', emit),
        animateToValueDouble(105000 / 417000, 'debtPaidValue', emit),
      ]);
      emit(
        state.copyWith(
          balanceValue: state.tempBalance,
          expenseValue: monthlyExpense,
          cashFlowEarnedValue: earnedRatio,
          cashFlowSpentValue: spentRatio,
          budgetValue: budgetRatio,
        ),
      );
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
    final DateFormat salaryDayFormat = DateFormat('dd-MMMM-yyyy');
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
          aggregatedHeldAccountsList: [],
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
          accountDate = salaryDayFormat.parse(salaryDate);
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
        expenseDate = salaryDayFormat.parse(dateString);
      } catch (_) {
        return false;
      }

      // Define the start and end date for the filtering range
      DateTime startDate = DateTime(2024, 8, 9); // 10-August-2024
      DateTime endDate = DateTime(2024, 9, 8); // 9-September-2024

      return expenseDate.isAfter(startDate.subtract(const Duration(days: 1))) &&
          expenseDate.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();

    final DateFormat dateFormat = salaryDayFormat;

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

    DateTime accountDay(Map<String, dynamic> row) {
      final dateString = _mapString(row, 'date');
      if (dateString.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0);
      try {
        return dateFormat.parse(dateString);
      } catch (_) {
        return DateTime.fromMillisecondsSinceEpoch(0);
      }
    }

    final sortedAccountRows = _sortedByDate(
      myAllAccounts,
      accountDay,
      descending: false,
    );
    myAllAccounts
      ..clear()
      ..addAll(sortedAccountRows);
    final sortedInvestmentRows = _sortedByDate(
      myInvestments,
      accountDay,
      descending: false,
    );
    myInvestments
      ..clear()
      ..addAll(sortedInvestmentRows);
    int loanBalance;
    loanBalance = await calculateTotalAmount(
      expenseList.where((expense) {
        return expense['name'] == 'Loan';
      }).toList(),
    );

    loanBalance = state.debtPaid + loanBalance;

    int profitBalance = await calculateTotalAmount(
      myInvestments.where((account) {
        return _isInvestmentProfitLossEntry(account);
      }).toList(),
    );
    int salary = await calculateSalary(myAllAccounts);
    int investmentBalance = await calculateTotalAmount(myInvestments);
    int expenseValue = await calculateTotalAmount(filteredExpenses);
    final ownedAccounts = myAllAccounts
        .where((tx) => !_isThirdPartyAccountEntry(tx))
        .toList();
    var aggregatedResults = await aggregateAccountList(ownedAccounts);

    // Assign the lists from the result
    List<Map<String, dynamic>> aggregatedAccounts =
        aggregatedResults['firstList']!;

    // Own + entrusted money per account, so cards and totals never disagree.
    List<Map<String, dynamic>> aggregatedHeldAccounts =
        (await aggregateAccountList(myAllAccounts))['firstList']!;

    List<Map<String, dynamic>> aggregatedExpenses = await aggregateList(
      expenseList,
    );
    List<Map<String, dynamic>> aggregatedInvestments = await aggregateList(
      myInvestments,
    );
    // Use the default allAccounts list from HomeState which already has all possible accounts
    final defaultAllAccounts = [
      {"name": "Cash", "logo": "assets/images/banks/cash.png"},
      {"name": "Bank Al Habib", "logo": "assets/images/banks/bahl.png"},
      {"name": "Naya Pay", "logo": "assets/images/banks/nayapay.png"},
      {"name": "Allied Bank", "logo": "assets/images/banks/abl.png"},
      {"name": "Al Meezan", "logo": "assets/images/banks/almeezan.png"},
      {"name": "Habib Bank", "logo": "assets/images/banks/hbl.png"},
      {"name": "Standard Chattered", "logo": "assets/images/banks/sc.png"},
      {"name": "Jazz Cash", "logo": "assets/images/banks/jazzcash.png"},
      {"name": "Soneri Bank", "logo": "assets/images/banks/soneri.png"},
      {"name": "Meezan Bank", "logo": "assets/images/banks/meezanbank.png"},
      {"name": "United Bank Limited", "logo": "assets/images/banks/ubl.png"},
      {"name": "Easy Paisa", "logo": "assets/images/banks/easypaisa.png"},
      {"name": "Faysal Bank", "logo": "assets/images/banks/faysal.png"},
      {"name": "Natianal Bank", "logo": "assets/images/banks/nbp.png"},
      {"name": "Sada Pay", "logo": "assets/images/banks/sadapay.png"},
      {"name": "Pak Qatar", "logo": "assets/images/banks/pakqatar.png"},
      {"name": "Pounds", "logo": "assets/images/banks/pounds.png"},
    ];
    final updatedAccounts = sortListByName(defaultAllAccounts);
    balance = await calculateTotalAmount(ownedAccounts);
    List<Map<String, dynamic>> sortedAllExpenseList = sortListByName(
      state.allExpenses,
    );
    List<Map<String, dynamic>> sortedMyExpenseList = sortListByName(
      expenseList,
    );
    emit(
      state.copyWith(
        allAccounts: updatedAccounts,
        selectedAccount: 'Bank Al Habib',
        myExpenses: sortedMyExpenseList,
        selectedExpense: sortedAllExpenseList[0]["name"],
        filteredExpenseList: aggregatedExpenses,
        myAccounts: list,
        aggregatedAccountsList: aggregatedAccounts,
        aggregatedHeldAccountsList: aggregatedHeldAccounts,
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

      const String recoveryKey = 'recovery_bahl_almeezan_60000_20260922_v2';
      final bool recoveryDone = prefs.getBool(recoveryKey) ?? false;
      if (!recoveryDone && token.isNotEmpty && !isDemoAccount(token)) {
        final List<Map<String, dynamic>> accounts = await retrieveList(
          'account_key$token',
        );
        final DateTime now = DateTime.now();
        final String dateStr = DateFormat('dd-MMMM-yyyy').format(now);
        final String timeStr = DateFormat('hh:mm a').format(now);
        const int correctAmount = 60000;

        List<Map<String, dynamic>> cleaned = accounts.where((tx) {
          final String name = _mapString(tx, 'name');
          final String title = _mapString(tx, 'title');
          final int amount = _mapInt(tx, 'amount');
          final String d = _mapString(tx, 'date');
          if (d != dateStr) return true;
          if (name == 'Bank Al Habib' &&
              title == 'Transfer to Al Meezan' &&
              amount == -6000) {
            return false;
          }
          if (name == 'Al Meezan' &&
              title == 'Received from Bank Al Habib' &&
              amount == 6000) {
            return false;
          }
          return true;
        }).toList();

        bool hasBankDeduction = cleaned.any(
          (tx) =>
              _mapString(tx, 'name') == 'Bank Al Habib' &&
              _mapInt(tx, 'amount') == -correctAmount &&
              _mapString(tx, 'title') == 'Transfer to Al Meezan' &&
              _mapString(tx, 'date') == dateStr,
        );

        bool hasAlMeezanDeposit = cleaned.any(
          (tx) =>
              _mapString(tx, 'name') == 'Al Meezan' &&
              _mapInt(tx, 'amount') == correctAmount &&
              _mapString(tx, 'title') == 'Received from Bank Al Habib' &&
              _mapString(tx, 'date') == dateStr,
        );

        if (!hasBankDeduction || !hasAlMeezanDeposit) {
          final updated = List<Map<String, dynamic>>.from(cleaned);
          if (!hasBankDeduction) {
            updated.add({
              'name': 'Bank Al Habib',
              'title': 'Transfer to Al Meezan',
              'logo': 'assets/images/banks/bahl.png',
              'amount': -correctAmount,
              'balance': 0,
              'date': dateStr,
              'time': timeStr,
            });
          }
          if (!hasAlMeezanDeposit) {
            updated.add({
              'name': 'Al Meezan',
              'title': 'Received from Bank Al Habib',
              'logo': 'assets/images/banks/almeezan.png',
              'amount': correctAmount,
              'balance': 0,
              'date': dateStr,
              'time': timeStr,
              'category': 'investment',
            });
          }
          await storeList(updated, 'account_key$token');
          debugPrint(
            'Recovery: Added missing transfer entries for Bank Al Habib -> Al Meezan ($correctAmount Rs)',
          );
        }
        await prefs.setBool(recoveryKey, true);
      }

      // One-off: payables booked before delete could reverse them left
      // Rs. 10,500 sitting in Bank Al Habib.
      const String payableCorrectionKey = 'correction_bahl_payables_10500';
      if (token.isNotEmpty &&
          !isDemoAccount(token) &&
          !(prefs.getBool(payableCorrectionKey) ?? false)) {
        final accountRows = await retrieveList('account_key$token');
        final payableRows = await retrieveList('payable_key$token');

        final bookedByPerson = <String, int>{};
        for (final row in accountRows) {
          final title = _mapString(row, 'title');
          if (_mapString(row, 'name') != 'Bank Al Habib' ||
              !title.startsWith('Payable booked - ')) {
            continue;
          }
          final person = title.substring('Payable booked - '.length);
          bookedByPerson[person] =
              (bookedByPerson[person] ?? 0) + _mapInt(row, 'amount');
        }

        final unsettled = payableRows.where((payable) {
          final booked = bookedByPerson[_mapString(payable, 'name')];
          return booked != null && _mapInt(payable, 'amount').abs() == booked;
        }).toList();
        final total = unsettled.fold<int>(
          0,
          (running, payable) => running + _mapInt(payable, 'amount').abs(),
        );

        if (total == 10500) {
          final now = DateTime.now();
          await storeList(
            List<Map<String, dynamic>>.from(accountRows)..add({
              'name': 'Bank Al Habib',
              'logo': 'assets/images/banks/bahl.png',
              'title': 'Payables reversed',
              'amount': -10500,
              'category': 'payable',
              'date': DateFormat('dd-MMMM-yyyy').format(now),
              'time': DateFormat('hh:mm a').format(now),
            }),
            'account_key$token',
          );
          await storeList(
            payableRows
                .where((payable) => !unsettled.contains(payable))
                .toList(),
            'payable_key$token',
          );
          debugPrint(
            'Correction: removed Rs. 10,500 payables from Bank Al Habib',
          );
        } else {
          debugPrint(
            'Correction skipped: Bank Al Habib has Rs. $total of unsettled payables',
          );
        }
        await prefs.setBool(payableCorrectionKey, true);
      }

      // One-off (2026-10-15): the reversal-row cleanup that ran earlier today
      // stripped rows that were load-bearing — they compensated this pair
      // force-added by the September recovery block (Bank Al Habib -60,000 /
      // Al Meezan +60,000). With the compensation gone, Bank Al Habib showed
      // -55,100 instead of the real 4,900. The transfer never actually
      // happened, so remove the phantom pair instead. Self-verifies: Bank Al
      // Habib must equal 4,900 afterwards, otherwise the change is reverted.
      const String recoveryPairKey = 'correction_bahl_recovery_60000_20261015';
      if (token.isNotEmpty &&
          !isDemoAccount(token) &&
          !(prefs.getBool(recoveryPairKey) ?? false)) {
        final accountRows = await retrieveList('account_key$token');
        const invNames = {'Al Meezan', 'Pak Qatar'};

        final bahlBefore = _balanceForAccountInList(
          accountRows,
          'Bank Al Habib',
        );
        var invBefore = 0;
        for (final row in accountRows) {
          if (invNames.contains(_mapString(row, 'name'))) {
            invBefore += _mapInt(row, 'amount');
          }
        }

        final toRemove = <Map<String, dynamic>>[];
        for (final row in accountRows) {
          if (_mapString(row, 'name') != 'Bank Al Habib' ||
              _mapString(row, 'title') != 'Transfer to Al Meezan' ||
              _mapInt(row, 'amount') != -60000) {
            continue;
          }
          final stamp = '${_mapString(row, 'date')}|${_mapString(row, 'time')}';
          final hasPair = accountRows.any(
            (other) =>
                !identical(other, row) &&
                invNames.contains(_mapString(other, 'name')) &&
                _mapString(other, 'title') == 'Received from Bank Al Habib' &&
                _mapInt(other, 'amount') == 60000 &&
                '${_mapString(other, 'date')}|${_mapString(other, 'time')}' ==
                    stamp,
          );
          if (hasPair) toRemove.add(row);
        }

        if (toRemove.isNotEmpty) {
          final kept = accountRows
              .where((row) => !toRemove.contains(row))
              .toList();
          await storeList(kept, 'account_key$token');
          final bahlAfter = _balanceForAccountInList(
            await retrieveList('account_key$token'),
            'Bank Al Habib',
          );
          if (bahlAfter != 4900) {
            await storeList(accountRows, 'account_key$token');
            debugPrint(
              'Correction REVERTED: removed ${toRemove.length} Rs. 60,000 recovery row(s) but Bank Al Habib = $bahlAfter (expected 4900)',
            );
          } else {
            debugPrint(
              'Correction: removed ${toRemove.length} phantom Rs. 60,000 recovery rows. Bank Al Habib $bahlBefore -> $bahlAfter, investments $invBefore -> ${invBefore - 60000 * toRemove.length}',
            );
          }
        } else {
          debugPrint(
            'Correction skipped: no paired Rs. 60,000 recovery rows found (Bank Al Habib = $bahlBefore)',
          );
        }
        await prefs.setBool(recoveryPairKey, true);
      }

      // One-off v3 (2026-10-15): removes the phantom Bank Al Habib -60,000
      // row that the September recovery block force-added without a matching
      // Al Meezan deposit. v2's strict filters found nothing, so this pass is
      // deliberately loose (any -60,000 BAHL row without a same-stamp +60,000
      // investment partner) and surfaces its outcome as a message instead of
      // only a log. Bank Al Habib must equal 4,900 afterwards, else revert.
      const String phantomKey = 'correction_bahl_phantom_60000_20261015_v3';
      if (token.isNotEmpty &&
          !isDemoAccount(token) &&
          !(prefs.getBool(phantomKey) ?? false)) {
        final accountRows = await retrieveList('account_key$token');
        const invNames = {'Al Meezan', 'Pak Qatar'};
        final bahlBefore = _balanceForAccountInList(
          accountRows,
          'Bank Al Habib',
        );

        bool isPaired(Map<String, dynamic> row) {
          final stamp = '${_mapString(row, 'date')}|${_mapString(row, 'time')}';
          return accountRows.any(
            (other) =>
                !identical(other, row) &&
                invNames.contains(_mapString(other, 'name')) &&
                _mapInt(other, 'amount') == 60000 &&
                '${_mapString(other, 'date')}|${_mapString(other, 'time')}' ==
                    stamp,
          );
        }

        List<Map<String, dynamic>> findCandidates(bool strictTitle) {
          final found = <Map<String, dynamic>>[];
          for (final row in accountRows) {
            if (_mapString(row, 'name') != 'Bank Al Habib') continue;
            if (_mapInt(row, 'amount') != -60000) continue;
            if (strictTitle &&
                _mapString(row, 'title') != 'Transfer to Al Meezan') {
              continue;
            }
            if (!isPaired(row)) found.add(row);
          }
          return found;
        }

        var toRemove = findCandidates(true);
        if (toRemove.isEmpty) toRemove = findCandidates(false);

        String outcome;
        String outcomeStatus;
        if (bahlBefore == 4900) {
          outcomeStatus = 'success';
          outcome = 'Bank Al Habib already correct (4,900)';
        } else if (toRemove.isEmpty) {
          outcomeStatus = 'error';
          outcome =
              'v3: no unpaired -60,000 BAHL row found. BAHL = $bahlBefore, target 4,900, delta = ${4900 - bahlBefore}';
        } else {
          final kept = accountRows
              .where((row) => !toRemove.contains(row))
              .toList();
          await storeList(kept, 'account_key$token');
          final bahlAfter = _balanceForAccountInList(
            await retrieveList('account_key$token'),
            'Bank Al Habib',
          );
          final dates = toRemove
              .map((r) => '${_mapString(r, 'date')} ${_mapString(r, 'time')}')
              .join('; ');
          if (bahlAfter == 4900) {
            outcomeStatus = 'success';
            outcome =
                'v3 FIXED: Bank Al Habib $bahlBefore -> 4,900 (removed ${toRemove.length} phantom row(s): $dates)';
          } else {
            await storeList(accountRows, 'account_key$token');
            outcomeStatus = 'error';
            outcome =
                'v3 REVERTED: removed ${toRemove.length} row(s) ($dates) but BAHL = $bahlAfter, target 4,900';
          }
        }
        debugPrint('Correction v3: $outcome');
        emit(state.copyWith(status: outcomeStatus, message: outcome));
        await prefs.setBool(phantomKey, true);
      }

      // One-off v4 (2026-10-15): Bank Al Habib still carries the Rs. 60,000
      // deduction booked on 22-September-2026 that has no investment deposit
      // behind it. v2/v3 only removed rows whose partner shared the exact
      // date+time stamp, and both demanded a fixed 4,900 ending balance, so a
      // row could escape while the one-shot flag was consumed. This pass pairs
      // on the day alone — stricter, so fewer rows qualify — and self-verifies
      // by delta: the balance must rise by exactly 60,000, else revert.
      const String phantomV4Key = 'correction_bahl_phantom_60000_20261015_v4';
      if (token.isNotEmpty &&
          !isDemoAccount(token) &&
          !(prefs.getBool(phantomV4Key) ?? false)) {
        final accountRows = await retrieveList('account_key$token');
        const invNames = {'Al Meezan', 'Pak Qatar'};
        final bahlBefore = _balanceForAccountInList(
          accountRows,
          'Bank Al Habib',
        );

        // Single pass: a day that already holds a Rs. 60,000 investment deposit
        // means the matching deduction was a real transfer, not a phantom.
        final fundedDays = <String>{};
        final deductions = <Map<String, dynamic>>[];
        for (final row in accountRows) {
          final amount = _mapInt(row, 'amount');
          final name = _mapString(row, 'name');
          if (amount == 60000 && invNames.contains(name)) {
            fundedDays.add(_mapString(row, 'date'));
          } else if (amount == -60000 && name == 'Bank Al Habib') {
            deductions.add(row);
          }
        }

        final unpaired = deductions
            .where((row) => !fundedDays.contains(_mapString(row, 'date')))
            .toList();

        final on22Sep = unpaired.where((row) {
          final date = _mapString(row, 'date').toLowerCase();
          return date.startsWith('22') &&
              date.contains('september') &&
              date.contains('2026');
        }).toList();

        // Act only on an unambiguous single row: the 22-Sep one if it is
        // uniquely that date, otherwise only if the ledger has exactly one
        // unpaired Rs. 60,000 deduction in total.
        final target = on22Sep.length == 1
            ? on22Sep
            : (unpaired.length == 1 ? unpaired : <Map<String, dynamic>>[]);

        String? outcome;
        String? outcomeStatus;
        if (target.isEmpty) {
          if (bahlBefore < 0) {
            outcomeStatus = 'error';
            outcome =
                'v4 skipped: BAHL $bahlBefore, ${deductions.length} Rs. 60,000 deduction row(s), ${unpaired.length} unpaired (needed exactly 1)';
          }
        } else {
          final kept = accountRows
              .where((row) => !target.contains(row))
              .toList();
          await storeList(kept, 'account_key$token');
          final bahlAfter = _balanceForAccountInList(
            await retrieveList('account_key$token'),
            'Bank Al Habib',
          );
          if (bahlAfter == bahlBefore + 60000) {
            outcomeStatus = 'success';
            outcome =
                'v4 FIXED: Bank Al Habib $bahlBefore -> $bahlAfter (removed ${_mapString(target.first, 'title')} ${_mapString(target.first, 'date')})';
          } else {
            await storeList(accountRows, 'account_key$token');
            outcomeStatus = 'error';
            outcome =
                'v4 REVERTED: Bank Al Habib became $bahlAfter, expected ${bahlBefore + 60000}';
          }
        }
        debugPrint(
          'Correction v4: ${outcome ?? 'Bank Al Habib $bahlBefore, no action'}',
        );
        if (outcome != null) {
          emit(state.copyWith(status: outcomeStatus, message: outcome));
        }
        await prefs.setBool(phantomV4Key, true);
      }

      // One-off v6 (2026-10-15): Pak Qatar reports Rs. 460,000 invested against
      // Rs. 140,000 withdrawn, but Rs. 10,000 left the fund on 06-April-2026
      // and went straight back in on 07-April-2026, so the net is right while
      // both gross figures are inflated by 10,000. Removes those two rows plus
      // their counterpart rows in Bank Al Habib, verifying by delta: invested
      // and withdrawn must each fall by exactly 10,000 and no account balance
      // may move, otherwise the list is restored. v5's same-day rule never
      // matched this pair, so it is replaced rather than extended.
      const String pakQatarKey = 'correction_pakqatar_inout_10000_v6';
      if (token.isNotEmpty &&
          !isDemoAccount(token) &&
          !(prefs.getBool(pakQatarKey) ?? false)) {
        const String fund = 'Pak Qatar';
        const String source = 'Bank Al Habib';
        const int slip = 10000;
        final accountRows = await retrieveList('account_key$token');

        int grossOf(List<Map<String, dynamic>> rows, bool deposits) {
          var total = 0;
          for (final row in rows) {
            if (_mapString(row, 'name') != fund) continue;
            if (_isInvestmentProfitLossEntry(row)) continue;
            final amount = _mapInt(row, 'amount');
            if (deposits && amount > 0) total += amount;
            if (!deposits && amount < 0) total -= amount;
          }
          return total;
        }

        Map<String, int> balancesOf(List<Map<String, dynamic>> rows) {
          final totals = <String, int>{};
          for (final row in rows) {
            final name = _mapString(row, 'name');
            if (name.isEmpty) continue;
            totals[name] = (totals[name] ?? 0) + _mapInt(row, 'amount');
          }
          return totals;
        }

        bool sameStamp(Map<String, dynamic> a, Map<String, dynamic> b) =>
            _mapString(a, 'date') == _mapString(b, 'date') &&
            _mapString(a, 'time') == _mapString(b, 'time');

        // An investment names its source account in the title; a withdrawal
        // does not, so fall back to the credit row it was paired with.
        String? sourceOf(Map<String, dynamic> row) {
          final prefix = _mapInt(row, 'amount') > 0
              ? 'Received from '
              : 'Transfer to ';
          final title = _mapString(row, 'title');
          if (title.startsWith(prefix)) {
            return title.substring(prefix.length).trim();
          }
          for (final other in accountRows) {
            if (identical(other, row)) continue;
            if (_mapString(other, 'name') == fund) continue;
            if (_mapString(other, 'title') != 'Received from $fund') continue;
            if (_mapInt(other, 'amount') != slip) continue;
            if (!sameStamp(other, row)) continue;
            return _mapString(other, 'name');
          }
          return null;
        }

        Map<String, dynamic>? counterpartOf(
          Map<String, dynamic> row,
          String? source,
        ) {
          if (source == null) return null;
          final expectedTitle = _mapInt(row, 'amount') > 0
              ? 'Transfer to $fund'
              : 'Received from $fund';
          for (final other in accountRows) {
            if (identical(other, row)) continue;
            if (_mapString(other, 'name') != source) continue;
            if (_mapString(other, 'title') != expectedTitle) continue;
            if (_mapInt(other, 'amount') != -_mapInt(row, 'amount')) continue;
            if (!sameStamp(other, row)) continue;
            return other;
          }
          return null;
        }

        bool onAprilDay(Map<String, dynamic> row, int day) {
          final parts = _mapString(row, 'date').split('-');
          return parts.length == 3 &&
              parts[0] == day.toString().padLeft(2, '0') &&
              parts[1].toLowerCase() == 'april' &&
              parts[2] == '2026';
        }

        final deposits = accountRows.where((row) {
          return _mapString(row, 'name') == fund &&
              _mapInt(row, 'amount') == slip &&
              _mapString(row, 'title') == 'Received from $source' &&
              onAprilDay(row, 7);
        }).toList();
        final takeOuts = accountRows.where((row) {
          return _mapString(row, 'name') == fund &&
              _mapInt(row, 'amount') == -slip &&
              _mapString(row, 'title') == 'Withdrawal' &&
              onAprilDay(row, 6);
        }).toList();

        final investedBefore = grossOf(accountRows, true);
        final withdrawnBefore = grossOf(accountRows, false);

        String outcome;
        String outcomeStatus;
        if (deposits.length != 1 || takeOuts.length != 1) {
          outcomeStatus = 'error';
          outcome =
              'v6 skipped: $fund has ${deposits.length} Rs. $slip deposits on '
              '07-April and ${takeOuts.length} withdrawals on 06-April, '
              'invested $investedBefore, withdrawn $withdrawnBefore';
        } else {
          final dep = deposits.single;
          final out = takeOuts.single;
          final depCounter = counterpartOf(dep, source);
          final outCounter = counterpartOf(out, sourceOf(out));
          if ((depCounter == null) != (outCounter == null)) {
            outcomeStatus = 'error';
            outcome =
                'v6 skipped: only one side of the Rs. $slip pair still has its counterpart row';
          } else {
            final toRemove = <Map<String, dynamic>>[
              dep,
              out,
              if (depCounter != null) depCounter,
              if (outCounter != null) outCounter,
            ];
            final balancesBefore = balancesOf(accountRows);
            await storeList(
              accountRows.where((row) => !toRemove.contains(row)).toList(),
              'account_key$token',
            );
            final after = await retrieveList('account_key$token');
            final investedAfter = grossOf(after, true);
            final withdrawnAfter = grossOf(after, false);
            final balancesAfter = balancesOf(after);
            final moved = <String>[
              for (final e in balancesBefore.entries)
                if (balancesAfter[e.key] != e.value)
                  '${e.key} ${e.value}->${balancesAfter[e.key]}',
              for (final e in balancesAfter.entries)
                if (!balancesBefore.containsKey(e.key)) '${e.key} ->${e.value}',
            ].join(', ');
            if (investedAfter == investedBefore - slip &&
                withdrawnAfter == withdrawnBefore - slip &&
                moved.isEmpty) {
              outcomeStatus = 'success';
              outcome =
                  'v6 FIXED: $fund invested $investedBefore -> $investedAfter, withdrawn $withdrawnBefore -> $withdrawnAfter';
            } else {
              await storeList(accountRows, 'account_key$token');
              outcomeStatus = 'error';
              outcome =
                  'v6 REVERTED: invested $investedAfter, withdrawn $withdrawnAfter${moved.isEmpty ? '' : ', balances moved: $moved'}';
            }
          }
        }
        debugPrint('Correction v6: $outcome');
        emit(state.copyWith(status: outcomeStatus, message: outcome));
        await prefs.setBool(pakQatarKey, true);
      }

      // One-off: Mom's Rs. 16,000 is old money that already sits in the
      // account balances, so the payable is booked without a cash row. The
      // row carries no booking account, which is how the ledger marks an entry
      // that never moved money, so deleting it later reverses nothing.
      const String momPayableKey = 'correction_mom_payable_16000';
      if (token.isNotEmpty &&
          !isDemoAccount(token) &&
          !(prefs.getBool(momPayableKey) ?? false)) {
        final payableRows = await retrieveList('payable_key$token');
        final alreadyBooked = payableRows.any(
          (payable) =>
              _mapString(payable, 'name').trim().toLowerCase() == 'mom' &&
              _ledgerCategory(payable, 'payable') == 'payable',
        );
        if (!alreadyBooked) {
          final now = DateTime.now();
          payableRows.add({
            'id': now.microsecondsSinceEpoch.toString(),
            'name': 'Mom',
            'amount': -16000,
            'category': 'payable',
            'date': DateFormat('dd-MMMM-yyyy').format(now),
            'time': DateFormat('hh:mm a').format(now),
          });
          await storeList(payableRows, 'payable_key$token');
          debugPrint(
            'Correction: booked Rs. 16,000 payable to Mom, no cash row',
          );
        }
        await prefs.setBool(momPayableKey, true);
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
    if (isDemoAccount(token)) return;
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

  bool _isSameExpenseRecord(
    Map<String, dynamic> left,
    Map<String, dynamic> right,
  ) {
    return _mapString(left, 'title') == _mapString(right, 'title') &&
        _mapString(left, 'name') == _mapString(right, 'name') &&
        _mapString(left, 'account') == _mapString(right, 'account') &&
        _mapInt(left, 'amount') == _mapInt(right, 'amount') &&
        _mapString(left, 'date') == _mapString(right, 'date') &&
        _mapString(left, 'time') == _mapString(right, 'time');
  }

  bool _isLinkedAccountExpenseRecord(
    Map<String, dynamic> accountTx,
    Map<String, dynamic> expense,
  ) {
    return _mapString(accountTx, 'name') == _mapString(expense, 'account') &&
        _mapString(accountTx, 'title') == _mapString(expense, 'name') &&
        _mapInt(accountTx, 'amount') == -_mapInt(expense, 'amount') &&
        _mapString(accountTx, 'date') == _mapString(expense, 'date') &&
        _mapString(accountTx, 'time') == _mapString(expense, 'time');
  }

  int _balanceForAccountInList(
    List<Map<String, dynamic>> accounts,
    String accountName,
  ) {
    int total = 0;
    for (final tx in accounts) {
      if (_mapString(tx, 'name') != accountName) continue;
      total += _mapInt(tx, 'amount');
    }
    return total;
  }

  FutureOr<void> updateExpenseEvent(
    UpdateExpenseEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;

    final updatedExpenses = List<Map<String, dynamic>>.from(state.myExpenses);
    final expenseIndex = updatedExpenses.indexWhere(
      (expense) => _isSameExpenseRecord(expense, event.originalExpense),
    );
    if (expenseIndex == -1) return;

    updatedExpenses[expenseIndex] = Map<String, dynamic>.from(
      event.updatedExpense,
    );

    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts);
    final accountIndex = updatedAccounts.indexWhere(
      (accountTx) =>
          _isLinkedAccountExpenseRecord(accountTx, event.originalExpense),
    );

    final updatedAccountName = _mapString(
      event.updatedExpense,
      'account',
      fallback: 'Cash',
    );
    final updatedCategory = _mapString(event.updatedExpense, 'name');
    final updatedAmount = _mapInt(event.updatedExpense, 'amount');
    final updatedDate = _mapString(event.updatedExpense, 'date');
    final updatedTime = _mapString(event.updatedExpense, 'time');

    final accountMeta = _accountMetaForName(updatedAccountName);
    final newAccountEntry = {
      'name': updatedAccountName,
      'logo': _mapString(accountMeta, 'logo').isEmpty
          ? 'assets/images/banks/cash.png'
          : _mapString(accountMeta, 'logo'),
      'title': updatedCategory,
      'amount': -updatedAmount,
      'date': updatedDate,
      'time': updatedTime,
    };

    if (accountIndex != -1) {
      updatedAccounts[accountIndex] = newAccountEntry;
    } else {
      updatedAccounts.add(newAccountEntry);
    }

    final newBalance = _balanceForAccountInList(
      updatedAccounts,
      updatedAccountName,
    );
    if (accountIndex != -1) {
      updatedAccounts[accountIndex]['balance'] = newBalance;
    } else {
      updatedAccounts.last['balance'] = newBalance;
    }

    await storeList(updatedExpenses, 'expense_key${state.uuid}');
    await storeList(updatedAccounts, 'account_key${state.uuid}');

    emit(
      state.copyWith(myExpenses: updatedExpenses, myAccounts: updatedAccounts),
    );
    add(ShowAccountsEvent());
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

    // Parse each timestamp once. Building a DateFormat inside the comparator
    // meant one parser per comparison, which blocked the UI thread for seconds
    // while the home screen opened a long history.
    final DateFormat sortFormat = DateFormat('dd-MMMM-yyyy hh:mm a');
    combinedList = _sortedByDate(
      combinedList,
      (row) => _rowTimestamp(sortFormat, row),
      descending: true,
    );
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

  DateTime _rowTimestamp(DateFormat format, Map<String, dynamic> row) {
    final dateString = _mapString(row, 'date');
    final timeString = _mapString(row, 'time');
    if (dateString.isEmpty || timeString.isEmpty) return DateTime(1970);
    try {
      return format.parse('$dateString $timeString');
    } catch (_) {
      return DateTime(1970);
    }
  }

  List<Map<String, dynamic>> _sortedByDate(
    List<Map<String, dynamic>> rows,
    DateTime Function(Map<String, dynamic> row) key, {
    required bool descending,
  }) {
    final List<MapEntry<Map<String, dynamic>, DateTime>> entries = rows
        .map((row) => MapEntry(row, key(row)))
        .toList();
    entries.sort(
      (a, b) =>
          descending ? b.value.compareTo(a.value) : a.value.compareTo(b.value),
    );
    return entries.map((entry) => entry.key).toList();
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
    final List<Map<String, dynamic>> updatedSavingAccounts =
        List<Map<String, dynamic>>.from(state.savingsList)..add(event.account);
    final uniqueSavingsAccounts = removeDuplicates(updatedSavingAccounts);

    await storeList(uniqueSavingsAccounts, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: uniqueSavingsAccounts));
    add(CalculateSavingsBalance());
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
    final accountId = _mapString(event.account, 'id');
    final int index = accountId.isNotEmpty
        ? updatedSavings.indexWhere(
            (item) => _mapString(item, 'id') == accountId,
          )
        : updatedSavings.indexWhere(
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

    const investmentDefaults = [
      {'name': 'Al Meezan', 'logo': 'assets/images/banks/almeezan.png'},
      {'name': 'Pak Qatar', 'logo': 'assets/images/banks/pakqatar.png'},
    ];

    for (final def in investmentDefaults) {
      final defName = def['name'] ?? '';
      if (defName.isEmpty) continue;
      final index = list.indexWhere((item) => item['name'] == defName);
      if (index == -1) {
        list.add({
          'name': defName,
          'amount': 0,
          'logo': def['logo'],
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

  FutureOr<void> _withdrawFromSavings(
    WithdrawFromSavings event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;

    final savingsAccount = event.savingsAccount;
    final savingsName = _mapString(savingsAccount, 'name');
    final amountToWithdraw = event.amount;

    if (savingsName == 'Al Meezan' || savingsName == 'Pak Qatar') {
      return;
    }
    if (amountToWithdraw <= 0) return;

    // Find the savings account in state.savingsList
    final updatedSavingsList = List<Map<String, dynamic>>.from(
      state.savingsList,
    );
    final index = updatedSavingsList.indexWhere(
      (item) =>
          _mapString(item, 'name') == savingsName &&
          _mapString(item, 'logo') == _mapString(savingsAccount, 'logo') &&
          _mapInt(item, 'amount') == _mapInt(savingsAccount, 'amount'),
    );
    if (index == -1) return;

    // Check if we have enough balance
    final currentSavingsAmount = _mapInt(updatedSavingsList[index], 'amount');
    if (currentSavingsAmount < amountToWithdraw) {
      return; // Not enough balance, handle error maybe?
    }

    // Update the savings account balance
    updatedSavingsList[index] = {
      ...updatedSavingsList[index],
      'amount': currentSavingsAmount - amountToWithdraw,
    };

    // Save updated savings list
    await storeList(updatedSavingsList, 'savings_key_${state.uuid}');
    emit(state.copyWith(savingsList: updatedSavingsList));
    add(CalculateSavingsBalance());

    // Add the amount to target account
    final DateTime currentDateTime = DateTime.now();
    final String date = (event.date != null && event.date!.trim().isNotEmpty)
        ? event.date!.trim()
        : DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    final String time = DateFormat('hh:mm a').format(currentDateTime);

    // Find target account metadata
    final targetAccountMeta = _accountMetaForName(event.targetAccountName);

    // Add entry to target account
    add(
      AddAccountEvent(
        account: {
          'name': event.targetAccountName,
          'logo': _mapString(targetAccountMeta, 'logo').isEmpty
              ? 'assets/images/banks/cash.png'
              : _mapString(targetAccountMeta, 'logo'),
          'amount': amountToWithdraw,
          'title': event.title?.trim().isNotEmpty == true
              ? event.title!.trim()
              : 'Withdraw from $savingsName',
          'date': date,
          'time': time,
        },
      ),
    );

    add(ShowAccountsEvent());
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
    if (isDemoAccount(state.uuid)) {
      emit(
        state.copyWith(
          status: 'error',
          message: 'Backup is off in demo mode',
        ),
      );
      return;
    }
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
    if (isDemoAccount(state.uuid)) {
      emit(
        state.copyWith(
          status: 'error',
          message: 'Restore is off in demo mode',
        ),
      );
      return;
    }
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
    if (isDemoAccount(state.uuid)) {
      emit(
        state.copyWith(
          status: 'error',
          message: 'Restore is off in demo mode',
        ),
      );
      return;
    }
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

  List<Map<String, dynamic>> _rowsNotOnDate(
    List<Map<String, dynamic>> rows,
    String date,
  ) => rows.where((row) => _mapString(row, 'date') != date).toList();

  Future<void> deleteDatedEntriesEvent(
    DeleteDatedEntriesEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final accountRows = await retrieveList('account_key${state.uuid}');
    final expenseRows = await retrieveList('expense_key${state.uuid}');
    final removedAccounts = accountRows
        .where((row) => _mapString(row, 'date') == event.date)
        .toList();
    final removedExpenses = expenseRows
        .where((row) => _mapString(row, 'date') == event.date)
        .toList();

    if (removedAccounts.isEmpty && removedExpenses.isEmpty) {
      emit(
        state.copyWith(
          status: 'error',
          message: 'No entry dated ${event.date}',
        ),
      );
      return;
    }

    await prefs.setString(
      datedEntriesUndoKey(event.date, 'accounts'),
      jsonEncode(removedAccounts),
    );
    await prefs.setString(
      datedEntriesUndoKey(event.date, 'expenses'),
      jsonEncode(removedExpenses),
    );
    await storeList(
      _rowsNotOnDate(accountRows, event.date),
      'account_key${state.uuid}',
    );
    await storeList(
      _rowsNotOnDate(expenseRows, event.date),
      'expense_key${state.uuid}',
    );

    add(ShowAccountsEvent());
    emit(
      state.copyWith(
        status: 'success',
        message:
            '${removedAccounts.length + removedExpenses.length} entries of '
            '${event.date} removed',
      ),
    );
  }

  Future<void> restoreDatedEntriesEvent(
    RestoreDatedEntriesEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final accountsJson = prefs.getString(
      datedEntriesUndoKey(event.date, 'accounts'),
    );
    final expensesJson = prefs.getString(
      datedEntriesUndoKey(event.date, 'expenses'),
    );
    if (accountsJson == null && expensesJson == null) {
      emit(
        state.copyWith(
          status: 'error',
          message: 'Nothing deleted on ${event.date} to restore',
        ),
      );
      return;
    }

    List<Map<String, dynamic>> decode(String? encoded) {
      if (encoded == null) return [];
      return (jsonDecode(encoded) as List).cast<Map<String, dynamic>>();
    }

    final restoredAccounts = decode(accountsJson);
    final restoredExpenses = decode(expensesJson);
    final accountRows = await retrieveList('account_key${state.uuid}');
    final expenseRows = await retrieveList('expense_key${state.uuid}');

    await storeList([
      ...accountRows,
      ...restoredAccounts,
    ], 'account_key${state.uuid}');
    await storeList([
      ...expenseRows,
      ...restoredExpenses,
    ], 'expense_key${state.uuid}');
    await prefs.remove(datedEntriesUndoKey(event.date, 'accounts'));
    await prefs.remove(datedEntriesUndoKey(event.date, 'expenses'));

    add(ShowAccountsEvent());
    emit(
      state.copyWith(
        status: 'success',
        message:
            '${restoredAccounts.length + restoredExpenses.length} entries of '
            '${event.date} restored',
      ),
    );
  }

  Future<void> removeInvestmentEvent(
    DeleteInvestmentAccount event,
    Emitter<HomeState> emit,
  ) async {
    final updatedMyAccounts = List<Map<String, dynamic>>.from(state.myAccounts);

    bool matchesRecord(Map<String, dynamic> account, Map<String, dynamic> rec) {
      return _mapString(account, 'name') == _mapString(rec, 'name') &&
          _mapString(account, 'logo') == _mapString(rec, 'logo') &&
          _mapString(account, 'title') == _mapString(rec, 'title') &&
          _mapInt(account, 'amount') == _mapInt(rec, 'amount') &&
          _mapString(account, 'date') == _mapString(rec, 'date') &&
          _mapString(account, 'time') == _mapString(rec, 'time');
    }

    final selectedEntry = event.account;
    final invName = _mapString(selectedEntry, 'name');
    final invTitle = _mapString(selectedEntry, 'title');
    final invDate = _mapString(selectedEntry, 'date');
    final invTime = _mapString(selectedEntry, 'time');
    final invAmount = _mapInt(selectedEntry, 'amount');

    final invIndex = updatedMyAccounts.indexWhere(
      (a) => matchesRecord(a, selectedEntry),
    );
    if (invIndex == -1) return;

    bool sameStamp(Map<String, dynamic> account) {
      return _mapString(account, 'date') == invDate &&
          _mapString(account, 'time') == invTime;
    }

    // Deleting means the entry was added by mistake: remove the entry (and its
    // paired transfer) without writing any new rows. Balances are plain sums,
    // so removing both halves restores everything as if it never happened.
    if (invTitle == 'Profit' || invTitle == 'Loss') {
      updatedMyAccounts.removeAt(invIndex);
      await storeList(updatedMyAccounts, 'account_key${state.uuid}');
      final updatedInvestmentList = updatedMyAccounts
          .where((account) => _isInvestmentEntry(account))
          .toList();
      final investmentBalance = await calculateTotalAmount(
        updatedInvestmentList,
      );
      emit(
        state.copyWith(
          myAccounts: updatedMyAccounts,
          investmentAccountList: updatedInvestmentList,
          investmentBalance: investmentBalance,
          status: 'success',
          message: 'Investment $invTitle entry removed',
        ),
      );
      return;
    }

    // Case A: Investment deposit (+amount, title "Received from X").
    // Removing the paired "Transfer to INV" deduction in X returns the money
    // to X automatically — no new rows are written.
    if (invAmount > 0 && invTitle.startsWith('Received from ')) {
      final sourceAccountName = invTitle
          .substring('Received from '.length)
          .trim();
      final pairedBankIndex = updatedMyAccounts.indexWhere(
        (account) =>
            !matchesRecord(account, selectedEntry) &&
            _mapString(account, 'name') == sourceAccountName &&
            _mapString(account, 'title') == 'Transfer to $invName' &&
            _mapInt(account, 'amount') == -invAmount &&
            sameStamp(account),
      );

      final sorted = <int>[invIndex];
      if (pairedBankIndex != -1) sorted.add(pairedBankIndex);
      sorted.sort((a, b) => b - a);
      for (final i in sorted) {
        updatedMyAccounts.removeAt(i);
      }

      await storeList(updatedMyAccounts, 'account_key${state.uuid}');
      final updatedInvestmentList = updatedMyAccounts
          .where((account) => _isInvestmentEntry(account))
          .toList();
      final investmentBalance = await calculateTotalAmount(
        updatedInvestmentList,
      );
      emit(
        state.copyWith(
          myAccounts: updatedMyAccounts,
          investmentAccountList: updatedInvestmentList,
          investmentBalance: investmentBalance,
          status: 'success',
          message: pairedBankIndex != -1
              ? 'Entry removed. Rs. $invAmount back in $sourceAccountName'
              : 'Investment entry removed',
        ),
      );
      add(ShowAccountsEvent());
      return;
    }

    // Case B: Investment withdrawal (-amount, title "Withdrawal").
    // Removing the paired "Received from INV" deposit in X takes that money
    // back out of X automatically — no new rows are written.
    if (invAmount < 0 && invTitle == 'Withdrawal') {
      final absAmt = invAmount.abs();
      // Find which bank account got the funds (paired)
      final pairedBankIndex = updatedMyAccounts.indexWhere(
        (account) =>
            !matchesRecord(account, selectedEntry) &&
            !_isInvestmentEntry(account) &&
            _mapString(account, 'title') == 'Received from $invName' &&
            _mapInt(account, 'amount') == absAmt &&
            sameStamp(account),
      );

      final sorted = <int>[invIndex];
      if (pairedBankIndex != -1) sorted.add(pairedBankIndex);
      sorted.sort((a, b) => b - a);
      for (final i in sorted) {
        updatedMyAccounts.removeAt(i);
      }

      await storeList(updatedMyAccounts, 'account_key${state.uuid}');
      final updatedInvestmentList = updatedMyAccounts
          .where((account) => _isInvestmentEntry(account))
          .toList();
      final investmentBalance = await calculateTotalAmount(
        updatedInvestmentList,
      );
      emit(
        state.copyWith(
          myAccounts: updatedMyAccounts,
          investmentAccountList: updatedInvestmentList,
          investmentBalance: investmentBalance,
          status: 'success',
          message: pairedBankIndex != -1
              ? 'Entry removed. Rs. $absAmt back in $invName'
              : 'Investment entry removed',
        ),
      );
      add(ShowAccountsEvent());
      return;
    }

    // Fallback: unknown format, just remove the investment entry
    updatedMyAccounts.removeAt(invIndex);
    await storeList(updatedMyAccounts, 'account_key${state.uuid}');
    final updatedInvestmentList = updatedMyAccounts
        .where((account) => _isInvestmentEntry(account))
        .toList();
    final investmentBalance = await calculateTotalAmount(updatedInvestmentList);
    emit(
      state.copyWith(
        myAccounts: updatedMyAccounts,
        investmentAccountList: updatedInvestmentList,
        investmentBalance: investmentBalance,
      ),
    );
    add(ShowAccountsEvent());
  }

  Future<void> updateInvestmentEvent(
    UpdateInvestmentEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final updatedMyAccounts = List<Map<String, dynamic>>.from(state.myAccounts);

    bool matchesRecord(Map<String, dynamic> account, Map<String, dynamic> rec) {
      return _mapString(account, 'name') == _mapString(rec, 'name') &&
          _mapString(account, 'logo') == _mapString(rec, 'logo') &&
          _mapString(account, 'title') == _mapString(rec, 'title') &&
          _mapInt(account, 'amount') == _mapInt(rec, 'amount') &&
          _mapString(account, 'date') == _mapString(rec, 'date') &&
          _mapString(account, 'time') == _mapString(rec, 'time');
    }

    final orig = event.originalEntry;
    final origName = _mapString(orig, 'name');
    final origTitle = _mapString(orig, 'title');
    final origDate = _mapString(orig, 'date');
    final origTime = _mapString(orig, 'time');
    final origAmount = _mapInt(orig, 'amount');
    final newAmount = event.updatedAmount;

    if (newAmount <= 0 &&
        (origTitle == 'Profit' ||
            origTitle == 'Loss' ||
            (origAmount > 0 && origTitle.startsWith('Received from ')))) {
      emit(
        state.copyWith(
          status: 'error',
          message: 'Amount must be greater than 0',
        ),
      );
      return;
    }
    if (newAmount >= 0 && origAmount < 0 && origTitle == 'Withdrawal') {
      emit(
        state.copyWith(
          status: 'error',
          message: 'Withdrawal amount must be negative',
        ),
      );
      return;
    }

    final invIndex = updatedMyAccounts.indexWhere(
      (a) => matchesRecord(a, orig),
    );
    if (invIndex == -1) return;

    final now = DateTime.now();
    final String effectDate = DateFormat('dd-MMMM-yyyy').format(now);
    final String effectTime = DateFormat('hh:mm a').format(now);

    bool sameStamp(Map<String, dynamic> account) {
      return _mapString(account, 'date') == origDate &&
          _mapString(account, 'time') == origTime;
    }

    final int diff =
        newAmount -
        origAmount; // positive = need MORE money from source; negative = refund

    // Handle Profit / Loss standalone
    if (origTitle == 'Profit' || origTitle == 'Loss') {
      final invCopy = Map<String, dynamic>.from(updatedMyAccounts[invIndex]);
      invCopy['amount'] = newAmount;
      if (event.updatedDate != null && event.updatedDate!.isNotEmpty) {
        invCopy['date'] = event.updatedDate!;
      }
      if (event.updatedTime != null && event.updatedTime!.isNotEmpty) {
        invCopy['time'] = event.updatedTime!;
      }
      if (event.updatedTitle != null && event.updatedTitle!.isNotEmpty) {
        invCopy['title'] = event.updatedTitle!;
      }
      updatedMyAccounts[invIndex] = invCopy;

      await storeList(updatedMyAccounts, 'account_key${state.uuid}');
      final updatedInvestmentList = updatedMyAccounts
          .where((account) => _isInvestmentEntry(account))
          .toList();
      final investmentBalance = await calculateTotalAmount(
        updatedInvestmentList,
      );
      emit(
        state.copyWith(
          myAccounts: updatedMyAccounts,
          investmentAccountList: updatedInvestmentList,
          investmentBalance: investmentBalance,
          status: 'success',
          message: 'Investment entry updated',
        ),
      );
      return;
    }

    // Case A: Investment deposit (+, Received from X)
    if (origAmount > 0 && origTitle.startsWith('Received from ')) {
      final sourceAccountName = origTitle
          .substring('Received from '.length)
          .trim();
      final pairedBankIndex = updatedMyAccounts.indexWhere(
        (account) =>
            !matchesRecord(account, orig) &&
            _mapString(account, 'name') == sourceAccountName &&
            _mapString(account, 'title') == 'Transfer to $origName' &&
            _mapInt(account, 'amount') == -origAmount &&
            sameStamp(account),
      );

      if (diff > 0) {
        final srcBalance = _balanceForAccountInList(
          updatedMyAccounts,
          sourceAccountName,
        );
        if (srcBalance < diff) {
          emit(
            state.copyWith(
              status: 'error',
              message:
                  'Insufficient funds: $sourceAccountName has Rs. $srcBalance, need Rs. $diff extra',
            ),
          );
          return;
        }
      }

      // Update investment entry
      final invCopy = Map<String, dynamic>.from(updatedMyAccounts[invIndex]);
      invCopy['amount'] = newAmount;
      if (event.updatedDate != null && event.updatedDate!.isNotEmpty) {
        invCopy['date'] = event.updatedDate!;
      }
      if (event.updatedTime != null && event.updatedTime!.isNotEmpty) {
        invCopy['time'] = event.updatedTime!;
      }
      if (event.updatedTitle != null && event.updatedTitle!.isNotEmpty) {
        invCopy['title'] = event.updatedTitle!;
      }
      updatedMyAccounts[invIndex] = invCopy;

      // Update paired bank deduction if exists
      if (pairedBankIndex != -1) {
        final bankCopy = Map<String, dynamic>.from(
          updatedMyAccounts[pairedBankIndex],
        );
        bankCopy['amount'] = -newAmount;
        if (event.updatedDate != null && event.updatedDate!.isNotEmpty) {
          bankCopy['date'] = event.updatedDate!;
        }
        if (event.updatedTime != null && event.updatedTime!.isNotEmpty) {
          bankCopy['time'] = event.updatedTime!;
        }
        updatedMyAccounts[pairedBankIndex] = bankCopy;
      } else {
        final srcMeta = _accountMetaForName(sourceAccountName);
        updatedMyAccounts.add({
          'name': sourceAccountName,
          'logo': _mapString(srcMeta, 'logo').isEmpty
              ? 'assets/images/banks/cash.png'
              : _mapString(srcMeta, 'logo'),
          'title': 'Transfer to $origName',
          'amount': -newAmount,
          'date': effectDate,
          'time': effectTime,
        });
      }

      // Balances are plain sums, so updating both paired rows in place moves
      // exactly the diff — no extra adjustment rows.
      await storeList(updatedMyAccounts, 'account_key${state.uuid}');
      final updatedInvestmentList = updatedMyAccounts
          .where((account) => _isInvestmentEntry(account))
          .toList();
      final investmentBalance = await calculateTotalAmount(
        updatedInvestmentList,
      );
      emit(
        state.copyWith(
          myAccounts: updatedMyAccounts,
          investmentAccountList: updatedInvestmentList,
          investmentBalance: investmentBalance,
          status: 'success',
          message: diff == 0
              ? 'Investment entry updated'
              : diff > 0
              ? 'Rs. $diff deducted from $sourceAccountName (total Rs. $newAmount invested)'
              : 'Rs. ${diff.abs()} refunded to $sourceAccountName (total Rs. $newAmount invested)',
        ),
      );
      add(ShowAccountsEvent());
      return;
    }

    // Case B: Investment withdrawal (-, Withdrawal)
    if (origAmount < 0 && origTitle == 'Withdrawal') {
      final origAbs = origAmount.abs();
      final newAbs = newAmount.abs();
      final pairedBankIndex = updatedMyAccounts.indexWhere(
        (account) =>
            !matchesRecord(account, orig) &&
            !_isInvestmentEntry(account) &&
            _mapString(account, 'title') == 'Received from $origName' &&
            _mapInt(account, 'amount') == origAbs &&
            sameStamp(account),
      );
      String targetAccountName = '';
      if (pairedBankIndex != -1) {
        targetAccountName = _mapString(
          updatedMyAccounts[pairedBankIndex],
          'name',
        );
      }

      // If increasing withdrawal (bigger -ve), INV balance must be enough
      if (newAmount < origAmount) {
        final invBalance = _balanceForAccountInList(
          updatedMyAccounts,
          origName,
        );
        if (invBalance + newAmount > 0) {
          emit(
            state.copyWith(
              status: 'error',
              message:
                  'Insufficient balance in $origName: available Rs. $invBalance, need Rs. $newAbs',
            ),
          );
          return;
        }
      }

      // Update investment entry
      final invCopy = Map<String, dynamic>.from(updatedMyAccounts[invIndex]);
      invCopy['amount'] = newAmount;
      if (event.updatedDate != null && event.updatedDate!.isNotEmpty) {
        invCopy['date'] = event.updatedDate!;
      }
      if (event.updatedTime != null && event.updatedTime!.isNotEmpty) {
        invCopy['time'] = event.updatedTime!;
      }
      if (event.updatedTitle != null && event.updatedTitle!.isNotEmpty) {
        invCopy['title'] = event.updatedTitle!;
      }
      updatedMyAccounts[invIndex] = invCopy;

      // Update paired bank deposit
      if (pairedBankIndex != -1) {
        final bankCopy = Map<String, dynamic>.from(
          updatedMyAccounts[pairedBankIndex],
        );
        bankCopy['amount'] = newAbs;
        if (event.updatedDate != null && event.updatedDate!.isNotEmpty) {
          bankCopy['date'] = event.updatedDate!;
        }
        if (event.updatedTime != null && event.updatedTime!.isNotEmpty) {
          bankCopy['time'] = event.updatedTime!;
        }
        updatedMyAccounts[pairedBankIndex] = bankCopy;
      } else if (targetAccountName.isNotEmpty) {
        final dstMeta = _accountMetaForName(targetAccountName);
        updatedMyAccounts.add({
          'name': targetAccountName,
          'logo': _mapString(dstMeta, 'logo').isEmpty
              ? 'assets/images/banks/cash.png'
              : _mapString(dstMeta, 'logo'),
          'title': 'Received from $origName',
          'amount': newAbs,
          'date': effectDate,
          'time': effectTime,
        });
      }

      // Balances are plain sums, so updating both paired rows in place moves
      // exactly the diff — no extra adjustment rows.
      await storeList(updatedMyAccounts, 'account_key${state.uuid}');
      final updatedInvestmentList = updatedMyAccounts
          .where((account) => _isInvestmentEntry(account))
          .toList();
      final investmentBalance = await calculateTotalAmount(
        updatedInvestmentList,
      );
      emit(
        state.copyWith(
          myAccounts: updatedMyAccounts,
          investmentAccountList: updatedInvestmentList,
          investmentBalance: investmentBalance,
          status: 'success',
          message: 'Withdrawal updated to Rs. $newAbs',
        ),
      );
      add(ShowAccountsEvent());
      return;
    }

    // Fallback simple amount update
    final invCopy = Map<String, dynamic>.from(updatedMyAccounts[invIndex]);
    invCopy['amount'] = newAmount;
    if (event.updatedDate != null && event.updatedDate!.isNotEmpty) {
      invCopy['date'] = event.updatedDate!;
    }
    if (event.updatedTime != null && event.updatedTime!.isNotEmpty) {
      invCopy['time'] = event.updatedTime!;
    }
    if (event.updatedTitle != null && event.updatedTitle!.isNotEmpty) {
      invCopy['title'] = event.updatedTitle!;
    }
    updatedMyAccounts[invIndex] = invCopy;
    await storeList(updatedMyAccounts, 'account_key${state.uuid}');
    final updatedInvestmentList = updatedMyAccounts
        .where((account) => _isInvestmentEntry(account))
        .toList();
    final investmentBalance = await calculateTotalAmount(updatedInvestmentList);
    emit(
      state.copyWith(
        myAccounts: updatedMyAccounts,
        investmentAccountList: updatedInvestmentList,
        investmentBalance: investmentBalance,
        status: 'success',
        message: 'Investment entry updated',
      ),
    );
  }

  Future<void> updateAccountTransactionEvent(
    UpdateAccountTransactionEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final updatedMyAccounts = List<Map<String, dynamic>>.from(state.myAccounts);

    bool matchesRecord(Map<String, dynamic> account, Map<String, dynamic> rec) {
      return _mapString(account, 'name') == _mapString(rec, 'name') &&
          _mapString(account, 'title') == _mapString(rec, 'title') &&
          _mapInt(account, 'amount') == _mapInt(rec, 'amount') &&
          _mapString(account, 'date') == _mapString(rec, 'date') &&
          _mapString(account, 'time') == _mapString(rec, 'time');
    }

    final orig = event.originalEntry;
    final origName = _mapString(orig, 'name');
    final origTitle = _mapString(orig, 'title');
    final origDate = _mapString(orig, 'date');
    final origTime = _mapString(orig, 'time');
    final origAmount = _mapInt(orig, 'amount');
    final newAmount = event.updatedAmount;

    final txIndex = updatedMyAccounts.indexWhere((a) => matchesRecord(a, orig));
    if (txIndex == -1) return;

    final now = DateTime.now();
    final String effectDate = DateFormat('dd-MMMM-yyyy').format(now);
    final String effectTime = DateFormat('hh:mm a').format(now);

    bool sameStamp(Map<String, dynamic> a) {
      return _mapString(a, 'date') == origDate &&
          _mapString(a, 'time') == origTime;
    }

    final int diff = newAmount - origAmount;

    // Detect linked transfer (paired "Transfer to X" <-> "Received from Y")
    String? pairedAccountName;
    int? pairedExpectedAmount;
    String? pairedExpectedTitle;
    bool origIsSend = false;

    if (origAmount < 0 && origTitle.startsWith('Transfer to ')) {
      origIsSend = true;
      pairedAccountName = origTitle.substring('Transfer to '.length).trim();
      pairedExpectedAmount = -origAmount;
      pairedExpectedTitle = 'Received from $origName';
    } else if (origAmount > 0 && origTitle.startsWith('Received from ')) {
      pairedAccountName = origTitle.substring('Received from '.length).trim();
      pairedExpectedAmount = -origAmount;
      pairedExpectedTitle = 'Transfer to $origName';
    }

    int pairedIndex = -1;
    if (pairedAccountName != null &&
        pairedExpectedAmount != null &&
        pairedExpectedTitle != null) {
      pairedIndex = updatedMyAccounts.indexWhere(
        (a) =>
            !matchesRecord(a, orig) &&
            _mapString(a, 'name') == pairedAccountName &&
            _mapString(a, 'title') == pairedExpectedTitle &&
            _mapInt(a, 'amount') == pairedExpectedAmount &&
            sameStamp(a),
      );
    }

    // Validation: if this is a "send" side increasing deduction, check source balance
    if (origIsSend && diff < 0) {
      final avail = _balanceForAccountInList(updatedMyAccounts, origName);
      if (avail + diff < 0) {
        emit(
          state.copyWith(
            status: 'error',
            message:
                'Insufficient funds: $origName has Rs. $avail, need Rs. ${diff.abs()} extra',
          ),
        );
        return;
      }
    }
    // If this is "Received from X" and amount being increased, check source (X) has enough
    if (!origIsSend &&
        pairedAccountName != null &&
        pairedExpectedTitle != null &&
        pairedExpectedAmount != null &&
        diff > 0) {
      final avail = _balanceForAccountInList(
        updatedMyAccounts,
        pairedAccountName,
      );
      if (avail - diff < 0) {
        emit(
          state.copyWith(
            status: 'error',
            message:
                'Insufficient funds: $pairedAccountName has Rs. $avail, need Rs. $diff extra',
          ),
        );
        return;
      }
    }

    // Update main entry
    final mainCopy = Map<String, dynamic>.from(updatedMyAccounts[txIndex]);
    mainCopy['amount'] = newAmount;
    if (event.updatedDate != null && event.updatedDate!.isNotEmpty) {
      mainCopy['date'] = event.updatedDate!;
    }
    if (event.updatedTime != null && event.updatedTime!.isNotEmpty) {
      mainCopy['time'] = event.updatedTime!;
    }
    if (event.updatedTitle != null && event.updatedTitle!.isNotEmpty) {
      mainCopy['title'] = event.updatedTitle!;
    }
    updatedMyAccounts[txIndex] = mainCopy;

    // Update paired transfer entry
    if (pairedIndex != -1 && pairedAccountName != null) {
      final pairedCopy = Map<String, dynamic>.from(
        updatedMyAccounts[pairedIndex],
      );
      pairedCopy['amount'] = -newAmount;
      if (event.updatedDate != null && event.updatedDate!.isNotEmpty) {
        pairedCopy['date'] = event.updatedDate!;
      }
      if (event.updatedTime != null && event.updatedTime!.isNotEmpty) {
        pairedCopy['time'] = event.updatedTime!;
      }
      updatedMyAccounts[pairedIndex] = pairedCopy;
    }

    // Update balance running (last copy)
    final newBal = _balanceForAccountInList(updatedMyAccounts, origName);
    updatedMyAccounts[txIndex]['balance'] = newBal;
    if (pairedIndex != -1 && pairedAccountName != null) {
      final pBal = _balanceForAccountInList(
        updatedMyAccounts,
        pairedAccountName,
      );
      updatedMyAccounts[pairedIndex]['balance'] = pBal;
    }

    // Add adjustment note entries (same-day diff)
    if (diff != 0 && pairedAccountName != null) {
      final srcIsOrig = origIsSend;
      final srcName = srcIsOrig ? origName : pairedAccountName;
      final dstName = srcIsOrig ? pairedAccountName : origName;
      final srcMeta = _accountMetaForName(srcName);
      final dstMeta = _accountMetaForName(dstName);
      final adjusted = srcIsOrig
          ? -diff
          : diff; // negative = more taken from src
      updatedMyAccounts.add({
        'name': srcName,
        'logo': _mapString(srcMeta, 'logo').isEmpty
            ? 'assets/images/banks/cash.png'
            : _mapString(srcMeta, 'logo'),
        'title': adjusted.isNegative
            ? 'Adjustment: extra to $dstName'
            : 'Adjustment: refund from $dstName',
        'amount': adjusted,
        'date': effectDate,
        'time': effectTime,
      });
      updatedMyAccounts.add({
        'name': dstName,
        'logo': _mapString(dstMeta, 'logo').isEmpty
            ? 'assets/images/banks/cash.png'
            : _mapString(dstMeta, 'logo'),
        'title': adjusted.isNegative
            ? 'Adjustment: extra from $srcName'
            : 'Adjustment: refund to $srcName',
        'amount': -adjusted,
        'date': effectDate,
        'time': effectTime,
      });
    }

    await storeList(updatedMyAccounts, 'account_key${state.uuid}');
    emit(
      state.copyWith(
        myAccounts: updatedMyAccounts,
        status: 'success',
        message: diff == 0
            ? 'Transaction updated'
            : diff > 0
            ? 'Rs. $diff added to $origName'
            : 'Rs. ${diff.abs()} deducted from $origName',
      ),
    );
    add(ShowAccountsEvent());
  }

  bool _isSameLedgerEntry(
    Map<String, dynamic> left,
    Map<String, dynamic> right,
  ) {
    final id = _mapString(left, 'id');
    if (id.isNotEmpty && id == _mapString(right, 'id')) return true;
    return _mapString(left, 'name') == _mapString(right, 'name') &&
        _mapInt(left, 'amount') == _mapInt(right, 'amount');
  }

  // Entries without a category predate this model, so they keep the ledger
  // category of the list they came from instead of leaking into income or
  // expenses when settled.
  String _ledgerCategory(Map<String, dynamic> entry, String fallback) {
    final category = _mapString(entry, 'category');
    return category.isEmpty ? fallback : category;
  }

  /// The account a payable/receivable was booked against. New rows carry it on
  /// the ledger entry; older ones are traced through their booking row, and
  /// loan rows have neither because the loan itself moved the cash.
  Map<String, dynamic>? _ledgerBookingAccount(
    Map<String, dynamic> entry,
    String category,
  ) {
    final recorded = _mapString(entry, 'account');
    if (recorded.isNotEmpty) {
      return {'name': recorded, 'logo': _mapString(entry, 'accountLogo')};
    }

    final bookedTitle =
        '${category == 'payable' ? 'Payable' : 'Receivable'} '
        'booked - ${_mapString(entry, 'name')}';
    for (final row in state.myAccounts.reversed) {
      if (_mapString(row, 'title') == bookedTitle) {
        return {
          'name': _mapString(row, 'name'),
          'logo': _mapString(row, 'logo'),
        };
      }
    }
    return null;
  }

  Map<String, dynamic> _ledgerAccountEntry({
    required Map<String, dynamic> account,
    required String title,
    required int amount,
    required String category,
  }) {
    final now = DateTime.now();
    return {
      'name': _mapString(account, 'name'),
      'logo': _mapString(account, 'logo'),
      'title': title,
      'amount': amount,
      'category': category,
      'date': DateFormat('dd-MMMM-yyyy').format(now),
      'time': DateFormat('hh:mm a').format(now),
    };
  }

  // A repeat booking for the same person folds into the existing row instead
  // of showing a second entry; each booking still gets its own ledger row.
  void _addOrMergeLedgerEntry(
    List<Map<String, dynamic>> entries,
    Map<String, dynamic> incoming,
    String fallbackCategory,
  ) {
    final name = _mapString(incoming, 'name').trim().toLowerCase();
    final category = _ledgerCategory(incoming, fallbackCategory);
    final index = entries.indexWhere(
      (entry) =>
          _mapString(entry, 'name').trim().toLowerCase() == name &&
          _ledgerCategory(entry, fallbackCategory) == category,
    );
    if (index == -1) {
      entries.add(incoming);
      return;
    }
    entries[index] = {
      ...entries[index],
      'amount': _mapInt(entries[index], 'amount') + _mapInt(incoming, 'amount'),
    };
  }

  FutureOr<void> addPayableEvent(
    AddPayableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final account = event.account;
    if (account == null) {
      final updatedPayables = List<Map<String, dynamic>>.from(
        state.accountsPayable,
      );
      _addOrMergeLedgerEntry(updatedPayables, event.payable, 'payable');
      await storeList(updatedPayables, 'payable_key${state.uuid}');
      emit(state.copyWith(accountsPayable: updatedPayables));
      return;
    }

    // Booking a payable moves cash in without being income. The account is
    // recorded on the ledger row so deleting it can return the same cash.
    final updatedPayables = List<Map<String, dynamic>>.from(
      state.accountsPayable,
    );
    _addOrMergeLedgerEntry(updatedPayables, {
      ...event.payable,
      'account': _mapString(account, 'name'),
      'accountLogo': _mapString(account, 'logo'),
    }, 'payable');

    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
      ..add(
        _ledgerAccountEntry(
          account: account,
          title: 'Payable booked - ${_mapString(event.payable, 'name')}',
          amount: _mapInt(event.payable, 'amount').abs(),
          category: _ledgerCategory(event.payable, 'payable'),
        ),
      );

    await storeList(updatedAccounts, 'account_key${state.uuid}');
    await storeList(updatedPayables, 'payable_key${state.uuid}');
    emit(
      state.copyWith(
        myAccounts: updatedAccounts,
        accountsPayable: updatedPayables,
      ),
    );
  }

  FutureOr<void> addReceivableEvent(
    AddReceivableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final account = event.account;
    if (account == null) {
      final updatedReceivables = List<Map<String, dynamic>>.from(
        state.accountsReceivable,
      );
      _addOrMergeLedgerEntry(
        updatedReceivables,
        event.receivable,
        'receivable',
      );
      await storeList(updatedReceivables, 'receivable_key${state.uuid}');
      emit(state.copyWith(accountsReceivable: updatedReceivables));
      return;
    }

    // Booking a receivable moves cash out without being an expense.
    final updatedReceivables = List<Map<String, dynamic>>.from(
      state.accountsReceivable,
    );
    _addOrMergeLedgerEntry(updatedReceivables, {
      ...event.receivable,
      'account': _mapString(account, 'name'),
      'accountLogo': _mapString(account, 'logo'),
    }, 'receivable');

    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
      ..add(
        _ledgerAccountEntry(
          account: account,
          title: 'Receivable booked - ${_mapString(event.receivable, 'name')}',
          amount: -_mapInt(event.receivable, 'amount').abs(),
          category: _ledgerCategory(event.receivable, 'receivable'),
        ),
      );

    await storeList(updatedAccounts, 'account_key${state.uuid}');
    await storeList(updatedReceivables, 'receivable_key${state.uuid}');
    emit(
      state.copyWith(
        myAccounts: updatedAccounts,
        accountsReceivable: updatedReceivables,
      ),
    );
  }

  FutureOr<void> payPayableEvent(
    PayPayableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final payables = List<Map<String, dynamic>>.from(state.accountsPayable);
    final index = payables.indexWhere(
      (payable) => _isSameLedgerEntry(payable, event.payable),
    );
    final outstanding = _mapInt(event.payable, 'amount').abs();
    if (index == -1 || event.amount <= 0 || event.amount > outstanding) return;

    final category = _ledgerCategory(event.payable, 'payable');
    final remaining = outstanding - event.amount;
    if (remaining == 0) {
      payables.removeAt(index);
    } else {
      payables[index] = {...payables[index], 'amount': -remaining};
    }

    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
      ..add(
        _ledgerAccountEntry(
          account: event.account,
          title: category == 'loan'
              ? 'Repaid loan to ${_mapString(event.payable, 'name')}'
              : 'Paid to ${_mapString(event.payable, 'name')}',
          amount: -event.amount,
          category: category,
        ),
      );

    await storeList(updatedAccounts, 'account_key${state.uuid}');
    await storeList(payables, 'payable_key${state.uuid}');
    emit(
      state.copyWith(myAccounts: updatedAccounts, accountsPayable: payables),
    );
  }

  FutureOr<void> collectReceivableEvent(
    CollectReceivableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final receivables = List<Map<String, dynamic>>.from(
      state.accountsReceivable,
    );
    final index = receivables.indexWhere(
      (receivable) => _isSameLedgerEntry(receivable, event.receivable),
    );
    final outstanding = _mapInt(event.receivable, 'amount').abs();
    if (index == -1 || event.amount <= 0 || event.amount > outstanding) return;

    final category = _ledgerCategory(event.receivable, 'receivable');
    final remaining = outstanding - event.amount;
    if (remaining == 0) {
      receivables.removeAt(index);
    } else {
      receivables[index] = {...receivables[index], 'amount': remaining};
    }

    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
      ..add(
        _ledgerAccountEntry(
          account: event.account,
          title: category == 'loan'
              ? 'Loan repayment from ${_mapString(event.receivable, 'name')}'
              : 'Received from ${_mapString(event.receivable, 'name')}',
          amount: event.amount,
          category: category,
        ),
      );

    await storeList(updatedAccounts, 'account_key${state.uuid}');
    await storeList(receivables, 'receivable_key${state.uuid}');
    emit(
      state.copyWith(
        myAccounts: updatedAccounts,
        accountsReceivable: receivables,
      ),
    );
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
    final updatedPayables = List<Map<String, dynamic>>.from(
      state.accountsPayable,
    );
    final index = updatedPayables.indexWhere(
      (payable) => _isSameLedgerEntry(payable, event.payable),
    );
    if (index == -1) {
      await storeList(updatedPayables, 'payable_key${state.uuid}');
      emit(state.copyWith(accountsPayable: updatedPayables));
      return;
    }

    final entry = updatedPayables[index];
    updatedPayables.removeAt(index);
    final amount = _mapInt(entry, 'amount').abs();
    final account = amount == 0
        ? null
        : _ledgerBookingAccount(entry, 'payable');
    if (account == null) {
      await storeList(updatedPayables, 'payable_key${state.uuid}');
      emit(state.copyWith(accountsPayable: updatedPayables));
      return;
    }

    // Deleting the outstanding row hands back the cash its booking had moved.
    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
      ..add(
        _ledgerAccountEntry(
          account: account,
          title: 'Payable removed - ${_mapString(entry, 'name')}',
          amount: -amount,
          category: _ledgerCategory(entry, 'payable'),
        ),
      );

    await storeList(updatedAccounts, 'account_key${state.uuid}');
    await storeList(updatedPayables, 'payable_key${state.uuid}');
    emit(
      state.copyWith(
        myAccounts: updatedAccounts,
        accountsPayable: updatedPayables,
      ),
    );
  }

  FutureOr<void> removeReceivableEvent(
    RemoveReceivableEvent event,
    Emitter<HomeState> emit,
  ) async {
    final updatedReceivables = List<Map<String, dynamic>>.from(
      state.accountsReceivable,
    );
    final index = updatedReceivables.indexWhere(
      (receivable) => _isSameLedgerEntry(receivable, event.receivable),
    );
    if (index == -1) {
      await storeList(updatedReceivables, 'receivable_key${state.uuid}');
      emit(state.copyWith(accountsReceivable: updatedReceivables));
      return;
    }

    final entry = updatedReceivables[index];
    updatedReceivables.removeAt(index);
    final amount = _mapInt(entry, 'amount').abs();
    final account = amount == 0
        ? null
        : _ledgerBookingAccount(entry, 'receivable');
    if (account == null) {
      await storeList(updatedReceivables, 'receivable_key${state.uuid}');
      emit(state.copyWith(accountsReceivable: updatedReceivables));
      return;
    }

    final updatedAccounts = List<Map<String, dynamic>>.from(state.myAccounts)
      ..add(
        _ledgerAccountEntry(
          account: account,
          title: 'Receivable removed - ${_mapString(entry, 'name')}',
          amount: amount,
          category: _ledgerCategory(entry, 'receivable'),
        ),
      );

    await storeList(updatedAccounts, 'account_key${state.uuid}');
    await storeList(updatedReceivables, 'receivable_key${state.uuid}');
    emit(
      state.copyWith(
        myAccounts: updatedAccounts,
        accountsReceivable: updatedReceivables,
      ),
    );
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
          'invested': 0,
          'redeemed': 0,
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
      } else if (type == 'invest') {
        existing['invested'] = (existing['invested'] as int) + amount;
      } else if (type == 'redeem') {
        existing['redeemed'] = (existing['redeemed'] as int) + amount;
      }
    }

    for (final person in byPerson.values) {
      final inInvestments =
          _mapInt(person, 'invested') - _mapInt(person, 'redeemed');
      person['inInvestments'] = inInvestments;
      person['cashHeld'] = _mapInt(person, 'balance') - inInvestments;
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

    final entry = {
      'person': person,
      'type': 'fund_in',
      'amount': event.amount,
      'title': event.title.trim().isEmpty ? 'Received' : event.title.trim(),
      'category': '',
      'date': date,
      'time': time,
      'account': event.accountName,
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

    _addThirdPartyAccountMovement(
      person: person,
      accountName: event.accountName,
      amount: event.amount,
      title: 'Third Party In - $person',
      thirdPartyType: 'fund_in',
      date: date,
      time: time,
    );
    add(ShowAccountsEvent());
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
      'account': event.accountName,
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

    _addThirdPartyAccountMovement(
      person: person,
      accountName: event.accountName,
      amount: -event.amount,
      title: 'Third Party Out - $person',
      thirdPartyType: 'fund_out',
      date: date,
      time: time,
    );
    add(ShowAccountsEvent());
  }

  FutureOr<void> addThirdPartyExpenseEvent(
    AddThirdPartyExpenseEvent event,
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

    final entry = {
      'person': person,
      'type': 'expense',
      'amount': event.amount,
      'title': event.title.trim(),
      'category': event.category.trim(),
      'date': date,
      'time': time,
      'account': event.accountName,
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

    _addThirdPartyAccountMovement(
      person: person,
      accountName: event.accountName,
      amount: -event.amount,
      title: 'Third Party Expense - $person',
      thirdPartyType: 'expense',
      date: date,
      time: time,
    );
    add(ShowAccountsEvent());
  }

  /// Records entrusted money as sitting in an investment fund instead of in
  /// hand. It writes no account row: the cash already moved through the normal
  /// investment entries, so this only re-labels where the owner's money is.
  FutureOr<void> markThirdPartyInvestmentEvent(
    MarkThirdPartyInvestmentEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;
    final person = event.person.trim();
    final fund = event.fund.trim();
    if (person.isEmpty || fund.isEmpty || event.amount <= 0) return;
    if (!kThirdPartyMemoTypes.contains(event.type)) return;

    final DateTime currentDateTime = DateTime.now();
    final String date = (event.date != null && event.date!.trim().isNotEmpty)
        ? event.date!.trim()
        : DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    final String time = DateFormat('hh:mm a').format(currentDateTime);

    final entry = {
      'person': person,
      'type': event.type,
      'amount': event.amount,
      'title': event.title.trim().isEmpty
          ? (event.type == 'invest' ? 'Invested' : 'Redeemed')
          : event.title.trim(),
      'category': '',
      'date': date,
      'time': time,
      'account': '',
      'fund': fund,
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
            _mapString(e, 'category') == _mapString(event.entry, 'category') &&
            _mapString(e, 'fund') == _mapString(event.entry, 'fund'),
      );
    final updated = _recalculateThirdPartyLedgerBalances(updatedRaw);
    await storeList(updated, 'third_party_ledger_key_${state.uuid}');
    await _syncThirdPartyLedgerToAccounts(updated);
    final aggregated = _aggregateThirdPartyPeople(updated);
    emit(
      state.copyWith(
        thirdPartyLedger: updated,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
    add(ShowAccountsEvent());
  }

  bool _isSameThirdPartyLedgerEntry(
    Map<String, dynamic> left,
    Map<String, dynamic> right,
  ) {
    return _mapString(left, 'person') == _mapString(right, 'person') &&
        _mapString(left, 'type') == _mapString(right, 'type') &&
        _mapInt(left, 'amount') == _mapInt(right, 'amount') &&
        _mapString(left, 'date') == _mapString(right, 'date') &&
        _mapString(left, 'time') == _mapString(right, 'time') &&
        _mapString(left, 'title') == _mapString(right, 'title') &&
        _mapString(left, 'category') == _mapString(right, 'category') &&
        _mapString(left, 'account') == _mapString(right, 'account') &&
        _mapString(left, 'fund') == _mapString(right, 'fund');
  }

  FutureOr<void> updateThirdPartyLedgerEntryEvent(
    UpdateThirdPartyLedgerEntryEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.uuid.isEmpty) return;

    final updatedRaw = List<Map<String, dynamic>>.from(state.thirdPartyLedger);
    final entryIndex = updatedRaw.indexWhere(
      (entry) => _isSameThirdPartyLedgerEntry(entry, event.originalEntry),
    );
    if (entryIndex == -1) return;

    updatedRaw[entryIndex] = Map<String, dynamic>.from(event.updatedEntry);
    final updated = _recalculateThirdPartyLedgerBalances(updatedRaw);
    await storeList(updated, 'third_party_ledger_key_${state.uuid}');
    await _syncThirdPartyLedgerToAccounts(updated);
    final aggregated = _aggregateThirdPartyPeople(updated);
    emit(
      state.copyWith(
        thirdPartyLedger: updated,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
    add(ShowAccountsEvent());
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
    await _syncThirdPartyLedgerToAccounts(updated);
    final aggregated = _aggregateThirdPartyPeople(updated);
    emit(
      state.copyWith(
        thirdPartyLedger: updated,
        aggregatedThirdPartyPeople: aggregated,
      ),
    );
    add(ShowAccountsEvent());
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

  /// Android 13+ no longer grants [Permission.storage]. Request it only when
  /// useful, then pick a directory we can actually write to.
  Future<Directory> _resolveExcelExportDirectory() async {
    if (Platform.isAndroid) {
      final storageStatus = await Permission.storage.status;
      if (!storageStatus.isGranted) {
        await Permission.storage.request();
      }

      final publicDownloads = Directory('/storage/emulated/0/Download');
      if (await _canWriteToDirectory(publicDownloads)) {
        return publicDownloads;
      }

      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) return externalDir;

      return getApplicationDocumentsDirectory();
    }

    final downloadsDir = await getDownloadsDirectory();
    if (downloadsDir != null) return downloadsDir;
    return getApplicationDocumentsDirectory();
  }

  Future<bool> _canWriteToDirectory(Directory dir) async {
    try {
      if (!await dir.exists()) return false;
      final probe = File(
        '${dir.path}/.expense_diaries_write_probe_${DateTime.now().millisecondsSinceEpoch}',
      );
      await probe.writeAsString('ok', flush: true);
      await probe.delete();
      return true;
    } catch (_) {
      return false;
    }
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
        for (final key in expenses[0].keys) {
          expensesSheet.getRangeByIndex(1, col).setText(key);
          col++;
        }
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
        for (final key in accounts[0].keys) {
          accountsSheet.getRangeByIndex(1, col).setText(key);
          col++;
        }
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

      final downloadsDir = await _resolveExcelExportDirectory();
      final now = DateTime.now();
      final formattedDate = DateFormat('yyyyMMdd_HHmmss').format(now);
      final file = File(
        '${downloadsDir.path}/ExpenseDiaries_$formattedDate.xlsx',
      );
      await file.writeAsBytes(bytes, flush: true);
      if (Platform.isAndroid) {
        emit(
          state.copyWith(
            status: 'success',
            message: 'Excel file saved to: ${file.path}',
          ),
        );
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile(
                file.path,
                mimeType:
                    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              ),
            ],
            subject: 'Expense Diaries export',
          ),
        );
        emit(state.copyWith(status: 'success', message: 'Excel file exported'));
      }
    } catch (e) {
      emit(
        state.copyWith(status: 'error', message: 'Failed to export Excel: $e'),
      );
    }
  }
}
