import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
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

  Future<void> _showAddFundsDialog() async {
    final personController = TextEditingController();
    final amountController = TextEditingController();
    final titleController = TextEditingController();
    final dateController = TextEditingController();

    final now = DateTime.now();
    dateController.text = DateFormat('dd-MMMM-yyyy').format(now);

    await showDialog(
      context: context,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (context) {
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
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        final people = state.aggregatedThirdPartyPeople;
        final total = _totalHeld(people);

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
              homeBloc.add(OnPageLoadEvents());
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
                    child: Row(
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
                    final received = _int(p['received']);
                    final spent = _int(p['spent']);
                    final returned = _int(p['returned']);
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
                              builder: (_) => ThirdPartyPersonDetailPage(
                                person: name,
                              ),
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
                                  const SizedBox(height: 8),
                                  
                                ],
                              ),
                            ),
                          ),
                        ),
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

class ThirdPartyPersonDetailPage extends StatefulWidget {
  final String person;

  const ThirdPartyPersonDetailPage({super.key, required this.person});

  @override
  State<ThirdPartyPersonDetailPage> createState() =>
      _ThirdPartyPersonDetailPageState();
}

class _ThirdPartyPersonDetailPageState extends State<ThirdPartyPersonDetailPage> {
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

  Future<void> _showReturnFundsDialog(int currentBalance) async {
    final amountController = TextEditingController();
    final titleController = TextEditingController();
    final dateController = TextEditingController();

    final now = DateTime.now();
    dateController.text = DateFormat('dd-MMMM-yyyy').format(now);

    await showDialog(
      context: context,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (context) {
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
        final received = _int(personSummary['received']);
        final spent = _int(personSummary['spent']);
        final returned = _int(personSummary['returned']);

        final entries = state.thirdPartyLedger
            .where(
              (e) =>
                  _string(e['person']) == widget.person,
            )
            .toList()
          ..sort((a, b) {
            final aDate = '${_string(a['date'])} ${_string(a['time'])}';
            final bDate = '${_string(b['date'])} ${_string(b['time'])}';
            return bDate.compareTo(aDate);
          });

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
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              homeBloc.add(OnPageLoadEvents());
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
                                color:
                                    balance >= 0 ? successGreen : errorRed,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        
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
                  ...entries.map((e) {
                    final type = _string(e['type']);
                    final amount = _int(e['amount']);
                    final displayAmount = type == 'fund_in'
                        ? amount
                        : -amount;
                    final displayType =
                        type == 'expense' ? 'expense' : 'account';
                    final title = type == 'fund_in'
                        ? _string(e['title'], fallback: 'Received')
                        : type == 'fund_out'
                        ? _string(e['title'], fallback: 'Returned')
                        : _string(e['title'], fallback: 'Expense');
                    final subtitle = type == 'expense'
                        ? _string(e['category'])
                        : type == 'fund_out'
                        ? 'Return'
                        : 'Fund';
                    return Dismissible(
                      key: ValueKey(
                        '${_string(e['person'])}|${_string(e['type'])}|${_string(e['date'])}|${_string(e['time'])}|${_int(e['amount'])}|${_string(e['title'])}|${_string(e['category'])}',
                      ),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: errorRed,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) {
                        homeBloc.add(RemoveThirdPartyLedgerEntryEvent(entry: e));
                      },
                      child: TransactionsDataDisplay(
                        type: displayType,
                        time: '${_string(e['date'])} ${_string(e['time'])}',
                        title: title,
                        subtitle: subtitle,
                        amount: displayAmount,
                        balance: _int(e['balance']),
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
