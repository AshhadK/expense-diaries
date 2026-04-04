import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../bloc/home_bloc.dart';
import 'home_page.dart';

class DetailedAccountsPage extends StatefulWidget {
  const DetailedAccountsPage({super.key});

  @override
  State<DetailedAccountsPage> createState() => _DetailedAccountsPageState();
}

class _DetailedAccountsPageState extends State<DetailedAccountsPage> {
  final HomeBloc homeBloc = HomeBloc();
  final DateFormat _dateTimeFormat = DateFormat('dd-MMMM-yyyy hh:mm a');
  final DateFormat _monthLabelFormat = DateFormat('MMMM yyyy');

  String _selectedFilter = 'all_time';
  String? _expandedYearMonth;

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());

    final now = DateTime.now();
    _expandedYearMonth = '${now.year}-${now.month}';
  }

  @override
  void dispose() {
    homeBloc.close();
    super.dispose();
  }

  bool _isInvestmentRelated(Map<String, dynamic> tx) {
    final category = tx['category']?.toString().toLowerCase() ?? '';
    if (category == 'investment') return true;
    final name = tx['name']?.toString() ?? '';
    return name == 'Al Meezan' || name == 'Pak Qatar';
  }

  DateTime? _parseTxDateTime(Map<String, dynamic> tx) {
    final dateString = tx['date']?.toString() ?? '';
    final timeString = tx['time']?.toString() ?? '';
    if (dateString.isEmpty || timeString.isEmpty) return null;
    try {
      return _dateTimeFormat.parse('$dateString $timeString');
    } catch (_) {
      return null;
    }
  }

  int _txAmount(Map<String, dynamic> tx) {
    final raw = tx['amount'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  int _txBalance(Map<String, dynamic> tx) {
    final raw = tx['balance'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  List<Map<String, dynamic>> _externalDepositsAllTime(HomeState state) {
    final accounts = state.myAccounts;
    if (accounts.isEmpty) return [];

    final Map<String, Set<String>> negativeByKey = {};
    for (final tx in accounts) {
      final amount = _txAmount(tx);
      if (amount >= 0) continue;
      final dateString = tx['date']?.toString() ?? '';
      final timeString = tx['time']?.toString() ?? '';
      if (dateString.isEmpty || timeString.isEmpty) continue;
      final absAmount = amount.abs();
      final key = '$dateString $timeString|$absAmount';
      final accountName = tx['name']?.toString() ?? '';
      (negativeByKey[key] ??= <String>{}).add(accountName);
    }

    final List<Map<String, dynamic>> deposits = [];
    for (final tx in accounts) {
      final amount = _txAmount(tx);
      if (amount <= 0) continue;

      final dateString = tx['date']?.toString() ?? '';
      final timeString = tx['time']?.toString() ?? '';
      if (dateString.isEmpty || timeString.isEmpty) continue;

      final key = '$dateString $timeString|$amount';
      final negativeAccounts = negativeByKey[key];
      if (negativeAccounts != null && negativeAccounts.isNotEmpty) {
        final accountName = tx['name']?.toString() ?? '';
        final isInternalTransfer = negativeAccounts.any(
          (negAccount) => negAccount.isNotEmpty && negAccount != accountName,
        );
        if (isInternalTransfer) continue;
      }

      deposits.add(tx);
    }

    deposits.sort((a, b) {
      final aDt = _parseTxDateTime(a);
      final bDt = _parseTxDateTime(b);
      if (aDt == null && bDt == null) return 0;
      if (aDt == null) return 1;
      if (bDt == null) return -1;
      return bDt.compareTo(aDt);
    });

    return deposits;
  }

  List<Map<String, dynamic>> _applyTimeFilter(List<Map<String, dynamic>> list) {
    if (_selectedFilter == 'all_time') return list;

    final now = DateTime.now();
    DateTime start;
    DateTime end;

    if (_selectedFilter == 'previous_month') {
      final prevMonth = DateTime(now.year, now.month - 1, 1);
      start = DateTime(prevMonth.year, prevMonth.month, 1);
      end = DateTime(prevMonth.year, prevMonth.month + 1, 0, 23, 59, 59, 999);
    } else {
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
    }

    return list.where((tx) {
      final dt = _parseTxDateTime(tx);
      if (dt == null) return false;
      return !dt.isBefore(start) && !dt.isAfter(end);
    }).toList();
  }

  int _sumAmounts(List<Map<String, dynamic>> list) {
    int sum = 0;
    for (final tx in list) {
      sum += _txAmount(tx).abs();
    }
    return sum;
  }

  Map<String, List<Map<String, dynamic>>> _groupByYearMonth(
    List<Map<String, dynamic>> list,
  ) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final tx in list) {
      final dt = _parseTxDateTime(tx);
      if (dt == null) continue;
      final key = '${dt.year}-${dt.month}';
      (grouped[key] ??= []).add(tx);
    }
    return grouped;
  }

  String _yearMonthLabel(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return key;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return key;
    return _monthLabelFormat.format(DateTime(year, month, 1));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        final allDeposits = _externalDepositsAllTime(state);
        final filteredDeposits = _applyTimeFilter(allDeposits);
        final totalAllTime = _sumAmounts(allDeposits);
        final totalFiltered = _sumAmounts(filteredDeposits);

        final investmentDeposits =
            filteredDeposits.where(_isInvestmentRelated).toList();
        final nonInvestmentDeposits =
            filteredDeposits.where((tx) => !_isInvestmentRelated(tx)).toList();

        final grouped = _groupByYearMonth(nonInvestmentDeposits);
        final groupedInvestments = _groupByYearMonth(investmentDeposits);
        final keys = grouped.keys.toList()
          ..sort((a, b) {
            final aParts = a.split('-');
            final bParts = b.split('-');
            final aYear = int.tryParse(aParts.first) ?? 0;
            final aMonth = int.tryParse(aParts.length > 1 ? aParts[1] : '') ?? 0;
            final bYear = int.tryParse(bParts.first) ?? 0;
            final bMonth = int.tryParse(bParts.length > 1 ? bParts[1] : '') ?? 0;
            if (aYear != bYear) return bYear.compareTo(aYear);
            return bMonth.compareTo(aMonth);
          });
        final investmentKeys = groupedInvestments.keys.toList()
          ..sort((a, b) {
            final aParts = a.split('-');
            final bParts = b.split('-');
            final aYear = int.tryParse(aParts.first) ?? 0;
            final aMonth = int.tryParse(aParts.length > 1 ? aParts[1] : '') ?? 0;
            final bYear = int.tryParse(bParts.first) ?? 0;
            final bMonth = int.tryParse(bParts.length > 1 ? bParts[1] : '') ?? 0;
            if (aYear != bYear) return bYear.compareTo(aYear);
            return bMonth.compareTo(aMonth);
          });

        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: Text(
              "DETAILED ACCOUNTS",
              style: TextStyle(
                color: primaryColor,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const HomePage()),
                );
              },
            ),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              homeBloc.add(OnPageLoadEvents());
              return Future.delayed(const Duration(milliseconds: 300));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        BoxShadowBalanceWidget(
                          balanceType: 'Deposited (All Time)',
                          value: totalAllTime,
                        ),
                        BoxShadowBalanceWidget(
                          balanceType: 'Deposited (Filter)',
                          value: totalFiltered,
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Show:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        DropdownButton<String>(
                          value: _selectedFilter,
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _selectedFilter = value;
                            });
                          },
                          items: const [
                            DropdownMenuItem(
                              value: 'this_month',
                              child: Text('This Month'),
                            ),
                            DropdownMenuItem(
                              value: 'previous_month',
                              child: Text('Previous Month'),
                            ),
                            DropdownMenuItem(
                              value: 'all_time',
                              child: Text('All Time'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    if (investmentDeposits.isNotEmpty) ...[
                      Text(
                        'Investments (Monthly Combined)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Column(
                        children: investmentKeys.map((key) {
                          final monthTx = groupedInvestments[key] ?? [];
                          final monthTotal = _sumAmounts(monthTx);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: primaryColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    _yearMonthLabel(key),
                                    style: TextStyle(
                                      color: white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    "+ Rs. $monthTotal",
                                    style: TextStyle(
                                      color: white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (nonInvestmentDeposits.isEmpty &&
                        investmentDeposits.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            children: [
                              Icon(
                                Icons.payments_outlined,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "No deposits found for this period",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Column(
                        children: keys.map((key) {
                          final monthTx = grouped[key] ?? [];
                          final monthTotal = _sumAmounts(monthTx);

                          final isExpanded = _expandedYearMonth == key;
                          return Column(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _expandedYearMonth = isExpanded ? null : key;
                                  });
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        child: Text(
                                          _yearMonthLabel(key),
                                          style: TextStyle(
                                            color: white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        child: Text(
                                          "+ Rs. $monthTotal",
                                          style: TextStyle(
                                            color: white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isExpanded)
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: monthTx.length,
                                  itemBuilder: (context, index) {
                                    final tx = monthTx[index];
                                    final title = tx['name']?.toString() ?? '';
                                    final subtitle = tx['title']?.toString() ?? '';
                                    final amount = _txAmount(tx);
                                    final balance = _txBalance(tx);
                                    final time = tx['time']?.toString() ?? '';
                                    return TransactionsDataDisplay(
                                      type: 'account',
                                      time: time,
                                      title: title,
                                      subtitle: subtitle,
                                      amount: amount,
                                      balance: balance,
                                    );
                                  },
                                ),
                            ],
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
