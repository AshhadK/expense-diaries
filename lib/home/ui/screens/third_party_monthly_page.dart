import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../bloc/home_bloc.dart';

class ThirdPartyMonthlyPage extends StatefulWidget {
  const ThirdPartyMonthlyPage({super.key});

  @override
  State<ThirdPartyMonthlyPage> createState() => _ThirdPartyMonthlyPageState();
}

class _ThirdPartyMonthlyPageState extends State<ThirdPartyMonthlyPage> {
  final HomeBloc homeBloc = HomeBloc();
  final DateFormat _dateTimeFormat = DateFormat('dd-MMMM-yyyy hh:mm a');
  final DateFormat _monthLabelFormat = DateFormat('MMMM yyyy');
  String? _expandedYearMonth;

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
  }

  @override
  void dispose() {
    homeBloc.close();
    super.dispose();
  }

  int _int(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  String _string(dynamic value, {String fallback = ''}) {
    final s = value?.toString() ?? '';
    return s.isEmpty ? fallback : s;
  }

  DateTime? _parseDateTime(Map<String, dynamic> tx) {
    final date = _string(tx['date']);
    final time = _string(tx['time']);
    if (date.isEmpty || time.isEmpty) return null;
    try {
      return _dateTimeFormat.parse('$date $time');
    } catch (_) {
      return null;
    }
  }

  String _yearMonthKey(DateTime dt) => '${dt.year}-${dt.month}';

  String _yearMonthLabel(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return key;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (y == null || m == null) return key;
    return _monthLabelFormat.format(DateTime(y, m, 1));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        final ledger = state.thirdPartyLedger;

        final Map<String, List<Map<String, dynamic>>> byMonth = {};
        for (final e in ledger) {
          final dt = _parseDateTime(e);
          if (dt == null) continue;
          final key = _yearMonthKey(dt);
          (byMonth[key] ??= []).add(e);
        }

        final monthKeys = byMonth.keys.toList()
          ..sort((a, b) {
            final aParts = a.split('-');
            final bParts = b.split('-');
            final aY = int.tryParse(aParts.first) ?? 0;
            final aM = int.tryParse(aParts.length > 1 ? aParts[1] : '') ?? 0;
            final bY = int.tryParse(bParts.first) ?? 0;
            final bM = int.tryParse(bParts.length > 1 ? bParts[1] : '') ?? 0;
            if (aY != bY) return bY.compareTo(aY);
            return bM.compareTo(aM);
          });

        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: Text(
              'THIRD PARTY (MONTHLY)',
              style: TextStyle(
                color: primaryColor,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              homeBloc.add(OnPageLoadEvents());
              return Future.delayed(const Duration(milliseconds: 300));
            },
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                if (monthKeys.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Text(
                        'No third-party records yet',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                else
                  ...monthKeys.map((key) {
                    final entries = byMonth[key] ?? [];

                    int received = 0;
                    int spent = 0;
                    int returned = 0;
                    final Map<String, Map<String, int>> perPerson = {};

                    for (final e in entries) {
                      final person = _string(e['person']);
                      if (person.isEmpty) continue;
                      final type = _string(e['type']);
                      final amount = _int(e['amount']);

                      final agg = perPerson.putIfAbsent(person, () {
                        return {'received': 0, 'spent': 0, 'returned': 0};
                      });

                      if (type == 'fund_in') {
                        received += amount;
                        agg['received'] = (agg['received'] ?? 0) + amount;
                      } else if (type == 'expense') {
                        spent += amount;
                        agg['spent'] = (agg['spent'] ?? 0) + amount;
                      } else if (type == 'fund_out') {
                        returned += amount;
                        agg['returned'] = (agg['returned'] ?? 0) + amount;
                      }
                    }

                    final net = received - spent - returned;
                    final expanded = _expandedYearMonth == key;
                    final people = perPerson.keys.toList()..sort();

                    return Column(
                      children: [
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _expandedYearMonth = expanded ? null : key;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: BoxShadowWidget(
                              boxShadowChild: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _yearMonthLabel(key),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'Net: Rs. $net',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: net >= 0
                                                ? successGreen
                                                : errorRed,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (expanded)
                          Container(
                            margin: const EdgeInsets.only(bottom: 18),
                            child: BoxShadowWidget(
                              boxShadowChild: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  children: people.map((person) {
                                    final p = perPerson[person]!;
                                    final pr = p['received'] ?? 0;
                                    final ps = p['spent'] ?? 0;
                                    final po = p['returned'] ?? 0;
                                    final pNet = pr - ps - po;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              person,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            'Rs. $pNet',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: pNet >= 0
                                                  ? successGreen
                                                  : errorRed,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}
