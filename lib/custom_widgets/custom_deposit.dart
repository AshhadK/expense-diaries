import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';
import 'custom_widgets.dart';

class DepositWidget extends StatefulWidget {
  final HomeBloc homeBloc;
  final bool profit;
  const DepositWidget(
      {super.key, required this.homeBloc, required this.profit});

  @override
  State<DepositWidget> createState() => _DepositWidgetState();
}

class _DepositWidgetState extends State<DepositWidget> {
  late TextEditingController titleController;
  late TextEditingController amountController;
  late TextEditingController dateController;
  late FocusNode amountField;
  late FocusNode titleField;
  late ValueNotifier<List<Map<String, dynamic>>> selectedKey;
  @override
  void initState() {
    super.initState();
    amountController = TextEditingController();
    amountField = FocusNode();
    titleController = TextEditingController();
    titleField = FocusNode();
    dateController = TextEditingController();
    selectedKey = ValueNotifier<List<Map<String, dynamic>>>([]);
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    amountField.dispose();
    dateController.dispose();

    titleField.dispose();
    selectedKey.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    titleController.text = widget.profit ? "Profit" : titleController.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 5),
          child: Text(
            widget.profit ? "Add Profit" : "Deposit",
            style: const TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const Divider(),
        const SizedBox(height: 30.0),
        RowTextField(
            equalTextField: false,
            firstController: titleController,
            secondController: amountController,
            firstField: titleField,
            secondField: amountField),
        const SizedBox(
          height: 30,
        ),
        ModeSelecterWidget(
          homeBloc: widget.homeBloc,
          selectedKey: selectedKey,
          profit: widget.profit,
        ),
        const SizedBox(height: 30),
        MyDateSelectorWidget(dateController: dateController),
        const SizedBox(height: 30.0),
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
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      backgroundColor: Colors.red,
                      content: Text("Nothing added"),
                    ));
                    controllerValue = 0;
                  } else {
                    controllerValue = int.parse(amountController.text);
                  }
                  DateTime currentDateTime = DateTime.now();
                  String date =
                      DateFormat('dd-MMMM-yyyy').format(currentDateTime);
                  String time = DateFormat('hh:mm a').format(currentDateTime);
                  widget.homeBloc.add(AddAccountEvent(
                    account: {
                      "name": selectedKey.value[0]["name"],
                      "logo": selectedKey.value[0]['logo'],
                      "title": titleController.text.isEmpty
                          ? selectedKey.value[0]["name"]
                          : titleController.text,
                      "amount": controllerValue,
                      "balance":
                          selectedKey.value[0]["amount"] + controllerValue,
                      "date": dateController.text.isEmpty
                          ? date
                          : dateController.text,
                      "time": time,
                      if (widget.profit) "category": "investment",
                    },
                  ));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor:
                          controllerValue > 0 ? successGreen : errorRed,
                      content: Text(
                        "Rs. $controllerValue ${controllerValue > 0 ? "added to" : "subtracted from"} ${selectedKey.value[0]["name"]}",
                      ),
                    ),
                  );
                  widget.homeBloc.add(OnPageLoadEvents());
                  amountController.clear();
                  titleController.clear();
                  titleField.unfocus();
                  amountField.unfocus();
                  Navigator.pop(context);
                },
                child: const Text("Deposit"),
              ),
            ),
            const SizedBox(width: 20),
            SizedBox(
              width: 110,
              child: ElevatedButton(
                onPressed: () {
                  amountController.clear();
                  amountField.unfocus();
                  Navigator.pop(context);
                },
                child: const Text("Close"),
              ),
            ),
          ],
        )
      ],
    );
  }
}
