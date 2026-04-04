import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/constants.dart';

class DualIndicators extends StatelessWidget {
  final String heading;
  final double firstIndicatorValue;
  final double secondIndicatorValue;
  final int firstValue;
  final int secondValue;

  const DualIndicators(
      {super.key,
      required this.heading,
      required this.firstValue,
      required this.secondValue,
      required this.firstIndicatorValue,
      required this.secondIndicatorValue});

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    DateTime currentDateTime = DateTime.now();
    String month = DateFormat('MMMM').format(currentDateTime);
    return Container(
        height: screenSize.width / 3,
        width: screenSize.width,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    heading,
                    style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                        fontSize: 16),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 20.0),
                    child: Text(
                      " $month",
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w500,
                          color: textGrey,
                          fontSize: 16),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  SizedBox(
                    width: screenSize.width / 2.4,
                    child: Column(
                      children: [
                        LinearProgressIndicator(
                          value: firstIndicatorValue,
                          borderRadius: BorderRadius.circular(16),
                          minHeight: 30,
                          color: primaryColor,
                        ),
                        const SizedBox(
                          height: 16,
                        ),
                        LinearProgressIndicator(
                          value: secondIndicatorValue,
                          borderRadius: BorderRadius.circular(16),
                          minHeight: 30,
                          color: secondaryColor,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text("Rs. $firstValue",
                          style: TextStyle(
                            color: textGrey,
                            fontWeight: FontWeight.w600,
                          )),
                      const SizedBox(
                        height: 25,
                      ),
                      Text("Rs. $secondValue",
                          style: TextStyle(
                            color: textGrey,
                            fontWeight: FontWeight.w600,
                          )),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading == 'CASH FLOW' ? 'Earned' : 'Owed',
                        style: TextStyle(
                          color: successGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(
                        height: 25,
                      ),
                      Text(
                        heading == 'CASH FLOW' ? "Spent" : 'Paid',
                        style: TextStyle(
                          color: errorRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                ],
              )
            ]));
  }
}
