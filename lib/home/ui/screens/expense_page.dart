import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../bloc/home_bloc.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  final HomeBloc homeBloc = HomeBloc();
  late TextEditingController amountController;
  late TextEditingController taxController;
  late FocusNode amountField;
  late FocusNode taxField;

  // Track expanded state with a composite key (year-month)
  String? expandedYearMonth;

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
    amountController = TextEditingController();
    taxController = TextEditingController();
    amountField = FocusNode();
    taxField = FocusNode();

    // Set current year-month as expanded by default
    int currentYear = DateTime.now().year;
    int currentMonth = DateTime.now().month;
    expandedYearMonth = "$currentYear-$currentMonth";
  }

  @override
  void dispose() {
    amountController.dispose();
    taxController.dispose();
    amountField.dispose();
    taxField.dispose();
    homeBloc.close();
    super.dispose();
  }

  int calculateTotalAmount(List<Map<String, dynamic>> list) {
    int balance = 0;

    for (int i = 0; i < list.length; i++) {
      final account = list[i];
      final int amount = account['amount'];

      if (amount != 0) {
        balance += amount;
      }
    }
    return balance;
  }

  List<Map<String, dynamic>> aggregateList(List<Map<String, dynamic>> list) {
    final Map<String, Map<String, dynamic>> aggregatedData = {};

    for (var item in list) {
      final String name = item['name']?.toString() ?? '';
      if (name.isEmpty) continue;
      final int amount = (item['amount'] is num)
          ? (item['amount'] as num).toInt()
          : int.tryParse(item['amount']?.toString() ?? '') ?? 0;

      if (aggregatedData.containsKey(name)) {
        aggregatedData[name]!['amount'] += amount;
      } else {
        aggregatedData[name] = {
          'name': name,
          'title': item['title']?.toString() ?? '',
          'amount': amount,
          'logo': item['logo']?.toString() ?? '',
        };
      }
    }

    final List<Map<String, dynamic>> aggregatedList = aggregatedData.values
        .toList();
    return aggregatedList;
  }

  Future<bool> _confirmDeleteExpense(Map<String, dynamic> expense) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Delete Expense'),
              content: Text(
                'Are you sure you want to delete "${expense['title']}"?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Future<void> _showEditExpenseDialog(
    HomeState state,
    Map<String, dynamic> expense,
  ) async {
    final titleController = TextEditingController(
      text: expense['title']?.toString() ?? '',
    );
    final amountController = TextEditingController(
      text: expense['amount']?.toString() ?? '',
    );
    final dateController = TextEditingController(
      text: expense['date']?.toString() ?? '',
    );

    String selectedCategory = expense['name']?.toString() ?? '';
    String selectedAccount = expense['account']?.toString() ?? 'Cash';
    final sortedExpenses = List<Map<String, dynamic>>.from(state.allExpenses)
      ..sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));
    final availableAccounts = state.allAccounts;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: primaryColor,
              title: const Text(
                'Modify Expense',
                style: TextStyle(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        hintText: 'Title',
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
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory.isEmpty
                          ? null
                          : selectedCategory,
                      decoration: const InputDecoration(
                        hintText: 'Expense Type',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: sortedExpenses.map((item) {
                        final name = item['name']?.toString() ?? '';
                        return DropdownMenuItem<String>(
                          value: name,
                          child: Text(name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          selectedCategory = value;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedAccount.isEmpty
                          ? null
                          : selectedAccount,
                      decoration: const InputDecoration(
                        hintText: 'Account',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: availableAccounts.map((item) {
                        final name = item['name']?.toString() ?? '';
                        return DropdownMenuItem<String>(
                          value: name,
                          child: Text(name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          selectedAccount = value;
                        });
                      },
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
              ),
              actions: [
                SizedBox(
                  width: 110,
                  child: ElevatedButton(
                    onPressed: () {
                      final int amount =
                          int.tryParse(amountController.text.trim()) ?? 0;
                      final String title = titleController.text.trim();
                      final String date = dateController.text.trim();
                      if (amount <= 0 ||
                          selectedCategory.isEmpty ||
                          selectedAccount.isEmpty ||
                          date.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.red,
                            content: Text('Fill all required fields'),
                          ),
                        );
                        return;
                      }

                      final selectedExpense = state.allExpenses.firstWhere(
                        (item) => item['name'] == selectedCategory,
                        orElse: () => {},
                      );
                      final updatedTotal =
                          calculateTotalAmount(state.myExpenses) -
                          ((expense['amount'] is num)
                              ? (expense['amount'] as num).toInt()
                              : int.tryParse(
                                      expense['amount']?.toString() ?? '',
                                    ) ??
                                    0) +
                          amount;

                      homeBloc.add(
                        UpdateExpenseEvent(
                          originalExpense: expense,
                          updatedExpense: {
                            'title': title.isEmpty ? selectedCategory : title,
                            'account': selectedAccount,
                            'logo':
                                selectedExpense['logo'] ??
                                expense['logo'] ??
                                '',
                            'name': selectedCategory,
                            'amount': amount,
                            'balance': updatedTotal,
                            'date': date,
                            'time': expense['time'],
                          },
                        ),
                      );
                      Navigator.pop(context);
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(content: Text('Expense updated')),
                      );
                    },
                    child: const Text('Save'),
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Expenses".toUpperCase(),
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: BlocBuilder<HomeBloc, HomeState>(
          bloc: homeBloc,
          builder: (context, state) {
            final dateFormat = DateFormat('dd-MMMM-yyyy');

            // Group expenses by year and month
            Map<int, Map<int, List<Map<String, dynamic>>>>
            expensesByYearAndMonth = {};

            // Process all expenses and organize them by year and month
            for (var expense in state.myExpenses) {
              try {
                final dateValue = expense['date']?.toString();
                if (dateValue == null || dateValue.isEmpty) {
                  continue;
                }
                DateTime date = dateFormat.parse(dateValue);
                int year = date.year;
                int month = date.month;

                // Initialize year map if not exists
                if (!expensesByYearAndMonth.containsKey(year)) {
                  expensesByYearAndMonth[year] = {};
                }

                // Initialize month list if not exists
                if (!expensesByYearAndMonth[year]!.containsKey(month)) {
                  expensesByYearAndMonth[year]![month] = [];
                }

                // Add expense to the appropriate year and month
                expensesByYearAndMonth[year]![month]!.add(expense);
              } catch (e) {
                debugPrint("Error parsing date: ${expense['date']} - $e");
              }
            }

            // Get years in descending order
            List<int> availableYears = expensesByYearAndMonth.keys.toList()
              ..sort((a, b) => b.compareTo(a));

            if (state.myExpenses.isEmpty) {
              return const Center(child: Text("No expenses available."));
            }

            return Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Column(
                    children: [
                      // Year sections
                      ...availableYears.map((year) {
                        // Get all months for this year that have data
                        List<int> monthsWithData =
                            expensesByYearAndMonth[year]!.keys.toList()..sort(
                              (a, b) => b.compareTo(a),
                            ); // Sort months in descending order

                        // Calculate year total
                        return Column(
                          children: [
                            // Year header
                            Container(
                              margin: const EdgeInsets.symmetric(vertical: 10),
                              child: BoxShadowWidget(
                                boxShadowChild: Container(
                                  width: screenSize.width,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Center(
                                    child: Text(
                                      year.toString(),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Month sections for this year
                            ...monthsWithData.map((month) {
                              List<Map<String, dynamic>> monthExpenses =
                                  expensesByYearAndMonth[year]![month]!;

                              int monthTotalExpense = calculateTotalAmount(
                                monthExpenses,
                              );
                              List<Map<String, dynamic>> aggregatedExpenses =
                                  aggregateList(monthExpenses);

                              String yearMonthKey = "$year-$month";

                              return Column(
                                children: [
                                  // Month header
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        expandedYearMonth =
                                            expandedYearMonth == yearMonthKey
                                            ? null
                                            : yearMonthKey;
                                      });
                                    },
                                    child: ExpenseDataDisplay(
                                      month: state.monthNames[month - 1],
                                      expenseValue: monthTotalExpense,
                                    ),
                                  ),
                                  // Expense categories for this month (when expanded)
                                  if (expandedYearMonth == yearMonthKey)
                                    ListView.builder(
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      itemCount: aggregatedExpenses.length,
                                      itemBuilder: (context, index) {
                                        var item = aggregatedExpenses[index];

                                        // Calculate percentage of total month expenses
                                        double percentage =
                                            monthTotalExpense != 0
                                            ? (item["amount"] /
                                                  monthTotalExpense *
                                                  100)
                                            : 0;
                                        String subtitleText =
                                            "${percentage.toStringAsFixed(1)}%";

                                        // Filter expenses for this category and month
                                        List<Map<String, dynamic>>
                                        categoryExpenses = monthExpenses
                                            .where(
                                              (expense) =>
                                                  expense['name'] ==
                                                  item["name"],
                                            )
                                            .toList();

                                        return GestureDetector(
                                          onTap: () {
                                            homeBloc.add(
                                              OnChangeExpenseType(
                                                expenseType: item["name"],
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
                                                      item["name"],
                                                      style: const TextStyle(
                                                        fontFamily: 'Poppins',
                                                        color: Colors.black,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                    subtitle: Text(
                                                      subtitleText,
                                                    ),
                                                    leading: Container(
                                                      height: 55,
                                                      width: 55,
                                                      padding:
                                                          const EdgeInsets.all(
                                                            10,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        gradient: LinearGradient(
                                                          colors:
                                                              state
                                                                  .gradientColorsList[index %
                                                                  state
                                                                      .gradientColorsList
                                                                      .length],
                                                          begin: Alignment
                                                              .topCenter,
                                                          end: Alignment
                                                              .bottomCenter,
                                                          stops: const [
                                                            0.3,
                                                            1.0,
                                                          ],
                                                        ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              50,
                                                            ),
                                                      ),
                                                      child: Image.asset(
                                                        item["logo"],
                                                        fit: BoxFit.fill,
                                                      ),
                                                    ),
                                                    trailing: Text(
                                                      "Rs. ${item["amount"]}",
                                                      style: TextStyle(
                                                        fontFamily: 'Poppins',
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: errorRed,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              // Individual expenses for this category (when expanded)
                                              if (state.expenseType ==
                                                  item["name"])
                                                ListView.builder(
                                                  physics:
                                                      const NeverScrollableScrollPhysics(),
                                                  shrinkWrap: true,
                                                  itemCount:
                                                      categoryExpenses.length,
                                                  itemBuilder: (context, index) {
                                                    final expense =
                                                        categoryExpenses[index];

                                                    return Dismissible(
                                                      direction:
                                                          DismissDirection
                                                              .horizontal,
                                                      confirmDismiss: (direction) async {
                                                        if (direction ==
                                                            DismissDirection
                                                                .startToEnd) {
                                                          return _confirmDeleteExpense(
                                                            expense,
                                                          );
                                                        }
                                                        await _showEditExpenseDialog(
                                                          state,
                                                          expense,
                                                        );
                                                        return false;
                                                      },
                                                      background: Container(
                                                        color: errorRed,
                                                        alignment: Alignment
                                                            .centerLeft,
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 20,
                                                            ),
                                                        child: const Icon(
                                                          Icons.delete,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                      secondaryBackground:
                                                          Container(
                                                            color: primaryColor,
                                                            alignment: Alignment
                                                                .centerRight,
                                                            padding:
                                                                const EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      20,
                                                                ),
                                                            child: const Icon(
                                                              Icons.edit,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          ),
                                                      onDismissed: (direction) {
                                                        homeBloc.add(
                                                          RemoveExpenseEvent(
                                                            expense: expense,
                                                          ),
                                                        );
                                                        homeBloc.add(
                                                          OnPageLoadEvents(),
                                                        );
                                                      },
                                                      key: Key(
                                                        expense.toString(),
                                                      ),
                                                      child: Container(
                                                        margin:
                                                            const EdgeInsets.symmetric(
                                                              vertical: 10,
                                                            ),
                                                        padding:
                                                            const EdgeInsets.only(
                                                              left: 20,
                                                            ),
                                                        child: BoxShadowWidget(
                                                          boxShadowChild: ListTile(
                                                            title: Text(
                                                              "${expense['title']}",
                                                              style: const TextStyle(
                                                                fontFamily:
                                                                    'Poppins',
                                                                color: Colors
                                                                    .black,
                                                                fontSize: 15,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                            subtitle: Text(
                                                              "${expense['date']}",
                                                              style:
                                                                  const TextStyle(
                                                                    fontSize:
                                                                        12,
                                                                  ),
                                                            ),
                                                            trailing: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                Text(
                                                                  "Rs. ${expense["amount"]}",
                                                                  style: TextStyle(
                                                                    fontFamily:
                                                                        'Poppins',
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                    color:
                                                                        errorRed,
                                                                    fontSize:
                                                                        14,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              );
                            }),
                          ],
                        );
                      }),

                      // Total expenses summary
                      Container(
                        margin: const EdgeInsets.only(bottom: 20, top: 20),
                        child: BoxShadowWidget(
                          boxShadowChild: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 15,
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      "Total Expenses",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.black,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      "Rs. ${calculateTotalAmount(state.myExpenses)}",
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.black,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],
            );
          },
        ),
      ),
    );
  }
}
