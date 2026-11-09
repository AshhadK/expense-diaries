import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../constants/constants.dart';
import '../home/bloc/home_bloc.dart';
import 'balance_display.dart';

class Wallet extends StatefulWidget {
  final HomeBloc homeBloc;

  const Wallet({super.key, required this.homeBloc});

  @override
  State<Wallet> createState() => _WalletState();
}

class _WalletState extends State<Wallet> {
  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    double boxSize = screenSize.width / 2.44;
    return Column(
      children: [
        Container(
          height: boxSize,
          width: screenSize.width,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 13),
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 3,
                  horizontal: 22,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(34),
                  color: Colors.white24,
                ),
                child: Text("My Wallet", style: TextStyle(color: white)),
              ),
              Center(
                child: Text(
                  "Balance",
                  style: TextStyle(fontSize: 18, color: white),
                ),
              ),
              Center(
                child: SizedBox(
                  width: screenSize.width / 2,
                  child: BlocBuilder<HomeBloc, HomeState>(
                    bloc: widget.homeBloc,
                    builder: (context, state) {
                      return BalanceDisplay(
                        isObscure: state.isObscure,
                        balanceValue: state.balanceValue,
                        onPressed: () {
                          widget.homeBloc.add(
                            ViewIsObscure(isObscure: !state.isObscure),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
