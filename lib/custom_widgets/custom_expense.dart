import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../home/bloc/home_bloc.dart';
import 'custom_dropdown.dart';
import 'custom_widgets.dart';
import '../constants/constants.dart';

class AddExpenseWidget extends StatefulWidget {
  final HomeBloc homeBloc;
  const AddExpenseWidget({super.key, required this.homeBloc});

  @override
  AddExpenseWidgetState createState() => AddExpenseWidgetState();
}

class AddExpenseWidgetState extends State<AddExpenseWidget> {
  late TextEditingController amountController;
  late TextEditingController titleController;
  late TextEditingController dateController;
  late FocusNode amountField;
  late FocusNode titleField;
  late ValueNotifier<List<Map<String, dynamic>>> selectedKey;
  bool useThirdParty = false;
  String? selectedPerson;

  @override
  void initState() {
    super.initState();
    amountController = TextEditingController();
    titleController = TextEditingController();
    dateController = TextEditingController(); // Initialize the date controller
    amountField = FocusNode();
    titleField = FocusNode();
    selectedKey = ValueNotifier<List<Map<String, dynamic>>>([]);
  }

  @override
  void dispose() {
    amountController.dispose();
    titleController.dispose();
    amountField.dispose();
    dateController.dispose();
    titleField.dispose();
    selectedKey.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 5),
            child: Text(
              "Add Expense",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Divider(),
          const SizedBox(height: 20),
          BlocBuilder<HomeBloc, HomeState>(
            bloc: widget.homeBloc,
            builder: (context, state) {
              List<Map<String, dynamic>> sortedExpenses = List.from(
                state.allExpenses,
              )..sort((a, b) => a["name"].compareTo(b["name"]));
              return Column(
                children: [
                  RowTextField(
                    equalTextField: false,
                    firstController: titleController,
                    secondController: amountController,
                    firstField: titleField,
                    secondField: amountField,
                  ),
                  const SizedBox(height: 30.0),
                  DropDown(
                    selectedValue: state.selectedExpense,
                    onChanged: (String? newValue) {
                      widget.homeBloc.add(
                        OnChangedExpenseName(expense: newValue!),
                      );
                    },
                    dropDownList: sortedExpenses,
                  ),
                  const SizedBox(height: 20.0),
                  if (!useThirdParty)
                    ModeSelecterWidget(
                      homeBloc: widget.homeBloc,
                      selectedKey: selectedKey,
                      profit: false,
                    )
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0),
                        child: DropdownButton<String>(
                          value: selectedPerson,
                          onChanged: (String? newValue) {
                            setState(() {
                              selectedPerson = newValue;
                            });
                          },
                          items: state.aggregatedThirdPartyPeople.map((p) {
                            final name = p['name']?.toString() ?? '';
                            return DropdownMenuItem<String>(
                              value: name,
                              child: Text(
                                name,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 16,
                                ),
                              ),
                            );
                          }).toList(),
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          hint: const Text(
                            'Third Party',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 30.0),
                  MyDateSelectorWidget(dateController: dateController),
                  const SizedBox(height: 30.0),
                  Theme(
                    data: Theme.of(context).copyWith(
                      unselectedWidgetColor: Colors.white,
                    ),
                    child: CheckboxListTile(
                      value: useThirdParty,
                      activeColor: primaryColor,
                      checkColor: Colors.white,
                      title: const Text(
                        '3rd Party',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (value) {
                        if (value == null) return;
                        if (value && state.aggregatedThirdPartyPeople.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: errorRed,
                              content: const Text('Add third-party funds first'),
                            ),
                          );
                          return;
                        }
                        setState(() {
                          useThirdParty = value;
                          selectedPerson = null;
                          selectedKey.value = [];
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: 110,
                        child: ElevatedButton(
                          onPressed: () {
                            final int controllerValue;

                          if (amountController.text.isEmpty) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Colors.red,
                                content: Text("Add all fields"),
                              ),
                            );
                            return;
                          }

                          DateTime currentDateTime = DateTime.now();
                          String date = DateFormat(
                            'dd-MMMM-yyyy',
                          ).format(currentDateTime);

                          // Parse amount from the controller and check for insufficient balance
                          controllerValue = int.parse(amountController.text);

                          if (useThirdParty) {
                            final person = selectedPerson?.trim() ?? '';
                            if (person.isEmpty) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: errorRed,
                                  content: const Text('Select a person'),
                                ),
                              );
                              return;
                            }

                            final personAgg = state.aggregatedThirdPartyPeople
                                .firstWhere(
                              (p) => (p['name']?.toString() ?? '') == person,
                              orElse: () => {},
                            );
                            final int balance =
                                (personAgg['balance'] is num)
                                    ? (personAgg['balance'] as num).toInt()
                                    : int.tryParse(
                                          personAgg['balance']?.toString() ??
                                              '',
                                        ) ??
                                        0;
                            if (balance < controllerValue) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: errorRed,
                                  content: Text('Insufficient balance for $person'),
                                ),
                              );
                              return;
                            }

                            final String expenseTitle = titleController
                                    .text
                                    .trim()
                                    .isEmpty
                                ? state.selectedExpense
                                : titleController.text.trim();
                            final String dateValue = dateController.text.isEmpty
                                ? date
                                : dateController.text;

                            widget.homeBloc.add(
                              AddThirdPartyExpenseEvent(
                                person: person,
                                amount: controllerValue,
                                title: expenseTitle,
                                category: state.selectedExpense,
                                date: dateValue,
                              ),
                            );

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: successGreen,
                                content: Text(
                                  'Expense added for $person',
                                ),
                              ),
                            );

                            widget.homeBloc.add(ShowThirdPartyFundsEvent());
                            amountController.clear();
                            amountField.unfocus();
                            titleController.clear();
                            titleField.unfocus();
                            Navigator.pop(context);
                            return;
                          }

                          if (selectedKey.value.isEmpty) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Colors.red,
                                content: Text("Please select an account mode"),
                              ),
                            );
                            return;
                          }

                          // Find the selected account
                          final String accountName =
                              selectedKey.value[0]["name"]?.toString() ?? '';
                          if (accountName.isEmpty) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Colors.red,
                                content: Text("Invalid account selected"),
                              ),
                            );
                            return;
                          }
                          final Map<String, dynamic> selectedAccount = state
                              .aggregatedAccountsList
                              .firstWhere(
                                (account) =>
                                    (account["name"]?.toString() ?? '') ==
                                    accountName,
                                orElse: () => {},
                              );
                          if (selectedAccount.isEmpty) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: Colors.red,
                                content: Text(
                                  "Account not found: $accountName",
                                ),
                              ),
                            );
                            return;
                          }

                          // Check if the account is found and balance is sufficient

                          final int currentBalance =
                              (selectedAccount["amount"] is num)
                                  ? (selectedAccount["amount"] as num).toInt()
                                  : int.tryParse(
                                        selectedAccount["amount"]?.toString() ??
                                            '',
                                      ) ??
                                      0;

                          if (currentBalance < controllerValue) {
                            Navigator.pop(context);
                            // Show snackbar if balance is insufficient
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: Colors.red,
                                content: Text(
                                  "Insufficient balance in ${selectedAccount["name"]}",
                                ),
                              ),
                            );
                            return; // Exit the function early if balance is insufficient
                          }

                          String time = DateFormat(
                            'hh:mm a',
                          ).format(currentDateTime);

                          //Add account event
                          widget.homeBloc.add(
                            AddAccountEvent(
                              account: {
                                "name": accountName,
                                "logo":
                                    selectedKey.value[0]['logo']?.toString() ??
                                        '',
                                "title": state.selectedExpense,
                                "amount": -controllerValue, // Negate the amount
                                "balance": currentBalance - controllerValue,
                                "date": dateController.text.isEmpty
                                    ? date
                                    : dateController.text,
                                "time": time,
                              },
                            ),
                          );

                          final selectedExpense = state.allExpenses.firstWhere(
                            (expense) =>
                                expense['name'] == state.selectedExpense,
                          );

                          // Add expense event
                          widget.homeBloc.add(
                            AddExpenseEvent(
                              expense: {
                                "title": titleController.text.isEmpty
                                    ? state.selectedExpense
                                    : titleController.text,
                                "account": accountName,
                                "logo": selectedExpense['logo'],
                                "name": state.selectedExpense,
                                "amount": controllerValue,
                                "balance": controllerValue + state.expenseValue,
                                "date": dateController.text.isEmpty
                                    ? date
                                    : dateController.text,
                                "time": time,
                              },
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: successGreen,
                              content: Text(
                                "Expense: ${titleController.text.isEmpty ? state.selectedExpense : titleController.text} added",
                              ),
                            ),
                          );
                          // Trigger page load events
                          widget.homeBloc.add(OnPageLoadEvents());

                          // Clear controllers and unfocus fields
                          amountController.clear();
                          amountField.unfocus();
                          titleController.clear();
                          titleField.unfocus();
                          Navigator.pop(context);
                        },
                        child: const Text("Add"),
                      ),
                    ),
                    const SizedBox(width: 20),
                    SizedBox(
                      width: 110,
                      child: ElevatedButton(
                        onPressed: () {
                          amountController.clear();
                          amountField.unfocus();
                          titleController.clear();
                          titleField.unfocus();
                          Navigator.pop(context);
                        },
                        child: const Text("Close"),
                      ),
                    ),
                  ],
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
