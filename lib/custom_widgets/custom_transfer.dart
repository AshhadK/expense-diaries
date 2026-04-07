import '/custom_widgets/account_picker_one.dart';
import '/custom_widgets/account_picker_two.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';

class TransferWidget extends StatefulWidget {
  final HomeBloc homeBloc;
  final String transferType;

  const TransferWidget({
    super.key,
    required this.homeBloc,
    required this.transferType,
  });

  @override
  State<TransferWidget> createState() => _TransferWidgetState();
}

class _TransferWidgetState extends State<TransferWidget> {
  late TextEditingController amountController;
  late FocusNode amountField;
  static const List<Map<String, String>> _investmentTargets = [
    {'name': 'Al Meezan', 'logo': 'assets/images/banks/almeezan.png'},
    {'name': 'Pak Qatar', 'logo': 'assets/images/banks/pakqatar.png'},
  ];

  Map<String, dynamic> _investmentSecondAccount(
    HomeState state,
    String selectedLogo,
  ) {
    final byLogo = state.aggregatedInvestmentList.firstWhere(
      (a) => (a['logo']?.toString() ?? '') == selectedLogo,
      orElse: () => {},
    );
    if (byLogo.isNotEmpty) return byLogo;

    final target = _investmentTargets.firstWhere(
      (t) => (t['logo'] ?? '') == selectedLogo,
      orElse: () => {},
    );
    final name = target['name'] ?? '';
    final logo = target['logo'] ?? '';
    if (name.isEmpty || logo.isEmpty) return {};

    final byName = state.aggregatedInvestmentList.firstWhere(
      (a) => (a['name']?.toString() ?? '') == name,
      orElse: () => {},
    );

    return {
      'name': name,
      'logo': logo,
      'amount': byName['amount'] ?? 0,
      'title': byName['title'] ?? '',
    };
  }

  @override
  void initState() {
    super.initState();
    amountController = TextEditingController();
    amountField = FocusNode();

    // Initialize selections based on transfer type
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeSelections();
    });
  }

  void _initializeSelections() {
    if (widget.transferType == 'receivable_to_account') {
      if (widget.homeBloc.state.accountsReceivable.isNotEmpty) {
        widget.homeBloc.add(
          OnChangedTransferFirstAccount(
            firstAccount: widget.homeBloc.state.accountsReceivable[0]['name'],
          ),
        );
      }

      if (widget.homeBloc.state.aggregatedAccountsList.isNotEmpty) {
        widget.homeBloc.add(
          OnChangedTransferSecondAccount(
            secondAccount:
                widget.homeBloc.state.aggregatedAccountsList[0]['logo'],
          ),
        );
      }
    } else if (widget.transferType == 'account_to_payable') {
      if (widget.homeBloc.state.aggregatedAccountsList.isNotEmpty) {
        widget.homeBloc.add(
          OnChangedTransferFirstAccount(
            firstAccount:
                widget.homeBloc.state.aggregatedAccountsList[0]['logo'],
          ),
        );
      }

      if (widget.homeBloc.state.accountsPayable.isNotEmpty) {
        widget.homeBloc.add(
          OnChangedTransferSecondAccount(
            secondAccount: widget.homeBloc.state.accountsPayable[0]['name'],
          ),
        );
      }
    } else if (widget.transferType == 'transfer') {
      if (widget.homeBloc.state.aggregatedAccountsList.isNotEmpty) {
        widget.homeBloc.add(
          OnChangedTransferFirstAccount(
            firstAccount:
                widget.homeBloc.state.aggregatedAccountsList[0]['logo'],
          ),
        );

        if (widget.homeBloc.state.aggregatedAccountsList.length > 1) {
          widget.homeBloc.add(
            OnChangedTransferSecondAccount(
              secondAccount:
                  widget.homeBloc.state.aggregatedAccountsList[1]['logo'],
            ),
          );
        } else {
          widget.homeBloc.add(
            OnChangedTransferSecondAccount(
              secondAccount:
                  widget.homeBloc.state.aggregatedAccountsList[0]['logo'],
            ),
          );
        }
      }
    } else if (widget.transferType == 'investment_transfer') {
      if (widget.homeBloc.state.aggregatedAccountsList.isNotEmpty) {
        widget.homeBloc.add(
          OnChangedTransferFirstAccount(
            firstAccount:
                widget.homeBloc.state.aggregatedAccountsList[0]['logo'],
          ),
        );
      }
      if (_investmentTargets.isNotEmpty) {
        final logo = _investmentTargets[0]['logo'] ?? '';
        if (logo.isEmpty) return;
        widget.homeBloc.add(
          OnChangedTransferSecondAccount(secondAccount: logo),
        );
      }
    } else if (widget.transferType == 'withdraw_investments') {
      if (widget.homeBloc.state.aggregatedInvestmentList.isNotEmpty) {
        widget.homeBloc.add(
          OnChangedTransferFirstAccount(
            firstAccount:
                widget.homeBloc.state.aggregatedInvestmentList[0]['logo'],
          ),
        );
      }
      if (widget.homeBloc.state.aggregatedAccountsList.isNotEmpty) {
        widget.homeBloc.add(
          OnChangedTransferSecondAccount(
            secondAccount:
                widget.homeBloc.state.aggregatedAccountsList[0]['logo'],
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    amountField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return SizedBox(
      width: screenSize.width - 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 5),
            child: Text(
              widget.transferType == 'transfer'
                  ? "Transfer"
                  : widget.transferType == 'investment_transfer'
                  ? "Add Investment"
                  : widget.transferType == 'receivable_to_account'
                  ? "Receive Payment"
                  : widget.transferType == 'account_to_payable'
                  ? "Pay Bill"
                  : "Withdraw Investments",
              style: TextStyle(
                color: primaryColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Divider(),
          const SizedBox(height: 5),
          BlocBuilder<HomeBloc, HomeState>(
            bloc: widget.homeBloc,
            builder: (context, state) {
              List<Map<String, dynamic>> firstList;
              List<Map<String, dynamic>> secondList;

              // Determine which lists to show based on transfer type
              if (widget.transferType == 'withdraw_investments') {
                firstList = state.aggregatedInvestmentList;
              } else if (widget.transferType == 'receivable_to_account') {
                // For receivable to account, first list is the receivables
                firstList = state.accountsReceivable;
              } else if (widget.transferType == 'account_to_payable') {
                // For account to payable, first list is the accounts
                firstList = List.from(state.aggregatedAccountsList);
              } else {
                firstList = List.from(state.aggregatedAccountsList);
              }

              if (widget.transferType == 'investment_transfer') {
                final byName = <String, Map<String, dynamic>>{};
                for (final a in state.aggregatedInvestmentList) {
                  final name = a['name']?.toString() ?? '';
                  if (name.isEmpty) continue;
                  byName[name] = a;
                }
                secondList = _investmentTargets.map((t) {
                  final name = t['name'] ?? '';
                  final logo = t['logo'] ?? '';
                  final existing = byName[name];
                  if (existing == null) {
                    return {
                      'name': name,
                      'logo': logo,
                      'amount': 0,
                      'title': '',
                    };
                  }
                  return {
                    'name': name,
                    'logo': (existing['logo']?.toString().isNotEmpty ?? false)
                        ? existing['logo']
                        : logo,
                    'amount': existing['amount'] ?? 0,
                    'title': existing['title'] ?? '',
                  };
                }).toList();
              } else if (widget.transferType == 'receivable_to_account') {
                // For receivable to account, second list is the accounts
                secondList = List.from(state.aggregatedAccountsList);
              } else if (widget.transferType == 'account_to_payable') {
                // For account to payable, second list is the payables
                secondList = state.accountsPayable;
              } else {
                secondList = state.aggregatedAccountsList + state.allAccounts;
              }

              // For AR/AP transfers, use a different layout
              if (widget.transferType == 'receivable_to_account' ||
                  widget.transferType == 'account_to_payable') {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        widget.transferType == 'receivable_to_account'
                            ? "Select Receivable:"
                            : "Select Account:",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: SizedBox(
                        width: screenSize.width / 1.8,
                        child: BankAccountPickerDropDown(
                          list: firstList,
                          onChanged: (int value) {
                            widget.homeBloc.add(
                              OnChangedTransferFirstAccount(
                                firstAccount: firstList[value]['name'],
                              ),
                            );
                          },
                          selectedAccount: state.firstSelectedAccount,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        widget.transferType == 'receivable_to_account'
                            ? "Deposit to Account:"
                            : "Pay to:",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: SizedBox(
                        width: screenSize.width / 1.8,
                        child: BankAccountPickerDropDown(
                          list: secondList,
                          onChanged: (int value) {
                            widget.homeBloc.add(
                              OnChangedTransferSecondAccount(
                                secondAccount: secondList[value]['name'],
                              ),
                            );
                          },
                          selectedAccount: state.secondSelectedAccount,
                        ),
                      ),
                    ),
                  ],
                );
              }

              // Original layout for regular transfers
              return Center(
                child: SizedBox(
                  width: screenSize.width / 1.8,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      BankAccountPicker(
                        list: firstList,
                        onChanged: (int value) {
                          widget.homeBloc.add(
                            OnChangedTransferFirstAccount(
                              firstAccount: firstList[value]['logo'],
                            ),
                          );
                        },
                        selectedAccount: state.firstSelectedAccount,
                      ),
                      GestureDetector(
                        onTap: () {
                          if (widget.transferType == 'investment_transfer' ||
                              widget.transferType == 'withdraw_investments') {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: const Text(
                                  "You can't exchange accounts in investment mode",
                                ),
                              ),
                            );
                            return;
                          }
                          final account = state.aggregatedAccountsList
                              .firstWhere(
                                (account) =>
                                    account['logo'] ==
                                    state.secondSelectedAccount,
                                orElse: () => {},
                              );
                          final Map<String, dynamic> second = state.allAccounts
                              .firstWhere(
                                (account) =>
                                    account['logo'] ==
                                    state.secondSelectedAccount,
                                orElse: () => {},
                              );

                          if (account.isEmpty) {
                            final String accountName =
                                second['name']?.toString() ?? '';
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: Text("You don't have $accountName"),
                              ),
                            );
                            return;
                          }

                          widget.homeBloc.add(
                            OnExchangeAccounts(
                              firstAccount: state.firstSelectedAccount,
                              secondAccount: state.secondSelectedAccount,
                            ),
                          );
                        },
                        child: SizedBox(
                          width: 80,
                          height: 80,
                          child: Image.asset("assets/images/transfer-blue.png"),
                        ),
                      ),
                      BankAccountPicker(
                        list: secondList,
                        onChanged: (int value) {
                          widget.homeBloc.add(
                            OnChangedTransferSecondAccount(
                              secondAccount: secondList[value]['logo'],
                            ),
                          );
                        },
                        selectedAccount: state.secondSelectedAccount,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          BlocBuilder<HomeBloc, HomeState>(
            bloc: widget.homeBloc,
            builder: (context, state) {
              return TextField(
                focusNode: amountField,
                controller: amountController,
                decoration: InputDecoration(
                  suffixIcon: GestureDetector(
                    onTap: () {
                      if (widget.transferType == 'receivable_to_account') {
                        final receivable = state.accountsReceivable.firstWhere(
                          (item) => item['name'] == state.firstSelectedAccount,
                          orElse: () => {'amount': 0},
                        );
                        amountController.text = receivable['amount'].toString();
                      } else if (widget.transferType == 'account_to_payable') {
                        final payable = state.accountsPayable.firstWhere(
                          (item) => item['name'] == state.secondSelectedAccount,
                          orElse: () => {'amount': 0},
                        );
                        amountController.text = payable['amount']
                            .abs()
                            .toString();
                      } else if (widget.transferType !=
                          "withdraw_investments") {
                        final firstSelectedAccount = state
                            .aggregatedAccountsList
                            .firstWhere(
                              (account) =>
                                  account['logo'] == state.firstSelectedAccount,
                              orElse: () => {'amount': 0},
                            );
                        amountController.text = firstSelectedAccount["amount"]
                            .toString();
                      } else {
                        final firstSelectedAccount = state
                            .aggregatedInvestmentList
                            .firstWhere(
                              (account) =>
                                  account['logo'] == state.firstSelectedAccount,
                              orElse: () => {'amount': 0},
                            );
                        amountController.text = firstSelectedAccount["amount"]
                            .toString();
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12.0,
                        horizontal: 14.0,
                      ),
                      child: Text(
                        "Max",
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  fillColor: Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12.0,
                    horizontal: 10.0,
                  ),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: lightGrey, width: 2.0),
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: lightGrey, width: 2.0),
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: lightGrey, width: 2.0),
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  hintText: 'Amount',
                ),
                keyboardType: TextInputType.number,
              );
            },
          ),
          const SizedBox(height: 30),
          BlocBuilder<HomeBloc, HomeState>(
            bloc: widget.homeBloc,
            builder: (context, state) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    width: 120,
                    child: ElevatedButton(
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.all<Color>(
                          primaryColor,
                        ),
                      ),
                      onPressed: () {
                        final int controllerValue;
                        DateTime currentDateTime = DateTime.now();
                        String date = DateFormat(
                          'dd-MMMM-yyyy',
                        ).format(currentDateTime);
                        String time = DateFormat(
                          'hh:mm a',
                        ).format(currentDateTime);
                        if (amountController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: errorRed,
                              content: const Text("Nothing added"),
                            ),
                          );
                          controllerValue = 0;
                          return;
                        }
                        controllerValue = int.parse(amountController.text);

                        // Handle different transfer types
                        if (widget.transferType == 'receivable_to_account') {
                          // Process receivable to account transfer
                          final receivable = state.accountsReceivable
                              .firstWhere(
                                (item) =>
                                    item['name'] == state.firstSelectedAccount,
                                orElse: () => {},
                              );

                          final selectedAccount = state.aggregatedAccountsList
                              .firstWhere(
                                (account) =>
                                    account['logo'] ==
                                    state.secondSelectedAccount,
                                orElse: () => {},
                              );

                          if (receivable.isEmpty || selectedAccount.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: const Text(
                                  "Please select both a receivable and an account",
                                ),
                              ),
                            );
                            return;
                          }

                          if (controllerValue > receivable['amount']) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: Text(
                                  "Amount exceeds receivable (${receivable['amount']})",
                                ),
                              ),
                            );
                            return;
                          }

                          // Add to account
                          widget.homeBloc.add(
                            AddAccountEvent(
                              account: {
                                "name": selectedAccount["name"],
                                "title": "Received from ${receivable['name']}",
                                "logo": selectedAccount["logo"],
                                "amount": controllerValue,
                                "date": date,
                                "time": time,
                              },
                            ),
                          );

                          // Remove from receivables
                          widget.homeBloc.add(
                            RemoveReceivableEvent(receivable: receivable),
                          );

                          // If partial payment, add remaining as new receivable
                          if (controllerValue < receivable['amount']) {
                            widget.homeBloc.add(
                              AddReceivableEvent(
                                receivable: {
                                  "name": receivable['name'],
                                  "amount":
                                      receivable['amount'] - controllerValue,
                                  "date": date,
                                  "time": time,
                                },
                              ),
                            );
                          }

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: successGreen,
                              content: Text(
                                "Rs. $controllerValue received from ${receivable['name']}",
                              ),
                            ),
                          );
                        } else if (widget.transferType ==
                            'account_to_payable') {
                          // Process account to payable transfer
                          final account = state.aggregatedAccountsList
                              .firstWhere(
                                (account) =>
                                    account['logo'] ==
                                    state.firstSelectedAccount,
                                orElse: () => {},
                              );

                          final payable = state.accountsPayable.firstWhere(
                            (item) =>
                                item['name'] == state.secondSelectedAccount,
                            orElse: () => {},
                          );

                          if (account.isEmpty || payable.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: const Text(
                                  "Please select both an account and a payable",
                                ),
                              ),
                            );
                            return;
                          }

                          if (account['amount'] < controllerValue) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: Text(
                                  "Insufficient funds in ${account['name']} (${account['amount']})",
                                ),
                              ),
                            );
                            return;
                          }

                          if (controllerValue > payable['amount'].abs()) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: Text(
                                  "Amount exceeds payable (${payable['amount'].abs()})",
                                ),
                              ),
                            );
                            return;
                          }

                          // Deduct from account
                          widget.homeBloc.add(
                            AddAccountEvent(
                              account: {
                                "name": account["name"],
                                "title": "Paid to ${payable['name']}",
                                "logo": account["logo"],
                                "amount": -controllerValue,
                                "date": date,
                                "time": time,
                              },
                            ),
                          );

                          // Remove from payables
                          widget.homeBloc.add(
                            RemovePayableEvent(payable: payable),
                          );

                          // If partial payment, add remaining as new payable
                          if (controllerValue < payable['amount'].abs()) {
                            widget.homeBloc.add(
                              AddPayableEvent(
                                payable: {
                                  "name": payable['name'],
                                  "amount":
                                      -(payable['amount'].abs() -
                                          controllerValue),
                                  "date": date,
                                  "time": time,
                                },
                              ),
                            );
                          }

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: successGreen,
                              content: Text(
                                "Rs. $controllerValue paid to ${payable['name']}",
                              ),
                            ),
                          );
                        } else {
                          // Original transfer logic
                          final firstSelectedAccount =
                              widget.transferType != "withdraw_investments"
                              ? state.aggregatedAccountsList.firstWhere(
                                  (account) =>
                                      account['logo'] ==
                                      state.firstSelectedAccount,
                                )
                              : state.aggregatedInvestmentList.firstWhere(
                                  (account) =>
                                      account['logo'] ==
                                      state.firstSelectedAccount,
                                );
                          final List<Map<String, dynamic>>
                          combinedSelectedList =
                              state.aggregatedAccountsList + state.allAccounts;
                          final secondSelectedAccount =
                              widget.transferType == 'investment_transfer'
                              ? _investmentSecondAccount(
                                  state,
                                  state.secondSelectedAccount,
                                )
                              : combinedSelectedList.firstWhere(
                                  (account) =>
                                      account['logo'] ==
                                      state.secondSelectedAccount,
                                  orElse: () => {},
                                );
                          if (secondSelectedAccount.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: const Text(
                                  "Please select destination account",
                                ),
                              ),
                            );
                            return;
                          }

                          if (firstSelectedAccount["amount"] <
                              controllerValue) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: Text(
                                  "You don't have $controllerValue in your ${firstSelectedAccount["name"]} balace = ${firstSelectedAccount["amount"]}",
                                ),
                              ),
                            );
                            return;
                          }

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: successGreen,
                              content: Text(
                                "Rs. $controllerValue transfered from ${firstSelectedAccount["name"]} to ${secondSelectedAccount["name"]}",
                              ),
                            ),
                          );

                          widget.homeBloc.add(
                            AddMultipleAccountEvent(
                              firstAccount: {
                                "name": firstSelectedAccount["name"],
                                "title":
                                    widget.transferType !=
                                        "withdraw_investments"
                                    ? 'Transfer to ${secondSelectedAccount["name"]}'
                                    : "Withdrawal",
                                "logo": firstSelectedAccount["logo"],
                                "amount": -controllerValue,
                                "balance":
                                    firstSelectedAccount["amount"] -
                                    controllerValue,
                                "date": date,
                                "time": time,
                                if (widget.transferType ==
                                    "withdraw_investments")
                                  "category": "investment",
                              },
                              secondAccount: {
                                "name": secondSelectedAccount["name"],
                                "title":
                                    'Received from ${firstSelectedAccount["name"]}',
                                "logo": secondSelectedAccount["logo"],
                                "amount": controllerValue,
                                "balance":
                                    ((secondSelectedAccount["amount"] is num)
                                        ? (secondSelectedAccount["amount"]
                                                  as num)
                                              .toInt()
                                        : int.tryParse(
                                                secondSelectedAccount["amount"]
                                                        ?.toString() ??
                                                    '',
                                              ) ??
                                              0) +
                                    controllerValue,
                                "date": date,
                                "time": time,
                                if (widget.transferType ==
                                    "investment_transfer")
                                  "category": "investment",
                              },
                            ),
                          );
                        }

                        widget.homeBloc.add(OnPageLoadEvents());
                        amountController.clear();
                        amountField.unfocus();
                        Navigator.pop(context);
                      },
                      child: Text(
                        widget.transferType == 'transfer'
                            ? "Transfer"
                            : widget.transferType == 'receivable_to_account'
                            ? "Receive"
                            : widget.transferType == 'account_to_payable'
                            ? "Pay"
                            : "Transfer",
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  SizedBox(
                    width: 120,
                    child: ElevatedButton(
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.all<Color>(
                          primaryColor,
                        ),
                      ),
                      onPressed: () {
                        amountController.clear();
                        amountField.unfocus();
                        Navigator.pop(context);
                      },
                      child: const Text(
                        "Close",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
