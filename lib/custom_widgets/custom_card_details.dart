// ignore_for_file: avoid_print

import 'package:flutter/material.dart';

import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';
import 'custom_widgets.dart';

class CustomCardDetails extends StatefulWidget {
  final HomeBloc homeBloc;
  const CustomCardDetails({super.key, required this.homeBloc});

  @override
  State<CustomCardDetails> createState() => _CustomCardDetailsState();
}

class _CustomCardDetailsState extends State<CustomCardDetails> {
  late TextEditingController amountController;
  late TextEditingController cardNumberController;
  late TextEditingController typeController;
  late TextEditingController validFromController;
  late TextEditingController validTillController;
  late FocusNode cardNumberField;
  late FocusNode amountField;
  late FocusNode typeField;
  late FocusNode validFromField;
  late FocusNode validTillField;
  late ValueNotifier<List<Map<String, dynamic>>> selectedKey;
  @override
  void initState() {
    super.initState();
    cardNumberController = TextEditingController();
    typeController = TextEditingController();
    validFromController = TextEditingController();
    validTillController = TextEditingController();
    amountController = TextEditingController();
    amountField = FocusNode();
    cardNumberField = FocusNode();
    typeField = FocusNode();
    validFromField = FocusNode();
    validTillField = FocusNode();
    selectedKey = ValueNotifier<List<Map<String, dynamic>>>([]);
  }

  @override
  void dispose() {
    validTillController.dispose();
    validFromController.dispose();
    validFromField.dispose();
    amountController.dispose();
    amountField.dispose();
    validTillField.dispose();
    cardNumberController.dispose();
    cardNumberField.dispose();
    typeController.dispose();
    typeField.dispose();
    selectedKey.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 5),
          child: Text(
            "Add Card Details",
            style: TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const Divider(),
        const SizedBox(height: 30.0),
        TextField(
          focusNode: typeField,
          controller: typeController,
          decoration: InputDecoration(
            fillColor: Colors.white,
            filled: true,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 12.0, horizontal: 10.0),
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
            hintText: 'Card Type',
          ),
        ),
        const SizedBox(height: 30.0),
        TextField(
          focusNode: cardNumberField,
          controller: cardNumberController,
          decoration: InputDecoration(
            fillColor: Colors.white,
            filled: true,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 12.0, horizontal: 10.0),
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
            hintText: 'Card Number',
          ),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 30.0),
        RowTextField(
          firstHintText: 'Valid From',
          secondHintText: 'Valid Till',
          firstController: validFromController,
          firstField: validFromField,
          equalTextField: true,
          secondController: validTillController,
          secondField: validTillField,
        ),
        const SizedBox(
          height: 30,
        ),
        ModeSelecterWidget(
          homeBloc: widget.homeBloc,
          selectedKey: selectedKey,
          profit: false,
        ),
        const SizedBox(height: 30),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              width: 110,
              child: ElevatedButton(
                onPressed: () {
                  DateTime parseDate(String dateString) {
                    // Split the input into month and year using '/'
                    List<String> parts = dateString.split('/');
                    if (parts.length != 2) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        backgroundColor: Colors.red,
                        content: Text('Invalid date format'),
                      ));
                      throw const FormatException('Invalid date format');
                    }

                    try {
                      // Extract month and year
                      int month = int.parse(parts[0]);
                      int year = int.parse(parts[1]) +
                          2000; // Assuming the year is in the 2000s

                      if (month < 1 || month > 12) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(
                          backgroundColor: Colors.red,
                          content: Text('Month must be between 01 and 12'),
                        ));
                        throw const FormatException('Invalid month');
                      }

                      // Create and return the DateTime object (default day is set to the 1st)
                      return DateTime(year, month, 1);
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        backgroundColor: Colors.red,
                        content: Text('Date parsing error: ${e.toString()}'),
                      ));
                      throw const FormatException('Error parsing date');
                    }
                  }

                  void validateDates() {
                    try {
                      DateTime fromDate = parseDate(validFromController.text);
                      DateTime tillDate = parseDate(validTillController.text);

                      if (fromDate.isAfter(tillDate) ||
                          fromDate.isAtSameMomentAs(tillDate)) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(
                          backgroundColor: Colors.red,
                          content: Text("Invalid Dates"),
                        ));
                        return;
                      }

                      // Continue with your logic to handle valid dates
                    } catch (e) {
                      // Handle any parsing or format errors
                      print('Date validation error: ${e.toString()}');
                    }
                  }

                  validateDates();
                  if (typeController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      backgroundColor: Colors.red,
                      content: Text("Title is mandatory"),
                    ));
                    return;
                  }
                  if (cardNumberController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      backgroundColor: Colors.red,
                      content: Text("Nothing added"),
                    ));
                    return;
                  }
                  if (cardNumberController.text.length != 16) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      backgroundColor: Colors.red,
                      content: Text("Invalid Card Number"),
                    ));
                    return;
                  }
                  widget.homeBloc.add(AddCardsEvent(card: {
                    'bank': selectedKey.value[0]["name"],
                    'logo': selectedKey.value[0]['logo'],
                    'type': typeController.text,
                    'cardNumber': cardNumberController.text,
                    'validFrom': validFromController.text,
                    'validTill': validTillController.text,
                  }));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: successGreen,
                      content: const Text(
                        "New Card Added",
                      ),
                    ),
                  );
                  widget.homeBloc.add(OnPageLoadEvents());
                  cardNumberController.clear();
                  typeController.clear();
                  typeField.unfocus();
                  cardNumberField.unfocus();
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
                  cardNumberController.clear();
                  cardNumberField.unfocus();
                  Navigator.pop(context);
                },
                child: const Text("Cancel"),
              ),
            ),
          ],
        )
      ],
    );
  }
}
