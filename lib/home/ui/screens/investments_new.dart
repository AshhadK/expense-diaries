import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_add_button.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../../custom_widgets/home_icons.dart';
import '../../bloc/home_bloc.dart';

class InvestmentsPage extends StatefulWidget {
  const InvestmentsPage({super.key});

  @override
  State<InvestmentsPage> createState() => _InvestmentsPageState();
}

class _InvestmentsPageState extends State<InvestmentsPage>
    with SingleTickerProviderStateMixin {
  final HomeBloc homeBloc = HomeBloc();
  late TextEditingController amountController;
  late TextEditingController taxController;
  late FocusNode amountField;
  late FocusNode taxField;

  int? expandedYearIndex;
  int? expandedMonthIndex;
  String?
  expandedYearMonth; // To track which year-month combination is expanded
  static const List<String> _investmentTabs = ['Al Meezan', 'Pak Qatar'];
  static const Map<String, String> _investmentLogos = {
    'Al Meezan': 'assets/images/banks/almeezan.png',
    'Pak Qatar': 'assets/images/banks/pakqatar.png',
  };
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
    amountController = TextEditingController();
    taxController = TextEditingController();
    amountField = FocusNode();
    taxField = FocusNode();
    _tabController = TabController(length: _investmentTabs.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        if (_tabController.indexIsChanging) {
          expandedYearIndex = null;
          expandedMonthIndex = null;
          expandedYearMonth = null;
        }
      });
    });
  }

  @override
  void dispose() {
    amountController.dispose();
    taxController.dispose();
    amountField.dispose();
    taxField.dispose();
    _tabController.dispose();
    super.dispose();
  }

  int calculateTotalAmount(List<Map<String, dynamic>> list) {
    int balance = 0;

    for (int i = 0; i < list.length; i++) {
      final account = list[i];
      final raw = account['amount'];
      final int amount = raw is int
          ? raw
          : raw is num
          ? raw.toInt()
          : int.tryParse(raw?.toString() ?? '') ?? 0;

      if (amount != 0) {
        balance += amount;
      }
    }
    return balance;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Investments".toUpperCase(),
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: primaryColor,
          tabs: _investmentTabs.map((name) => Tab(text: name)).toList(),
        ),
      ),
      body: SingleChildScrollView(
        child: BlocBuilder<HomeBloc, HomeState>(
          bloc: homeBloc,
          builder: (context, state) {
            final selectedName = _investmentTabs[_tabController.index];
            final selectedLogo = state.aggregatedInvestmentList
                .firstWhere(
                  (a) => (a['name']?.toString() ?? '') == selectedName,
                  orElse: () => {},
                )['logo']
                ?.toString() ??
                (_investmentLogos[selectedName] ?? '');
            final investments = state.investmentAccountList
                .where(
                  (tx) => (tx['name']?.toString() ?? '') == selectedName,
                )
                .toList();

            final dateFormat = DateFormat('dd-MMMM-yyyy');

            // Calculating total profit and investment outside ListView for global access
            List<Map<String, dynamic>> totalProfitList = investments
                .where((item) => item['title'] == 'Profit')
                .toList();

            int totalInvestment = calculateTotalAmount(
              investments,
            );
            int totalProfitAmount = calculateTotalAmount(totalProfitList);

            // Group investments by year and month
            Map<int, Map<int, List<Map<String, dynamic>>>>
            investmentsByYearAndMonth = {};

            // Organize data by year and month
            for (var investment in investments) {
              try {
                final dateValue = investment['date']?.toString();
                if (dateValue == null || dateValue.isEmpty) continue;
                DateTime date = dateFormat.parse(dateValue);
                int year = date.year;
                int month = date.month;

                // Initialize year map if not exists
                if (!investmentsByYearAndMonth.containsKey(year)) {
                  investmentsByYearAndMonth[year] = {};
                }

                // Initialize month list if not exists
                if (!investmentsByYearAndMonth[year]!.containsKey(month)) {
                  investmentsByYearAndMonth[year]![month] = [];
                }

                // Add investment to the appropriate year and month
                investmentsByYearAndMonth[year]![month]!.add(investment);
              } catch (e) {
                debugPrint("Error parsing date: ${investment['date']} - $e");
              }
            }

            // Sort years in descending order (newest first)
            List<int> sortedYears = investmentsByYearAndMonth.keys.toList()
              ..sort((a, b) => b.compareTo(a));

            return Column(
              children: [
                const SizedBox(height: 20),
                selectedLogo.isNotEmpty
                    ? Column(
                        children: [
                          SizedBox(
                            width: 100,
                            height: 100,
                            child: Image.asset(
                              selectedLogo,
                              errorBuilder: (context, error, stackTrace) {
                                return const Center(
                                  child: Icon(
                                    Icons.help_outline,
                                    color: Colors.black54,
                                    size: 48,
                                  ),
                                );
                              },
                            ),
                          ),
                          BlueBoxShadowWithText(
                            text: "$selectedName Investments",
                          ),
                        ],
                      )
                    : Container(),
                state.balanceValue != 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: GestureDetector(
                          onTap: () {
                            if (state.aggregatedAccountsList.isNotEmpty) {
                              homeBloc.add(
                                OnChangedTransferFirstAccount(
                                  firstAccount: state.aggregatedAccountsList[0]['logo'],
                                ),
                              );
                            }
                            if (selectedLogo.isNotEmpty) {
                              homeBloc.add(
                                OnChangedTransferSecondAccount(
                                  secondAccount: selectedLogo,
                                ),
                              );
                            } else if (state.aggregatedInvestmentList.isNotEmpty) {
                              homeBloc.add(
                                OnChangedTransferSecondAccount(
                                  secondAccount:
                                      state.aggregatedInvestmentList[0]['logo'],
                                ),
                              );
                            }
                            showAlertDialog(
                              context,
                              homeBloc,
                              "investment_transfer",
                            );
                          },
                          child: const CustomAddButton(
                            btnText: 'Add Investment',
                          ),
                        ),
                      )
                    : Container(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        child: BoxShadowWidget(
                          boxShadowChild: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  "Total Investments",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  "Rs. ${totalInvestment - totalProfitAmount}",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Year sections
                      ...sortedYears.map((year) {
                        // Get all months for this year that have data
                        List<int> monthsWithData =
                            investmentsByYearAndMonth[year]!.keys.toList()
                              ..sort(); // Sort months in ascending order

                        // Calculate year totals
                        int yearTotalInvestment = 0;
                        int yearTotalProfit = 0;

                        investmentsByYearAndMonth[year]!.forEach((
                          month,
                          investments,
                        ) {
                          List<Map<String, dynamic>> profits = investments
                              .where((item) => item['title'] == 'Profit')
                              .toList();

                          yearTotalProfit += calculateTotalAmount(profits);
                          yearTotalInvestment += calculateTotalAmount(
                            investments,
                          );
                        });

                        return Column(
                          children: [
                            // Year header
                            Container(
                              margin: const EdgeInsets.symmetric(vertical: 10),
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    expandedYearIndex =
                                        expandedYearIndex == year ? null : year;
                                    expandedMonthIndex =
                                        null; // Reset month expansion when toggling year
                                    expandedYearMonth = null;
                                  });
                                },
                                child: BoxShadowWidget(
                                  color: primaryColor,
                                  boxShadowChild: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "$year",
                                          style: const TextStyle(
                                            fontSize: 18,
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Icon(
                                          expandedYearIndex == year
                                              ? Icons.keyboard_arrow_up
                                              : Icons.keyboard_arrow_down,
                                          color: Colors.white,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Year summary (always visible)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: BoxShadowWidget(
                                boxShadowChild: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 5,
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "$year Investment",
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: Colors.black,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            "Rs. ${yearTotalInvestment - yearTotalProfit}",
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: Colors.black,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "$year Profit",
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: primaryColor,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            "Rs. $yearTotalProfit",
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: primaryColor,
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
                            // Month sections (only visible when year is expanded)
                            if (expandedYearIndex == year)
                              ...monthsWithData.map((month) {
                                List<Map<String, dynamic>> monthData =
                                    investmentsByYearAndMonth[year]![month]!;

                                List<Map<String, dynamic>> profit = monthData
                                    .where((item) => item['title'] == 'Profit')
                                    .toList();

                                int profitAmount = calculateTotalAmount(profit);
                                int investmentAmount = calculateTotalAmount(
                                  monthData,
                                );

                                String yearMonthKey = "$year-$month";

                                return Column(
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          expandedYearMonth =
                                              expandedYearMonth == yearMonthKey
                                              ? null
                                              : yearMonthKey;
                                        });
                                      },
                                      child: InvestmentDataDisplay(
                                        month:
                                            "${state.monthNames[month - 1]} $year",
                                        investment:
                                            investmentAmount - profitAmount,
                                        profit: profitAmount,
                                      ),
                                    ),
                                    if (expandedYearMonth == yearMonthKey)
                                      ListView.builder(
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        shrinkWrap: true,
                                        itemCount: monthData.length,
                                        itemBuilder: (context, index) {
                                          var item = monthData[index];
                                          return Dismissible(
                                            direction:
                                                DismissDirection.startToEnd,
                                            background: Container(
                                              color: errorRed,
                                              alignment: Alignment.centerLeft,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 20,
                                                  ),
                                              child: const Icon(
                                                Icons.delete,
                                                color: Colors.white,
                                              ),
                                            ),
                                            onDismissed: (direction) {
                                              homeBloc.add(
                                                DeleteInvestmentAccount(item),
                                              );
                                              homeBloc.add(OnPageLoadEvents());
                                            },
                                            key: Key(item.toString()),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 5,
                                                  ),
                                              child: BoxShadowWidget(
                                                boxShadowChild: ListTile(
                                                  title: Text(
                                                    item['title'],
                                                    style: const TextStyle(
                                                      fontFamily: 'Poppins',
                                                      color: Colors.black,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                  trailing: Text(
                                                    "Rs. ${item['amount']}",
                                                    style: TextStyle(
                                                      fontFamily: 'Poppins',
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: item['amount'] > 0
                                                          ? successGreen
                                                          : errorRed,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                  subtitle: Text(
                                                    "${item['date']}",
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                );
                              }).toList(),
                          ],
                        );
                      }).toList(),

                      // Total summary section
                      Container(
                        margin: const EdgeInsets.only(bottom: 20, top: 20),
                        child: BoxShadowWidget(
                          boxShadowChild: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 5,
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Total Profit",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: primaryColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      "Rs. $totalProfitAmount",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: primaryColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      "Total Balance",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.black,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      "Rs. $totalInvestment",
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: () {
                      if (state.aggregatedInvestmentList.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: errorRed,
                            content: const Text("Add investment first"),
                          ),
                        );
                        return;
                      }
                      homeBloc.add(
                        OnChangedTransferFirstAccount(
                          firstAccount: selectedLogo.isNotEmpty
                              ? selectedLogo
                              : state.aggregatedInvestmentList[0]['logo'],
                        ),
                      );
                      if (state.aggregatedAccountsList.isNotEmpty) {
                        homeBloc.add(
                          OnChangedTransferSecondAccount(
                            secondAccount: state.aggregatedAccountsList[0]['logo'],
                          ),
                        );
                      }
                      showAlertDialog(
                        context,
                        homeBloc,
                        "withdraw_investments",
                      );
                    },
                    child: const CustomAddButton(btnText: 'Withdraw'),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: () {
                      showAlertDialog(context, homeBloc, "investments");
                    },
                    child: const CustomAddButton(btnText: 'Add Profit'),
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
