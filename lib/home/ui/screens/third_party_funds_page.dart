import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_convert_to_pdf.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../bloc/home_bloc.dart';

class ThirdPartyFundsPage extends StatefulWidget {
  const ThirdPartyFundsPage({super.key});

  @override
  State<ThirdPartyFundsPage> createState() => _ThirdPartyFundsPageState();
}

class _ThirdPartyFundsPageState extends State<ThirdPartyFundsPage> {
  final HomeBloc homeBloc = HomeBloc();

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
  }

  @override
  void dispose() {
    homeBloc.close();
    super.dispose();
  }

  int _int(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  String _string(dynamic value, {String fallback = ''}) {
    final s = value?.toString() ?? '';
    return s.isEmpty ? fallback : s;
  }

  int _totalHeld(List<Map<String, dynamic>> people) {
    int sum = 0;
    for (final p in people) {
      final balance = _int(p['balance']);
      if (balance > 0) sum += balance;
    }
    return sum;
  }

  int _totalInvested(List<Map<String, dynamic>> people) {
    int sum = 0;
    for (final p in people) {
      sum += _int(p['inInvestments']);
    }
    return sum;
  }

  DateTime? _parseEntryDate(Map<String, dynamic> entry) {
    final date = _string(entry['date']);
    if (date.isEmpty) return null;
    try {
      return DateFormat('dd-MMMM-yyyy').parse(date);
    } catch (_) {
      return null;
    }
  }

  Map<String, int> _ledgerTotals(List<Map<String, dynamic>> entries) {
    int received = 0;
    int spent = 0;
    int returned = 0;

    for (final entry in entries) {
      final type = _string(entry['type']);
      final amount = _int(entry['amount']);
      if (type == 'fund_in') {
        received += amount;
      } else if (type == 'expense') {
        spent += amount;
      } else if (type == 'fund_out') {
        returned += amount;
      }
    }

    return {
      'received': received,
      'spent': spent,
      'returned': returned,
      'net': received - spent - returned,
    };
  }

  Map<String, List<Map<String, dynamic>>> _groupLedgerByMonth(
    List<Map<String, dynamic>> ledger,
  ) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final entry in ledger) {
      final date = _parseEntryDate(entry);
      if (date == null) continue;
      final key = DateFormat('yyyy-MM').format(date);
      (grouped[key] ??= []).add(entry);
    }
    return grouped;
  }

  String _monthLabel(String key) {
    try {
      return DateFormat('MMMM yyyy').format(DateFormat('yyyy-MM').parse(key));
    } catch (_) {
      return key;
    }
  }

  Future<void> _showAddFundsDialog() async {
    final personController = TextEditingController();
    final amountController = TextEditingController();
    final titleController = TextEditingController();
    final dateController = TextEditingController();
    String selectedAccountName = homeBloc.state.allAccounts.isNotEmpty
        ? (homeBloc.state.allAccounts.first['name']?.toString() ?? 'Cash')
        : 'Cash';

    final now = DateTime.now();
    dateController.text = DateFormat('dd-MMMM-yyyy').format(now);

    await showDialog(
      context: context,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: primaryColor,
              title: const Text(
                'Add Third-Party Funds',
                style: TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      hintText: 'Held in account',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    initialValue: selectedAccountName,
                    items: homeBloc.state.allAccounts.map((account) {
                      final name = account['name']?.toString() ?? '';
                      return DropdownMenuItem<String>(
                        value: name,
                        child: Text(name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        selectedAccountName = value;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: personController,
                    decoration: const InputDecoration(
                      hintText: 'Person name',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Amount',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      hintText: 'Title (optional)',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: dateController,
                    decoration: const InputDecoration(
                      hintText: 'Date (dd-MMMM-yyyy)',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ],
              ),
              actions: [
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () {
                      final person = personController.text.trim();
                      final amount = int.tryParse(amountController.text) ?? 0;
                      if (person.isEmpty || amount <= 0) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.red,
                            content: Text('Enter person and amount'),
                          ),
                        );
                        return;
                      }
                      homeBloc.add(
                        AddThirdPartyFundEvent(
                          person: person,
                          amount: amount,
                          title: titleController.text,
                          date: dateController.text,
                          accountName: selectedAccountName,
                        ),
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('Add'),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        final people = state.aggregatedThirdPartyPeople;
        final total = _totalHeld(people);
        final investedTotal = _totalInvested(people);
        final ledger = List<Map<String, dynamic>>.from(state.thirdPartyLedger);
        final groupedByMonth = _groupLedgerByMonth(ledger);
        final monthKeys = groupedByMonth.keys.toList()
          ..sort((a, b) => b.compareTo(a));
        final thisMonthKey = DateFormat('yyyy-MM').format(DateTime.now());
        final thisMonthTotals = _ledgerTotals(
          groupedByMonth[thisMonthKey] ?? [],
        );

        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: Text(
              'THIRD PARTY FUNDS',
              style: TextStyle(
                color: primaryColor,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              homeBloc.add(ShowThirdPartyFundsEvent());
              return Future.delayed(const Duration(milliseconds: 300));
            },
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                BoxShadowWidget(
                  boxShadowChild: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Held',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              'Rs. $total',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),
                        if (investedTotal != 0) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'In Investments',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[700],
                                ),
                              ),
                              Text(
                                'Rs. $investedTotal',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                BoxShadowWidget(
                  boxShadowChild: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Is Month Rs. ${thisMonthTotals['received']} aye aur Rs. ${thisMonthTotals['spent']} kharch huay',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: primaryColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Received: Rs. ${thisMonthTotals['received']}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: successGreen,
                              ),
                            ),
                            Text(
                              'Spent: Rs. ${thisMonthTotals['spent']}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: errorRed,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      width: 150,
                      child: ElevatedButton(
                        onPressed: _showAddFundsDialog,
                        child: const Text('Add Funds'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (people.isNotEmpty) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Current Balances',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (people.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Text(
                        'No third-party funds yet',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                else
                  ...people.map((p) {
                    final name = _string(p['name']);
                    final balance = _int(p['balance']);
                    final inInvestments = _int(p['inInvestments']);
                    final cashHeld = _int(p['cashHeld']);
                    return Dismissible(
                      key: ValueKey('third_party_person_$name'),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) async {
                        return await showDialog<bool>(
                              context: context,
                              builder: (context) {
                                return AlertDialog(
                                  title: const Text('Delete Person'),
                                  content: Text(
                                    'Delete all records for $name?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                );
                              },
                            ) ??
                            false;
                      },
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: errorRed,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) {
                        homeBloc.add(RemoveThirdPartyPersonEvent(person: name));
                      },
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ThirdPartyPersonDetailPage(person: name),
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          child: BoxShadowWidget(
                            boxShadowChild: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'Rs. $balance',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: balance >= 0
                                              ? successGreen
                                              : errorRed,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (inInvestments != 0) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Cash Rs. $cashHeld  ·  Investments Rs. $inInvestments',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                if (monthKeys.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Month Wise History',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...monthKeys.map((key) {
                    final entries =
                        List<Map<String, dynamic>>.from(
                          groupedByMonth[key] ?? [],
                        )..sort((a, b) {
                          final aValue =
                              '${_string(a['date'])} ${_string(a['time'])}';
                          final bValue =
                              '${_string(b['date'])} ${_string(b['time'])}';
                          return bValue.compareTo(aValue);
                        });
                    final monthTotals = _ledgerTotals(entries);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        children: [
                          BoxShadowWidget(
                            color: primaryColor,
                            boxShadowChild: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _monthLabel(key),
                                    style: TextStyle(
                                      color: white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Aye: Rs. ${monthTotals['received']}',
                                        style: TextStyle(
                                          color: white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'Kharch: Rs. ${monthTotals['spent']}',
                                        style: TextStyle(
                                          color: white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...entries.map((e) {
                            final type = _string(e['type']);
                            final amount = _int(e['amount']);
                            final isMemo =
                                type == 'invest' || type == 'redeem';
                            final displayAmount = isMemo
                                ? amount
                                : type == 'fund_in'
                                ? amount
                                : -amount;
                            final displayType = isMemo
                                ? 'memo'
                                : type == 'expense'
                                ? 'expense'
                                : 'account';
                            final person = _string(e['person']);
                            final title = type == 'fund_in'
                                ? 'Received - $person'
                                : type == 'fund_out'
                                ? 'Returned - $person'
                                : type == 'invest'
                                ? 'Invested - $person'
                                : type == 'redeem'
                                ? 'Redeemed - $person'
                                : 'Expense - $person';
                            final subtitle = type == 'expense'
                                ? _string(e['category'])
                                : isMemo
                                ? _string(e['fund'])
                                : _string(
                                    e['title'],
                                    fallback: type == 'fund_out'
                                        ? 'Return'
                                        : 'Fund',
                                  );
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: TransactionsDataDisplay(
                                type: displayType,
                                time:
                                    '${_string(e['date'])} ${_string(e['time'])}',
                                title: title,
                                subtitle: subtitle,
                                amount: displayAmount,
                                balance: _int(e['balance']),
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class ThirdPartyPersonDetailPage extends StatefulWidget {
  final String person;

  const ThirdPartyPersonDetailPage({super.key, required this.person});

  @override
  State<ThirdPartyPersonDetailPage> createState() =>
      _ThirdPartyPersonDetailPageState();
}

class _ThirdPartyPersonDetailPageState
    extends State<ThirdPartyPersonDetailPage> {
  final HomeBloc homeBloc = HomeBloc();

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
  }

  @override
  void dispose() {
    homeBloc.close();
    super.dispose();
  }

  int _int(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  String _string(dynamic value, {String fallback = ''}) {
    final s = value?.toString() ?? '';
    return s.isEmpty ? fallback : s;
  }

  DateTime? _parseEntryDate(Map<String, dynamic> entry) {
    final date = _string(entry['date']);
    if (date.isEmpty) return null;
    try {
      return DateFormat('dd-MMMM-yyyy').parse(date);
    } catch (_) {
      return null;
    }
  }

  Map<String, int> _entryTotals(List<Map<String, dynamic>> entries) {
    int received = 0;
    int spent = 0;
    int returned = 0;

    for (final entry in entries) {
      final type = _string(entry['type']);
      final amount = _int(entry['amount']);
      if (type == 'fund_in') {
        received += amount;
      } else if (type == 'expense') {
        spent += amount;
      } else if (type == 'fund_out') {
        returned += amount;
      }
    }

    return {
      'received': received,
      'spent': spent,
      'returned': returned,
      'net': received - spent - returned,
    };
  }

  Map<String, List<Map<String, dynamic>>> _groupEntriesByMonth(
    List<Map<String, dynamic>> entries,
  ) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final entry in entries) {
      final date = _parseEntryDate(entry);
      if (date == null) continue;
      final key = DateFormat('yyyy-MM').format(date);
      (grouped[key] ??= []).add(entry);
    }
    return grouped;
  }

  String _monthLabel(String key) {
    try {
      return DateFormat('MMMM yyyy').format(DateFormat('yyyy-MM').parse(key));
    } catch (_) {
      return key;
    }
  }

  Future<bool> _confirmDeleteEntry(Map<String, dynamic> entry) async {
    final type = _string(entry['type']);
    final title = switch (type) {
      'fund_in' => _string(entry['title'], fallback: 'Received'),
      'fund_out' => _string(entry['title'], fallback: 'Returned'),
      'invest' => _string(entry['title'], fallback: 'Invested'),
      'redeem' => _string(entry['title'], fallback: 'Redeemed'),
      _ => _string(entry['title'], fallback: 'Expense'),
    };
    return await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Delete Entry'),
              content: Text('Are you sure you want to delete "$title"?'),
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
  }

  Future<void> _showEditEntryDialog(
    HomeState state,
    Map<String, dynamic> entry,
  ) async {
    final type = _string(entry['type']);
    final amountController = TextEditingController(
      text: _int(entry['amount']).toString(),
    );
    final titleController = TextEditingController(
      text: _string(entry['title']),
    );
    final dateController = TextEditingController(
      text: _string(entry['date']),
    );
    String selectedAccount = _string(entry['account'], fallback: 'Cash');
    final isMemo = type == 'invest' || type == 'redeem';
    final fundOptions = kInvestmentFundNames.toList()..sort();
    String selectedFund = fundOptions.contains(_string(entry['fund']))
        ? _string(entry['fund'])
        : fundOptions.first;
    String selectedCategory = _string(entry['category']);
    final expenseOptions = List<Map<String, dynamic>>.from(state.allExpenses)
      ..sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: primaryColor,
              title: const Text(
                'Edit Entry',
                style: TextStyle(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(),
                    const SizedBox(height: 12),
                    if (isMemo)
                      DropdownButtonFormField<String>(
                        initialValue: selectedFund,
                        decoration: const InputDecoration(
                          hintText: 'Investment fund',
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: fundOptions.map((fund) {
                          return DropdownMenuItem<String>(
                            value: fund,
                            child: Text(fund),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            selectedFund = value;
                          });
                        },
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: selectedAccount,
                        decoration: const InputDecoration(
                          hintText: 'Account',
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: state.allAccounts.map((account) {
                          final name = account['name']?.toString() ?? '';
                          return DropdownMenuItem<String>(
                            value: name,
                            child: Text(name),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            selectedAccount = value;
                          });
                        },
                      ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Amount',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        hintText: 'Title',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    if (type == 'expense') ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory.isEmpty
                            ? null
                            : selectedCategory,
                        decoration: const InputDecoration(
                          hintText: 'Category',
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: expenseOptions.map((expense) {
                          final name = expense['name']?.toString() ?? '';
                          return DropdownMenuItem<String>(
                            value: name,
                            child: Text(name),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            selectedCategory = value;
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: dateController,
                      decoration: const InputDecoration(
                        hintText: 'Date (dd-MMMM-yyyy)',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () {
                      final amount =
                          int.tryParse(amountController.text.trim()) ?? 0;
                      final date = dateController.text.trim();
                      final title = titleController.text.trim();
                      if (amount <= 0 ||
                          date.isEmpty ||
                          (isMemo
                              ? selectedFund.isEmpty
                              : selectedAccount.isEmpty)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.red,
                            content: Text('Fill all required fields'),
                          ),
                        );
                        return;
                      }
                      if (type == 'expense' && selectedCategory.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.red,
                            content: Text('Select a category'),
                          ),
                        );
                        return;
                      }

                      homeBloc.add(
                        UpdateThirdPartyLedgerEntryEvent(
                          originalEntry: entry,
                          updatedEntry: {
                            'person': widget.person,
                            'type': type,
                            'amount': amount,
                            'title': title.isEmpty
                                ? switch (type) {
                                    'fund_in' => 'Received',
                                    'fund_out' => 'Returned',
                                    'invest' => 'Invested',
                                    'redeem' => 'Redeemed',
                                    _ => '',
                                  }
                                : title,
                            'category': type == 'expense'
                                ? selectedCategory
                                : '',
                            'date': date,
                            'time': _string(entry['time']),
                            'account': isMemo ? '' : selectedAccount,
                            'fund': isMemo ? selectedFund : '',
                          },
                        ),
                      );
                      Navigator.pop(context);
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(content: Text('Entry updated')),
                      );
                    },
                    child: const Text('Save'),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showInvestFundsDialog() async {
    final amountController = TextEditingController();
    final titleController = TextEditingController();
    final dateController = TextEditingController();
    final fundOptions = kInvestmentFundNames.toList()..sort();
    String selectedFund = fundOptions.first;
    String selectedType = 'invest';

    dateController.text = DateFormat('dd-MMMM-yyyy').format(DateTime.now());

    await showDialog(
      context: context,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: primaryColor,
              title: Text(
                widget.person,
                style: const TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Invest'),
                        selected: selectedType == 'invest',
                        onSelected: (_) {
                          setState(() => selectedType = 'invest');
                        },
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text('Redeem'),
                        selected: selectedType == 'redeem',
                        onSelected: (_) {
                          setState(() => selectedType = 'redeem');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      hintText: 'Investment fund',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    initialValue: selectedFund,
                    items: fundOptions.map((fund) {
                      return DropdownMenuItem<String>(
                        value: fund,
                        child: Text(fund),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => selectedFund = value);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Amount',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      hintText: 'Title (optional)',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: dateController,
                    decoration: InputDecoration(
                      hintText: 'Date (dd-MMMM-yyyy)',
                      filled: true,
                      fillColor: Colors.white,
                      suffixIcon: IconButton(
                        icon: Icon(Icons.calendar_month, color: primaryColor),
                        onPressed: () async {
                          final typed = DateFormat('dd-MMMM-yyyy').tryParse(
                            dateController.text.trim(),
                          );
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: typed ?? DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (picked == null) return;
                          dateController.text = DateFormat(
                            'dd-MMMM-yyyy',
                          ).format(picked);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () {
                      final amount = int.tryParse(amountController.text) ?? 0;
                      if (amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.red,
                            content: Text('Enter an amount'),
                          ),
                        );
                        return;
                      }
                      homeBloc.add(
                        MarkThirdPartyInvestmentEvent(
                          person: widget.person,
                          amount: amount,
                          type: selectedType,
                          fund: selectedFund,
                          title: titleController.text,
                          date: dateController.text,
                        ),
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('Save'),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showReturnFundsDialog(int currentBalance) async {
    final amountController = TextEditingController();
    final titleController = TextEditingController();
    final dateController = TextEditingController();
    String selectedAccountName = homeBloc.state.allAccounts.isNotEmpty
        ? (homeBloc.state.allAccounts.first['name']?.toString() ?? 'Cash')
        : 'Cash';

    final now = DateTime.now();
    dateController.text = DateFormat('dd-MMMM-yyyy').format(now);

    await showDialog(
      context: context,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: primaryColor,
              title: Text(
                'Return Funds (${widget.person})',
                style: const TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      hintText: 'Pay from account',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    initialValue: selectedAccountName,
                    items: homeBloc.state.allAccounts.map((account) {
                      final name = account['name']?.toString() ?? '';
                      return DropdownMenuItem<String>(
                        value: name,
                        child: Text(name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        selectedAccountName = value;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Amount',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      hintText: 'Title (optional)',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: dateController,
                    decoration: const InputDecoration(
                      hintText: 'Date (dd-MMMM-yyyy)',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ],
              ),
              actions: [
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () {
                      final amount = int.tryParse(amountController.text) ?? 0;
                      if (amount <= 0 || amount > currentBalance) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: errorRed,
                            content: Text(
                              'Invalid amount (max: Rs. $currentBalance)',
                            ),
                          ),
                        );
                        return;
                      }
                      homeBloc.add(
                        ReturnThirdPartyFundEvent(
                          person: widget.person,
                          amount: amount,
                          title: titleController.text,
                          date: dateController.text,
                          accountName: selectedAccountName,
                        ),
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('Return'),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openShareSheet(
    List<Map<String, dynamic>> entries,
    int balance,
  ) {
    showDialog(
      context: context,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (dialogContext) => AlertDialog(
        backgroundColor: primaryColor,
        title: const Text(
          'Share Statement',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: MediaQuery.of(dialogContext).size.width * .85,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(),
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.description, color: Colors.white),
                title: const Text(
                  'Full statement',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'All months',
                  style: TextStyle(color: Colors.white70),
                ),
                trailing: const Icon(
                  Icons.arrow_forward,
                  color: Colors.white70,
                  size: 18,
                ),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _shareStatement(entries, balance, true);
                },
              ),
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month, color: Colors.white),
                title: const Text(
                  'This month',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  DateFormat('MMMM yyyy').format(DateTime.now()),
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: const Icon(
                  Icons.arrow_forward,
                  color: Colors.white70,
                  size: 18,
                ),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _shareStatement(entries, balance, false);
                },
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: 110,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareStatement(
    List<Map<String, dynamic>> entries,
    int balance,
    bool fullHistory,
  ) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (dialogContext) => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
    try {
      await shareThirdPartyStatement(
        person: widget.person,
        entries: entries,
        overallBalance: balance,
        fullHistory: fullHistory,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: errorRed,
            content: const Text('Could not share the statement'),
          ),
        );
      }
    } finally {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        final personSummary = state.aggregatedThirdPartyPeople.firstWhere(
          (p) => _string(p['name']) == widget.person,
          orElse: () => {},
        );

        final balance = _int(personSummary['balance']);
        final inInvestments = _int(personSummary['inInvestments']);
        final cashHeld = _int(personSummary['cashHeld']);

        final entries =
            state.thirdPartyLedger
                .where((e) => _string(e['person']) == widget.person)
                .toList()
              ..sort((a, b) {
                final aDate = '${_string(a['date'])} ${_string(a['time'])}';
                final bDate = '${_string(b['date'])} ${_string(b['time'])}';
                return bDate.compareTo(aDate);
              });
        final groupedByMonth = _groupEntriesByMonth(entries);
        final monthKeys = groupedByMonth.keys.toList()
          ..sort((a, b) => b.compareTo(a));
        final thisMonthKey = DateFormat('yyyy-MM').format(DateTime.now());
        final thisMonthTotals = _entryTotals(
          groupedByMonth[thisMonthKey] ?? [],
        );

        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: Text(
              widget.person,
              style: TextStyle(
                color: primaryColor,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
            actions: [
              if (entries.isNotEmpty)
                IconButton(
                  onPressed: () => _openShareSheet(entries, balance),
                  icon: Icon(Icons.share, color: primaryColor),
                ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              homeBloc.add(ShowThirdPartyFundsEvent());
              return Future.delayed(const Duration(milliseconds: 300));
            },
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                BoxShadowWidget(
                  boxShadowChild: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Balance',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Rs. $balance',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: balance >= 0 ? successGreen : errorRed,
                              ),
                            ),
                          ],
                        ),
                        if (inInvestments != 0) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'In Accounts',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[700],
                                ),
                              ),
                              Text(
                                'Rs. $cashHeld',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'In Investments',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[700],
                                ),
                              ),
                              Text(
                                'Rs. $inInvestments',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                BoxShadowWidget(
                  boxShadowChild: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Received: Rs. ${thisMonthTotals['received']}',
                              style: TextStyle(
                                color: successGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Spent: Rs. ${thisMonthTotals['spent']}',
                              style: TextStyle(
                                color: errorRed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: entries.isEmpty
                            ? null
                            : _showInvestFundsDialog,
                        child: const Text('Invest Funds'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: balance > 0
                            ? () => _showReturnFundsDialog(balance)
                            : null,
                        child: const Text('Return Funds'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (entries.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 30),
                      child: Text(
                        'No records for this person',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                else
                  ...monthKeys.map((key) {
                    final monthEntries =
                        List<Map<String, dynamic>>.from(
                          groupedByMonth[key] ?? [],
                        )..sort((a, b) {
                          final aValue =
                              '${_string(a['date'])} ${_string(a['time'])}';
                          final bValue =
                              '${_string(b['date'])} ${_string(b['time'])}';
                          return bValue.compareTo(aValue);
                        });
                    final monthTotals = _entryTotals(monthEntries);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        children: [
                          BoxShadowWidget(
                            color: primaryColor,
                            boxShadowChild: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _monthLabel(key),
                                    style: TextStyle(
                                      color: white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Received: Rs. ${monthTotals['received']}',
                                        style: TextStyle(
                                          color: white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'Spent: Rs. ${monthTotals['spent']}',
                                        style: TextStyle(
                                          color: white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...monthEntries.map((e) {
                            final type = _string(e['type']);
                            final amount = _int(e['amount']);
                            final isMemo =
                                type == 'invest' || type == 'redeem';
                            final displayAmount = isMemo
                                ? amount
                                : type == 'fund_in'
                                ? amount
                                : -amount;
                            final displayType = isMemo
                                ? 'memo'
                                : type == 'expense'
                                ? 'expense'
                                : 'account';
                            final title = type == 'fund_in'
                                ? _string(e['title'], fallback: 'Received')
                                : type == 'fund_out'
                                ? _string(e['title'], fallback: 'Returned')
                                : type == 'invest'
                                ? _string(e['title'], fallback: 'Invested')
                                : type == 'redeem'
                                ? _string(e['title'], fallback: 'Redeemed')
                                : _string(e['title'], fallback: 'Expense');
                            final subtitle = type == 'expense'
                                ? _string(e['category'])
                                : isMemo
                                ? _string(e['fund'])
                                : type == 'fund_out'
                                ? 'Return'
                                : 'Fund';
                            return Dismissible(
                              key: ValueKey(
                                '${_string(e['person'])}|${_string(e['type'])}|${_string(e['date'])}|${_string(e['time'])}|${_int(e['amount'])}|${_string(e['title'])}|${_string(e['category'])}|${_string(e['fund'])}',
                              ),
                              direction: DismissDirection.horizontal,
                              confirmDismiss: (direction) async {
                                if (direction == DismissDirection.startToEnd) {
                                  return _confirmDeleteEntry(e);
                                }
                                await _showEditEntryDialog(state, e);
                                return false;
                              },
                              background: Container(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.only(left: 20),
                                color: errorRed,
                                child: const Icon(
                                  Icons.delete,
                                  color: Colors.white,
                                ),
                              ),
                              secondaryBackground: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                color: primaryColor,
                                child: const Icon(
                                  Icons.edit,
                                  color: Colors.white,
                                ),
                              ),
                              onDismissed: (_) {
                                homeBloc.add(
                                  RemoveThirdPartyLedgerEntryEvent(entry: e),
                                );
                              },
                              child: TransactionsDataDisplay(
                                type: displayType,
                                time:
                                    '${_string(e['date'])} ${_string(e['time'])}',
                                title: title,
                                subtitle: subtitle,
                                amount: displayAmount,
                                balance: _int(e['balance']),
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}
