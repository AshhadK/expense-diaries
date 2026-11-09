import 'package:flutter/material.dart';

import '../constants/constants.dart';

class CustomSwitch extends StatefulWidget {
  final Function(bool) onChanged;
  final bool isAlternateValue;
  const CustomSwitch({
    super.key,
    required this.onChanged,
    required this.isAlternateValue,
  });

  @override
  State<CustomSwitch> createState() => _CustomSwitchState();
}

class _CustomSwitchState extends State<CustomSwitch> {
  @override
  Widget build(BuildContext context) {
    return Switch(
      inactiveThumbColor: white,
      activeTrackColor: lightGrey,
      activeThumbColor: primaryColor,
      trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((
        Set<WidgetState> states,
      ) {
        return white; // Outline color when inactive
      }),
      onChanged: (bool value) {
        widget.onChanged(value);
      },
      value: widget.isAlternateValue,
    );
  }
}
