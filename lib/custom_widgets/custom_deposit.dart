import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';
import 'custom_widgets.dart';

class DepositWidget extends StatefulWidget {
  final HomeBloc homeBloc;
  final bool profit;
  const DepositWidget({
    super.key,
    required this.homeBloc,
    required this.profit,
  });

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
  bool _autoMode = false;
  @override
  void initState() {
    super.initState();
    amountController = TextEditingController();
    amountField = FocusNode();
    titleController = TextEditingController();
    if (widget.profit) {
      titleController.text = "Profit";
    }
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

  int _toInt(dynamic raw) => raw is int
      ? raw
      : raw is num
      ? raw.toInt()
      : int.tryParse(raw?.toString() ?? '') ?? 0;

  // Baseline is the fund's Total Balance (already includes past Profit/Loss rows).
  int _autoDelta() =>
      int.tryParse(amountController.text.trim())! -
      _toInt(selectedKey.value[0]["amount"]);

  Widget _modeChip(String label, bool active) {
    final color = active ? white : primaryColor;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _autoMode = label == "Auto balance";
          amountController.clear();
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? primaryColor : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _balanceField() {
    return SizedBox(
      width: MediaQuery.of(context).size.width / 2.5,
      child: TextField(
        focusNode: amountField,
        controller: amountController,
        keyboardType: const TextInputType.numberWithOptions(
          signed: true,
          decimal: false,
        ),
        decoration: InputDecoration(
          fillColor: Colors.white,
          filled: true,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 12.0,
            horizontal: 10.0,
          ),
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
          hintText: 'Current Balance',
        ),
      ),
    );
  }

  void _save() {
    final entered = int.tryParse(amountController.text.trim());
    if (entered == null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text("Nothing added"),
        ),
      );
      return;
    }
    if (selectedKey.value.isEmpty) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text("Select an investment"),
        ),
      );
      return;
    }
    final int controllerValue;
    final String saveTitle;
    if (_autoMode) {
      controllerValue = _autoDelta();
      saveTitle = controllerValue < 0 ? "Loss" : "Profit";
    } else {
      controllerValue = entered;
      saveTitle = titleController.text;
    }
    DateTime currentDateTime = DateTime.now();
    String date = DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    String time = DateFormat('hh:mm a').format(currentDateTime);
    widget.homeBloc.add(
      AddAccountEvent(
        account: {
          "name": selectedKey.value[0]["name"],
          "logo": selectedKey.value[0]['logo'],
          "title": saveTitle.isEmpty ? selectedKey.value[0]["name"] : saveTitle,
          "amount": controllerValue,
          "balance": selectedKey.value[0]["amount"] + controllerValue,
          "date": dateController.text.isEmpty ? date : dateController.text,
          "time": time,
          if (widget.profit) "category": "investment",
        },
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: controllerValue > 0 ? successGreen : errorRed,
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
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 5),
          child: Text(
            widget.profit ? "Add Profit/Loss" : "Deposit",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const Divider(),
        const SizedBox(height: 30.0),
        if (widget.profit) ...[
          Row(
            children: [
              _modeChip("Manual", !_autoMode),
              const SizedBox(width: 10),
              _modeChip("Auto balance", _autoMode),
            ],
          ),
          const SizedBox(height: 20),
          if (_autoMode)
            _balanceField()
          else
            RowTextField(
              equalTextField: false,
              firstController: titleController,
              secondController: amountController,
              firstField: titleField,
              secondField: amountField,
            ),
        ] else
          RowTextField(
            equalTextField: false,
            firstController: titleController,
            secondController: amountController,
            firstField: titleField,
            secondField: amountField,
          ),
        const SizedBox(height: 30),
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
                onPressed: _save,
                child: Text(widget.profit ? "Add" : "Deposit"),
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
        ),
      ],
    );
  }
}
