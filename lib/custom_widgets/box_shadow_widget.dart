import 'package:flutter/material.dart';

class BoxShadowWidget extends StatelessWidget {
  final Widget boxShadowChild;
  final Color? color;
  final double? width;
  const BoxShadowWidget({
    super.key,
    required this.boxShadowChild,
    this.color,
    this.width,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 4.0,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: boxShadowChild,
    );
  }
}
