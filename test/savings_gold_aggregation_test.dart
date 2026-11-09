import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/ui/screens/savings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  Future<void> pumpSavingsPage(
    WidgetTester tester,
    List<Map<String, dynamic>> savings,
  ) async {
    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      'account_keytest-user': jsonEncode([]),
      'expense_keytest-user': jsonEncode([]),
      'savings_key_test-user': jsonEncode(savings),
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        // The fixed-size test font is wider than Poppins, which would wrap the
        // trailing column past its 56px tile height.
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(0.75)),
            child: const SavingsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 800));
  }

  Map<String, dynamic> gold({
    required String id,
    required int amount,
    required double grams,
  }) => {
    'id': id,
    'name': 'Gold',
    'logo': 'assets/images/banks/gold.png',
    'title': 'Gold',
    'holdingType': 'gold',
    'grams': grams,
    'weightUnit': 'g',
    'karat': 24,
    'buyingPricePkr': 200000.0,
    'goldRate24kPerGramPkr': 20000.0,
    'amount': amount,
    'date': '07-November-2026',
    'time': '08:00 am',
  };

  testWidgets('gold holdings collapse into one savings line with the total', (
    tester,
  ) async {
    await pumpSavingsPage(tester, [
      gold(id: '1', amount: 1994, grams: 10),
      gold(id: '2', amount: 4229, grams: 20),
      {
        'id': '3',
        'name': 'Cash',
        'logo': 'assets/images/banks/cash.png',
        'amount': 500,
        'date': '07-November-2026',
        'time': '09:00 am',
      },
    ]);

    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('Rs. 6223'), findsOneWidget);
    expect(find.text('Rs. 1994'), findsNothing);
    expect(find.text('Rs. 4229'), findsNothing);
    expect(
      find.text('Check in PKR'),
      findsNothing,
      reason: 'the merged line has no single holding to convert',
    );

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a single gold holding keeps its own convertible line', (
    tester,
  ) async {
    await pumpSavingsPage(tester, [gold(id: '1', amount: 1994, grams: 10)]);

    expect(find.text('Gold'), findsOneWidget);
    expect(find.text('Rs. 1994'), findsOneWidget);
    expect(find.text('Check in PKR'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
  });
}
