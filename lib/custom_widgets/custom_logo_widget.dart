import 'package:flutter/material.dart';

class CustomLogoWidget extends StatelessWidget {
  final double? size;

  const CustomLogoWidget({super.key, this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size ?? 90.01,
      height: size ?? 90.01,
      decoration: const ShapeDecoration(
        shape: OvalBorder(),
        shadows: [
          BoxShadow(
            color: Color(0x3F000000),
            blurRadius: 21,
            offset: Offset(0, 0),
            spreadRadius: 10,
          ),
        ],
      ),
      child: Center(child: Image.asset("assets/images/logo.png")),
    );
  }
}
