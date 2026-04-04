// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';
import 'box_shadow_widget.dart';

class MultiTextRow extends StatelessWidget {
  final String fKey;
  final int value;
  const MultiTextRow({super.key, required this.fKey, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Text(
          "$fKey : ",
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            color: grey,
            fontSize: 14,
          ),
        ),
        const SizedBox(
          width: 10,
        ),
        Text(
          "Rs $value",
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            color: primaryColor,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class ModeSelecterWidget extends StatelessWidget {
  final bool profit;
  final HomeBloc homeBloc;
  final ValueNotifier<List<Map<String, dynamic>>> selectedKey;
  const ModeSelecterWidget(
      {super.key,
      required this.homeBloc,
      required this.selectedKey,
      required this.profit});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Text(
            "Mode",
            style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500),
          ),
          SizedBox(
            width: 40 * 5.5,
            child: BlocBuilder<HomeBloc, HomeState>(
              bloc: homeBloc,
              builder: (context, state) {
                return ValueListenableBuilder<List<Map<String, dynamic>>?>(
                  valueListenable: selectedKey,
                  builder: (context, selected, child) {
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: profit
                          ? state.aggregatedInvestmentList.length
                          : state.aggregatedAccountsList.length,
                      itemBuilder: (context, index) {
                        final account = profit
                            ? state.aggregatedInvestmentList[index]
                            : state.aggregatedAccountsList[index];

                        bool isSelected = selected != null &&
                            selected.isNotEmpty &&
                            selected[0]["name"] == account["name"];

                        return GestureDetector(
                          key: ValueKey(account),
                          onTap: () {
                            selectedKey.value = [account];
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SizedBox(
                                  height: 45,
                                  width: 45,
                                  child: Image.asset(
                                    profit
                                        ? state.aggregatedInvestmentList[index]
                                            ["logo"]!
                                        : state.aggregatedAccountsList[index]
                                            ['logo'],
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Container(
                                  width: 25,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: isSelected ? primaryColor : textGrey,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class RowTextField extends StatelessWidget {
  final TextEditingController firstController;
  final TextEditingController secondController;
  final FocusNode firstField;
  final FocusNode secondField;
  final bool equalTextField;
  final String? firstHintText;
  final String? secondHintText;
  const RowTextField({
    super.key,
    required this.firstController,
    required this.secondController,
    required this.firstField,
    required this.secondField,
    required this.equalTextField,
    this.firstHintText,
    this.secondHintText,
  });

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;

    return SizedBox(
      width: screenSize.width,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width:
                equalTextField ? screenSize.width / 3 : screenSize.width / 2.5,
            child: TextField(
              focusNode: firstField,
              controller: firstController,
              decoration: InputDecoration(
                fillColor: Colors.white,
                filled: true,
                contentPadding: const EdgeInsets.symmetric(
                    vertical: 12.0, horizontal: 10.0),
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                hintText: firstHintText ?? 'Title',
              ),
              textInputAction: TextInputAction.next,
              keyboardType:
                  equalTextField ? TextInputType.datetime : TextInputType.text,
            ),
          ),
          SizedBox(
            width:
                equalTextField ? screenSize.width / 3 : screenSize.width / 3.5,
            child: TextField(
              focusNode: secondField,
              controller: secondController,
              decoration: InputDecoration(
                fillColor: Colors.white,
                filled: true,
                contentPadding: const EdgeInsets.symmetric(
                    vertical: 12.0, horizontal: 10.0),
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                hintText: secondHintText ?? 'Amount',
              ),
              keyboardType: equalTextField
                  ? TextInputType.datetime
                  : TextInputType.number,
            ),
          ),
        ],
      ),
    );
  }
}

class BoxShadowBalanceWidget extends StatelessWidget {
  final String balanceType;
  final int value;
  const BoxShadowBalanceWidget(
      {super.key, required this.balanceType, required this.value});

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return SizedBox(
      width: screenSize.width / 2.28,
      child: BoxShadowWidget(
          boxShadowChild: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "$balanceType Balance",
              style: TextStyle(
                  fontSize: 12, color: grey, fontWeight: FontWeight.bold),
            ),
            const SizedBox(
              height: 8,
            ),
            Row(
              children: [
                Text(
                  "Rs. ",
                  style: TextStyle(
                      fontSize: 12, color: grey, fontWeight: FontWeight.bold),
                ),
                const SizedBox(
                  width: 8,
                ),
                Text(
                  value.toString(),
                  style: TextStyle(
                      fontSize: 18,
                      color: primaryColor,
                      fontWeight: FontWeight.bold),
                ),
              ],
            )
          ],
        ),
      )),
    );
  }
}

class DateSelecterWidget extends StatelessWidget {
  final String hintText;
  final String inputTitle;
  final TextEditingController controller;
  final Function onPressed;

  const DateSelecterWidget(
      {super.key,
      required this.hintText,
      required this.controller,
      required this.onPressed,
      required this.inputTitle});

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(left: 10),
          child: Text(
            inputTitle,
            style:
                TextStyle(fontWeight: FontWeight.bold, color: secondaryColor),
          ),
        ),
        SizedBox(
          width: screenSize.width / 2.28,
          child: TextField(
              decoration: InputDecoration(
                suffixIcon: const Icon(Icons.calendar_month),
                hintText: hintText,
                hintStyle: const TextStyle(fontSize: 14),
                fillColor: Colors.white,
                filled: true,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 8.0, horizontal: 10.0),
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor, width: 2.0),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor, width: 2.0),
                  borderRadius: BorderRadius.circular(10.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: primaryColor, width: 2.0),
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
              readOnly: true,
              onTap: () {
                onPressed();
              },
              controller: controller),
        ),
      ],
    );
  }
}

class TransactionsDataDisplay extends StatelessWidget {
  final String type;
  final String time;
  final String title;
  final String subtitle;
  final int amount;
  final int balance;
  const TransactionsDataDisplay(
      {super.key,
      required this.type,
      required this.time,
      required this.title,
      required this.subtitle,
      required this.amount,
      required this.balance});

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: BoxShadowWidget(
          boxShadowChild: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  type == 'expense' || type == 'total'
                      ? Icons.arrow_upward
                      : amount < 1
                          ? Icons.arrow_upward
                          : Icons.arrow_downward,
                  color: type == 'expense' || type == 'total'
                      ? errorRed
                      : amount > 1
                          ? successGreen
                          : errorRed,
                ),
                const SizedBox(
                  width: 15,
                ),
                SizedBox(
                  width: screenSize.width / 2.3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        time,
                        style: TextStyle(
                            fontSize: 12,
                            color: grey,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        title,
                        style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                            fontSize: 12,
                            color: grey,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: screenSize.width / 3.2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "${type == 'expense' ? '-' : amount < 1 ? '-' : type == 'total' ? ' ' : '+'} Rs. ${amount < 1 ? -amount : amount}",
                        style: TextStyle(
                            fontSize: 16,
                            color: type == 'expense'
                                ? errorRed
                                : type == 'total'
                                    ? primaryColor
                                    : amount > 1
                                        ? successGreen
                                        : errorRed,
                            fontWeight: FontWeight.bold),
                      ),
                      type != 'total'
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  type == 'expense' ? 'Expense: ' : 'Balance: ',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  "$balance.00",
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: grey,
                                      fontWeight: FontWeight.bold),
                                )
                              ],
                            )
                          : Container()
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      )),
    );
  }
}

class InvestmentDataDisplay extends StatelessWidget {
  final String month;
  final int investment;
  final int profit;
  const InvestmentDataDisplay(
      {super.key,
      required this.month,
      required this.investment,
      required this.profit});

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: BoxShadowWidget(
          boxShadowChild: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.arrow_downward, color: successGreen),
                const SizedBox(
                  width: 15,
                ),
                SizedBox(
                  width: screenSize.width / 2.3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        month,
                        style: TextStyle(
                            fontSize: 12,
                            color: grey,
                            fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        'Investment',
                        style: TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Profit',
                        style: TextStyle(
                            fontSize: 14,
                            color: primaryColor,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: screenSize.width / 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '',
                        style: TextStyle(
                            fontSize: 12,
                            color: grey,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "Rs $investment",
                        style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "Rs $profit",
                        style: TextStyle(
                            fontSize: 14,
                            color: primaryColor,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      )),
    );
  }
}

class ExpenseDataDisplay extends StatelessWidget {
  final String month;
  final int expenseValue;

  const ExpenseDataDisplay({
    super.key,
    required this.month,
    required this.expenseValue,
  });

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: BoxShadowWidget(
          boxShadowChild: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.arrow_upward, color: errorRed),
                const SizedBox(
                  width: 15,
                ),
                SizedBox(
                  width: screenSize.width / 2.3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        month,
                        style: TextStyle(
                            fontSize: 12,
                            color: grey,
                            fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        'Expense',
                        style: TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: screenSize.width / 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "- Rs $expenseValue",
                        style: TextStyle(
                            fontSize: 14,
                            color: errorRed,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      )),
    );
  }
}

// class TransactionsDownloadButton extends StatelessWidget {
//   final HomeBloc homeBloc;

//   const TransactionsDownloadButton({
//     super.key,
//     required this.homeBloc,
//   });
//   @override
//   Widget build(BuildContext context) {
//     Size screenSize = MediaQuery.of(context).size;
//     return BlocBuilder<HomeBloc, HomeState>(
//         bloc: homeBloc,
//         builder: (context, state) {
//           return GestureDetector(
//             onTap: () async {
//               if (state.filteredStatementList.isEmpty) {
//                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//                   backgroundColor: Colors.red,
//                   content: Text("List Empty"),
//                 ));
//                 return;
//               }
//               ImportData().importData(state.filteredStatementList);
//               var downloadsPath = await AndroidPathProvider.downloadsPath;

//               final snackBar = SnackBar(
//                 content: Text(
//                   'File Exported to $downloadsPath',
//                   style: TextStyle(
//                       color: primaryColor,
//                       fontWeight: FontWeight.bold,
//                       fontSize: 12),
//                 ),
//                 backgroundColor: Colors.white,
//                 duration: const Duration(seconds: 2),
//               );

//               ScaffoldMessenger.of(context).showSnackBar(snackBar);
//             },
//             child: BoxShadowWidget(
//               boxShadowChild: Container(
//                 width: screenSize.width / 2,
//                 height: screenSize.width / 8,
//                 decoration: BoxDecoration(
//                   color: const Color.fromRGBO(49, 89, 182, 1),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: Center(
//                     child: Text(
//                   "Download",
//                   style: TextStyle(fontWeight: FontWeight.bold, color: white),
//                 )),
//               ),
//             ),
//           );
//         });
//   }
// }

class BlueBoxShadowWithText extends StatelessWidget {
  final String text;
  final double? width;
  final Color? color;
  const BlueBoxShadowWithText(
      {super.key, required this.text, this.width, this.color});

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Container(
      width: width ?? screenSize.width / 1.3,
      margin: const EdgeInsets.symmetric(
        vertical: 10,
      ),
      child: BoxShadowWidget(
        color: color ?? primaryColor,
        boxShadowChild: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.bold, color: white),
            ),
          ),
        ),
      ),
    );
  }
}

class FilterOptionsWidget extends StatelessWidget {
  final HomeBloc homeBloc;
  final String page;
  const FilterOptionsWidget(
      {super.key, required this.homeBloc, required this.page});

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        List<String> filteredOptions = state.filterOptionsList
            .where((option) => option != 'custom')
            .toList();
        List<String> newList =
            page == 'expense' ? filteredOptions : state.filterOptionsList;

        return Column(
          children: [
            BoxShadowWidget(
              boxShadowChild: Container(
                width: screenSize.width,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: Text(
                    "2024",
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryColor),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 80,
              child: ListView.builder(
                  shrinkWrap: true,
                  scrollDirection: Axis.horizontal,
                  itemCount: newList.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        homeBloc.add(OnChangedFilterSelectedOption(
                            filterOption: newList[index]));
                        (page == 'expense')
                            ? homeBloc.add(CreatefilteredExpenseListEvent(
                                list: state.myExpenses))
                            : homeBloc.add(CreatefilteredExpenseListEvent(
                                list: state.statementList));
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 20),
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: BoxShadowWidget(
                            width: screenSize.width / 3.8,
                            color: newList[index] == state.filterSelectedOption
                                ? white
                                : primaryColor,
                            boxShadowChild: Center(
                              child: Text(
                                newList[index].toTitleCase(),
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: newList[index] ==
                                            state.filterSelectedOption
                                        ? primaryColor
                                        : white),
                              ),
                            )),
                      ),
                    );
                    //     ));
                  }),
            ),
            state.expenseDates.isNotEmpty
                ? Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: primaryColor,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Text(
                      state.expenseDates,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: primaryColor),
                    ),
                  )
                : Container()
          ],
        );
      },
    );
  }
}

class TextWithBalanceWidget extends StatelessWidget {
  final String title;
  final int value;
  const TextWithBalanceWidget(
      {super.key, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: BoxShadowWidget(
          boxShadowChild: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 15),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              "Rs. $value",
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            )
          ],
        ),
      )),
    );
  }
}

class MyDateSelectorWidget extends StatelessWidget {
  final TextEditingController dateController;
  const MyDateSelectorWidget({super.key, required this.dateController});
  Future<void> _selectDate(BuildContext context) async {
    DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (selectedDate != null) {
      dateController.text = DateFormat('dd-MMMM-yyyy').format(selectedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: TextField(
        controller: dateController,
        readOnly: true,
        decoration: InputDecoration(
          fillColor: Colors.white,
          filled: true,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 12.0, horizontal: 10.0),
          border: OutlineInputBorder(
            borderSide: BorderSide(color: primaryColor),
            borderRadius: BorderRadius.circular(10.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: primaryColor),
            borderRadius: BorderRadius.circular(10.0),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: primaryColor),
            borderRadius: BorderRadius.circular(10.0),
          ),
          hintText: 'Select Date',
          suffixIcon: IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () => _selectDate(context), // Show date picker
          ),
          isDense: true,
        ),
        textInputAction: TextInputAction.next,
      ),
    );
  }
}
