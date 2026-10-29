import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'analytics_calculator.dart';

/// Reads the same locally persisted lists the HomeBloc reads, so analytics
/// works fully offline and always reflects the data on this device.
class AnalyticsRepository {
  const AnalyticsRepository();

  Future<String> currentUuid() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  Future<AnalyticsRawData> load(String uuid) async {
    final prefs = await SharedPreferences.getInstance();

    List<Map<String, dynamic>> readList(String key) {
      final encoded = prefs.getString(key);
      if (encoded == null || encoded.isEmpty) return const [];
      try {
        final decoded = jsonDecode(encoded);
        if (decoded is! List) return const [];
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } catch (_) {
        return const [];
      }
    }

    if (uuid.isEmpty) {
      return const AnalyticsRawData();
    }

    return AnalyticsRawData(
      accounts: readList('account_key$uuid'),
      expenses: readList('expense_key$uuid'),
      savings: readList('savings_key_$uuid'),
      payables: readList('payable_key$uuid'),
      receivables: readList('receivable_key$uuid'),
      thirdPartyLedger: readList('third_party_ledger_key_$uuid'),
    );
  }
}
