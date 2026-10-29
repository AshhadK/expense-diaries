import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CompareCollectionsPage extends StatefulWidget {
  const CompareCollectionsPage({super.key});

  @override
  State<CompareCollectionsPage> createState() => _CompareCollectionsPageState();
}

class _CompareCollectionsPageState extends State<CompareCollectionsPage> {
  String result = '';
  bool isLoading = false;

  final String collectionA =
      'backup_expenses_key_YXNoaGFkLmsyQGdtYWlsLmNvbTphc2hoYWRLaGFuMjM='; // ✅ change this if needed
  final String collectionB =
      'imported_expenses_20250721_123507_1753083307501'; // ✅ your imported collection

  @override
  void initState() {
    super.initState();
    compareCollections();
  }

  Future<void> compareCollections() async {
    setState(() {
      isLoading = true;
      result = '';
    });

    final firestore = FirebaseFirestore.instance;
    final snapshotA = await firestore.collection(collectionA).get();
    final snapshotB = await firestore.collection(collectionB).get();

    int matched = 0;
    int notMatched = 0;

    String compareLog = '';

    final listA = snapshotA.docs;
    final listB = snapshotB.docs;

    final minLength = listA.length < listB.length ? listA.length : listB.length;

    for (int i = 0; i < minLength; i++) {
      final dataA = listA[i].data();
      final dataB = listB[i].data();

      final diff = compareMaps(dataA, dataB);

      if (diff.isEmpty) {
        matched++;
      } else {
        notMatched++;
        compareLog += '\n\n🔴 Mismatch at index $i:\n${diff.join("\n")}';
      }
    }

    setState(() {
      isLoading = false;
      result =
          '✅ Total documents compared: $minLength\n🟢 Matched: $matched\n🔴 Not Matched: $notMatched\n$compareLog';
    });
  }

  List<String> compareMaps(Map<String, dynamic> a, Map<String, dynamic> b) {
    List<String> differences = [];

    // Check missing or type mismatches from A → B
    for (var key in a.keys) {
      if (!b.containsKey(key)) {
        differences.add('Field "$key" missing in Collection B');
      } else if (a[key].runtimeType != b[key].runtimeType) {
        differences.add(
          'Field "$key" type mismatch: A=${a[key].runtimeType}, B=${b[key].runtimeType}',
        );
      }
    }

    // Check extra fields in B
    for (var key in b.keys) {
      if (!a.containsKey(key)) {
        differences.add('Field "$key" extra in Collection B');
      }
    }

    return differences;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Compare Collections")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Text(result),
            ),
    );
  }
}
