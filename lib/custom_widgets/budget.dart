import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';

class Budget extends StatelessWidget {
  final HomeBloc homeBloc;
  const Budget({super.key, required this.homeBloc});

  @override
  Widget build(BuildContext context) {
    DateTime currentDateTime = DateTime.now();
    String month = DateFormat('MMMM').format(currentDateTime);
    Size screenSize = MediaQuery.of(context).size;
    return Container(
      height: screenSize.width / 3.9,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Row(
            children: [
              const Text(
                "SALARY ",
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  fontSize: 16,
                ),
              ),
              Text(
                " $month",
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w500,
                  color: textGrey,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: BlocBuilder<HomeBloc, HomeState>(
              bloc: homeBloc,
              builder: (context, state) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      value: state.budgetValue,
                      borderRadius: BorderRadius.circular(20),
                      minHeight: 40,
                      color: primaryColor,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 3,
                        horizontal: 12,
                      ),
                      child: GestureDetector(
                        onTap: () {
                          homeBloc.add(
                            ViewSalaryObscure(
                              isSalaryObscure: !state.isSalaryObscure,
                            ),
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              state.isSalaryObscure
                                  ? "Rs. ••••••"
                                  : "Rs. ${state.salary}",
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              state.isSalaryObscure
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              size: 14,
                              color: Colors.black54,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
