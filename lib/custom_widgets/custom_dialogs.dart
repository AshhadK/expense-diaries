import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';
import 'custom_dropdown.dart';
import 'custom_widgets.dart';
import 'home_icons.dart' show showAlertDialog;

bool _isLoanEntry(Map<String, dynamic> entry) =>
    entry['category']?.toString() == 'loan';

const String _loanInfoSeenKey = 'loanInfoSeen';

class LoansWidget extends StatefulWidget {
  final HomeBloc homeBloc;

  const LoansWidget({super.key, required this.homeBloc});

  @override
  State<LoansWidget> createState() => _LoansWidgetState();
}

class _LoansWidgetState extends State<LoansWidget> {
  HomeBloc get homeBloc => widget.homeBloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showInfoOnce());
  }

  Future<void> _showInfoOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_loanInfoSeenKey) ?? false) return;
    await prefs.setBool(_loanInfoSeenKey, true);
    if (!mounted) return;
    showDialog(
      context: context,
      barrierColor: const Color.fromARGB(220, 0, 0, 0),
      builder: (dialogContext) => AlertDialog(
        backgroundColor: primaryColor,
        title: const Text(
          'How loans work',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: MediaQuery.of(dialogContext).size.width * .85,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const Text(
                  "Give Loan records money you lent. It leaves the account but is not counted as an expense, and the person shows up under \"Owed to you\".",
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Borrow records money you took. It enters the account but is not counted as income, and shows up under \"You owe\".",
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Tap an entry to record its repayment.",
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        actions: [
          SizedBox(
            width: 110,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Got it"),
            ),
          ),
        ],
      ),
    );
  }

  void _openReceiveRepayment(Map<String, dynamic> receivable) {
    homeBloc.add(
      OnChangedTransferFirstAccount(firstAccount: receivable['name']),
    );
    if (homeBloc.state.aggregatedAccountsList.isNotEmpty) {
      homeBloc.add(
        OnChangedTransferSecondAccount(
          secondAccount:
              homeBloc.state.aggregatedAccountsList[0]['logo'],
        ),
      );
    }
  }

  void _openRepayLoan(Map<String, dynamic> payable) {
    if (homeBloc.state.aggregatedAccountsList.isNotEmpty) {
      homeBloc.add(
        OnChangedTransferFirstAccount(
          firstAccount:
              homeBloc.state.aggregatedAccountsList[0]['logo'],
        ),
      );
    }
    homeBloc.add(
      OnChangedTransferSecondAccount(secondAccount: payable['name']),
    );
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        final loanReceivables =
            state.accountsReceivable.where(_isLoanEntry).toList();
        final loanPayables = state.accountsPayable.where(_isLoanEntry).toList();
        final int given = loanReceivables.fold(
          0,
          (sum, r) => sum + ((r['amount'] as num?)?.toInt() ?? 0),
        );
        final int borrowed = loanPayables.fold(
          0,
          (sum, p) => sum + ((p['amount'] as num?)?.abs().toInt() ?? 0),
        );

        return SingleChildScrollView(
          child: SizedBox(
            width: screenSize.width - 10,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 5,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 5,
                    ),
                    child: Text(
                      "Loans",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _LoanSummaryCard(
                          label: "You Gave",
                          amount: given,
                          color: successGreen,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LoanSummaryCard(
                          label: "You Borrowed",
                          amount: borrowed,
                          color: errorRed,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LoanSummaryCard(
                          label: "Net",
                          amount: given - borrowed,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: successGreen,
                            foregroundColor: white,
                          ),
                          icon: const Icon(Icons.arrow_upward, size: 16),
                          label: const Text("Give Loan"),
                          onPressed: () {
                            Navigator.pop(context);
                            showAlertDialog(context, homeBloc, 'give_loan');
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: errorRed,
                            foregroundColor: white,
                          ),
                          icon: const Icon(Icons.arrow_downward, size: 16),
                          label: const Text("Borrow"),
                          onPressed: () {
                            Navigator.pop(context);
                            showAlertDialog(context, homeBloc, 'borrow_loan');
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (loanReceivables.isNotEmpty) ...[
                        const Text(
                          "Owed to you",
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...loanReceivables.map(
                          (r) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.arrow_upward,
                              color: successGreen,
                            ),
                            title: Text(
                              "${r['name']}",
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              "${r['date'] ?? ''}",
                              style: const TextStyle(color: Colors.white70),
                            ),
                            trailing: Text(
                              "Rs. ${r['amount']}",
                              style: TextStyle(
                                color: successGreen,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () {
                              _openReceiveRepayment(r);
                              Navigator.pop(context);
                              showAlertDialog(
                                context,
                                homeBloc,
                                'receivable_to_account',
                              );
                            },
                          ),
                        ),
                      ],
                      if (loanPayables.isNotEmpty) ...[
                        const Text(
                          "You owe",
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...loanPayables.map(
                          (p) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.arrow_downward,
                              color: errorRed,
                            ),
                            title: Text(
                              "${p['name']}",
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              "${p['date'] ?? ''}",
                              style: const TextStyle(color: Colors.white70),
                            ),
                            trailing: Text(
                              "Rs. ${(p['amount'] as num).abs()}",
                              style: TextStyle(
                                color: errorRed,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () {
                              _openRepayLoan(p);
                              Navigator.pop(context);
                              showAlertDialog(
                                context,
                                homeBloc,
                                'account_to_payable',
                              );
                            },
                          ),
                        ),
                      ],
                      if (loanReceivables.isEmpty && loanPayables.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            "No loans recorded.",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: 110,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text("Close"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LoanSummaryCard extends StatelessWidget {
  final String label;
  final int amount;
  final Color color;

  const _LoanSummaryCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            "Rs. $amount",
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: grey, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class LoanFormWidget extends StatefulWidget {
  final HomeBloc homeBloc;
  final bool give;

  const LoanFormWidget({
    super.key,
    required this.homeBloc,
    required this.give,
  });

  @override
  State<LoanFormWidget> createState() => _LoanFormWidgetState();
}

class _LoanFormWidgetState extends State<LoanFormWidget> {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController dateController = TextEditingController();
  final FocusNode titleField = FocusNode();
  final FocusNode amountField = FocusNode();
  late final ValueNotifier<List<Map<String, dynamic>>> selectedKey;

  @override
  void initState() {
    super.initState();
    selectedKey = ValueNotifier<List<Map<String, dynamic>>>([]);
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    dateController.dispose();
    titleField.dispose();
    amountField.dispose();
    selectedKey.dispose();
    super.dispose();
  }

  void _submit() {
    final person = titleController.text.trim();
    final amount = int.tryParse(amountController.text) ?? 0;
    final accounts = widget.homeBloc.state.aggregatedAccountsList;
    final account = selectedKey.value.isNotEmpty
        ? selectedKey.value.first
        : (accounts.isNotEmpty ? accounts.first : const <String, dynamic>{});

    void fail(String message) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: errorRed, content: Text(message)),
      );
    }

    if (person.isEmpty) return fail("Enter the person's name");
    if (amount <= 0) return fail("Enter a valid amount");
    if (account.isEmpty) return fail("Select an account");
    final balance = (account['amount'] as num?)?.toInt();
    if (widget.give && balance != null && balance < amount) {
      return fail("Insufficient funds in ${account['name']}");
    }

    final now = DateTime.now();
    final date = dateController.text.isNotEmpty
        ? dateController.text
        : DateFormat('dd-MMMM-yyyy').format(now);
    final time = DateFormat('hh:mm a').format(now);
    final logo = account['logo'] ?? '';

    if (widget.give) {
      widget.homeBloc.add(
        AddAccountEvent(
          account: {
            "name": account["name"],
            "logo": logo,
            "title": "Loan to $person",
            "amount": -amount,
            "category": "loan",
            "date": date,
            "time": time,
          },
        ),
      );
      widget.homeBloc.add(
        AddReceivableEvent(
          receivable: {
            "name": person,
            "amount": amount,
            "category": "loan",
            "date": date,
            "time": time,
          },
        ),
      );
    } else {
      widget.homeBloc.add(
        AddAccountEvent(
          account: {
            "name": account["name"],
            "logo": logo,
            "title": "Loan from $person",
            "amount": amount,
            "category": "loan",
            "date": date,
            "time": time,
          },
        ),
      );
      widget.homeBloc.add(
        AddPayableEvent(
          payable: {
            "name": person,
            "amount": -amount,
            "category": "loan",
            "date": date,
            "time": time,
          },
        ),
      );
    }

    widget.homeBloc.add(OnPageLoadEvents());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: successGreen,
        content: Text(
          widget.give
              ? "Rs. $amount loaned to $person"
              : "Rs. $amount borrowed from $person",
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    final Color accent = widget.give ? successGreen : errorRed;
    return SingleChildScrollView(
      child: SizedBox(
        width: screenSize.width - 10,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 5,
              ),
              child: Text(
                widget.give ? "Give Loan" : "Borrow Loan",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: 20),
            RowTextField(
              equalTextField: false,
              firstController: titleController,
              secondController: amountController,
              firstField: titleField,
              secondField: amountField,
              firstHintText: 'Person',
              secondHintText: 'Amount',
            ),
            const SizedBox(height: 30),
            ModeSelecterWidget(
              homeBloc: widget.homeBloc,
              selectedKey: selectedKey,
              profit: false,
            ),
            const SizedBox(height: 30),
            MyDateSelectorWidget(dateController: dateController),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: white,
                    ),
                    onPressed: _submit,
                    child: Text(widget.give ? "Give" : "Borrow"),
                  ),
                ),
                const SizedBox(width: 20),
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () {
                      titleController.clear();
                      amountController.clear();
                      titleField.unfocus();
                      amountField.unfocus();
                      Navigator.pop(context);
                    },
                    child: const Text("Close"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Settles one accounts-payable / accounts-receivable entry: pick the account
/// with the same mode strip the loan and deposit dialogs use and enter the
/// amount. The bloc writes the balance and the outstanding amount together.
class LedgerSettleWidget extends StatefulWidget {
  final HomeBloc homeBloc;
  final Map<String, dynamic> entry;
  final bool payable;

  const LedgerSettleWidget({
    super.key,
    required this.homeBloc,
    required this.entry,
    required this.payable,
  });

  @override
  State<LedgerSettleWidget> createState() => _LedgerSettleWidgetState();
}

class _LedgerSettleWidgetState extends State<LedgerSettleWidget> {
  final TextEditingController amountController = TextEditingController();
  final FocusNode amountField = FocusNode();
  late final ValueNotifier<List<Map<String, dynamic>>> selectedKey;

  @override
  void initState() {
    super.initState();
    selectedKey = ValueNotifier<List<Map<String, dynamic>>>([]);
    final outstanding = ((widget.entry['amount'] as num?)?.toInt() ?? 0).abs();
    if (outstanding > 0) {
      amountController.text = '$outstanding';
      amountController.selection = TextSelection.collapsed(
        offset: amountController.text.length,
      );
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    amountField.dispose();
    selectedKey.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = int.tryParse(amountController.text.trim()) ?? 0;
    final accounts = widget.homeBloc.state.aggregatedAccountsList;
    final account = selectedKey.value.isNotEmpty
        ? selectedKey.value.first
        : (accounts.isNotEmpty ? accounts.first : const <String, dynamic>{});
    final outstanding = ((widget.entry['amount'] as num?)?.toInt() ?? 0).abs();

    void fail(String message) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: errorRed, content: Text(message)),
      );
    }

    if (amount <= 0) return fail("Enter a valid amount");
    if (account.isEmpty) return fail("Select an account");
    if (amount > outstanding) return fail("Amount exceeds outstanding");
    final balance = (account['amount'] as num?)?.toInt();
    if (widget.payable && balance != null && balance < amount) {
      return fail("Insufficient funds in ${account['name']}");
    }

    widget.homeBloc.add(
      widget.payable
          ? PayPayableEvent(
              payable: widget.entry,
              account: account,
              amount: amount,
            )
          : CollectReceivableEvent(
              receivable: widget.entry,
              account: account,
              amount: amount,
            ),
    );
    widget.homeBloc.add(OnPageLoadEvents());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: successGreen,
        content: Text("Rs. $amount ${widget.payable ? 'paid' : 'received'}"),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    final OutlineInputBorder fieldBorder = OutlineInputBorder(
      borderSide: BorderSide(color: primaryColor),
      borderRadius: BorderRadius.circular(10.0),
    );

    return SingleChildScrollView(
      child: SizedBox(
        width: screenSize.width - 10,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 5,
              ),
              child: Text(
                "${widget.entry['name']}",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: 20),
            SizedBox(
              width: screenSize.width - 10,
              child: TextField(
                focusNode: amountField,
                controller: amountController,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  fillColor: Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12.0,
                    horizontal: 10.0,
                  ),
                  border: fieldBorder,
                  enabledBorder: fieldBorder,
                  focusedBorder: fieldBorder,
                  hintText: 'Amount',
                ),
              ),
            ),
            const SizedBox(height: 30),
            ModeSelecterWidget(
              homeBloc: widget.homeBloc,
              selectedKey: selectedKey,
              profit: false,
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: _submit,
                    child: Text(
                      widget.payable ? "Pay" : "Receive",
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Close"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void showAddAccountDialog(
  BuildContext context,
  HomeBloc homeBloc,
  amountField,
  titleField,
  String title,
) {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController titleController = TextEditingController();
  String? localSelectedAccountName;
  String localSavingsEntryType = 'Savings';

  showDialog(
    context: context,
    barrierColor: const Color.fromARGB(220, 0, 0, 0),
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return BlocBuilder<HomeBloc, HomeState>(
            bloc: homeBloc,
            builder: (context, state) {
              final bool isSavings = title == 'savings';
              final List<Map<String, dynamic>> savingsTypeOptions = const [
                {'name': 'Savings'},
                {'name': 'Gold'},
                {'name': 'Pounds (GBP)'},
              ];
              final List<Map<String, dynamic>> savingsAccountOptions = isSavings
                  ? ([
                      const {
                        "name": "Other",
                        "logo": "assets/images/banks/cash.png",
                      },
                      ...state.allAccounts.where((account) {
                        final name = account["name"]?.toString() ?? '';
                        return name != 'Al Meezan' && name != 'Pak Qatar';
                      }),
                    ])
                  : state.allAccounts;

              localSelectedAccountName ??= isSavings
                  ? savingsAccountOptions.first["name"]?.toString()
                  : state.selectedAccount;

              if (isSavings) {
                final exists = savingsAccountOptions.any(
                  (a) =>
                      (a["name"]?.toString() ?? '') == localSelectedAccountName,
                );
                if (!exists) {
                  localSelectedAccountName = savingsAccountOptions.first["name"]
                      ?.toString();
                }
              }

              return AlertDialog(
                backgroundColor: primaryColor,
                title: Text(
                  'Add ${title.toCapitalized()}',
                  style: const TextStyle(color: Colors.white),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(),

                    const SizedBox(
                      height: 20.0,
                    ), // Space between the dropdown and text field
                    if (isSavings) ...[
                      DropDown(
                        selectedValue: localSavingsEntryType,
                        onChanged: (String? newValue) {
                          if (newValue == null) return;
                          setState(() {
                            localSavingsEntryType = newValue;
                            titleController.text = '';
                            amountController.text = '';
                            localSelectedAccountName = savingsAccountOptions
                                .first["name"]
                                ?.toString();
                          });
                        },
                        dropDownList: savingsTypeOptions,
                      ),
                      const SizedBox(height: 15.0),
                    ],
                    // Styled TextField
                    RowTextField(
                      firstController: titleController,
                      equalTextField: false,
                      secondController: amountController,
                      firstField: titleField,
                      secondField: amountField,
                      firstHintText: isSavings
                          ? (localSavingsEntryType == 'Gold'
                                ? 'Grams'
                                : 'Saving name')
                          : null,
                      secondHintText: isSavings
                          ? (localSavingsEntryType == 'Gold'
                                ? 'Karat'
                                : localSavingsEntryType == 'Pounds (GBP)'
                                ? 'Amount (GBP)'
                                : 'Amount (PKR)')
                          : 'Amount',
                    ),
                    const SizedBox(height: 20.0),
                    if (!isSavings)
                      BlocBuilder<HomeBloc, HomeState>(
                        bloc: homeBloc,
                        builder: (context, state) {
                          return DropDown(
                            selectedValue: state.selectedAccount,
                            onChanged: (String? newValue) {
                              homeBloc.add(
                                OnChangedAccountName(account: newValue!),
                              );
                            },
                            dropDownList: state.allAccounts,
                          );
                        },
                      ),
                  ],
                ),
                actions: [
                  SizedBox(
                    width: 110,
                    child: ElevatedButton(
                      onPressed: () {
                        if (amountController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: Colors.red,
                              content: Text("Enter some amount first"),
                            ),
                          );
                        } else {
                          DateTime currentDateTime = DateTime.now();
                          String date = DateFormat(
                            'dd-MMMM-yyyy',
                          ).format(currentDateTime);
                          String time = DateFormat(
                            'hh:mm a',
                          ).format(currentDateTime);

                          if (title == 'account') {
                            final int? parsedAmount = int.tryParse(
                              amountController.text,
                            );
                            if (parsedAmount == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: Colors.red,
                                  content: Text("Enter a valid amount"),
                                ),
                              );
                              return;
                            }
                            final selectedAccount = state.allAccounts
                                .firstWhere(
                                  (account) =>
                                      account["name"] == state.selectedAccount,
                                );
                            homeBloc.add(
                              AddAccountEvent(
                                account: {
                                  "name": selectedAccount["name"],
                                  "logo": selectedAccount['logo'],
                                  "amount": parsedAmount,
                                  "title": titleController.text.isEmpty
                                      ? selectedAccount["name"]
                                      : titleController.text,
                                  "balance": parsedAmount,
                                  "date": date,
                                  "time": time,
                                },
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: successGreen,
                                content: Text(
                                  "${selectedAccount["name"]} added ",
                                ),
                              ),
                            );
                          } else {
                            final String id = DateTime.now()
                                .microsecondsSinceEpoch
                                .toString();

                            if (localSavingsEntryType == 'Gold') {
                              final double? grams = double.tryParse(
                                titleController.text.trim(),
                              );
                              final int? karat = int.tryParse(
                                amountController.text.trim(),
                              );
                              if (grams == null || grams <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: Colors.red,
                                    content: Text("Enter grams"),
                                  ),
                                );
                                return;
                              }
                              if (karat == null || karat <= 0 || karat > 24) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: Colors.red,
                                    content: Text("Enter karat (1-24)"),
                                  ),
                                );
                                return;
                              }

                              homeBloc.add(
                                AddSavingsAccounts(
                                  account: {
                                    "id": id,
                                    "name": "Gold",
                                    "logo": "assets/images/banks/gold.png",
                                    "amount": 0,
                                    "title": "Gold",
                                    "holdingType": "gold",
                                    "grams": grams,
                                    "karat": karat,
                                    "date": date,
                                    "time": time,
                                  },
                                ),
                              );

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: successGreen,
                                  content: const Text("Gold added"),
                                ),
                              );
                            } else if (localSavingsEntryType ==
                                'Pounds (GBP)') {
                              final double? units = double.tryParse(
                                amountController.text.trim(),
                              );
                              if (units == null || units <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: Colors.red,
                                    content: Text("Enter amount (GBP)"),
                                  ),
                                );
                                return;
                              }

                              homeBloc.add(
                                AddSavingsAccounts(
                                  account: {
                                    "id": id,
                                    "name": "Pounds",
                                    "logo": "assets/images/banks/pounds.png",
                                    "amount": 0,
                                    "title": "Pounds",
                                    "holdingType": "fx",
                                    "currency": "GBP",
                                    "units": units,
                                    "date": date,
                                    "time": time,
                                  },
                                ),
                              );

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: successGreen,
                                  content: const Text("Pounds added"),
                                ),
                              );
                            } else {
                              final int? parsedAmount = int.tryParse(
                                amountController.text.trim(),
                              );
                              if (parsedAmount == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: Colors.red,
                                    content: Text("Enter a valid amount"),
                                  ),
                                );
                                return;
                              }

                              final String savingName = titleController.text
                                  .trim();

                              if (savingName.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: Colors.red,
                                    content: Text("Enter saving name"),
                                  ),
                                );
                                return;
                              }
                              const String logo =
                                  'assets/images/banks/savings.png';

                              homeBloc.add(
                                AddSavingsAccounts(
                                  account: {
                                    "id": id,
                                    "name": savingName,
                                    "logo": logo,
                                    "amount": parsedAmount,
                                    "title": savingName,
                                    "date": date,
                                    "time": time,
                                  },
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: successGreen,
                                  content: Text("$savingName added "),
                                ),
                              );
                            }
                          }

                          homeBloc.add(OnPageLoadEvents());
                        }

                        Navigator.pop(context);
                      },
                      child: Text('Add', style: TextStyle(color: primaryColor)),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: primaryColor),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}

void showWithdrawFromSavingsDialog(
  BuildContext context,
  HomeBloc homeBloc,
  Map<String, dynamic> savingsAccount,
) {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController dateController = TextEditingController();

  final now = DateTime.now();
  dateController.text = DateFormat('dd-MMMM-yyyy').format(now);

  showDialog(
    context: context,
    barrierColor: const Color.fromARGB(220, 0, 0, 0),
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          // Declare variable here, inside StatefulBuilder so setState works!
          String? localSelectedAccountName;

          return BlocBuilder<HomeBloc, HomeState>(
            bloc: homeBloc,
            builder: (context, state) {
              final List<Map<String, dynamic>> targetAccountOptions =
                  state.allAccounts;
              // Initialize selected account
              localSelectedAccountName ??= targetAccountOptions.first["name"]
                  ?.toString();

              // Ensure selected account is valid
              final exists = targetAccountOptions.any(
                (a) =>
                    (a["name"]?.toString() ?? '') == localSelectedAccountName,
              );
              if (!exists || localSelectedAccountName == null) {
                localSelectedAccountName = targetAccountOptions.first["name"]
                    ?.toString();
              }

              // Now, since DropDown expects non-nullable String, we'll use a fallback
              final String selectedAcct = localSelectedAccountName ?? '';

              return AlertDialog(
                backgroundColor: primaryColor,
                title: Text(
                  'Withdraw from ${savingsAccount["name"]}',
                  style: const TextStyle(color: Colors.white),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(),
                    const SizedBox(height: 20.0),
                    // Amount field
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Amount (PKR)',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 15.0),
                    // Title field (optional)
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        hintText: 'Title (optional)',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 15.0),
                    // Date field
                    TextField(
                      controller: dateController,
                      decoration: const InputDecoration(
                        hintText: 'Date (dd-MMMM-yyyy)',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 15.0),
                    // Target account dropdown
                    DropDown(
                      selectedValue: selectedAcct,
                      onChanged: (String? newValue) {
                        if (newValue == null) return;
                        setState(() {
                          localSelectedAccountName = newValue;
                        });
                      },
                      dropDownList: targetAccountOptions,
                    ),
                  ],
                ),
                actions: [
                  SizedBox(
                    width: 110,
                    child: ElevatedButton(
                      onPressed: () {
                        final int? amount = int.tryParse(
                          amountController.text.trim(),
                        );
                        final targetAccount = localSelectedAccountName;

                        if (targetAccount == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: Colors.red,
                              content: Text("Select a target account"),
                            ),
                          );
                          return;
                        }
                        if (amount == null || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: Colors.red,
                              content: Text("Enter a valid amount"),
                            ),
                          );
                          return;
                        }

                        // Check if savings account has enough balance
                        final savingsAmount = savingsAccount["amount"];
                        if (savingsAmount is int && savingsAmount < amount) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: Colors.red,
                              content: Text("Not enough balance in savings"),
                            ),
                          );
                          return;
                        }

                        homeBloc.add(
                          WithdrawFromSavings(
                            savingsAccount: savingsAccount,
                            amount: amount,
                            targetAccountName: targetAccount,
                            title: titleController.text.trim(),
                            date: dateController.text.trim(),
                          ),
                        );

                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: successGreen,
                            content: Text(
                              "Withdrew Rs. $amount from ${savingsAccount["name"]} to $targetAccount",
                            ),
                          ),
                        );
                      },
                      child: Text(
                        'Withdraw',
                        style: TextStyle(color: primaryColor),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: primaryColor),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}
