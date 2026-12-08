import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../bloc/home_bloc.dart';
import 'home_page.dart';

class DetailedAccountsPage extends StatefulWidget {
  final String? accountName;

  const DetailedAccountsPage({super.key, this.accountName});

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

  bool _isThirdPartyRelated(Map<String, dynamic> tx) {
    final category = tx['category']?.toString().toLowerCase() ?? '';
    if (category == 'third_party' ||
        category == 'third party' ||
        category == 'thirdparty') {
      return true;
    }
    final title = tx['title']?.toString().toLowerCase() ?? '';
    if (title.contains('third party') ||
        title.contains('thirdparty') ||
        title.contains('3rd party')) {
      return true;
    }
    return false;
  }

  /// Person carried on a payable/receivable ledger row title.
  static const List<String> _ledgerTitlePrefixes = [
    'Payable booked - ',
    'Payable removed - ',
    'Paid to ',
    'Receivable booked - ',
    'Receivable removed - ',
    'Received from ',
    'Repaid loan to ',
    'Loan repayment from ',
  ];

  String? _ledgerPerson(String title) {
    for (final prefix in _ledgerTitlePrefixes) {
      if (title.startsWith(prefix)) {
        final person = title.substring(prefix.length).trim().toLowerCase();
        return person.isEmpty ? null : person;
      }
    }
    return null;
  }

  /// Booking a payable and collecting a receivable both put cash into an
  /// account, but neither is money earned: the payable's repayment and the
  /// receivable's original outlay are their counterparts. Once a deposit is
  /// fully covered by its counterpart rows for that person it nets to zero, so
  /// it is no longer a deposit and is left off this page. Partially covered
  /// bookings still hold cash and stay listed.
  Set<int> _nettedLedgerIndices(
    List<Map<String, dynamic>> accounts,
    Set<String> deletedKeys,
  ) {
    final Map<String, int> offsetByPair = {};
    final Map<String, List<int>> depositIndexByPair = {};

    for (var i = 0; i < accounts.length; i++) {
      final tx = accounts[i];
      if (_isThirdPartyRelated(tx)) continue;
      final category = (tx['category']?.toString() ?? '').toLowerCase();
      if (category != 'payable' && category != 'receivable') continue;
      final person = _ledgerPerson(tx['title']?.toString() ?? '');
      if (person == null) continue;
      final key = '$category|$person';
      final amount = _txAmount(tx);
      if (amount < 0) {
        offsetByPair[key] = (offsetByPair[key] ?? 0) + amount.abs();
      } else if (amount > 0) {
        final depositKey =
            '${tx['name']?.toString() ?? ''}'
            '|${tx['date']?.toString() ?? ''} ${tx['time']?.toString() ?? ''}'
            '|$amount';
        if (deletedKeys.contains(depositKey)) continue;
        (depositIndexByPair[key] ??= <int>[]).add(i);
      }
    }

    final Set<int> netted = {};
    for (final entry in depositIndexByPair.entries) {
      int remaining = offsetByPair[entry.key] ?? 0;
      final indices = entry.value
        ..sort((a, b) {
          final aDt = _parseTxDateTime(accounts[a]);
          final bDt = _parseTxDateTime(accounts[b]);
          if (aDt == null && bDt == null) return a.compareTo(b);
          if (aDt == null) return 1;
          if (bDt == null) return -1;
          return aDt.compareTo(bDt);
        });
      for (final i in indices) {
        final amount = _txAmount(accounts[i]);
        if (amount > remaining) break;
        remaining -= amount;
        netted.add(i);
      }
    }
    return netted;
  }

  DateTime? _parseTxDateTime(Map<String, dynamic> tx) {
    final dateString = tx['date']?.toString() ?? '';
    final timeString = tx['time']?.toString() ?? '';
    if (dateString.isEmpty) return null;
    try {
      // Legacy rows can carry a date with no time; they must not vanish.
      if (timeString.isEmpty) {
        return DateFormat('dd-MMMM-yyyy').parse(dateString);
      }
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

  int _currentAccountBalance(HomeState state, String name) {
    final item = state.aggregatedAccountsList.firstWhere(
      (a) => (a['name']?.toString() ?? '') == name,
      orElse: () => {},
    );
    if (item.isEmpty) return 0;
    final raw = item['amount'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  Map<String, Map<String, dynamic>> _accountSnapshot(HomeState state) {
    final Map<String, Map<String, dynamic>> result = {};
    for (final a in state.aggregatedAccountsList) {
      final name = a['name']?.toString() ?? '';
      if (name.isEmpty) continue;
      final raw = a['amount'];
      final int amount = raw is int
          ? raw
          : raw is num
          ? raw.toInt()
          : int.tryParse(raw?.toString() ?? '') ?? 0;
      final logo = a['logo']?.toString() ?? '';
      result[name] = {'balance': amount, 'logo': logo};
    }
    return result;
  }

  List<Map<String, dynamic>> _externalDepositsAllTime(HomeState state) {
    final accounts = state.myAccounts;
    if (accounts.isEmpty) return [];

    final Map<String, Set<String>> negativeByKey = {};
    final Set<String> deletedKeys = {};
    for (final tx in accounts) {
      if (_isThirdPartyRelated(tx)) continue;
      final dateString = tx['date']?.toString() ?? '';
      final timeString = tx['time']?.toString() ?? '';
      if (dateString.isEmpty) continue;
      final accountName = tx['name']?.toString() ?? '';
      final title = tx['title']?.toString() ?? '';
      if (title == 'Deleted' && accountName.isNotEmpty) {
        final deletedAmountRaw = tx['deleted_amount'];
        final int deletedAmount = deletedAmountRaw is int
            ? deletedAmountRaw
            : deletedAmountRaw is num
            ? deletedAmountRaw.toInt()
            : int.tryParse(deletedAmountRaw?.toString() ?? '') ?? 0;
        if (deletedAmount > 0) {
          final key = '$dateString $timeString|$deletedAmount';
          deletedKeys.add('$accountName|$key');
        } else {
          final amount = _txAmount(tx);
          if (amount < 0) {
            final absAmount = amount.abs();
            final key = '$dateString $timeString|$absAmount';
            deletedKeys.add('$accountName|$key');
          }
        }
        continue;
      }

      final amount = _txAmount(tx);
      if (amount >= 0) continue;
      if (title == 'Deleted Adjustment') continue;
      final absAmount = amount.abs();
      final key = '$dateString $timeString|$absAmount';
      (negativeByKey[key] ??= <String>{}).add(accountName);
    }

    final List<Map<String, dynamic>> deposits = [];
    final Set<int> nettedIndices = _nettedLedgerIndices(accounts, deletedKeys);
    for (var i = 0; i < accounts.length; i++) {
      final tx = accounts[i];
      if (_isThirdPartyRelated(tx)) continue;
      if (nettedIndices.contains(i)) continue;
      if (widget.accountName != null &&
          widget.accountName!.isNotEmpty &&
          (tx['name']?.toString() ?? '') != widget.accountName) {
        continue;
      }
      final amount = _txAmount(tx);
      if (amount <= 0) continue;

      final title = tx['title']?.toString() ?? '';
      if (title == 'Recovered') continue;
      final category = (tx['category']?.toString() ?? '').toLowerCase();
      if (category == 'loan') continue;
      if (category == 'bc') continue;

      final dateString = tx['date']?.toString() ?? '';
      final timeString = tx['time']?.toString() ?? '';
      if (dateString.isEmpty) continue;

      final key = '$dateString $timeString|$amount';
      final accountName = tx['name']?.toString() ?? '';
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

  // Display-only mirror of the October salary (credited to Allied Bank, so
  // this page shows no October activity). There is no stored row behind it —
  // it must stay non-editable, non-deletable, and only renders while the
  // real Allied Bank salary row exists.
  Map<String, dynamic>? _octoberSalaryDisplayRow(HomeState state) {
    if (widget.accountName != 'Bank Al Habib') return null;
    final salaryExists = state.myAccounts.any((tx) {
      final title = tx['title']?.toString() ?? '';
      final date = tx['date']?.toString() ?? '';
      return title == 'Salary Cr' &&
          _txAmount(tx) == 98136 &&
          date.contains('October-2026');
    });
    if (!salaryExists) return null;
    return {
      'name': 'Bank Al Habib',
      'title': 'Salary Cr',
      'amount': 98136,
      'date': '11-October-2026',
      'time': '10:38 PM',
      '_displayOnly': true,
    };
  }

  Future<bool> _confirmDeleteDeposit({
    required HomeState state,
    required Map<String, dynamic> tx,
  }) async {
    final name = tx['name']?.toString() ?? '';
    final amount = _txAmount(tx);
    if (name.isEmpty || amount <= 0) return false;

    final accounts = _accountSnapshot(state);
    int totalAvailable = 0;
    for (final entry in accounts.values) {
      final b = entry['balance'];
      final int balance = b is int
          ? b
          : b is num
          ? b.toInt()
          : int.tryParse(b?.toString() ?? '') ?? 0;
      if (balance > 0) totalAvailable += balance;
    }
    if (totalAvailable < amount) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: const Text(
            'Insufficient total balance to delete this entry',
          ),
        ),
      );
      return false;
    }

    final ok =
        await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Delete Deposit'),
              content: const Text('Do you want to delete this deposit entry?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        ) ??
        false;
    if (!ok) return false;

    final dateString = tx['date']?.toString() ?? '';
    final timeString = tx['time']?.toString() ?? '';
    final originalLogo = tx['logo']?.toString() ?? '';

    final Map<String, int> running = {};
    for (final entry in accounts.entries) {
      final b = entry.value['balance'];
      final int balance = b is int
          ? b
          : b is num
          ? b.toInt()
          : int.tryParse(b?.toString() ?? '') ?? 0;
      running[entry.key] = balance;
    }

    final candidates = running.entries
        .where((e) => e.value > 0)
        .map((e) => e.key)
        .toList();
    candidates.sort((a, b) {
      if (a == name && b != name) return -1;
      if (b == name && a != name) return 1;
      final ba = running[a] ?? 0;
      final bb = running[b] ?? 0;
      if (ba != bb) return bb.compareTo(ba);
      return a.compareTo(b);
    });

    int remaining = amount;
    final List<Map<String, dynamic>> deductions = [];
    for (final accName in candidates) {
      if (remaining <= 0) break;
      final bal = running[accName] ?? 0;
      if (bal <= 0) continue;
      final take = bal >= remaining ? remaining : bal;
      remaining -= take;
      running[accName] = bal - take;
      deductions.add({'name': accName, 'amount': take});
    }
    if (remaining > 0) return false;

    for (final d in deductions) {
      final accName = d['name']?.toString() ?? '';
      final takeRaw = d['amount'];
      final int take = takeRaw is int
          ? takeRaw
          : takeRaw is num
          ? takeRaw.toInt()
          : int.tryParse(takeRaw?.toString() ?? '') ?? 0;
      if (accName.isEmpty || take <= 0) continue;
      final logo = (accounts[accName]?['logo']?.toString() ?? '');
      final balanceAfter = running[accName] ?? 0;
      homeBloc.add(
        AddAccountEvent(
          account: {
            'name': accName,
            'logo': logo,
            'title': 'Deleted Adjustment',
            'amount': -take,
            'balance': balanceAfter,
            'date': dateString,
            'time': timeString,
          },
        ),
      );
    }

    final markerBalance = running[name] ?? _currentAccountBalance(state, name);
    homeBloc.add(
      AddAccountEvent(
        account: {
          'name': name,
          'logo': originalLogo,
          'title': 'Deleted',
          'amount': 0,
          'deleted_amount': amount,
          'balance': markerBalance,
          'date': dateString,
          'time': timeString,
        },
      ),
    );
    homeBloc.add(ShowAccountsEvent());
    return true;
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

  Future<void> _showEditTxDialog(
    BuildContext context,
    HomeState state,
    Map<String, dynamic> tx,
  ) async {
    final int currentAmount = _txAmount(tx);
    final amountCtrl = TextEditingController(text: currentAmount.toString());
    final focusNode = FocusNode();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Transaction'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Account: ${tx['name'] ?? ''}',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                'Title: ${tx['title'] ?? ''}',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                focusNode: focusNode,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  border: OutlineInputBorder(),
                  prefixText: 'Rs. ',
                  helperText: 'Negative = deduction, Positive = deposit',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'If this entry is part of a transfer, the paired entry will be adjusted automatically. If source account has insufficient funds, update will fail.',
                style: TextStyle(fontSize: 11, color: Colors.black45),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (result != true) {
      amountCtrl.dispose();
      focusNode.dispose();
      return;
    }
    final parsed = int.tryParse(amountCtrl.text.trim());
    if (!context.mounted) {
      amountCtrl.dispose();
      focusNode.dispose();
      return;
    }
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: Text('Enter a valid number'),
        ),
      );
      amountCtrl.dispose();
      focusNode.dispose();
      return;
    }
    homeBloc.add(
      UpdateAccountTransactionEvent(originalEntry: tx, updatedAmount: parsed),
    );
    homeBloc.add(OnPageLoadEvents());
    Future.delayed(const Duration(milliseconds: 300), () {
      amountCtrl.dispose();
      focusNode.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeBloc, HomeState>(
      bloc: homeBloc,
      listenWhen: (prev, curr) =>
          prev.status != curr.status &&
          curr.status.isNotEmpty &&
          curr.message.isNotEmpty,
      listener: (context, state) {
        final color = state.status == 'error' ? errorRed : successGreen;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: color,
            content: Text(
              state.message,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      },
      child: BlocBuilder<HomeBloc, HomeState>(
        bloc: homeBloc,
        builder: (context, state) {
          final allDeposits = _externalDepositsAllTime(state);
          final salaryRow = _octoberSalaryDisplayRow(state);
          final displayedDeposits = <Map<String, dynamic>>[
            ...allDeposits,
            if (salaryRow != null) salaryRow,
          ];
          final filteredDeposits = _applyTimeFilter(displayedDeposits);
          final totalAllTime = _sumAmounts(allDeposits);
          final totalFiltered = _sumAmounts(filteredDeposits);

          final investmentDeposits = filteredDeposits
              .where(_isInvestmentRelated)
              .toList();
          final nonInvestmentDeposits = filteredDeposits
              .where((tx) => !_isInvestmentRelated(tx))
              .toList();

          final grouped = _groupByYearMonth(nonInvestmentDeposits);
          final keys = grouped.keys.toList()
            ..sort((a, b) {
              final aParts = a.split('-');
              final bParts = b.split('-');
              final aYear = int.tryParse(aParts.first) ?? 0;
              final aMonth =
                  int.tryParse(aParts.length > 1 ? aParts[1] : '') ?? 0;
              final bYear = int.tryParse(bParts.first) ?? 0;
              final bMonth =
                  int.tryParse(bParts.length > 1 ? bParts[1] : '') ?? 0;
              if (aYear != bYear) return bYear.compareTo(aYear);
              return bMonth.compareTo(aMonth);
            });
          return Scaffold(
            appBar: AppBar(
              centerTitle: true,
              title: Text(
                widget.accountName == null || widget.accountName!.isEmpty
                    ? "DETAILED ACCOUNTS"
                    : "DETAILED: ${widget.accountName}",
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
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
                      // if (investmentDeposits.isNotEmpty) ...[
                      //   Text(
                      //     'Investments (Monthly Combined)',
                      //     style: TextStyle(
                      //       fontWeight: FontWeight.bold,
                      //       color: primaryColor,
                      //     ),
                      //   ),
                      //   const SizedBox(height: 10),
                      //   Column(
                      //     children: investmentKeys.map((key) {
                      //       final monthTx = groupedInvestments[key] ?? [];
                      //       final monthTotal = _sumAmounts(monthTx);
                      //       return Container(
                      //         margin: const EdgeInsets.only(bottom: 12),
                      //         padding: const EdgeInsets.symmetric(vertical: 10),
                      //         decoration: BoxDecoration(
                      //           color: primaryColor,
                      //           borderRadius: BorderRadius.circular(10),
                      //         ),
                      //         child: Row(
                      //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      //           children: [
                      //             Padding(
                      //               padding:
                      //                   const EdgeInsets.symmetric(horizontal: 12),
                      //               child: Text(
                      //                 _yearMonthLabel(key),
                      //                 style: TextStyle(
                      //                   color: white,
                      //                   fontWeight: FontWeight.bold,
                      //                 ),
                      //               ),
                      //             ),
                      //             Padding(
                      //               padding:
                      //                   const EdgeInsets.symmetric(horizontal: 12),
                      //               child: Text(
                      //                 "+ Rs. $monthTotal",
                      //                 style: TextStyle(
                      //                   color: white,
                      //                   fontWeight: FontWeight.bold,
                      //                 ),
                      //               ),
                      //             ),
                      //           ],
                      //         ),
                      //       );
                      //     }).toList(),
                      //   ),
                      //   const SizedBox(height: 10),
                      // ],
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
                                      _expandedYearMonth = isExpanded
                                          ? null
                                          : key;
                                    });
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primaryColor,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: Text(
                                            _yearMonthLabel(key),
                                            style: TextStyle(
                                              color: white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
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
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: monthTx.length,
                                    itemBuilder: (context, index) {
                                      final tx = monthTx[index];
                                      final displayOnly =
                                          tx['_displayOnly'] == true;
                                      final title =
                                          tx['name']?.toString() ?? '';
                                      final subtitle =
                                          tx['title']?.toString() ?? '';
                                      final amount = _txAmount(tx);
                                      final balance = _txBalance(tx);
                                      final time = tx['time']?.toString() ?? '';
                                      if (displayOnly) {
                                        return TransactionsDataDisplay(
                                          type: 'account',
                                          time: time,
                                          title: title,
                                          subtitle: subtitle,
                                          amount: amount,
                                          balance: balance,
                                        );
                                      }
                                      return Dismissible(
                                        key: ValueKey(
                                          '${tx['name']}|${tx['date']}|${tx['time']}|${tx['amount']}|${tx['title']}',
                                        ),
                                        direction: DismissDirection.horizontal,
                                        confirmDismiss: (dir) async {
                                          if (dir ==
                                              DismissDirection.startToEnd) {
                                            await _showEditTxDialog(
                                              context,
                                              state,
                                              tx,
                                            );
                                            return false;
                                          }
                                          return _confirmDeleteDeposit(
                                            state: state,
                                            tx: tx,
                                          );
                                        },
                                        background: Container(
                                          alignment: Alignment.centerLeft,
                                          padding: const EdgeInsets.only(
                                            left: 20,
                                          ),
                                          color: primaryColor,
                                          child: const Icon(
                                            Icons.edit,
                                            color: Colors.white,
                                          ),
                                        ),
                                        secondaryBackground: Container(
                                          alignment: Alignment.centerRight,
                                          padding: const EdgeInsets.only(
                                            right: 20,
                                          ),
                                          color: errorRed,
                                          child: const Icon(
                                            Icons.delete,
                                            color: Colors.white,
                                          ),
                                        ),
                                        child: TransactionsDataDisplay(
                                          type: 'account',
                                          time: time,
                                          title: title,
                                          subtitle: subtitle,
                                          amount: amount,
                                          balance: balance,
                                        ),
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
      ),
    );
  }
}
