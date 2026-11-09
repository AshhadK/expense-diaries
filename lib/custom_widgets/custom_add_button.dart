import 'package:flutter/material.dart';

import '../constants/constants.dart';

class CustomAddButton extends StatefulWidget {
  final String btnText;
  const CustomAddButton({super.key, required this.btnText});

  @override
  State<CustomAddButton> createState() => _CustomAddButtonState();
}

class _CustomAddButtonState extends State<CustomAddButton> {
  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Stack(
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 50, vertical: 20),
            width: screenSize.width / 1.6,
            height: 55,
            decoration: BoxDecoration(
              border: Border.all(color: grey, width: 3.0),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Center(
              child: Text(widget.btnText, style: TextStyle(color: textGrey)),
            ),
          ),
        ),
        Positioned(
          bottom: 30,
          left: screenSize.width / 1.6 + 40,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: grey, width: 2.0),
            ),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}
