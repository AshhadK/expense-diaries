import 'box_shadow_widget.dart';
import 'custom_card_details.dart';
import 'custom_deposit.dart';
import 'custom_dialogs.dart';
import 'custom_expense.dart';
import 'custom_transfer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';

class IconRowWidget extends StatelessWidget {
  final HomeBloc homeBloc;
  final List<Map<String, dynamic>> icons;
  final Map<String, GlobalKey> iconKeys;

  const IconRowWidget({
    super.key,
    required this.homeBloc,
    required this.icons,
    this.iconKeys = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        (icons.length / 4).ceil(), // Calculate number of rows needed
        (rowIndex) {
          return Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  4, // Icons per row
                  (columnIndex) {
                    final iconIndex = rowIndex * 4 + columnIndex;
                    if (iconIndex < icons.length) {
                      final iconText =
                          icons[iconIndex]['image_text'].toString();
                      return IconWidget(
                        key: iconKeys[iconText.toLowerCase().replaceAll(
                          ' ',
                          '_',
                        )],
                        homeBloc: homeBloc,
                        page: icons[iconIndex]["page"],
                        imageAsset: icons[iconIndex]['asset_name'],
                        imageText: iconText,
                        iconCount: icons.length,
                      );
                    } else {
                      return const SizedBox(); // Placeholder if icons run out
                    }
                  },
                ),
              ),
              const SizedBox(height: 20), // Adjust the height as needed
            ],
          );
        },
      ),
    );
  }
}

class IconWidget extends StatelessWidget {
  final String imageText;
  final String imageAsset;
  final Widget? page;
  final HomeBloc homeBloc;
  final int iconCount;
  const IconWidget({
    super.key,
    required this.imageAsset,
    this.page,
    required this.homeBloc,
    required this.imageText,
    required this.iconCount,
  });

  @override
  Widget build(BuildContext context) {
    return (imageText.isEmpty && imageAsset.isEmpty)
        ? iconCount % 4 == 0
              ? BlocBuilder<HomeBloc, HomeState>(
                  bloc: homeBloc,
                  builder: (context, state) {
                    return const SizedBox(width: 80, height: 0);
                  },
                )
              : const SizedBox(width: 0, height: 0)
        : BlocBuilder<HomeBloc, HomeState>(
            bloc: homeBloc,
            builder: (context, state) {
              return SizedBox(
                width: 80,
                child: GestureDetector(
                  onTap: () {
                    if (page == null) {
                      if (state.myAccounts.isEmpty ||
                          state.aggregatedAccountsList.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: errorRed,
                            content: const Text("Add Accounts First"),
                          ),
                        );
                      } else {
                        // Special handling for transfer icon to show options
                        if (imageText == 'transfer' ||
                            imageAsset == 'transfer') {
                          _showTransferOptions(context, homeBloc);
                        } else {
                          showAlertDialog(
                            context,
                            homeBloc,
                            imageAsset.isEmpty ? imageText : imageAsset,
                          );
                        }
                      }
                    } else {
                      imageText == 'investments' && state.myAccounts.isEmpty
                          ? ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: errorRed,
                                content: const Text("Add Accounts First"),
                              ),
                            )
                          : (Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (BuildContext context) {
                                  return page ?? Container();
                                },
                              ),
                            ));
                    }
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      BoxShadowWidget(
                        boxShadowChild: Container(
                          padding: const EdgeInsets.all(10),
                          width: 55,
                          height: 55,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 1,
                              vertical: 1,
                            ),
                            child: Image.asset(
                              "assets/images/${imageAsset.isEmpty ? imageText : imageAsset}.png",
                              errorBuilder: (context, error, stackTrace) {
                                return Center(
                                  child: imageText == 'zakat'
                                      ? Icon(
                                          Icons.volunteer_activism,
                                          color: primaryColor,
                                          size: 28,
                                        )
                                      : const Icon(
                                          Icons.help_outline,
                                          color: Colors.black54,
                                          size: 28,
                                        ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        imageText.toTitleCase(),
                        style: const TextStyle(
                          color: Colors.black54,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }

  // New method to show transfer options
  // Update the _showTransferOptions method to ensure it's properly handling the transfer types

  void _showTransferOptions(BuildContext context, HomeBloc bloc) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            "Select Transfer Type",
            style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.swap_horiz, color: primaryColor),
                title: const Text("Account Transfer"),
                onTap: () {
                  Navigator.pop(context);
                  // Initialize the first and second account selections
                  if (bloc.state.aggregatedAccountsList.isNotEmpty) {
                    bloc.add(
                      OnChangedTransferFirstAccount(
                        firstAccount:
                            bloc.state.aggregatedAccountsList[0]['logo'],
                      ),
                    );

                    if (bloc.state.aggregatedAccountsList.length > 1) {
                      bloc.add(
                        OnChangedTransferSecondAccount(
                          secondAccount:
                              bloc.state.aggregatedAccountsList[1]['logo'],
                        ),
                      );
                    } else {
                      bloc.add(
                        OnChangedTransferSecondAccount(
                          secondAccount:
                              bloc.state.aggregatedAccountsList[0]['logo'],
                        ),
                      );
                    }
                  }
                  showAlertDialog(context, bloc, "transfer");
                },
              ),
              ListTile(
                leading: Icon(Icons.arrow_downward, color: Colors.green),
                title: const Text("Receive Payment"),
                subtitle: const Text("From accounts receivable"),
                onTap: () {
                  Navigator.pop(context);
                  // Initialize receivable and account selections
                  if (bloc.state.accountsReceivable.isNotEmpty) {
                    bloc.add(
                      OnChangedTransferFirstAccount(
                        firstAccount: bloc.state.accountsReceivable[0]['name'],
                      ),
                    );
                  }

                  if (bloc.state.aggregatedAccountsList.isNotEmpty) {
                    bloc.add(
                      OnChangedTransferSecondAccount(
                        secondAccount:
                            bloc.state.aggregatedAccountsList[0]['logo'],
                      ),
                    );
                  }
                  showAlertDialog(context, bloc, "receivable_to_account");
                },
              ),
              ListTile(
                leading: Icon(Icons.arrow_upward, color: Colors.red),
                title: const Text("Pay Bill"),
                subtitle: const Text("To accounts payable"),
                onTap: () {
                  Navigator.pop(context);
                  // Initialize account and payable selections
                  if (bloc.state.aggregatedAccountsList.isNotEmpty) {
                    bloc.add(
                      OnChangedTransferFirstAccount(
                        firstAccount:
                            bloc.state.aggregatedAccountsList[0]['logo'],
                      ),
                    );
                  }

                  if (bloc.state.accountsPayable.isNotEmpty) {
                    bloc.add(
                      OnChangedTransferSecondAccount(
                        secondAccount: bloc.state.accountsPayable[0]['name'],
                      ),
                    );
                  }
                  showAlertDialog(context, bloc, "account_to_payable");
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

void showAlertDialog(
  BuildContext context,
  HomeBloc bloc,
  String type, {
  Map<String, dynamic>? ledgerEntry,
}) {
  showDialog(
    context: context,
    barrierColor: const Color.fromARGB(220, 0, 0, 0),
    builder: (BuildContext context) {
      return BlocBuilder<HomeBloc, HomeState>(
        bloc: bloc,
        builder: (context, state) {
          return AlertDialog(
            backgroundColor: _getBackgroundColor(type),
            content: _getContentWidget(bloc, type, ledgerEntry: ledgerEntry),
          );
        },
      );
    },
  );
}

Color _getBackgroundColor(String type) {
  switch (type) {
    case "investment_transfer":
    case "transfer":
    case "withdraw_investments":
    case "receivable_to_account":
    case "account_to_payable":
      return white;
    default:
      return primaryColor;
  }
}

Widget _getContentWidget(
  HomeBloc bloc,
  String type, {
  Map<String, dynamic>? ledgerEntry,
}) {
  switch (type) {
    case "deposit":
      return DepositWidget(homeBloc: bloc, profit: false);
    case "transfer":
      return TransferWidget(homeBloc: bloc, transferType: type);
    case "add_expense":
      return AddExpenseWidget(homeBloc: bloc);
    case "loan":
      return LoansWidget(homeBloc: bloc);
    case "give_loan":
      return LoanFormWidget(homeBloc: bloc, give: true);
    case "borrow_loan":
      return LoanFormWidget(homeBloc: bloc, give: false);
    case "investments":
      return DepositWidget(homeBloc: bloc, profit: true);
    case "investment_transfer":
      return TransferWidget(homeBloc: bloc, transferType: type);
    case "withdraw_investments":
      return TransferWidget(homeBloc: bloc, transferType: type);
    case "cards":
      return CustomCardDetails(homeBloc: bloc);
    case "receivable_to_account":
      return TransferWidget(homeBloc: bloc, transferType: type);
    case "account_to_payable":
      return TransferWidget(homeBloc: bloc, transferType: type);
    case "settle_payable":
    case "collect_receivable":
      return LedgerSettleWidget(
        homeBloc: bloc,
        entry: ledgerEntry ?? const {},
        payable: type == "settle_payable",
      );
    default:
      // Handle unexpected type
      return Center(child: Text('Unsupported type: $type'));
  }
}
