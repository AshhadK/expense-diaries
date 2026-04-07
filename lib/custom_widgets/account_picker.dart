import 'package:flutter/material.dart';
// Assuming this contains color definitions.

class BankAccountPicker extends StatelessWidget {
  final List<Map<String, dynamic>> list;
  final ValueChanged<int> onChanged;
  final String selectedAccount;
  const BankAccountPicker({
    super.key,
    required this.onChanged,
    required this.selectedAccount,
    required this.list,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 70,
      width: 70,
      child: ListWheelScrollView.useDelegate(
        itemExtent: 70, // Adjust item extent to reduce gap between items
        onSelectedItemChanged: (index) {
          onChanged(index);
        },
        physics: const FixedExtentScrollPhysics(),
        controller: FixedExtentScrollController(
          initialItem: 1,
        ),
        childDelegate: ListWheelChildBuilderDelegate(
          builder: (context, index) {
            final account = list[index];

            final isSelected = account['logo'] == selectedAccount;

            return selectedAccount.isEmpty
                ? const Text("?",
                    style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900))
                : isSelected
                    ? Center(
                        child: Image.asset(
                          account['logo'],
                          height: 70,
                          width: 70,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Center(
                        child: Image.asset(
                          selectedAccount,
                          height: 70,
                          width: 70,
                          fit: BoxFit.cover,
                        ),
                      );
          },
          childCount: list.length,
        ),
      ),
    );
  }
}
