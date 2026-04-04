import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_add_button.dart';
import '../../../custom_widgets/bottom_sheet.dart';
import '../../bloc/home_bloc.dart';
import 'home_page.dart';
import 'third_party_funds_page.dart';
import 'third_party_monthly_page.dart';

class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  AccountsPageState createState() => AccountsPageState();
}

class AccountsPageState extends State<AccountsPage> {
  String? selectedCategory;
  final HomeBloc homeBloc = HomeBloc();
  late TextEditingController amountController;
  late TextEditingController titleController;
  late TextEditingController nameController;
  late FocusNode amountField;
  late FocusNode titleField;
  late FocusNode nameField;
  late ValueNotifier<List<Map<String, dynamic>>> selectedKey;
  String selectedType = 'account'; // 'account', 'payable', or 'receivable'

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '';
    final parts = trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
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

    amountController = TextEditingController();
    titleController = TextEditingController();
    nameController = TextEditingController();
    amountField = FocusNode();
    titleField = FocusNode();
    nameField = FocusNode();
    selectedKey = ValueNotifier<List<Map<String, dynamic>>>([]);
  }

  @override
  void dispose() {
    amountController.dispose();
    titleController.dispose();
    nameController.dispose();
    amountField.dispose();
    titleField.dispose();
    nameField.dispose();
    selectedKey.dispose();
    super.dispose();
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add New'),
              contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              content: Container(
                width: double.maxFinite,
                constraints: const BoxConstraints(
                  maxHeight: 350,
                ), // Limit height
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Type selector - using a more compact layout
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment<String>(
                            value: 'account',
                            label: Text('Account'),
                          ),
                          ButtonSegment<String>(
                            value: 'payable',
                            label: Text('Payable'),
                          ),
                          ButtonSegment<String>(
                            value: 'receivable',
                            label: Text('Receivable'),
                          ),
                        ],
                        selected: {selectedType},
                        onSelectionChanged: (Set<String> selection) {
                          setState(() {
                            selectedType = selection.first;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // Form fields based on type
                      if (selectedType == 'account') ...[
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Account',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                          value: selectedCategory,
                          isExpanded: true,
                          items: homeBloc.state.allAccounts.map((account) {
                            return DropdownMenuItem<String>(
                              value: account['name'],
                              child: Text(account['name']),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedCategory = value;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: titleController,
                          focusNode: titleField,
                          decoration: const InputDecoration(
                            labelText: 'Title',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: nameController,
                          focusNode: nameField,
                          decoration: const InputDecoration(
                            labelText: 'Person Name',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: amountController,
                        focusNode: amountField,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    _addItem();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addItem() {
    DateTime currentDateTime = DateTime.now();
    String date = DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    String time = DateFormat('hh:mm a').format(currentDateTime);

    if (selectedType == 'account') {
      if (selectedCategory != null &&
          titleController.text.isNotEmpty &&
          amountController.text.isNotEmpty) {
        var selectedAccount = homeBloc.state.allAccounts.firstWhere(
          (account) => account['name'] == selectedCategory,
          orElse: () => {
            'name': 'Cash',
            'logo': 'assets/images/banks/cash.png',
          },
        );

        homeBloc.add(
          AddAccountEvent(
            account: {
              "name": selectedCategory,
              "logo": selectedAccount['logo'],
              "title": titleController.text,
              "amount": int.parse(amountController.text),
              "date": date,
              "time": time,
            },
          ),
        );

        titleController.clear();
        amountController.clear();
      }
    } else if (selectedType == 'payable') {
      if (nameController.text.isNotEmpty && amountController.text.isNotEmpty) {
        homeBloc.add(
          AddPayableEvent(
            payable: {
              "name": nameController.text,
              "amount": -int.parse(
                amountController.text,
              ), // Negative for payables
              "date": date,
              "time": time,
            },
          ),
        );

        nameController.clear();
        amountController.clear();
      }
    } else if (selectedType == 'receivable') {
      if (nameController.text.isNotEmpty && amountController.text.isNotEmpty) {
        homeBloc.add(
          AddReceivableEvent(
            receivable: {
              "name": nameController.text,
              "amount": int.parse(
                amountController.text,
              ), // Positive for receivables
              "date": date,
              "time": time,
            },
          ),
        );

        nameController.clear();
        amountController.clear();
      }
    }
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
          onAddPayable: (payable) {
            homeBloc.add(AddPayableEvent(payable: payable));
          },
          onAddReceivable: (receivable) {
            homeBloc.add(AddReceivableEvent(receivable: receivable));
          },
          onAddThirdPartyFund: (person, amount, title) {
            homeBloc.add(
              AddThirdPartyFundEvent(
                person: person,
                amount: amount,
                title: title,
              ),
            );
          },
        );
      },
    );
  }

  // Method for showing delete confirmation dialog in English
  void _showDeleteConfirmationDialog(
    BuildContext context,
    Map<String, dynamic> item,
    bool isPayable,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Delete'),
          content: Text('Are you sure you want to delete ${item['name']}?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (isPayable) {
                  homeBloc.add(RemovePayableEvent(payable: item));
                } else {
                  homeBloc.add(RemoveReceivableEvent(receivable: item));
                }
                Navigator.of(context).pop();
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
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
                                  physics:
                                      const NeverScrollableScrollPhysics(),
                                  shrinkWrap: true,
                                  itemCount: state.accountsReceivable.length,
                                  itemBuilder: (context, index) {
                                    final receivable =
                                        state.accountsReceivable[index];

                                    return Dismissible(
                                      key: Key(
                                        'receivable-${receivable["name"]}-${receivable["amount"]}',
                                      ),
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
                                                    Navigator.of(
                                                      context,
                                                    ).pop();
                                                  },
                                                  child: const Text(
                                                    'Cancel',
                                                  ),
                                                ),
                                                TextButton(
                                                  onPressed: () {
                                                    delete = true;
                                                    Navigator.of(
                                                      context,
                                                    ).pop();
                                                  },
                                                  child: const Text(
                                                    'Delete',
                                                  ),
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
                                      },
                                      child: Column(
                                        children: [
                                          Container(
                                            padding:
                                                const EdgeInsets.symmetric(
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
                                                    fontWeight:
                                                        FontWeight.w500,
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
                                                    child: Text(
                                                      "+",
                                                      style: TextStyle(
                                                        color: successGreen,
                                                        fontSize: 24,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                trailing: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      "Rs. ${receivable["amount"]}",
                                                      style: TextStyle(
                                                        fontFamily:
                                                            'Poppins',
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: successGreen,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ],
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
                                      "Rs. ${state.accountsReceivable.fold(0, (sum, item) => sum + (item["amount"] as int))}",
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
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      itemCount: state.accountsPayable.length,
                                      itemBuilder: (context, index) {
                                        final payable =
                                            state.accountsPayable[index];

                                        return Dismissible(
                                          key: Key(
                                            'payable-${payable["name"]}-${payable["amount"]}',
                                          ),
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
                                          direction:
                                              DismissDirection.endToStart,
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
                                                        Navigator.of(
                                                          context,
                                                        ).pop();
                                                      },
                                                      child: const Text(
                                                        'Cancel',
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed: () {
                                                        delete = true;
                                                        Navigator.of(
                                                          context,
                                                        ).pop();
                                                      },
                                                      child: const Text(
                                                        'Delete',
                                                      ),
                                                    ),
                                                  ],
                                                );
                                              },
                                            );
                                            return delete;
                                          },
                                          onDismissed: (direction) {
                                            homeBloc.add(
                                              RemovePayableEvent(
                                                payable: payable,
                                              ),
                                            );
                                          },
                                          child: Column(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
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
                                                        fontWeight:
                                                            FontWeight.w500,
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
                                                        child: Text(
                                                          "-",
                                                          style: TextStyle(
                                                            color: errorRed,
                                                            fontSize: 24,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    trailing: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Text(
                                                          "Rs. ${payable["amount"].abs()}",
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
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
                                                      ],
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
                                      "Rs. ${state.accountsPayable.fold(0, (sum, item) => sum + (item["amount"] as int)).abs()}",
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
                                    "Account Balance",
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

                              if (state.aggregatedThirdPartyPeople.isNotEmpty) ...[
                                const SizedBox(height: 24),
                                const Text(
                                  "Third Party Funds",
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
                                  itemCount: state.aggregatedThirdPartyPeople.length,
                                  itemBuilder: (context, index) {
                                    final person =
                                        state.aggregatedThirdPartyPeople[index];
                                    final name = person['name']?.toString() ?? '';
                                    final balance = person['balance'] ?? 0;

                                    return Dismissible(
                                      key: Key('third-party-$name'),
                                      background: Container(
                                        color: Colors.red,
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(right: 20),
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
                                              title: const Text('Confirm Delete'),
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
                                      "Third Party Total",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    trailing: Text(
                                      "Rs. ${state.aggregatedThirdPartyPeople.fold(0, (sum, p) => sum + ((p['balance'] is num) ? (p['balance'] as num).toInt() : int.tryParse(p['balance']?.toString() ?? '') ?? 0))}",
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
                                    "Total",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  trailing: Text(
                                    "Rs. ${state.balanceValue + state.aggregatedThirdPartyPeople.fold(0, (sum, p) => sum + ((p['balance'] is num) ? (p['balance'] as num).toInt() : int.tryParse(p['balance']?.toString() ?? '') ?? 0))}",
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
