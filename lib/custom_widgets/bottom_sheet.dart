import '/constants/constants.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AddAccountBottomSheet extends StatefulWidget {
  final Function(Map<String, dynamic>) onAddAccount;
  final Function(Map<String, dynamic> payable, Map<String, dynamic> account)
  onAddPayable;
  final Function(Map<String, dynamic> receivable, Map<String, dynamic> account)
  onAddReceivable;
  final Function(String person, int amount, String title, String accountName)
  onAddThirdPartyFund;
  final List<Map<String, dynamic>> accountsList;

  const AddAccountBottomSheet({
    super.key,
    required this.onAddAccount,
    required this.onAddPayable,
    required this.onAddReceivable,
    required this.onAddThirdPartyFund,
    required this.accountsList,
  });

  @override
  State<AddAccountBottomSheet> createState() => _AddAccountBottomSheetState();
}

class _AddAccountBottomSheetState extends State<AddAccountBottomSheet> {
  String selectedType = 'account';
  String? selectedAccount;
  String? selectedThirdPartyAccount;
  String? selectedLedgerAccount;

  @override
  void initState() {
    super.initState();
    selectedThirdPartyAccount = 'Bank Al Habib';
    selectedAccount = 'Bank Al Habib';
    selectedLedgerAccount = _defaultAccountName();
  }

  String? _defaultAccountName() {
    final names = widget.accountsList.map((a) => a['name']?.toString());
    if (names.contains('Bank Al Habib')) return 'Bank Al Habib';
    return widget.accountsList.isEmpty ? null : widget.accountsList[0]['name'];
  }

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

  void _fail(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: Colors.red, content: Text(message)),
    );
  }

  /// Returns the stored account map for [name], or null when it is gone from
  /// the accounts list.
  Map<String, dynamic>? _accountByName(String? name) {
    if (name == null) return null;
    for (final account in widget.accountsList) {
      if (account['name']?.toString() == name) return account;
    }
    return null;
  }

  int? _positiveAmount() => int.tryParse(amountController.text.trim());

  /// Payables and receivables move cash through the ledger categories so the
  /// additions and settlements stay out of income and expenses.
  bool _addLedgerEntry({required bool payable}) {
    final person = nameController.text.trim();
    final amount = _positiveAmount();
    if (person.isEmpty) {
      _fail('Enter the person name');
      return false;
    }
    if (amount == null || amount <= 0) {
      _fail('Enter a valid amount');
      return false;
    }
    final account = _accountByName(selectedLedgerAccount);
    if (account == null) {
      _fail('Select an account');
      return false;
    }

    DateTime currentDateTime = DateTime.now();
    final entry = {
      "id": currentDateTime.microsecondsSinceEpoch.toString(),
      "name": person,
      "amount": payable ? -amount : amount,
      "category": payable ? 'payable' : 'receivable',
      "date": DateFormat('dd-MMMM-yyyy').format(currentDateTime),
      "time": DateFormat('hh:mm a').format(currentDateTime),
    };

    if (payable) {
      widget.onAddPayable(entry, account);
    } else {
      widget.onAddReceivable(entry, account);
    }
    return true;
  }

  bool _addItem() {
    DateTime currentDateTime = DateTime.now();
    String date = DateFormat('dd-MMMM-yyyy').format(currentDateTime);
    String time = DateFormat('hh:mm a').format(currentDateTime);

    if (selectedType == 'account') {
      final amount = int.tryParse(amountController.text.trim());
      if (selectedAccount == null ||
          titleController.text.isEmpty ||
          amount == null) {
        _fail('Enter a title and a valid amount');
        return false;
      }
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
        "amount": amount,
        "date": date,
        "time": time,
      });
      return true;
    } else if (selectedType == 'payable') {
      return _addLedgerEntry(payable: true);
    } else if (selectedType == 'receivable') {
      return _addLedgerEntry(payable: false);
    } else if (selectedType == 'third_party') {
      final person = nameController.text.trim();
      final amount = _positiveAmount() ?? 0;
      if (person.isEmpty) {
        _fail('Enter the person name');
        return false;
      }
      if (amount <= 0) {
        _fail('Enter a valid amount');
        return false;
      }
      widget.onAddThirdPartyFund(
        person,
        amount,
        titleController.text.trim(),
        selectedThirdPartyAccount ?? 'Cash',
      );
      return true;
    }
    return true;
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
                initialValue: selectedAccount,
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
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Held In Account',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                initialValue: selectedThirdPartyAccount,
                isExpanded: true,
                items: widget.accountsList.map((account) {
                  return DropdownMenuItem<String>(
                    value: account['name'],
                    child: Text(account['name']),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedThirdPartyAccount = value;
                  });
                },
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: selectedType == 'payable'
                      ? 'Balance Added To Account'
                      : 'Balance Deducted From Account',
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                initialValue: selectedLedgerAccount,
                isExpanded: true,
                items: widget.accountsList.map((account) {
                  return DropdownMenuItem<String>(
                    value: account['name'],
                    child: Text(account['name']),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedLedgerAccount = value;
                  });
                },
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
                    if (_addItem()) Navigator.of(context).pop();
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
