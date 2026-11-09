import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_add_button.dart';
import '../../../custom_widgets/bottom_sheet.dart';
import '../../../custom_widgets/home_icons.dart' show showAlertDialog;
import '../../bloc/home_bloc.dart';
import 'detailed_accounts_page.dart';
import 'home_page.dart';
import 'investments_new.dart';
import 'third_party_funds_page.dart';

class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  AccountsPageState createState() => AccountsPageState();
}

class AccountsPageState extends State<AccountsPage> {
  final HomeBloc homeBloc = HomeBloc();

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '';
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    final first = parts.first.characters.take(1).toString();
    final last = parts.last.characters.take(1).toString();
    return (first + last).toUpperCase();
  }

  int _amountOf(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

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

  void _showAddBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return AddAccountBottomSheet(
          accountsList: homeBloc.state.allAccounts,
          onAddAccount: (account) {
            homeBloc.add(AddAccountEvent(account: account));
          },
          onAddPayable: (payable, account) {
            homeBloc.add(AddPayableEvent(payable: payable, account: account));
            homeBloc.add(OnPageLoadEvents());
          },
          onAddReceivable: (receivable, account) {
            homeBloc.add(
              AddReceivableEvent(receivable: receivable, account: account),
            );
            homeBloc.add(OnPageLoadEvents());
          },
          onAddThirdPartyFund: (person, amount, title, accountName) {
            homeBloc.add(
              AddThirdPartyFundEvent(
                person: person,
                amount: amount,
                title: title,
                accountName: accountName,
              ),
            );
          },
        );
      },
    );
  }

  /// Payables and receivables only move cash between the account balance and
  /// the outstanding ledger, so settling one writes both lists in one event.
  void _showSettleDialog({
    required Map<String, dynamic> entry,
    required bool payable,
  }) {
    showAlertDialog(
      context,
      homeBloc,
      payable ? 'settle_payable' : 'collect_receivable',
      ledgerEntry: entry,
    );
  }

  Widget _groupTitle(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: primaryColor.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: primaryColor),
            const SizedBox(width: 7),
            Text(
              text,
              style: TextStyle(
                fontFamily: 'Poppins',
                color: primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(
    String label,
    int amount, {
    bool bold = false,
    Color? color,
    VoidCallback? onTap,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey, width: 1.0)),
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: bold ? 16 : 14,
            fontWeight: bold ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        trailing: Text(
          "Rs. $amount",
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            color: color ?? successGreen,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _subLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 8, top: 4, bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(String message) async {
    bool delete = false;
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Delete'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                delete = false;
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                delete = true;
                Navigator.of(context).pop();
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    return delete;
  }

  Widget _deleteBackground() {
    return Container(
      color: Colors.red,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      child: const Icon(Icons.delete, color: Colors.white),
    );
  }

  Widget _ledgerCard({
    required String name,
    required int amount,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: BoxShadowWidget(
        boxShadowChild: ListTile(
          title: Text(
            name,
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          leading: Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Center(child: Icon(icon, size: 22, color: color)),
          ),
          trailing: Text(
            "Rs. $amount",
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              color: color,
              fontSize: 14,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Accounts".toUpperCase(),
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
      body: SingleChildScrollView(
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 15,
                  horizontal: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BlocBuilder<HomeBloc, HomeState>(
                      bloc: homeBloc,
                      builder: (context, state) {
                        final overview = state.financialOverview;
                        final heldAccounts = state.aggregatedHeldAccountsList;
                        final people = state.aggregatedThirdPartyPeople;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _groupTitle(
                              'Assets',
                              Icons.account_balance_wallet_outlined,
                            ),

                            heldAccounts.isEmpty
                                ? BoxShadowWidget(
                                    boxShadowChild: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 15,
                                        ),
                                        child: const Text("No Data to Display"),
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    shrinkWrap: true,
                                    itemCount: heldAccounts.length,
                                    itemBuilder: (context, index) {
                                      final type = heldAccounts[index];
                                      final held = _amountOf(type["amount"]);

                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 5,
                                        ),
                                        child: BoxShadowWidget(
                                          boxShadowChild: ListTile(
                                            title: Text(
                                              type["name"],
                                              style: const TextStyle(
                                                fontFamily: 'Poppins',
                                                color: Colors.black,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            leading: SizedBox(
                                              height: 55,
                                              width: 55,
                                              child: Image.asset(
                                                type["logo"],
                                                fit: BoxFit.fill,
                                              ),
                                            ),
                                            trailing: Text(
                                              "Rs. $held",
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontWeight: FontWeight.w600,
                                                color: successGreen,
                                                fontSize: 14,
                                              ),
                                            ),
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      DetailedAccountsPage(
                                                        accountName:
                                                            type["name"]
                                                                ?.toString(),
                                                      ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                            // Own money only, to set against the balance the
                            // bank itself reports.
                            _summaryRow('My Money', overview.personalCash),

                            const SizedBox(height: 16),
                            _summaryRow(
                              'Accounts Receivable',
                              overview.receivable,
                            ),
                            ListView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              itemCount: state.accountsReceivable.length,
                              itemBuilder: (context, index) {
                                final receivable =
                                    state.accountsReceivable[index];

                                return Dismissible(
                                  key: ValueKey('receivable-$index'),
                                  background: _deleteBackground(),
                                  direction: DismissDirection.endToStart,
                                  confirmDismiss: (_) => _confirmDelete(
                                    'Are you sure you want to delete ${receivable['name']}?',
                                  ),
                                  onDismissed: (direction) {
                                    homeBloc.add(
                                      RemoveReceivableEvent(
                                        receivable: receivable,
                                      ),
                                    );
                                    homeBloc.add(OnPageLoadEvents());
                                  },
                                  child: _ledgerCard(
                                    name: receivable["name"]?.toString() ?? '',
                                    amount: _amountOf(receivable["amount"]),
                                    icon: Icons.north_east,
                                    color: successGreen,
                                    onTap: () => _showSettleDialog(
                                      entry: receivable,
                                      payable: false,
                                    ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 16),
                            _summaryRow(
                              'Total Cash',
                              overview.totalCashAndReceivables,
                              bold: true,
                            ),

                            const SizedBox(height: 16),
                            _summaryRow(
                              'Investments',
                              overview.investments,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const InvestmentsPage(),
                                  ),
                                );
                              },
                            ),
                            if (overview.entrustedInvested != 0)
                              _subLine(
                                'Personal / Entrusted',
                                'Rs. ${overview.personalInvestments} / Rs. ${overview.entrustedInvested}',
                              ),

                            const SizedBox(height: 16),
                            _summaryRow(
                              'Total Assets',
                              overview.totalAssets,
                              bold: true,
                            ),

                            const SizedBox(height: 24),
                            _groupTitle(
                              'Financial Obligations',
                              Icons.people_outline,
                            ),

                            _summaryRow(
                              'Entrusted Funds',
                              overview.entrustedTotal,
                              color: errorRed,
                            ),
                            if (overview.entrustedInvested != 0)
                              _subLine(
                                'In Accounts / Investments',
                                'Rs. ${overview.entrustedInAccounts} / Rs. ${overview.entrustedInvested}',
                              ),
                            ListView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              itemCount: people.length,
                              itemBuilder: (context, index) {
                                final person = people[index];
                                final name = person['name']?.toString() ?? '';
                                final balance = _amountOf(person['balance']);
                                final inInvestments = _amountOf(
                                  person['inInvestments'],
                                );

                                return Dismissible(
                                  key: Key('third-party-$name'),
                                  background: _deleteBackground(),
                                  direction: DismissDirection.endToStart,
                                  confirmDismiss: (_) => _confirmDelete(
                                    'Delete all records for $name?',
                                  ),
                                  onDismissed: (_) {
                                    homeBloc.add(
                                      RemoveThirdPartyPersonEvent(person: name),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 5,
                                    ),
                                    child: BoxShadowWidget(
                                      boxShadowChild: ListTile(
                                        title: Text(
                                          name,
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            color: Colors.black,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        subtitle: inInvestments == 0
                                            ? null
                                            : Text(
                                                'In Investments Rs. $inInvestments',
                                                style: TextStyle(
                                                  fontFamily: 'Poppins',
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.grey[700],
                                                ),
                                              ),
                                        leading: Container(
                                          height: 40,
                                          width: 40,
                                          decoration: BoxDecoration(
                                            color: Colors.blueGrey[100],
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: Text(
                                              _initials(name),
                                              style: TextStyle(
                                                color: primaryColor,
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                        trailing: Text(
                                          "Rs. $balance",
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.w600,
                                            color: successGreen,
                                            fontSize: 14,
                                          ),
                                        ),
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  ThirdPartyPersonDetailPage(
                                                    person: name,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 16),
                            _summaryRow(
                              'Accounts Payable',
                              overview.payable,
                              color: errorRed,
                            ),
                            ListView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              itemCount: state.accountsPayable.length,
                              itemBuilder: (context, index) {
                                final payable = state.accountsPayable[index];

                                return Dismissible(
                                  key: ValueKey('payable-$index'),
                                  background: _deleteBackground(),
                                  direction: DismissDirection.endToStart,
                                  confirmDismiss: (_) => _confirmDelete(
                                    'Are you sure you want to delete ${payable['name']}?',
                                  ),
                                  onDismissed: (direction) {
                                    homeBloc.add(
                                      RemovePayableEvent(payable: payable),
                                    );
                                    homeBloc.add(OnPageLoadEvents());
                                  },
                                  child: _ledgerCard(
                                    name: payable["name"]?.toString() ?? '',
                                    amount: _amountOf(payable["amount"]).abs(),
                                    icon: Icons.south_east,
                                    color: errorRed,
                                    onTap: () => _showSettleDialog(
                                      entry: payable,
                                      payable: true,
                                    ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 16),
                            _summaryRow(
                              'Total Liabilities',
                              overview.totalLiabilities,
                              bold: true,
                              color: errorRed,
                            ),

                            const SizedBox(height: 24),
                            _groupTitle('Summary', Icons.insights_outlined),
                            BoxShadowWidget(
                              boxShadowChild: ListTile(
                                title: const Text(
                                  'Net Personal Worth',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14,
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                                trailing: Text(
                                  "Rs. ${overview.netPersonalWorth}",
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w500,
                                    fontSize: 16,
                                    color: overview.netPersonalWorth < 0
                                        ? errorRed
                                        : primaryColor,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),
                            GestureDetector(
                              onTap: () {
                                _showAddBottomSheet(context);
                              },
                              child: const CustomAddButton(btnText: 'Add New'),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ),
        ),
      ),
    );
  }
}
