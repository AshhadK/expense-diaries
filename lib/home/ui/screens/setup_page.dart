import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ValidationResultsPage extends StatefulWidget {
  const ValidationResultsPage({super.key});

  @override
  State<ValidationResultsPage> createState() => _ValidationResultsPageState();
}

class _ValidationResultsPageState extends State<ValidationResultsPage> {
  final String accountsCollection =
      'imported_accounts_20250720_210553_1753027553086';
  final String expensesCollection =
      'imported_expenses_20250720_211440_1753028080414';

  List<Map<String, dynamic>> results = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    compareCollections();
  }

  Future<void> compareCollections() async {
    try {
      FirebaseFirestore firestore = FirebaseFirestore.instance;

      final accountsSnapshot = await firestore
          .collection(accountsCollection)
          .get();
      final expensesSnapshot = await firestore
          .collection(expensesCollection)
          .get();

      final accountsData = accountsSnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();

      final expensesData = expensesSnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();

      List<Map<String, dynamic>> tempResults = [];

      for (var expense in expensesData) {
        final amountValue = expense['amount'];
        if (amountValue is! num) continue;
        final double amount = amountValue.toDouble();
        final String date = expense['date']?.toString() ?? '';
        final String time = expense['time']?.toString() ?? '';
        if (date.isEmpty || time.isEmpty) continue;

        final matched = accountsData.any((account) {
          final accAmountValue = account['amount'];
          if (accAmountValue is! num) return false;
          final double accAmount = accAmountValue.toDouble();
          final String accDate = account['date']?.toString() ?? '';
          final String accTime = account['time']?.toString() ?? '';
          if (accDate.isEmpty || accTime.isEmpty) return false;

          return accAmount == -amount && accDate == date && accTime == time;
        });

        tempResults.add({
          'amount': amount,
          'date': date,
          'time': time,
          'matched': matched,
        });
      }

      setState(() {
        results = tempResults;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        results = [];
      });
      print("❌ Error during validation: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Validation Results')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: results.length,
              itemBuilder: (context, index) {
                final item = results[index];
                final isMatched = item['matched'];

                return ListTile(
                  leading: Icon(
                    isMatched ? Icons.check_circle : Icons.cancel,
                    color: isMatched ? Colors.green : Colors.red,
                  ),
                  title: Text('Amount: ${item['amount']}'),
                  subtitle: Text(
                    'Date: ${item['date']} | Time: ${item['time']}',
                  ),
                  trailing: Text(
                    isMatched ? 'Matched' : 'Not Matched',
                    style: TextStyle(
                      color: isMatched ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
