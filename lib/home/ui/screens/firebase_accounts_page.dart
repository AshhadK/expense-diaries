import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseAccountsPage extends StatelessWidget {
  final String collectionName;
  const FirebaseAccountsPage({
    Key? key,
    this.collectionName =
        'imported_accounts_20250718_014506_1752785106445', // default, change as needed
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Firebase Accounts'), centerTitle: true),
      body: FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance.collection(collectionName).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: \\${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No accounts found.'));
          }
          final accounts = snapshot.data!.docs;

          // Calculate total accounts and total amount
          int totalAccounts = accounts.length;
          int totalAmount = 0;
          for (var doc in accounts) {
            final data = doc.data() as Map<String, dynamic>;
            final amount = data['amount'];
            if (amount is int) {
              totalAmount += amount;
            } else if (amount is String) {
              totalAmount += int.tryParse(amount) ?? 0;
            }
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Accounts: $totalAccounts',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Total Amount: Rs. $totalAmount',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: accounts.length,
                  itemBuilder: (context, index) {
                    final data = accounts[index].data() as Map<String, dynamic>;
                    return ListTile(
                      leading:
                          data['logo'] != null &&
                              data['logo'].toString().isNotEmpty
                          ? Image.asset(
                              data['logo'],
                              width: 48,
                              height: 48,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.broken_image),
                            )
                          : const Icon(Icons.account_balance),
                      title: Text(data['title']?.toString() ?? 'No Title'),
                      subtitle: Text(data['name']?.toString() ?? ''),
                      trailing: data['amount'] != null
                          ? Text('Rs. ${data['amount']}')
                          : null,
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
