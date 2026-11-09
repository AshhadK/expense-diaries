import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../bloc/home_bloc.dart';

class StatementSummaryPage extends StatefulWidget {
  const StatementSummaryPage({super.key});

  @override
  State<StatementSummaryPage> createState() => _StatementSummaryPageState();
}

class _StatementSummaryPageState extends State<StatementSummaryPage> {
  final HomeBloc homeBloc = HomeBloc();
  late TextEditingController startDateController;
  late TextEditingController endDateController;
  final DateFormat dateFormat = DateFormat('dd-MMMM-yyyy');
  final List<String> type = ['All Transactions', 'Credits Only', 'Debits Only'];

  // Available years for filtering
  late final List<int> availableYears;
  // Available months for filtering
  final List<String> months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  int selectedYear = DateTime.now().year;
  String selectedMonth = DateFormat('MMMM').format(DateTime.now());
  bool _didRequestInitialStatementFilter = false;

  @override
  void initState() {
    super.initState();
    startDateController = TextEditingController();
    endDateController = TextEditingController();

    final now = DateTime.now();
    availableYears = List.generate(11, (i) => now.year - 10 + i);

    final currentDateTime = DateTime.now();
    DateTime firstDayOfMonth = DateTime(
      currentDateTime.year,
      currentDateTime.month,
      1,
    );
    DateTime lastDayOfMonth = DateTime(
      currentDateTime.year,
      currentDateTime.month + 1,
      0,
    );

    String formattedStartDate = dateFormat.format(firstDayOfMonth);
    String formattedEndDate = dateFormat.format(lastDayOfMonth);

    startDateController.text = formattedStartDate;
    endDateController.text = formattedEndDate;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      homeBloc.add(OnPageLoadEvents());
    });
  }

  @override
  void dispose() {
    homeBloc.close();
    startDateController.dispose();
    endDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "STATEMENT",
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: BlocBuilder<HomeBloc, HomeState>(
        bloc: homeBloc,
        builder: (context, state) {
          if (!_didRequestInitialStatementFilter &&
              state.statementList.isNotEmpty) {
            _didRequestInitialStatementFilter = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              homeBloc.add(OnLoadStatementData());
            });
          }
          return RefreshIndicator(
            onRefresh: () async {
              homeBloc.add(OnPageLoadEvents());
              return Future.delayed(const Duration(milliseconds: 500));
            },
            child: Stack(
              children: [
                SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            BoxShadowBalanceWidget(
                              balanceType: 'Opening',
                              value: state.balanceValue + state.expenseValue,
                            ),
                            BoxShadowBalanceWidget(
                              balanceType: 'Closing',
                              value: state.balanceValue,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: primaryColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _getYearFromState(state),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Filter by:",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                            DropdownButton<String>(
                              value:
                                  state.filterSelectedOption.isNotEmpty &&
                                      [
                                        "daily",
                                        "weekly",
                                        "monthly",
                                        "yearly",
                                        "custom",
                                      ].contains(state.filterSelectedOption)
                                  ? state.filterSelectedOption
                                  : "monthly",
                              onChanged: (String? newValue) {
                                if (newValue == null) return;
                                homeBloc.add(
                                  OnChangeFilterOption(filterOption: newValue),
                                );

                                // Show month or year picker if those options are selected
                                if (newValue == "monthly") {
                                  _showMonthPicker(context);
                                } else if (newValue == "yearly") {
                                  _showYearPicker(context);
                                }
                              },
                              items: const [
                                DropdownMenuItem(
                                  value: "daily",
                                  child: Text("Today"),
                                ),
                                DropdownMenuItem(
                                  value: "weekly",
                                  child: Text("This Week"),
                                ),
                                DropdownMenuItem(
                                  value: "monthly",
                                  child: Text("Month"),
                                ),
                                DropdownMenuItem(
                                  value: "yearly",
                                  child: Text("Year"),
                                ),
                                DropdownMenuItem(
                                  value: "custom",
                                  child: Text("Custom Range"),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (state.filterSelectedOption == "monthly")
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Selected Month: $selectedMonth $selectedYear",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.calendar_month),
                                  onPressed: () => _showMonthPicker(context),
                                ),
                              ],
                            ),
                          ),
                        if (state.filterSelectedOption == "yearly")
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Selected Year: $selectedYear",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.calendar_today),
                                  onPressed: () => _showYearPicker(context),
                                ),
                              ],
                            ),
                          ),
                        if (state.filterSelectedOption == 'custom')
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                DateSelecterWidget(
                                  hintText: state.startDate.isEmpty
                                      ? 'dd mm yyyy'
                                      : state.startDate,
                                  controller: startDateController,
                                  onPressed: () async {
                                    // Allow selection of any date from 2010 to 2030
                                    DateTime? picked = await showDatePicker(
                                      context: context,
                                      initialDate: state.startDate.isNotEmpty
                                          ? dateFormat.parse(state.startDate)
                                          : DateTime.now(),
                                      firstDate: DateTime(2010),
                                      lastDate: DateTime(2030),
                                    );

                                    if (picked != null) {
                                      final formatted = dateFormat.format(
                                        picked,
                                      );
                                      startDateController.text = formatted;

                                      // Make sure we're in custom filter mode
                                      if (state.filterSelectedOption !=
                                          'custom') {
                                        homeBloc.add(
                                          OnChangedFilterSelectedOption(
                                            filterOption: 'custom',
                                          ),
                                        );
                                      }

                                      // Update the start date
                                      homeBloc.add(
                                        OnChangedFilterStartDate(
                                          startDate: formatted,
                                        ),
                                      );
                                    }
                                  },
                                  inputTitle: 'From',
                                ),
                                DateSelecterWidget(
                                  hintText: state.endDate.isEmpty
                                      ? 'dd mm yyyy'
                                      : state.endDate,
                                  controller: endDateController,
                                  onPressed: () async {
                                    if (state.startDate.isEmpty) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          backgroundColor: errorRed,
                                          content: const Text(
                                            "Enter start Date First",
                                          ),
                                        ),
                                      );
                                      return;
                                    }

                                    // Allow selection of any date after the start date up to 2030
                                    final DateTime startDate = dateFormat.parse(
                                      state.startDate,
                                    );
                                    DateTime? picked = await showDatePicker(
                                      context: context,
                                      initialDate: state.endDate.isNotEmpty
                                          ? dateFormat.parse(state.endDate)
                                          : DateTime.now(),
                                      firstDate: startDate,
                                      lastDate: DateTime(2030),
                                    );

                                    if (picked != null) {
                                      final formatted = dateFormat.format(
                                        picked,
                                      );
                                      endDateController.text = formatted;

                                      // Make sure we're in custom filter mode
                                      if (state.filterSelectedOption !=
                                          'custom') {
                                        homeBloc.add(
                                          OnChangedFilterSelectedOption(
                                            filterOption: 'custom',
                                          ),
                                        );
                                      }

                                      // Update the end date which will trigger the filtering
                                      homeBloc.add(
                                        OnChangedFilterEndDate(
                                          endDate: formatted,
                                        ),
                                      );
                                    }
                                  },
                                  inputTitle: 'To',
                                ),
                              ],
                            ),
                          ),
                        // Transaction type filter
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                state.type.isEmpty
                                    ? 'Filter Transactions'
                                    : state.type,
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (BuildContext context) {
                                    return AlertDialog(
                                      title: const Text('Select Type'),
                                      content: SizedBox(
                                        width: double.maxFinite,
                                        child: ListView.builder(
                                          shrinkWrap: true,
                                          itemCount: type.length,
                                          itemBuilder: (context, index) {
                                            return ListTile(
                                              title: Text(type[index]),
                                              onTap: () {
                                                // Use the fixed event
                                                homeBloc.add(
                                                  OnChangedFilterTypeFixed(
                                                    type: type[index],
                                                  ),
                                                );
                                                Navigator.pop(context);
                                              },
                                            );
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                              icon: const Icon(Icons.filter_alt_outlined),
                            ),
                          ],
                        ),
                        _buildTransactionList(state),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
                if (state.isLoading)
                  Container(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Show month picker dialog
  void _showMonthPicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Select Month'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Year selector
                DropdownButton<int>(
                  value: selectedYear,
                  onChanged: (int? value) {
                    if (value != null) {
                      setState(() {
                        selectedYear = value;
                      });
                    }
                  },
                  items: availableYears.map<DropdownMenuItem<int>>((int year) {
                    return DropdownMenuItem<int>(
                      value: year,
                      child: Text('$year'),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                // Month grid
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: months.map((month) {
                    bool isSelected = month == selectedMonth;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          selectedMonth = month;
                        });

                        // Apply the filter for the selected month and year
                        _applyMonthFilter(month, selectedYear);
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected ? primaryColor : Colors.grey[200],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          month.substring(0, 3),
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Show year picker dialog
  void _showYearPicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Select Year'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: availableYears.map((year) {
                bool isSelected = year == selectedYear;
                return ListTile(
                  title: Text('$year'),
                  tileColor: isSelected ? Colors.grey[200] : null,
                  onTap: () {
                    setState(() {
                      selectedYear = year;
                    });

                    // Apply the filter for the selected year
                    _applyYearFilter(year);
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  // Apply month filter
  void _applyMonthFilter(String month, int year) {
    // Get the month number (1-12) from the month name
    int monthNumber = months.indexOf(month) + 1;

    // Calculate first and last day of the selected month
    DateTime firstDay = DateTime(year, monthNumber, 1);
    DateTime lastDay = DateTime(year, monthNumber + 1, 0);

    // Format dates
    String formattedStartDate = dateFormat.format(firstDay);
    String formattedEndDate = dateFormat.format(lastDay);

    // Update controllers
    startDateController.text = formattedStartDate;
    endDateController.text = formattedEndDate;

    // Apply filter
    homeBloc.add(OnChangedFilterStartDate(startDate: formattedStartDate));
    homeBloc.add(OnChangedFilterEndDate(endDate: formattedEndDate));
  }

  // Apply year filter
  void _applyYearFilter(int year) {
    // Calculate first and last day of the selected year
    DateTime firstDay = DateTime(year, 1, 1);
    DateTime lastDay = DateTime(year, 12, 31);

    // Format dates
    String formattedStartDate = dateFormat.format(firstDay);
    String formattedEndDate = dateFormat.format(lastDay);

    // Update controllers
    startDateController.text = formattedStartDate;
    endDateController.text = formattedEndDate;

    // Apply filter
    homeBloc.add(OnChangedFilterStartDate(startDate: formattedStartDate));
    homeBloc.add(OnChangedFilterEndDate(endDate: formattedEndDate));
  }

  String _getYearFromState(HomeState state) {
    if (state.filteredStatementList.isNotEmpty) {
      try {
        final first = state.filteredStatementList.first;
        final dateStr = first['date'];
        final date = dateFormat.parse(dateStr);
        return date.year.toString();
      } catch (e) {
        return DateTime.now().year.toString();
      }
    }
    return DateTime.now().year.toString();
  }

  Widget _buildTransactionList(HomeState state) {
    if (state.filteredStatementList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                "No transactions found for this period",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey[700]),
              ),
            ],
          ),
        ),
      );
    }

    // Safely calculate pagination values to avoid range errors
    final totalItems = state.filteredStatementList.length;
    final totalPages = (totalItems / state.itemsPerPage).ceil();

    // Ensure currentPage is within valid range
    final safeCurrentPage = state.currentPage.clamp(
      0,
      totalPages > 0 ? totalPages - 1 : 0,
    );

    // Calculate start and end indices safely
    final startIndex = safeCurrentPage * state.itemsPerPage;
    final endIndex = (startIndex + state.itemsPerPage).clamp(0, totalItems);

    // Safely get the current items
    final List<Map<String, dynamic>> currentItems = totalItems > 0
        ? state.filteredStatementList.sublist(startIndex, endIndex)
        : [];

    String currentDate = '';

    return Column(
      children: [
        ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: currentItems.length,
          itemBuilder: (context, index) {
            final transaction = currentItems[index];
            bool showDate = transaction['date'] != currentDate;
            currentDate = transaction['date'];

            // Determine if it's an expense or income
            bool isExpense =
                (transaction['type'] == 'expense' ||
                (transaction['amount'] < 0 &&
                    transaction['type'] == 'account'));
            int amount = transaction['amount'].abs();
            String amountText = isExpense ? "- Rs. $amount" : "+ Rs. $amount";
            Color amountColor = isExpense ? errorRed : successGreen;

            return Column(
              children: [
                if (showDate)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10, top: 10),
                    child: BoxShadowWidget(
                      color: primaryColor,
                      boxShadowChild: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.calendar_today, size: 20, color: white),
                            const SizedBox(width: 10),
                            Text(
                              transaction['date'],
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Card(
                  elevation: 2,
                  color: white,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Transaction details row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Arrow icon
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isExpense
                                    ? Colors.red[50]
                                    : Colors.green[50],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                isExpense
                                    ? Icons.arrow_upward
                                    : Icons.arrow_downward,
                                color: isExpense ? errorRed : successGreen,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Title and subtitle
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    transaction['name'] ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    transaction['name'] != transaction['title']
                                        ? transaction['title'] ?? 'Recovered'
                                        : transaction['name'],
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Amount
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  amountText,
                                  style: TextStyle(
                                    color: amountColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      transaction['type'] == 'expense'
                                          ? "Expense:"
                                          : "Balance:",
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      "${transaction['balance'] ?? 0}.00",
                                      style: TextStyle(
                                        color: Colors.grey[800],
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        if (totalPages > 1)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: safeCurrentPage > 0
                      ? () => homeBloc.add(OnPreviousPage())
                      : null,
                ),
                Text("Page ${safeCurrentPage + 1} of $totalPages"),
                IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: (safeCurrentPage + 1) < totalPages
                      ? () => homeBloc.add(OnNextPage())
                      : null,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
