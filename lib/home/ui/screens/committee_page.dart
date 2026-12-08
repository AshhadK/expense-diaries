import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../bloc/home_bloc.dart';

/// A BC / bachat committee is a rotating savings scheme: everyone pays a fixed
/// instalment each month and one member takes the pot in turn. Contributions
/// leave an account but stay an asset, so they never become expenses.
class CommitteePage extends StatefulWidget {
  const CommitteePage({super.key});

  @override
  State<CommitteePage> createState() => _CommitteePageState();
}

class _CommitteePageState extends State<CommitteePage> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "BC Committee".toUpperCase(),
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: CommitteeHoldingView(homeBloc: homeBloc),
    );
  }
}

/// Shared by the standalone page and the BC tab of [HoldingsPage].
class CommitteeHoldingView extends StatefulWidget {
  final HomeBloc homeBloc;

  const CommitteeHoldingView({super.key, required this.homeBloc});

  @override
  State<CommitteeHoldingView> createState() => _CommitteeHoldingViewState();
}

class _CommitteeHoldingViewState extends State<CommitteeHoldingView> {
  HomeBloc get homeBloc => widget.homeBloc;

  static final NumberFormat _money = NumberFormat('#,##0');
  static final DateFormat _dateFormat = DateFormat('dd-MMMM-yyyy');
  static final DateFormat _shortDate = DateFormat('dd-MMM-yyyy');

  static int _int(dynamic raw) => raw is int
      ? raw
      : raw is num
      ? raw.toInt()
      : int.tryParse(raw?.toString() ?? '') ?? 0;

  static String _str(dynamic raw) => raw?.toString() ?? '';

  static String _rs(int amount) => "Rs. ${_money.format(amount)}";

  List<Map<String, dynamic>> _entries(Map<String, dynamic> committee) {
    final raw = committee['entries'];
    if (raw is! List) return const [];
    return [
      for (final entry in raw)
        if (entry is Map) Map<String, dynamic>.from(entry),
    ];
  }

  int _entryTotal(Map<String, dynamic> committee, String type) {
    return _entries(committee)
        .where((entry) => _str(entry['type']) == type)
        .fold(0, (total, entry) => total + _int(entry['amount']).abs());
  }

  int _net(Map<String, dynamic> committee) => _int(committee['amount']);

  int _monthsPaid(Map<String, dynamic> committee) {
    final monthly = _int(committee['monthlyAmount']);
    final total = _int(committee['totalMonths']);
    if (monthly <= 0 || total <= 0) return 0;
    final paid = _entryTotal(committee, 'contribution');
    return (paid / monthly).floor().clamp(0, total).toInt();
  }

  DateTime? _nextDue(Map<String, dynamic> committee) {
    final start = _dateFormat.tryParse(_str(committee['startDate']));
    final total = _int(committee['totalMonths']);
    final monthsPaid = _monthsPaid(committee);
    if (start == null || total <= 0 || monthsPaid >= total) return null;
    return DateTime(start.year, start.month + monthsPaid, start.day);
  }

  List<Map<String, dynamic>> _committees(HomeState state) => state.savingsList
      .where((row) => _str(row['holdingType']) == 'bc')
      .toList();

  void _showMessage(String text, [Color? color]) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color ?? successGreen,
        content: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _statCell(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(List<Map<String, dynamic>> committees) {
    var paid = 0;
    var received = 0;
    var net = 0;
    for (final committee in committees) {
      paid += _entryTotal(committee, 'contribution');
      received += _entryTotal(committee, 'payout');
      net += _net(committee);
    }

    return BoxShadowWidget(
      boxShadowChild: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'In committees',
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _rs(net),
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: net < 0 ? errorRed : primaryColor,
              ),
            ),
            const SizedBox(width: double.infinity, child: Divider(height: 24)),
            Row(
              children: [
                _statCell('Paid', _rs(paid), Colors.black),
                const SizedBox(width: 8),
                _statCell('Received', _rs(received), Colors.black),
                const SizedBox(width: 8),
                _statCell(
                  'Committees',
                  '${committees.length}',
                  primaryColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _planLine(Map<String, dynamic> committee) {
    final monthly = _int(committee['monthlyAmount']);
    final total = _int(committee['totalMonths']);
    final turn = _int(committee['payoutMonth']);
    final parts = <String>[];
    if (monthly > 0) parts.add('${_rs(monthly)} / month');
    if (total > 0 && turn > 0) parts.add('turn $turn of $total');
    return parts.join(' · ');
  }

  String _tileLine(Map<String, dynamic> committee) {
    final monthly = _int(committee['monthlyAmount']);
    final total = _int(committee['totalMonths']);
    final paidMonths = _monthsPaid(committee);
    final parts = <String>[];
    if (monthly > 0) parts.add('${_rs(monthly)}/mo');
    if (total > 0) parts.add('$paidMonths/$total paid');
    return parts.join(' · ');
  }

  Future<void> _showDetails(Map<String, dynamic> committee) async {
    final monthly = _int(committee['monthlyAmount']);
    final payoutTotal = monthly * _int(committee['totalMonths']);
    final paid = _entryTotal(committee, 'contribution');
    final received = _entryTotal(committee, 'payout');
    final net = _net(committee);
    final start = _str(committee['startDate']);
    final entries = _entries(committee).reversed.toList();
    final initialAmount = monthly > 0 ? _money.format(monthly) : '';
    final amountController = TextEditingController(text: initialAmount);
    final dateController = TextEditingController(
      text: _dateFormat.format(DateTime.now()),
    );
    final selectedKey = ValueNotifier<List<Map<String, dynamic>>>([]);

    void submit(bool payout, BuildContext sheetContext) {
      var raw = amountController.text.trim();
      if (payout &&
          payoutTotal > 0 &&
          (raw.isEmpty || raw == initialAmount)) {
        raw = '$payoutTotal';
      }
      final amount = int.tryParse(raw.replaceAll(',', ''));
      final accounts = homeBloc.state.aggregatedHeldAccountsList;
      final account = selectedKey.value.isNotEmpty
          ? selectedKey.value.first
          : (accounts.isNotEmpty
                ? accounts.first
                : const <String, dynamic>{});

      if (amount == null || amount <= 0) {
        _showMessage('Enter a valid amount', errorRed);
        return;
      }
      if (account.isEmpty) {
        _showMessage('Add an account first', errorRed);
        return;
      }

      final date = dateController.text.trim();
      if (payout) {
        homeBloc.add(
          AddCommitteePayout(
            savingsId: _str(committee['id']),
            amount: amount,
            accountName: _str(account['name']),
            accountLogo: _str(account['logo']),
            date: date,
          ),
        );
      } else {
        homeBloc.add(
          AddCommitteeContribution(
            savingsId: _str(committee['id']),
            amount: amount,
            accountName: _str(account['name']),
            accountLogo: _str(account['logo']),
            date: date,
          ),
        );
      }
      Navigator.pop(sheetContext);
      _showMessage(
        payout
            ? '${_rs(amount)} payout received'
            : '${_rs(amount)} added to ${_str(committee['name'])}',
      );
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: white,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _str(committee['name']),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      _rs(net),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: net < 0 ? errorRed : primaryColor,
                      ),
                    ),
                  ],
                ),
                const Divider(),
                _infoRow('Plan', _planLine(committee)),
                _infoRow('Paid', _rs(paid)),
                _infoRow('Received', _rs(received)),
                _infoRow(
                  'Next instalment',
                  _nextDue(committee) == null
                      ? '—'
                      : _shortDate.format(_nextDue(committee)!),
                ),
                _infoRow('Started', start.isEmpty ? '—' : start),
                const Divider(height: 24),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Amount (Rs)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                ModeSelecterWidget(
                  homeBloc: homeBloc,
                  selectedKey: selectedKey,
                  profit: false,
                ),
                const SizedBox(height: 12),
                MyDateSelectorWidget(dateController: dateController),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: white,
                        ),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add amount'),
                        onPressed: () => submit(false, sheetContext),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: successGreen,
                          foregroundColor: white,
                        ),
                        icon: const Icon(Icons.download, size: 16),
                        label: const Text('Receive payout'),
                        onPressed: () => submit(true, sheetContext),
                      ),
                    ),
                  ],
                ),
                if (entries.isNotEmpty) ...[
                  const Divider(height: 24),
                  const Text(
                    'Ledger',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...entries.map(_ledgerRow),
                ],
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );

    amountController.dispose();
    dateController.dispose();
    selectedKey.dispose();
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.5,
                color: Colors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ledgerRow(Map<String, dynamic> entry) {
    final payout = _str(entry['type']) == 'payout';
    final amount = _int(entry['amount']).abs();
    final account = _str(entry['account']);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            payout ? Icons.download : Icons.upload,
            size: 16,
            color: payout ? successGreen : primaryColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payout ? 'Payout received' : 'Contribution',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  account.isEmpty
                      ? _str(entry['date'])
                      : '${_str(entry['date'])} · $account',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${payout ? '-' : '+'}${_rs(amount)}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: payout ? errorRed : successGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(Map<String, dynamic> committee) {
    final net = _net(committee);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('bc_${_str(committee['id'])}'),
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.endToStart) {
            _openPlanDialog(committee: committee);
            return false;
          }
          return true;
        },
        background: Container(
          color: errorRed,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        secondaryBackground: Container(
          color: primaryColor,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Icon(Icons.edit, color: Colors.white),
        ),
        onDismissed: (_) =>
            homeBloc.add(RemoveSavingsAccount(account: committee)),
        child: BoxShadowWidget(
          boxShadowChild: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 2,
            ),
            leading: const SizedBox(
              height: 40,
              width: 40,
              child: Image(
                image: AssetImage('assets/images/banks/committee.png'),
                fit: BoxFit.fill,
              ),
            ),
            title: Text(
              _str(committee['name']),
              style: const TextStyle(
                fontFamily: 'Poppins',
                color: Colors.black,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              _tileLine(committee),
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
            trailing: Text(
              _rs(net),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: net < 0 ? errorRed : successGreen,
              ),
            ),
            onTap: () => _showDetails(committee),
          ),
        ),
      ),
    );
  }

  void _openPlanDialog({Map<String, dynamic>? committee}) {
    final editing = committee != null;
    final nameController = TextEditingController(
      text: editing ? _str(committee['name']) : '',
    );
    final monthlyController = TextEditingController(
      text: editing && _int(committee['monthlyAmount']) > 0
          ? _money.format(_int(committee['monthlyAmount']))
          : '',
    );
    final monthsController = TextEditingController(
      text: editing && _int(committee['totalMonths']) > 0
          ? '${_int(committee['totalMonths'])}'
          : '',
    );
    final turnController = TextEditingController(
      text: editing && _int(committee['payoutMonth']) > 0
          ? '${_int(committee['payoutMonth'])}'
          : '',
    );
    final dateController = TextEditingController(
      text: editing && _str(committee['startDate']).isNotEmpty
          ? _str(committee['startDate'])
          : _dateFormat.format(DateTime.now()),
    );

    showDialog(
      context: context,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: primaryColor,
          title: Text(
            editing ? 'Modify Committee' : 'Add Committee',
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Divider(),
                const SizedBox(height: 12),
                TextField(
                  controller: nameController,
                  autofocus: !editing,
                  decoration: const InputDecoration(
                    hintText: 'Committee name',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: monthlyController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Monthly amount (Rs)',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: monthsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Members / months',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: turnController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Your payout month (e.g. 4)',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                MyDateSelectorWidget(dateController: dateController),
              ],
            ),
          ),
          actions: [
            SizedBox(
              width: 110,
              child: ElevatedButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  final monthly = int.tryParse(
                    monthlyController.text.trim().replaceAll(',', ''),
                  );
                  final months = int.tryParse(monthsController.text.trim());
                  final turn = int.tryParse(turnController.text.trim());
                  final start = _dateFormat.tryParse(dateController.text.trim());

                  if (name.isEmpty) {
                    _showMessage('Enter the committee name', errorRed);
                    return;
                  }
                  if (monthly == null || monthly <= 0) {
                    _showMessage('Enter a valid monthly amount', errorRed);
                    return;
                  }
                  if (months == null || months <= 0) {
                    _showMessage('Enter the number of members', errorRed);
                    return;
                  }
                  if (turn == null || turn < 1 || turn > months) {
                    _showMessage('Payout month must be 1 to $months', errorRed);
                    return;
                  }

                  final startDate = _dateFormat.format(start ?? DateTime.now());
                  if (editing) {
                    homeBloc.add(
                      UpdateCommitteePlan(
                        savingsId: _str(committee['id']),
                        name: name,
                        monthlyAmount: monthly,
                        totalMonths: months,
                        payoutMonth: turn,
                        startDate: startDate,
                      ),
                    );
                  } else {
                    homeBloc.add(
                      CreateCommittee(
                        name: name,
                        monthlyAmount: monthly,
                        totalMonths: months,
                        payoutMonth: turn,
                        startDate: startDate,
                      ),
                    );
                  }
                  Navigator.pop(dialogContext);
                  _showMessage(editing ? 'Committee saved' : 'Committee added');
                },
                child: Text(
                  editing ? 'Save' : 'Add',
                  style: TextStyle(color: primaryColor),
                ),
              ),
            ),
            SizedBox(
              width: 110,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text('Cancel', style: TextStyle(color: primaryColor)),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: BlocBuilder<HomeBloc, HomeState>(
          bloc: homeBloc,
          builder: (context, state) {
            final committees = _committees(state);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  if (committees.isNotEmpty) ...[
                    _summaryCard(committees),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      _actionButton(
                        icon: Icons.group_add_outlined,
                        label: 'Add Committee',
                        color: primaryColor,
                        onTap: () => _openPlanDialog(),
                      ),
                    ],
                  ),
                  if (committees.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 20),
                      child: Text(
                        'No committees yet',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.only(top: 10, bottom: 6),
                    child: Text(
                      'Tap for details · swipe left to edit, right to delete',
                      style: TextStyle(fontSize: 11, color: Colors.black45),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  ...committees.map(_tile),
                  const SizedBox(height: 30),
                ],
              ),
            );
          },
        ),
    );
  }
}
