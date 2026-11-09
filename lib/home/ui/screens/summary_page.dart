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
  final bool generateStatement = false;
  final DateFormat dateFormat = DateFormat('dd-MMMM-yyyy');
  final List<String> type = ['All Transactions', 'Credits Only', 'Debits Only'];

  // Get the current date
  DateTime now = DateTime.now();

  @override
  void initState() {
    homeBloc.add(OnPageLoadEvents());

    startDateController = TextEditingController();
    endDateController = TextEditingController();

    super.initState();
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
      // floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      // floatingActionButton: TransactionsDownloadButton(
      //   homeBloc: homeBloc,
      // ),
      body: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              BlocBuilder<HomeBloc, HomeState>(
                bloc: homeBloc,
                builder: (context, state) {
                  return Row(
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
                  );
                },
              ),
              const SizedBox(height: 10),
              FilterOptionsWidget(homeBloc: homeBloc, page: 'summary'),
              BlocBuilder<HomeBloc, HomeState>(
                bloc: homeBloc,
                builder: (context, state) {
                  return (state.filterSelectedOption == 'custom')
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 20.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              DateSelecterWidget(
                                hintText: state.startDate.isEmpty
                                    ? 'dd mm yyy'
                                    : state.startDate,
                                controller: startDateController,
                                onPressed: () async {
                                  DateTime? picked = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.now(),
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime.now(),
                                  );
                                  if (picked != null) {
                                    final DateFormat dateFormat = DateFormat(
                                      'dd-MMMM-yyyy',
                                    );
                                    final String formattedDate = dateFormat
                                        .format(picked);
                                    homeBloc.add(
                                      OnChangedFilterStartDate(
                                        startDate: formattedDate,
                                      ),
                                    );
                                  }
                                },
                                inputTitle: 'From',
                              ),
                              DateSelecterWidget(
                                hintText: state.endDate.isEmpty
                                    ? 'dd mm yyy'
                                    : state.endDate,
                                controller: endDateController,
                                onPressed: () async {
                                  if (state.startDate.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        backgroundColor: Colors.red,
                                        content: Text("Enter start Date First"),
                                      ),
                                    );
                                    return;
                                  }
                                  final DateFormat dateFormat = DateFormat(
                                    'dd-MMMM-yyyy',
                                  );
                                  final DateTime parsedDate = dateFormat.parse(
                                    state.startDate,
                                  );
                                  // Parse the date string to a DateTime object
                                  DateTime? picked = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.now(),
                                    firstDate: parsedDate,
                                    lastDate: DateTime.now(),
                                  );
                                  if (picked != null) {
                                    final DateFormat dateFormat = DateFormat(
                                      'dd-MMMM-yyyy',
                                    );
                                    final String formattedDate = dateFormat
                                        .format(picked);
                                    homeBloc.add(
                                      OnChangedFilterEndDate(
                                        endDate: formattedDate,
                                      ),
                                    );
                                  }
                                },
                                inputTitle: 'To',
                              ),
                            ],
                          ),
                        )
                      : Container();
                },
              ),
              BlocBuilder<HomeBloc, HomeState>(
                bloc: homeBloc,
                builder: (context, state) {
                  return Row(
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
                                          homeBloc.add(
                                            OnChangedFilterType(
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
                  );
                },
              ),
              BlocBuilder<HomeBloc, HomeState>(
                bloc: homeBloc,
                builder: (context, state) {
                  String currentDate = '';

                  return state.filteredStatementList.isNotEmpty
                      ? ListView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          itemCount: state.filteredStatementList.length,
                          itemBuilder: (context, index) {
                            bool showDate = false;
                            final listValue =
                                state.filteredStatementList[index];
                            if (listValue['date'] != currentDate) {
                              showDate = true;
                              currentDate = listValue['date'];
                            }

                            return Column(
                              children: [
                                if (showDate)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 20),
                                    child: BoxShadowWidget(
                                      color: primaryColor,
                                      boxShadowChild: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        child: Center(
                                          child: Text(
                                            listValue['date'],
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                TransactionsDataDisplay(
                                  time: listValue['time'],
                                  type: listValue['type'] ?? '',
                                  subtitle:
                                      listValue['name'] != listValue['title']
                                      ? listValue['title'] ?? 'Recovered'
                                      : listValue['name'],
                                  // listValue['name'] != listValue['title']
                                  //     ? listValue['title']
                                  //     : listValue['name'],
                                  title: listValue['name'],
                                  amount: listValue['amount'],
                                  balance: listValue['balance'] ?? 0,
                                ),
                              ],
                            );
                          },
                        )
                      : const Center(
                          child: Text(
                            "No Transactions found in this date range",
                          ),
                        );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
