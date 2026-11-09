import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_expense_app/home/bloc/home_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/connectivity'),
    (call) async => <String>[],
  );

  const stamp = '2026-11-07T19:52:00.000';

  Future<HomeBloc> loadBloc() async {
    SharedPreferences.setMockInitialValues({
      'token': 'test-user',
      'account_keytest-user': jsonEncode([]),
      'expense_keytest-user': jsonEncode([]),
      'savings_key_test-user': jsonEncode([
        {
          'id': '111',
          'name': 'Gold',
          'logo': 'assets/images/banks/gold.png',
          'title': 'Gold',
          'holdingType': 'gold',
          'grams': 10.0,
          'weightUnit': 'g',
          'karat': 24,
          'buyingPricePkr': 200000.0,
          'buyingRate24kPerGramPkr': 20000.0,
          'goldRate24kPerGramPkr': 0.0,
          'amount': 200000,
          'date': '01-January-2026',
          'time': '08:00 am',
        },
      ]),
    });

    final bloc = HomeBloc();
    bloc.add(OnPageLoadEvents());
    await Future.delayed(const Duration(milliseconds: 500));
    return bloc;
  }

  Map<String, dynamic> goldRow(HomeBloc bloc) =>
      bloc.state.savingsList.firstWhere((row) => row['holdingType'] == 'gold');

  void send(HomeBloc bloc, {double rate = 0, String? rateFetchedAt}) {
    bloc.add(
      UpdateGoldHolding(
        savingsId: '111',
        grams: 10,
        karat: 24,
        buyingRate24kPerGramPkr: 20000,
        buyingPricePkr: 200000,
        sellingRate24kPerGramPkr: rate,
        rateFetchedAt: rateFetchedAt,
      ),
    );
  }

  test(
    'the live rate stamp survives later edits and dies on a typed rate',
    () async {
      final bloc = await loadBloc();

      send(bloc, rate: 36445.6, rateFetchedAt: stamp);
      await Future.delayed(const Duration(milliseconds: 300));
      expect(goldRow(bloc)['goldRateFetchedAt'], stamp);

      send(bloc, rate: 36445.6);
      await Future.delayed(const Duration(milliseconds: 300));
      expect(
        goldRow(bloc)['goldRateFetchedAt'],
        stamp,
        reason: 'a weight or karat edit must not lose the live rate stamp',
      );

      send(bloc, rate: 35000, rateFetchedAt: '');
      await Future.delayed(const Duration(milliseconds: 300));
      expect(
        goldRow(bloc).containsKey('goldRateFetchedAt'),
        isFalse,
        reason: 'a hand-typed rate is not a live rate',
      );

      bloc.close();
    },
  );

  test(
    'refreshing the live rate revalues every gold holding at once',
    () async {
      final bloc = await loadBloc();

      bloc.add(UpdateAllGoldRates(rupeesPer24kGram: 36445.6, fetchedAt: stamp));
      await Future.delayed(const Duration(milliseconds: 300));

      final gold = goldRow(bloc);
      expect(gold['goldRate24kPerGramPkr'], 36445.6);
      expect(gold['goldRateFetchedAt'], stamp);
      expect(gold['amount'], (10 * 36445.6).round());
      expect(
        gold['buyingPricePkr'],
        200000.0,
        reason: 'a live rate changes today\'s value, never what was paid',
      );

      bloc.close();
    },
  );
}
