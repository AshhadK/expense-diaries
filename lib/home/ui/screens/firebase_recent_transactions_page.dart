import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FirebaseRecentTransactionsPage extends StatefulWidget {
  const FirebaseRecentTransactionsPage({super.key});

  @override
  State<FirebaseRecentTransactionsPage> createState() =>
      _FirebaseRecentTransactionsPageState();
}

class _FirebaseRecentTransactionsPageState
    extends State<FirebaseRecentTransactionsPage> {
  late Future<List<Map<String, dynamic>>> _transactionsFuture;
  String? _currentUid;
  String _sourceInfo = '';

  @override
  void initState() {
    super.initState();
    _transactionsFuture = _loadTransactions();
  }

  Future<List<Map<String, dynamic>>> _loadTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('token') ?? '';
    _currentUid = uid;
    if (uid.isEmpty) {
      _sourceInfo = 'No user token found in local storage.';
      return [];
    }

    final localDocs = await _loadLocalTransactions(uid);
    if (localDocs.isNotEmpty) {
      _sourceInfo = 'Loaded from local saved data.';
    } else {
      _sourceInfo = 'No local saved data found.';
    }

    return localDocs;
  }

  Future<List<Map<String, dynamic>>> _loadLocalTransactions(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final localKeys = <String, String>{
      'account_key$uid': 'Account',
      'expense_key$uid': 'Expense',
      'savings_key_$uid': 'Saving',
      'cards_key_$uid': 'Card',
      'third_party_ledger_key_$uid': 'Third Party',
    };
    final List<Map<String, dynamic>> localDocs = [];

    for (final entry in localKeys.entries) {
      final encoded = prefs.getString(entry.key);
      if (encoded == null || encoded.isEmpty) continue;
      try {
        final decoded = jsonDecode(encoded) as List<dynamic>;
        for (var i = 0; i < decoded.length; i++) {
          final element = decoded[i];
          if (element is Map<String, dynamic>) {
            localDocs.add({
              ...element,
              '_docId': 'local-${entry.key}-$i',
              '_collection': entry.key,
              '_type': entry.value,
            });
          } else if (element is Map) {
            localDocs.add({
              ...Map<String, dynamic>.from(element),
              '_docId': 'local-${entry.key}-$i',
              '_collection': entry.key,
              '_type': entry.value,
            });
          }
        }
      } catch (_) {
        // ignore malformed local JSON
      }
    }

    localDocs.sort((a, b) {
      final aValue = _parseDateTime(a);
      final bValue = _parseDateTime(b);
      if (aValue != bValue) {
        return bValue.compareTo(aValue);
      }
      return a['_docId']?.toString().compareTo(b['_docId']?.toString() ?? '') ??
          0;
    });

    return localDocs;
  }

  int _parseDateTime(Map<String, dynamic> item) {
    final dateValue = item['date']?.toString();
    final timeValue = item['time']?.toString();
    if (dateValue != null && dateValue.isNotEmpty) {
      try {
        final date =
            DateTime.tryParse(dateValue) ??
            DateTime.parse(_normalizeDate(dateValue));
        if (timeValue != null && timeValue.isNotEmpty) {
          final normalizedTime = _normalizeTime(timeValue);
          final timeParts = normalizedTime.split(':');
          if (timeParts.length >= 2) {
            final hour = int.tryParse(timeParts[0]) ?? 0;
            final minute = int.tryParse(timeParts[1]) ?? 0;
            return DateTime(
              date.year,
              date.month,
              date.day,
              hour,
              minute,
            ).millisecondsSinceEpoch;
          }
        }
        return date.millisecondsSinceEpoch;
      } catch (_) {
        return 0;
      }
    }
    return 0;
  }

  String _normalizeDate(String date) {
    // Convert common date format dd-MMMM-yyyy into a parseable ISO-style date.
    final parts = date.split('-');
    if (parts.length == 3) {
      final day = parts[0].padLeft(2, '0');
      final month = parts[1];
      final year = parts[2];
      try {
        final parsed = DateTime.parse('$year-${_monthNumber(month)}-$day');
        return parsed.toIso8601String();
      } catch (_) {
        return date;
      }
    }
    return date;
  }

  String _monthNumber(String monthName) {
    const months = {
      'January': '01',
      'February': '02',
      'March': '03',
      'April': '04',
      'May': '05',
      'June': '06',
      'July': '07',
      'August': '08',
      'September': '09',
      'October': '10',
      'November': '11',
      'December': '12',
    };
    return months[monthName] ?? '01';
  }

  String _normalizeTime(String time) {
    final cleaned = time.trim().toLowerCase();
    if (cleaned.contains('am') || cleaned.contains('pm')) {
      final date = DateTime.tryParse(
        '2000-01-01 ${cleaned.replaceAll(RegExp(r'\s+'), '')}',
      );
      if (date != null) {
        return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
      }
      final pattern = RegExp(r'(\d{1,2}):(\d{2})\s*(am|pm)');
      final match = pattern.firstMatch(cleaned);
      if (match != null) {
        var hour = int.parse(match.group(1)!);
        final minute = int.parse(match.group(2)!);
        final period = match.group(3)!;
        if (period == 'pm' && hour < 12) hour += 12;
        if (period == 'am' && hour == 12) hour = 0;
        return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
      }
    }
    return cleaned;
  }

  Map<String, String> _amountMeta(dynamic amount) {
    if (amount == null) {
      return {
        'raw': 'null',
        'type': 'null',
        'parsed': 'null',
        'status': 'missing',
      };
    }

    final rawValue = amount.toString();
    final type = amount.runtimeType;

    if (amount is int || amount is double) {
      return {
        'raw': rawValue,
        'type': type.toString(),
        'parsed': rawValue,
        'status': 'valid',
      };
    }

    if (amount is String) {
      final intParsed = int.tryParse(amount);
      if (intParsed != null) {
        return {
          'raw': rawValue,
          'type': 'String',
          'parsed': intParsed.toString(),
          'status': 'string->int',
        };
      }
      final doubleParsed = double.tryParse(amount);
      if (doubleParsed != null) {
        return {
          'raw': rawValue,
          'type': 'String',
          'parsed': doubleParsed.toString(),
          'status': 'string->double',
        };
      }
      return {
        'raw': rawValue,
        'type': 'String',
        'parsed': 'invalid',
        'status': 'invalid string',
      };
    }

    return {
      'raw': rawValue,
      'type': type.toString(),
      'parsed': rawValue,
      'status': 'unknown',
    };
  }

  Future<void> _refreshTransactions() async {
    setState(() {
      _transactionsFuture = _loadTransactions();
    });
  }

  Future<void> _deleteTransaction(Map<String, dynamic> item) async {
    final collection = item['_collection']?.toString() ?? '';
    final docId = item['_docId']?.toString();
    if (collection.isEmpty || docId == null) return;

    if (!docId.startsWith('local-$collection-')) return;

    final indexStr = docId.substring('local-$collection-'.length);
    final index = int.tryParse(indexStr);
    if (index == null) return;

    if (_currentUid == null || _currentUid!.isEmpty) return;

    final localKeys = <String, String>{
      'account_key$_currentUid': 'Account',
      'expense_key$_currentUid': 'Expense',
      'savings_key_$_currentUid': 'Saving',
      'cards_key_$_currentUid': 'Card',
      'third_party_ledger_key_$_currentUid': 'Third Party',
    };

    final prefs = await SharedPreferences.getInstance();
    String? encoded;

    for (final entry in localKeys.entries) {
      if (collection == entry.key) {
        encoded = prefs.getString(entry.key);
        if (encoded != null) {
          try {
            final decoded = jsonDecode(encoded) as List<dynamic>;
            if (index >= 0 && index < decoded.length) {
              decoded.removeAt(index);
              final updatedEncoded = jsonEncode(decoded);
              await prefs.setString(entry.key, updatedEncoded);
              await _refreshTransactions();
            }
            return;
          } catch (e) {
            debugPrint('Error deleting transaction: $e');
            return;
          }
        }
        return;
      }
}
  }

  Future<void> _updateTransaction(
    Map<String, dynamic> item,
    Map<String, dynamic> updatedData,
  ) async {
    final collection = item['_collection']?.toString() ?? '';
    final docId = item['_docId']?.toString();
    if (collection.isEmpty ||
        docId == null ||
        !docId.startsWith('local-$collection-'))
      return;

    final indexStr = docId.substring('local-$collection-'.length);
    final index = int.tryParse(indexStr);
    if (index == null) return;

    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(collection);
    if (encoded == null) return;

    try {
      final decoded = jsonDecode(encoded) as List<dynamic>;
      if (index < decoded.length) {
        final original = decoded[index] as Map<String, dynamic>;
        decoded[index] = {...original, ...updatedData};
        final updatedEncoded = jsonEncode(decoded);
        await prefs.setString(collection, updatedEncoded);
        await _refreshTransactions();
      }
    } catch (_) {
      // ignore
    }
  }

  Future<void> _showEditDialog(Map<String, dynamic> item) async {
    final fieldKeys = item.keys
        .where((key) => !key.startsWith('_') && item[key] != null)
        .toList();

    final controllers = <String, TextEditingController>{};
    for (var key in fieldKeys) {
      controllers[key] = TextEditingController(text: item[key].toString());
    }

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit ${item['_type'] ?? 'Transaction'}'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: fieldKeys.map((key) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: controllers[key],
                    decoration: InputDecoration(
                      labelText: key,
                      border: const OutlineInputBorder(),
                    ),
                    keyboardType: key == 'amount'
                        ? TextInputType.number
                        : TextInputType.text,
                  ),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updated = <String, dynamic>{};
                for (final key in fieldKeys) {
                  final value = controllers[key]!.text.trim();
                  if (value.isNotEmpty) {
                    if (key == 'amount') {
                      updated[key] =
                          int.tryParse(value) ??
                          double.tryParse(value) ??
                          value;
                    } else {
                      updated[key] = value;
                    }
                  }
                }
                Navigator.of(context).pop();
                await _updateTransaction(item, updated);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTransactionTile(Map<String, dynamic> item) {
    final title =
        item['name']?.toString() ??
        item['title']?.toString() ??
        item['_type']?.toString() ??
        'Transaction';
    final amount = item['amount'];
    final amountMeta = _amountMeta(amount);
    final collection = item['_collection']?.toString() ?? '';
    final type = item['_type']?.toString() ?? '';
    final date = item['date']?.toString() ?? '';
    final time = item['time']?.toString() ?? '';
    final subtitleLines = <String>[];
    if (collection.isNotEmpty) subtitleLines.add(collection);
    if (date.isNotEmpty) subtitleLines.add(date);
    if (time.isNotEmpty) subtitleLines.add(time);
    if (type.isNotEmpty) subtitleLines.add(type);
    subtitleLines.add('amount=${amountMeta['raw']} (${amountMeta['type']})');
    subtitleLines.add(
      'parsed=${amountMeta['parsed']} [${amountMeta['status']}]',
    );
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitleLines.join('\n')),
      isThreeLine: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (amount != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                amountMeta['status'] == 'invalid string'
                    ? 'invalid amount'
                    : amount.toString(),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: amountMeta['status'] == 'invalid string'
                      ? Colors.red
                      : null,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.blue),
            tooltip: 'Edit transaction',
            onPressed: () => _showEditDialog(item),
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            tooltip: 'Delete transaction',
            onPressed: () async {
              final shouldDelete = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete Transaction'),
                  content: const Text('Delete this local transaction?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (shouldDelete == true) {
                await _deleteTransaction(item);
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase Recent Transactions'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshTransactions,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.sort, size: 16, color: Colors.black54),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sorted descending by date/time. Amount raw type and parsed value shown for each record.',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ),
                  ],
                ),
                if (_sourceInfo.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    _sourceInfo,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _transactionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  );
                }

                if (_currentUid == null || _currentUid!.isEmpty) {
                  return const Center(
                    child: Text(
                      'No Firebase user token found. Please login and try again.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final transactions = snapshot.data ?? [];
                if (transactions.isEmpty) {
                  return const Center(
                    child: Text(
                      'No Firebase transactions found for this user.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final zeroAmountTransactions = transactions.where((item) {
                  final amt = item['amount'];
                  if (amt is int) return amt == 0;
                  if (amt is double) return amt == 0;
                  if (amt is String) {
                    final parsed = int.tryParse(amt) ?? double.tryParse(amt);
                    return parsed == 0;
                  }
                  return false;
                }).toList();

                return ListView(
                  children: [
                    Container(
                      width: double.infinity,
                      color: Colors.orange.withOpacity(0.08),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text(
                        zeroAmountTransactions.isEmpty
                            ? 'No zero amount records'
                            : 'Showing ${zeroAmountTransactions.length} zero amount record(s)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: zeroAmountTransactions.isEmpty
                              ? Colors.black54
                              : Colors.orange,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    if (zeroAmountTransactions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: Text(
                            'No zero amounts found',
                            style: TextStyle(color: Colors.black54),
                          ),
                        ),
                      )
                    else
                      ...zeroAmountTransactions
                          .map((item) => _buildTransactionTile(item))
                          .toList(),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
