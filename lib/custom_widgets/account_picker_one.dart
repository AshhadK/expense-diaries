import 'package:flutter/material.dart';
import '../constants/constants.dart';

class BankAccountPickerDropDown extends StatelessWidget {
  final List<Map<String, dynamic>> list;
  final Function(int) onChanged;
  final String selectedAccount;

  const BankAccountPickerDropDown({
    super.key,
    required this.list,
    required this.onChanged,
    required this.selectedAccount,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        value: _getSelectedIndex(),
        icon: const Icon(Icons.keyboard_arrow_down),
        items: List.generate(
          list.length,
          (index) => DropdownMenuItem<int>(
            value: index,
            child: Row(
              children: [
                // Check if this is a receivable/payable (has 'name' but no 'logo')
                if (list[index].containsKey('logo'))
                  SizedBox(
                    height: 40,
                    width: 40,
                    child: Image.asset(
                      list[index]['logo'],
                      fit: BoxFit.fill,
                    ),
                  )
                else
                  Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      color: list[index].containsKey('amount') &&
                              (list[index]['amount'] is int) &&
                              (list[index]['amount'] < 0)
                          ? Colors.red[100]
                          : Colors.green[100],
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        list[index]['name'].toString().isNotEmpty
                            ? list[index]['name'].toString()[0].toUpperCase()
                            : "?",
                        style: TextStyle(
                          color: list[index].containsKey('amount') &&
                                  (list[index]['amount'] is int) &&
                                  (list[index]['amount'] < 0)
                              ? errorRed
                              : successGreen,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 10),
                Text(
                  list[index]['name'],
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        onChanged: (value) {
          if (value != null) {
            onChanged(value);
          }
        },
      ),
    );
  }

  int _getSelectedIndex() {
    // First try to find by logo (for accounts)
    for (int i = 0; i < list.length; i++) {
      if (list[i].containsKey('logo') && list[i]['logo'] == selectedAccount) {
        return i;
      }
    }

    // Then try to find by name (for receivables/payables)
    for (int i = 0; i < list.length; i++) {
      if (list[i]['name'] == selectedAccount) {
        return i;
      }
    }

    // Default to first item if not found
    return list.isEmpty ? 0 : 0;
  }
}
