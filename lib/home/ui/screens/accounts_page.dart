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
                        final entrustedTotal = state.aggregatedThirdPartyPeople
                            .fold<int>(
                              0,
                              (sum, p) =>
                                  sum +
                                  ((p['balance'] is num)
                                      ? (p['balance'] as num).toInt()
                                      : int.tryParse(
                                              p['balance']?.toString() ?? '',
                                            ) ??
                                            0),
                            );
                        return Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Regular Accounts Section
                              // const Text(
                              //   "My Accounts",
                              //   style: TextStyle(
                              //     fontFamily: 'Poppins',
                              //     fontWeight: FontWeight.bold,
                              //     fontSize: 18,
                              //   ),
                              // ),
                              // const SizedBox(height: 8),
                              state.aggregatedAccountsList.isEmpty
                                  ? BoxShadowWidget(
                                      boxShadowChild: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 15,
                                          ),
                                          child: const Text(
                                            "No Data to Display",
                                          ),
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      itemCount:
                                          state.aggregatedAccountsList.length,
                                      itemBuilder: (context, index) {
                                        final type =
                                            state.aggregatedAccountsList[index];

                                        return Column(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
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
                                                      fontWeight:
                                                          FontWeight.w500,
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
                                                    "Rs. ${type["amount"]}",
                                                    style: TextStyle(
                                                      fontFamily: 'Poppins',
                                                      fontWeight:
                                                          FontWeight.w600,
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
                                            ),
                                          ],
                                        );
                                      },
                                    ),

                              if (state.accountsReceivable.isNotEmpty) ...[
                                const SizedBox(height: 24),

                                // Accounts Receivable Section
                                const Text(
                                  "Accounts Receivable",
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ListView.builder(
                                  physics: const NeverScrollableScrollPhysics(),
                                  shrinkWrap: true,
                                  itemCount: state.accountsReceivable.length,
                                  itemBuilder: (context, index) {
                                    final receivable =
                                        state.accountsReceivable[index];

                                    return Dismissible(
                                      key: ValueKey('receivable-$index'),
                                      background: Container(
                                        color: Colors.red,
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(
                                          right: 20,
                                        ),
                                        child: const Icon(
                                          Icons.delete,
                                          color: Colors.white,
                                        ),
                                      ),
                                      direction: DismissDirection.endToStart,
                                      confirmDismiss: (direction) async {
                                        bool delete = false;
                                        await showDialog(
                                          context: context,
                                          builder: (BuildContext context) {
                                            return AlertDialog(
                                              title: const Text(
                                                'Confirm Delete',
                                              ),
                                              content: Text(
                                                'Are you sure you want to delete ${receivable['name']}?',
                                              ),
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
                                      },
                                      onDismissed: (direction) {
                                        homeBloc.add(
                                          RemoveReceivableEvent(
                                            receivable: receivable,
                                          ),
                                        );
                                        homeBloc.add(OnPageLoadEvents());
                                      },
                                      child: Column(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 5,
                                            ),
                                            child: BoxShadowWidget(
                                              boxShadowChild: ListTile(
                                                title: Text(
                                                  receivable["name"],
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
                                                    color: Colors.green[100],
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Center(
                                                    child: Icon(
                                                      Icons.north_east,
                                                      size: 22,
                                                      color: successGreen,
                                                    ),
                                                  ),
                                                ),
                                                trailing: Text(
                                                  "Rs. ${receivable["amount"]}",
                                                  style: TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontWeight:
                                                        FontWeight.w600,
                                                    color: successGreen,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                onTap: () => _showSettleDialog(
                                                  entry: receivable,
                                                  payable: false,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),

                                // Total Receivable
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey,
                                        width: 1.0,
                                      ),
                                    ),
                                  ),
                                  child: ListTile(
                                    title: const Text("Total Receivable"),
                                    trailing: Text(
                                      "Rs. ${state.accountsReceivable.fold(0, (sum, item) => sum + ((item["amount"] as num?)?.toInt() ?? 0))}",
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontWeight: FontWeight.w600,
                                        color: successGreen,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ],

                              if (state.accountsPayable.isNotEmpty) ...[
                                const SizedBox(height: 24),

                                // Accounts Payable Section
                                const Text(
                                  "Accounts Payable",
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ListView.builder(
                                  physics: const NeverScrollableScrollPhysics(),
                                  shrinkWrap: true,
                                  itemCount: state.accountsPayable.length,
                                  itemBuilder: (context, index) {
                                    final payable =
                                        state.accountsPayable[index];

                                    return Dismissible(
                                      key: ValueKey('payable-$index'),
                                      background: Container(
                                        color: Colors.red,
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(
                                          right: 20,
                                        ),
                                        child: const Icon(
                                          Icons.delete,
                                          color: Colors.white,
                                        ),
                                      ),
                                      direction: DismissDirection.endToStart,
                                      confirmDismiss: (direction) async {
                                        bool delete = false;
                                        await showDialog(
                                          context: context,
                                          builder: (BuildContext context) {
                                            return AlertDialog(
                                              title: const Text(
                                                'Confirm Delete',
                                              ),
                                              content: Text(
                                                'Are you sure you want to delete ${payable['name']}?',
                                              ),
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
                                      },
                                      onDismissed: (direction) {
                                        homeBloc.add(
                                          RemovePayableEvent(payable: payable),
                                        );
                                        homeBloc.add(OnPageLoadEvents());
                                      },
                                      child: Column(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 5,
                                            ),
                                            child: BoxShadowWidget(
                                              boxShadowChild: ListTile(
                                                title: Text(
                                                  payable["name"],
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
                                                    color: Colors.red[100],
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Center(
                                                    child: Icon(
                                                      Icons.south_east,
                                                      size: 22,
                                                      color: errorRed,
                                                    ),
                                                  ),
                                                ),
                                                trailing: Text(
                                                  "Rs. ${payable["amount"].abs()}",
                                                  style: TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontWeight:
                                                        FontWeight.w600,
                                                    color: errorRed,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                // IconButton(
                                                //   icon: const Icon(
                                                //       Icons.delete,
                                                //       color:
                                                //           Colors.red),
                                                //   onPressed: () {
                                                //     _showDeleteConfirmationDialog(
                                                //         context,
                                                //         payable,
                                                //         true);
                                                //   },
                                                // ),
                                                onTap: () => _showSettleDialog(
                                                  entry: payable,
                                                  payable: true,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),

                                // Total Payable
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey,
                                        width: 1.0,
                                      ),
                                    ),
                                  ),
                                  child: ListTile(
                                    title: const Text("Total Payable"),
                                    trailing: Text(
                                      "Rs. ${state.accountsPayable.fold(0, (sum, item) => sum + ((item["amount"] as num?)?.toInt() ?? 0)).abs()}",
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontWeight: FontWeight.w600,
                                        color: errorRed,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Colors.grey,
                                      width: 1.0,
                                    ),
                                  ),
                                ),
                                child: ListTile(
                                  title: const Text(
                                    "My Balance",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  trailing: Text(
                                    "Rs. ${state.balanceValue}",
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w600,
                                      color: successGreen,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),

                              if (state
                                  .aggregatedThirdPartyPeople
                                  .isNotEmpty) ...[
                                const SizedBox(height: 24),
                                const Text(
                                  "Entrusted Funds",
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ListView.builder(
                                  physics: const NeverScrollableScrollPhysics(),
                                  shrinkWrap: true,
                                  itemCount:
                                      state.aggregatedThirdPartyPeople.length,
                                  itemBuilder: (context, index) {
                                    final person =
                                        state.aggregatedThirdPartyPeople[index];
                                    final name =
                                        person['name']?.toString() ?? '';
                                    final balance = person['balance'] ?? 0;

                                    return Dismissible(
                                      key: Key('third-party-$name'),
                                      background: Container(
                                        color: Colors.red,
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(
                                          right: 20,
                                        ),
                                        child: const Icon(
                                          Icons.delete,
                                          color: Colors.white,
                                        ),
                                      ),
                                      direction: DismissDirection.endToStart,
                                      confirmDismiss: (direction) async {
                                        bool delete = false;
                                        await showDialog(
                                          context: context,
                                          builder: (BuildContext context) {
                                            return AlertDialog(
                                              title: const Text(
                                                'Confirm Delete',
                                              ),
                                              content: Text(
                                                'Delete all records for $name?',
                                              ),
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
                                      },
                                      onDismissed: (_) {
                                        homeBloc.add(
                                          RemoveThirdPartyPersonEvent(
                                            person: name,
                                          ),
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

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Colors.grey,
                                        width: 1.0,
                                      ),
                                    ),
                                  ),
                                  child: ListTile(
                                    title: const Text(
                                      "Entrusted Funds Total",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    trailing: Text(
                                      "Rs. $entrustedTotal",
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontWeight: FontWeight.w600,
                                        color: successGreen,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 16),

                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Colors.grey,
                                      width: 1.0,
                                    ),
                                  ),
                                ),
                                child: ListTile(
                                  title: const Text(
                                    "Total in Bank",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  trailing: Text(
                                    "Rs. ${state.balanceValue + entrustedTotal}",
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w600,
                                      color: successGreen,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Add Button
                              GestureDetector(
                                onTap: () {
                                  _showAddBottomSheet(context);
                                },
                                child: const CustomAddButton(
                                  btnText: 'Add New',
                                ),
                              ),
                            ],
                          ),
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
