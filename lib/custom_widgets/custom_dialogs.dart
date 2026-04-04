import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';
import 'custom_dropdown.dart';
import 'custom_widgets.dart';

class LoansWidget extends StatelessWidget {
  final HomeBloc homeBloc;

  const LoansWidget({super.key, required this.homeBloc});

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        return Container(
          width: screenSize.width,
          margin: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5),
                child: Text(
                  "Loans",
                  style: TextStyle(
                      color: primaryColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              LinearProgressIndicator(
                value: 1,
                borderRadius: BorderRadius.circular(16),
                minHeight: 30,
                color: primaryColor,
              ),
              const SizedBox(
                height: 10,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Rs. ${417000}"),
                  Text(
                    "Total Loans",
                    style: TextStyle(
                      color: grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 20,
              ),
              LinearProgressIndicator(
                value: state.debtOwedValue,
                borderRadius: BorderRadius.circular(16),
                minHeight: 30,
                color: errorRed,
              ),
              const SizedBox(
                height: 10,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Rs. ${417000 - state.debtPaid}"),
                  Text(
                    "Remaining",
                    style: TextStyle(
                      color: errorRed,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 20,
              ),
              LinearProgressIndicator(
                value: state.debtPaidValue,
                borderRadius: BorderRadius.circular(16),
                minHeight: 30,
                color: successGreen,
              ),
              const SizedBox(
                height: 10,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Rs. ${state.debtPaid}"),
                  Text(
                    "Paid",
                    style: TextStyle(
                      color: successGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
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
        );
      },
    );
  }
}

void showAddAccountDialog(BuildContext context, HomeBloc homeBloc, amountField,
    titleField, String title) {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController titleController = TextEditingController();

  showDialog(
    context: context,
    barrierColor: const Color.fromARGB(220, 0, 0, 0),
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return BlocBuilder<HomeBloc, HomeState>(
            bloc: homeBloc,
            builder: (context, state) {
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
                        height:
                            20.0), // Space between the dropdown and text field
                    // Styled TextField
                    RowTextField(
                        firstController: titleController,
                        equalTextField: false,
                        secondController: amountController,
                        firstField: titleField,
                        secondField: amountField),
                    const SizedBox(height: 20.0),
                    BlocBuilder<HomeBloc, HomeState>(
                      bloc: homeBloc,
                      builder: (context, state) {
                        return DropDown(
                          selectedValue: state.selectedAccount,
                          onChanged: (String? newValue) {
                            homeBloc
                                .add(OnChangedAccountName(account: newValue!));
                          },
                          dropDownList: state.allAccounts,
                        );
                      },
                    )
                  ],
                ),
                actions: [
                  SizedBox(
                    width: 110,
                    child: ElevatedButton(
                      onPressed: () {
                        final selectedAccount = state.allAccounts.firstWhere(
                          (account) => account["name"] == state.selectedAccount,
                        );
                        if (amountController.text.isEmpty) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(const SnackBar(
                            backgroundColor: Colors.red,
                            content: Text("Enter some amount first"),
                          ));
                        } else {
                          DateTime currentDateTime = DateTime.now();
                          String date = DateFormat('dd-MMMM-yyyy')
                              .format(currentDateTime);
                          String time =
                              DateFormat('hh:mm a').format(currentDateTime);
                          title == 'account'
                              ? homeBloc.add(AddAccountEvent(
                                  account: {
                                    "name": selectedAccount["name"],
                                    "logo": selectedAccount['logo'],
                                    "amount": int.parse(amountController.text),
                                    "title": titleController.text.isEmpty
                                        ? selectedAccount["name"]
                                        : titleController.text,
                                    "balance": int.parse(amountController.text),
                                    "date": date,
                                    "time": time,
                                  },
                                ))
                              : {
                                  homeBloc.add(AddSavingsAccounts(
                                    account: {
                                      "name": selectedAccount["name"],
                                      "logo": selectedAccount['logo'],
                                      "amount":
                                          int.parse(amountController.text),
                                      "title": titleController.text.isEmpty
                                          ? selectedAccount["name"]
                                          : titleController.text,
                                      "date": date,
                                      "time": time,
                                    },
                                  ))
                                };
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: successGreen,
                              content: Text(
                                "${selectedAccount["name"]} added ",
                              ),
                            ),
                          );

                          homeBloc.add(OnPageLoadEvents());
                        }

                        Navigator.pop(context);
                      },
                      child: Text(
                        'Add',
                        style: TextStyle(color: primaryColor),
                      ),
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
