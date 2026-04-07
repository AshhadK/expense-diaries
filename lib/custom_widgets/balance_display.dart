import 'package:flutter/material.dart';
import '../constants/constants.dart';

class BalanceDisplay extends StatelessWidget {
  final bool isObscure;
  final int balanceValue;
  final Function onPressed;
  const BalanceDisplay({
    super.key,
    required this.isObscure,
    required this.balanceValue,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
        readOnly: true,
        obscureText: isObscure,
        controller: TextEditingController(
            text: "Rs. ${isObscure ? 12932903 : balanceValue}"),
        style:
            TextStyle(fontSize: 25, color: white, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
            border: const OutlineInputBorder(borderSide: BorderSide.none),
            suffixIconColor: Colors.white,
            suffixIcon: IconButton(
                onPressed: () {
                  onPressed();
                },
                icon: Icon(
                    !isObscure ? Icons.visibility : Icons.visibility_off))));
  }
}
