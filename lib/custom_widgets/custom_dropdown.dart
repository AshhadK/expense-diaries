import 'package:flutter/material.dart';

class DropDown extends StatelessWidget {
  final String selectedValue;
  final Function onChanged;
  final List<Map<String, dynamic>> dropDownList;
  const DropDown({
    super.key,
    required this.selectedValue,
    required this.onChanged,
    required this.dropDownList,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: DropdownButton<String>(
          value: selectedValue,
          onChanged: (String? newValue) {
            onChanged(newValue);
          },
          items: dropDownList.map((item) {
            return DropdownMenuItem<String>(
              value: item['name'],
              child: Text(
                item['name'],
                style: const TextStyle(fontFamily: 'Poppins', fontSize: 16),
              ),
            );
          }).toList(),
          isExpanded: true,
          underline: const SizedBox.shrink(), // Removes the default underline
          hint: const Text(
            'Select',
            style: TextStyle(color: Colors.grey),
          ),
          style: const TextStyle(color: Colors.black), // Dropdown text color
        ),
      ),
    );
  }
}
