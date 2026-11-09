import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_expense_app/custom_widgets/custom_widgets.dart';
import 'package:flutter_expense_app/home/ui/screens/gold_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Map<String, dynamic>> _storedGold() async {
  final prefs = await SharedPreferences.getInstance();
  final stored = (jsonDecode(prefs.getString('savings_key_test-user')!) as List)
      .cast<Map<String, dynamic>>();
  return stored.firstWhere((row) => row['holdingType'] == 'gold');
}

void main() {
  Future<void> pumpGoldPage(WidgetTester tester, List<dynamic> savings) async {
    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      'account_keytest-user': jsonEncode([]),
      'expense_keytest-user': jsonEncode([]),
      'savings_key_test-user': jsonEncode(savings),
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: GoldPage()));
    await tester.pumpAndSettle(const Duration(milliseconds: 800));
  }

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.text('Add Gold'));
    await tester.pumpAndSettle();
  }

  Future<void> pickDropdown(WidgetTester tester, String label) async {
    await tester.tap(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(DropdownButtonFormField<String>),
          )
          .first,
    );
    await tester.pumpAndSettle();
    // The menu opens in its own overlay, so the last match is the option row.
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> submit(
    WidgetTester tester, {
    String? unit,
    required String weight,
    required String price,
    String? rate,
    String? buttonLabel,
  }) async {
    if (unit != null) await pickDropdown(tester, unit);

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), weight);
    await tester.enterText(fields.at(1), price);
    if (rate != null) await tester.enterText(fields.at(2), rate);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(buttonLabel ?? 'Add'),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 800));
  }

  testWidgets('empty gold page adds a holding as one compact row', (
    tester,
  ) async {
    await pumpGoldPage(tester, []);
    expect(find.textContaining('No gold yet'), findsOneWidget);

    await openDialog(tester);
    final dialog = find.byType(AlertDialog);
    for (final label in [
      'Weight (Grams)',
      'Buying price (Rs)',
      'Selling rate (Rs per gram 24K)',
      'Select Date',
    ]) {
      expect(
        find.descendant(of: dialog, matching: find.text(label)),
        findsOneWidget,
        reason: '$label is missing from the Add Gold dialog',
      );
    }

    final dateSelector = find.descendant(
      of: dialog,
      matching: find.byType(MyDateSelectorWidget),
    );
    expect(
      tester
          .widget<TextField>(
            find.descendant(of: dateSelector, matching: find.byType(TextField)),
          )
          .readOnly,
      isTrue,
      reason: 'the date comes from the picker, like every other dialog',
    );

    await tester.tap(
      find.descendant(
        of: dateSelector,
        matching: find.byIcon(Icons.calendar_today),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await tester.tap(
      find
          .textContaining(
            RegExp('cancel', caseSensitive: false),
            findRichText: true,
          )
          .last,
    );
    await tester.pumpAndSettle();

    await submit(tester, weight: '10', price: '200000');

    expect(find.text('10 g · 24K'), findsOneWidget);
    expect(find.text('Total Paid'), findsOneWidget);
    expect(find.text('Rs. 200,000'), findsNWidgets(2));
    expect(
      find.text('—'),
      findsNWidgets(2),
      reason: 'no rate yet, so both the rate cell and the row value are empty',
    );
    expect(dialog, findsNothing);

    final gold = await _storedGold();
    expect(gold['grams'], 10);
    expect(gold['weightUnit'], 'g');
    expect(gold['karat'], 24);
    expect(gold['buyingPricePkr'], 200000);
    expect(gold['amount'], 200000);
    expect(gold['date'], DateFormat('dd-MMMM-yyyy').format(DateTime.now()));

    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('tola row opens its own dialog and a selling rate revalues it', (
    tester,
  ) async {
    await pumpGoldPage(tester, []);
    await openDialog(tester);
    await submit(tester, unit: 'Tola', weight: '1', price: '180000');

    final created = await _storedGold();
    expect(created['weightUnit'], 'tola');
    expect(created['grams'], closeTo(11.6638038, 0.0001));
    expect(find.text('1 tola · 24K'), findsOneWidget);

    await tester.tap(find.text('1 tola · 24K'));
    await tester.pumpAndSettle();

    final sheet = find.ancestor(
      of: find.text('Pure gold'),
      matching: find.byType(BottomSheet),
    );
    expect(find.text('Pure gold'), findsOneWidget);
    expect(find.text('Rs. 180,000'), findsWidgets);
    expect(
      find.descendant(of: sheet, matching: find.text('—')),
      findsNWidgets(3),
      reason: 'an unrated holding has no rate, value or gain to show',
    );
    expect(find.text('Modify Gold'), findsNothing);

    await tester.tapAt(const Offset(540, 200));
    await tester.pumpAndSettle();

    await tester.fling(find.text('1 tola · 24K'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Modify Gold'), findsOneWidget);

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(fields.at(0)).controller!.text, '1');
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, '180,000');

    await submit(
      tester,
      weight: '1',
      price: '180000',
      rate: '14000',
      buttonLabel: 'Save',
    );

    final revalued = await _storedGold();
    expect(revalued['buyingPricePkr'], closeTo(180000, 0.001));
    expect(revalued['amount'], closeTo((11.6638038 * 14000).round(), 1));
    expect(find.text("Today's Value"), findsOneWidget);
    expect(
      find.text('Rs. 163,293'),
      findsNWidgets(2),
      reason: 'the summary figure and the row value are the same number',
    );
    expect(find.text('Loss'), findsOneWidget);
    expect(find.text('Rs. 16,707'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
  });
}
