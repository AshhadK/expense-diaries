import '/constants/constants.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AddAccountBottomSheet extends StatefulWidget {
  final Function(Map<String, dynamic>) onAddAccount;
  final Function(Map<String, dynamic>) onAddPayable;
  final Function(Map<String, dynamic>) onAddReceivable;
  final Function(String person, int amount, String title) onAddThirdPartyFund;
  final List<Map<String, dynamic>> accountsList;

  const AddAccountBottomSheet({
    Key? key,
    required this.onAddAccount,
    required this.onAddPayable,
    required this.onAddReceivable,
    required this.onAddThirdPartyFund,
    required this.accountsList,
  }) : super(key: key);

  @override
  State<AddAccountBottomSheet> createState() => _AddAccountBottomSheetState();
}

class _AddAccountBottomSheetState extends State<AddAccountBottomSheet> {
  String selectedType = 'account';
  String? selectedAccount;
  final TextEditingController titleController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  @override
  void dispose() {
    titleController.dispose();
    nameController.dispose();
    amountController.dispose();
    super.dispose();
  }

  void _addItem() {
    DateTime currentDateTime = DateTime.now();
    String date = DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    String time = DateFormat('hh:mm a').format(currentDateTime);

    if (selectedType == 'account') {
      if (selectedAccount != null &&
          titleController.text.isNotEmpty &&
          amountController.text.isNotEmpty) {
        var selectedAccountData = widget.accountsList.firstWhere(
          (account) => account['name'] == selectedAccount,
          orElse: () => {
            'name': 'Cash',
            'logo': 'assets/images/banks/cash.png',
          },
        );

        widget.onAddAccount({
          "name": selectedAccount,
          "logo": selectedAccountData['logo'],
          "title": titleController.text,
          "amount": int.parse(amountController.text),
          "date": date,
          "time": time,
        });
      }
    } else if (selectedType == 'payable') {
      if (nameController.text.isNotEmpty && amountController.text.isNotEmpty) {
        widget.onAddPayable({
          "name": nameController.text,
          "amount": -int.parse(amountController.text), // Negative for payables
          "date": date,
          "time": time,
        });
      }
    } else if (selectedType == 'receivable') {
      if (nameController.text.isNotEmpty && amountController.text.isNotEmpty) {
        widget.onAddReceivable({
          "name": nameController.text,
          "amount": int.parse(
            amountController.text,
          ), // Positive for receivables
          "date": date,
          "time": time,
        });
      }
    } else if (selectedType == 'third_party') {
      final person = nameController.text.trim();
      final amount = int.tryParse(amountController.text) ?? 0;
      if (person.isNotEmpty && amount > 0) {
        widget.onAddThirdPartyFund(person, amount, titleController.text.trim());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: white,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add New',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Type selector
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTypeButton('account', 'Account'),
                  const SizedBox(width: 8),
                  _buildTypeButton('payable', 'Payable'),
                  const SizedBox(width: 8),
                  _buildTypeButton('receivable', 'Receivable'),
                  const SizedBox(width: 8),
                  _buildTypeButton('third_party', 'Third Party'),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Form fields based on type
            if (selectedType == 'account') ...[
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Account',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                value: selectedAccount,
                isExpanded: true,
                items: widget.accountsList.map((account) {
                  return DropdownMenuItem<String>(
                    value: account['name'],
                    child: Text(account['name']),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedAccount = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
            ] else if (selectedType == 'third_party') ...[
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Person Name',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title (optional)',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
            ] else ...[
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Person Name',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    _addItem();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Add'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeButton(String type, String label) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          selectedType = type;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: selectedType == type
            ? primaryColor
            : Colors.grey.shade200,
        foregroundColor: selectedType == type ? Colors.white : Colors.black,
      ),
      child: Text(label),
    );
  }
}
