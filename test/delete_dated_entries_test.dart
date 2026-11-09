import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  // HomeBloc checks connectivity on construction, which has no plugin
  // implementation under test.
  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  test(
    'deleting a day removes both sides of its transfers and restores them',
    () async {
      final today = DateFormat('dd-MMMM-yyyy').format(DateTime.now());
      const oldDate = '01-January-2026';

      List<Map<String, dynamic>> rows() => [
        {
          'name': 'Bank Al Habib',
          'title': 'Salary Cr',
          'amount': 5000,
          'date': oldDate,
          'time': '09:00 AM',
        },
        {
          'name': 'Bank Al Habib',
          'title': 'Received from Pak Qatar',
          'amount': 320000,
          'date': today,
          'time': '11:00 AM',
        },
        {
          'name': 'Pak Qatar',
          'title': 'Withdrawal',
          'amount': -320000,
          'category': 'investment',
          'date': today,
          'time': '11:00 AM',
        },
        {
          'name': 'Bank Al Habib',
          'title': 'Received from Al Meezan',
          'amount': 100500,
          'date': today,
          'time': '11:05 AM',
        },
        {
          'name': 'Al Meezan',
          'title': 'Withdrawal',
          'amount': -100500,
          'category': 'investment',
          'date': today,
          'time': '11:05 AM',
        },
        {
          'name': 'Bank Al Habib',
          'title': 'Dinner',
          'amount': -1000,
          'date': today,
          'time': '08:00 PM',
        },
      ];

      SharedPreferences.setMockInitialValues({
        'token': 'bulk-user',
        'account_keybulk-user': jsonEncode(rows()),
        'expense_keybulk-user': jsonEncode([
          {
            'name': 'Food',
            'title': 'Dinner',
            'amount': 1000,
            'account': 'Bank Al Habib',
            'date': today,
            'time': '08:00 PM',
          },
          {
            'name': 'Food',
            'title': 'Lunch',
            'amount': 500,
            'account': 'Bank Al Habib',
            'date': oldDate,
            'time': '01:00 PM',
          },
        ]),
        'payable_keybulk-user': jsonEncode([]),
        'receivable_keybulk-user': jsonEncode([]),
        'recovery_bahl_almeezan_60000_20260922_v2': true,
        'correction_bahl_payables_10500': true,
        'correction_bahl_recovery_60000_20261015': true,
        'correction_bahl_phantom_60000_20261015_v3': true,
        'correction_bahl_phantom_60000_20261015_v4': true,
        'correction_mom_payable_16000': true,
        'correction_pakqatar_inout_10000_v6': true,
      });

      Future<List<Map<String, dynamic>>> storedAccounts() async {
        final prefs = await SharedPreferences.getInstance();
        return (jsonDecode(prefs.getString('account_keybulk-user')!) as List)
            .cast<Map<String, dynamic>>();
      }

      Future<List<dynamic>> storedExpenses() async {
        final prefs = await SharedPreferences.getInstance();
        return jsonDecode(prefs.getString('expense_keybulk-user')!) as List;
      }

      final bloc = HomeBloc();
      bloc.add(OnPageLoadEvents());
      await Future.delayed(const Duration(milliseconds: 600));

      bloc.add(DeleteDatedEntriesEvent(date: today));
      await Future.delayed(const Duration(milliseconds: 800));

      final afterDelete = await storedAccounts();
      final bankBalance = afterDelete
          .where((row) => row['name'] == 'Bank Al Habib')
          .fold<int>(0, (sum, row) => sum + (row['amount'] as int));

      expect(
        afterDelete.length,
        1,
        reason: 'only the old-dated row may survive',
      );
      expect(bankBalance, 5000);
      expect(await storedExpenses(), hasLength(1));

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(datedEntriesUndoKey(today, 'accounts')),
        isNotNull,
        reason: 'deleted rows were not kept for undo',
      );

      bloc.add(RestoreDatedEntriesEvent(date: today));
      await Future.delayed(const Duration(milliseconds: 800));

      final afterRestore = await storedAccounts();
      final restoredBank = afterRestore
          .where((row) => row['name'] == 'Bank Al Habib')
          .fold<int>(0, (sum, row) => sum + (row['amount'] as int));

      expect(afterRestore.length, rows().length);
      expect(restoredBank, 5000 + 320000 + 100500 - 1000);
      expect(await storedExpenses(), hasLength(2));
      expect(prefs.getString(datedEntriesUndoKey(today, 'accounts')), isNull);

      await bloc.close();
    },
  );
}
