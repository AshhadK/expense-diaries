import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class FirebaseExpensesPage extends StatefulWidget {
  final String collectionName;
  const FirebaseExpensesPage({
    Key? key,
    this.collectionName = 'imported_expenses_20250718_015257_1752785577569',
  }) : super(key: key);

  @override
  State<FirebaseExpensesPage> createState() => _FirebaseExpensesPageState();
}

class _FirebaseExpensesPageState extends State<FirebaseExpensesPage> {
  final Map<String, Set<String>> _expandedCategories = {};

  Future<void> _deleteExpense(String docId) async {
    await FirebaseFirestore.instance
        .collection(widget.collectionName)
        .doc(docId)
        .delete();
    setState(() {});
  }

  Future<void> _bulkDeleteZeroExpenses() async {
    final snapshot = await FirebaseFirestore.instance
        .collection(widget.collectionName)
        .where('balance', isEqualTo: 0)
        .get();
    int deletedCount = 0;
    for (var doc in snapshot.docs) {
      await doc.reference.delete();
      deletedCount++;
    }
    setState(() {});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deletedCount > 0
              ? 'Deleted $deletedCount zero-balance expenses.'
              : 'No zero-balance expenses found.',
        ),
        backgroundColor: deletedCount > 0 ? Colors.green : Colors.orange,
      ),
    );
  }

  void _showBulkDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bulk Delete'),
        content: const Text(
          'Are you sure you want to delete all zero-balance expenses?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _bulkDeleteZeroExpenses();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }

  void _showZeroBalanceExpenses(List<QueryDocumentSnapshot> docs) {
    final zeroExpenses = docs
        .map(
          (doc) => {...(doc.data() as Map<String, dynamic>), '_docId': doc.id},
        )
        .where((data) {
          final balance = data['balance'];
          return (balance is int && balance == 0) ||
              (balance is String && int.tryParse(balance) == 0);
        })
        .toList();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return zeroExpenses.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24.0),
                child: Center(
                  child: Text(
                    'No zero-balance expenses found.',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
              )
            : ListView.builder(
                itemCount: zeroExpenses.length,
                itemBuilder: (context, index) {
                  final data = zeroExpenses[index];
                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: ListTile(
                      title: Text(
                        data['title']?.toString() ?? 'No Title',
                        style: const TextStyle(color: Colors.black),
                      ),
                      subtitle: Text(
                        'Category: ${data['name'] ?? ''}\nDate: ${data['date'] ?? ''}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        tooltip: 'Delete zero-balance expense',
                        onPressed: () async {
                          await _deleteExpense(data['_docId']);
                          Navigator.of(context).pop();
                        },
                      ),
                    ),
                  );
                },
              );
      },
    );
  }

  Map<String, Map<String, List<Map<String, dynamic>>>> _groupByMonthAndCategory(
    List<QueryDocumentSnapshot> docs,
  ) {
    final Map<String, Map<String, List<Map<String, dynamic>>>> grouped = {};
    final DateFormat inputFormat = DateFormat('dd-MMMM-yyyy');
    final DateFormat monthFormat = DateFormat('MMMM yyyy');
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      String? dateStr = data['date']?.toString();
      if (dateStr == null) continue;
      DateTime? date;
      try {
        date = inputFormat.parse(dateStr);
      } catch (_) {
        continue;
      }
      String monthKey = monthFormat.format(date);
      String category = data['name']?.toString() ?? 'Unknown';
      if (!grouped.containsKey(monthKey)) {
        grouped[monthKey] = {};
      }
      if (!grouped[monthKey]!.containsKey(category)) {
        grouped[monthKey]![category] = [];
      }
      grouped[monthKey]![category]!.add({...data, '_docId': doc.id});
    }
    // Sort months descending (latest first)
    final sorted = <String, Map<String, List<Map<String, dynamic>>>>{};
    final keys = grouped.keys.toList()
      ..sort((a, b) => monthFormat.parse(b).compareTo(monthFormat.parse(a)));
    for (var k in keys) {
      // Sort categories alphabetically
      final catMap = grouped[k]!;
      final sortedCatMap = <String, List<Map<String, dynamic>>>{};
      final catKeys = catMap.keys.toList()..sort();
      for (var cat in catKeys) {
        sortedCatMap[cat] = catMap[cat]!;
      }
      sorted[k] = sortedCatMap;
    }
    return sorted;
  }

  double _getCategoryTotal(List<Map<String, dynamic>> expenses) {
    double total = 0;
    for (var e in expenses) {
      final amount = e['amount'];
      if (amount is int) {
        total += amount;
      } else if (amount is String) {
        total += double.tryParse(amount) ?? 0;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'EXPENSES',
          style: TextStyle(
            color: Color(0xFF3159B6),
            fontWeight: FontWeight.w900,
            fontSize: 22,
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt, color: Colors.amber),
            tooltip: 'Show Zero Balance Expenses',
            onPressed: () async {
              final snapshot = await FirebaseFirestore.instance
                  .collection(widget.collectionName)
                  .get();
              _showZeroBalanceExpenses(snapshot.docs);
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep, color: Colors.red),
            tooltip: 'Bulk Delete Zero Expenses',
            onPressed: _showBulkDeleteDialog,
          ),
        ],
      ),
      body: FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance
            .collection(widget.collectionName)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: \\${snapshot.error}',
                style: TextStyle(color: Colors.red),
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No expenses found.',
                style: TextStyle(color: Colors.black54),
              ),
            );
          }
          final expenses = snapshot.data!.docs;

          // Group and calculate totals
          final grouped = _groupByMonthAndCategory(expenses);

          return ListView(
            children: grouped.entries.map((monthEntry) {
              final month = monthEntry.key;
              final categories = monthEntry.value;
              // Calculate month total
              double monthTotal = 0;
              for (var catList in categories.values) {
                monthTotal += _getCategoryTotal(catList);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  // Year header
                  Center(
                    child: Text(
                      DateTime.now().year.toString(),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3159B6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Month summary
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: const Icon(
                          Icons.arrow_upward,
                          color: Colors.red,
                          size: 32,
                        ),
                        title: Text(
                          month,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                        subtitle: const Text(
                          'Expense',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        trailing: Text(
                          '- Rs ${monthTotal.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Category cards
                  ...categories.entries.map((catEntry) {
                    final category = catEntry.key;
                    final catExpenses = catEntry.value;
                    final logo = catExpenses.isNotEmpty
                        ? catExpenses[0]['logo']
                        : null;
                    final catTotal = _getCategoryTotal(catExpenses);
                    final percent = monthTotal > 0
                        ? (catTotal / monthTotal * 100)
                        : 0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  Colors.orangeAccent.shade100,
                                  Colors.orange.shade400,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: logo != null && logo.toString().isNotEmpty
                                ? Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Image.asset(
                                      logo,
                                      fit: BoxFit.contain,
                                    ),
                                  )
                                : const Icon(
                                    Icons.category,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                          ),
                          title: Text(
                            category,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          subtitle: Text(
                            '${percent.toStringAsFixed(1)}%',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                            ),
                          ),
                          trailing: Text(
                            'Rs. ${catTotal.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          children: catExpenses.map((data) {
                            return ListTile(
                              contentPadding: const EdgeInsets.only(
                                left: 24,
                                right: 16,
                              ),
                              title: Text(
                                data['title']?.toString() ?? 'No Title',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black,
                                ),
                              ),
                              subtitle: Text(
                                data['date']?.toString() ?? '',
                                style: const TextStyle(color: Colors.black54),
                              ),
                              trailing: Text(
                                'Rs. ${data['amount']}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  }).toList(),
                ],
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
