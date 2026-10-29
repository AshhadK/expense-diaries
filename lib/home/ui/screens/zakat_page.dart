import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../bloc/home_bloc.dart';
import '../../../zakat/zakat_calculator.dart';

class ZakatPage extends StatefulWidget {
  const ZakatPage({super.key});

  @override
  State<ZakatPage> createState() => _ZakatPageState();
}

class _ZakatPageState extends State<ZakatPage> {
  final HomeBloc homeBloc = HomeBloc();

  static final NumberFormat _money = NumberFormat('#,##0');
  static const double _troyOuncesPerGram = 1 / 31.1034768;

  double _goldRate = 0; // 24K, Rs per gram
  double _silverRate = 0; // Rs per gram
  String _ratesAt = '';
  bool _fetchingRates = false;

  ZakatResult? _cachedResult;
  String _cachedKey = '';

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
    _loadSavedRates();
  }

  @override
  void dispose() {
    homeBloc.close();
    super.dispose();
  }

  String _key(String name, String uuid) => 'zakat_$name$uuid';

  Future<void> _loadSavedRates() async {
    final prefs = await SharedPreferences.getInstance();
    final uuid = prefs.getString('token') ?? '';
    if (!mounted) return;
    setState(() {
      _goldRate = prefs.getDouble(_key('gold_rate_', uuid)) ?? 0;
      _silverRate = prefs.getDouble(_key('silver_rate_', uuid)) ?? 0;
      final fetchedAt = prefs.getString(_key('rates_at_', uuid)) ?? '';
      _ratesAt = fetchedAt;
    });
  }

  Future<void> _saveRates({
    required double gold,
    required double silver,
    required String stamp,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final uuid = prefs.getString('token') ?? '';
    await prefs.setDouble(_key('gold_rate_', uuid), gold);
    await prefs.setDouble(_key('silver_rate_', uuid), silver);
    await prefs.setString(_key('rates_at_', uuid), stamp);
    if (!mounted) return;
    setState(() {
      _goldRate = gold;
      _silverRate = silver;
      _ratesAt = stamp;
    });
  }

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Metal prices in USD per troy ounce, then USD to PKR.
  Future<void> _fetchRates() async {
    if (_fetchingRates) return;
    setState(() => _fetchingRates = true);

    final metals = await _getJson(
      Uri.parse('https://data-asg.goldprice.org/dbXRates/USD'),
    );
    double? goldUsdPerOunce;
    double? silverUsdPerOunce;
    final items = metals?['items'];
    if (items is List && items.isNotEmpty && items.first is Map) {
      final item = items.first as Map;
      goldUsdPerOunce = (item['goldPrice'] as num?)?.toDouble();
      silverUsdPerOunce = (item['silverPrice'] as num?)?.toDouble();
    }

    final fx = await _getJson(
      Uri.parse('https://open.er-api.com/v6/latest/USD'),
    );
    final rates = fx?['rates'];
    final usdToPkr = rates is Map ? (rates['PKR'] as num?)?.toDouble() : null;

    if (goldUsdPerOunce == null ||
        silverUsdPerOunce == null ||
        usdToPkr == null ||
        usdToPkr <= 0) {
      if (!mounted) return;
      setState(() => _fetchingRates = false);
      _showMessage('Rates not fetched. Enter them manually.', errorRed);
      return;
    }

    final gold = goldUsdPerOunce * usdToPkr * _troyOuncesPerGram;
    final silver = silverUsdPerOunce * usdToPkr * _troyOuncesPerGram;
    final stamp = DateFormat('dd-MMMM-yyyy hh:mm a').format(DateTime.now());
    if (!mounted) return;
    setState(() => _fetchingRates = false);
    await _saveRates(gold: gold, silver: silver, stamp: stamp);
    _showMessage('Rates updated', successGreen);
  }

  void _showMessage(String text, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color,
        content: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  Future<void> _editRate({required bool gold}) async {
    final controller = TextEditingController(
      text: (gold ? _goldRate : _silverRate).toStringAsFixed(0),
    );
    final saved = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(gold ? '24K Gold, Rs per gram' : 'Silver, Rs per gram'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            prefixText: 'Rs. ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            onPressed: () {
              final value = double.tryParse(controller.text.trim());
              Navigator.pop(ctx, value);
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null || saved <= 0) return;
    await _saveRates(
      gold: gold ? saved : _goldRate,
      silver: gold ? _silverRate : saved,
      stamp: 'manual',
    );
  }

  static String _rs(int amount) => "Rs. ${_money.format(amount)}";

  static String _rs2(double amount) => "Rs. ${_money.format(amount.round())}";

  static String _date(DateTime? value) =>
      value == null ? '—' : DateFormat('dd-MMM-yyyy').format(value);

  /// Date parsing all rows is the costly part, so the result is cached against
  /// a cheap signature of the loaded lists.
  ZakatResult _zakatFor(HomeState state) {
    final key = _signature(state);
    final cached = _cachedResult;
    if (cached != null &&
        _cachedKey == key &&
        cached.today.day == DateTime.now().day) {
      return cached;
    }
    final rows = readZakatRows(
      accountRows: state.myAccounts,
      investmentRows: state.investmentAccountList,
      savingsRows: state.savingsList,
      receivableRows: state.accountsReceivable,
      payableRows: state.accountsPayable,
      goldRate24kPerGramPkr: _goldRate,
    );
    final result = computeZakat(
      rows: rows,
      goldRate24kPerGramPkr: _goldRate,
      silverRatePerGramPkr: _silverRate,
      today: DateTime.now(),
    );
    _cachedResult = result;
    _cachedKey = key;
    return result;
  }

  String _signature(HomeState state) {
    int sum(List<Map<String, dynamic>> list) {
      var total = 0;
      for (final row in list) {
        total += num.tryParse(row['amount']?.toString() ?? '')?.toInt() ?? 0;
      }
      return total;
    }

    return '${state.myAccounts.length}:${sum(state.myAccounts)}|'
        '${state.investmentAccountList.length}:${sum(state.investmentAccountList)}|'
        '${state.savingsList.length}:${sum(state.savingsList)}|'
        '${state.accountsReceivable.length}:${sum(state.accountsReceivable)}|'
        '${state.accountsPayable.length}:${sum(state.accountsPayable)}|'
        '$_goldRate:$_silverRate';
  }

  Widget _infoRow(
    String label,
    String value, {
    Color? color,
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: color ?? Colors.black54,
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: color ?? Colors.black,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratesCard(ZakatResult result) {
    return BoxShadowWidget(
      boxShadowChild: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.monitor_heart_outlined,
                  size: 16,
                  color: primaryColor,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Rates',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: _fetchingRates
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.refresh, size: 20, color: primaryColor),
                  onPressed: _fetchingRates ? null : _fetchRates,
                ),
              ],
            ),
            InkWell(
              onTap: () => _editRate(gold: true),
              child: _infoRow(
                '24K gold / gram',
                _goldRate > 0 ? _rs2(_goldRate) : 'set rate',
                color: _goldRate > 0 ? null : errorRed,
              ),
            ),
            InkWell(
              onTap: () => _editRate(gold: false),
              child: _infoRow(
                'Silver / gram',
                _silverRate > 0 ? _rs2(_silverRate) : 'set rate',
                color: _silverRate > 0 ? null : errorRed,
              ),
            ),
            if (_ratesAt.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _ratesAt,
                  style: const TextStyle(fontSize: 10, color: Colors.black45),
                ),
              ),
            const Divider(height: 18),
            _infoRow('Nisab (gold, 87.48 g)', _rs2(result.goldNisabPkr)),
            _infoRow('Nisab (silver, 612.36 g)', _rs2(result.silverNisabPkr)),
            _infoRow(
              'Applied nisab',
              result.nisabPkr > 0 ? _rs2(result.nisabPkr) : '—',
              bold: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _haawlCard(ZakatResult result) {
    return BoxShadowWidget(
      boxShadowChild: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              result.isObligatory
                  ? 'Zakat payable'
                  : result.isPendingYear
                  ? 'Zakat year running'
                  : 'Below nisab',
              style: TextStyle(
                fontSize: 13,
                color: result.isObligatory ? successGreen : Colors.black54,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              result.isObligatory
                  ? _rs(result.zakatDue)
                  : result.isPendingYear
                  ? _rs(result.zakatOnCurrentWealth)
                  : 'Rs. 0',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: result.isObligatory ? primaryColor : Colors.black38,
              ),
            ),
            const Divider(height: 22),
            _infoRow('Nisab complete on', _date(result.nisabReachedOn)),
            _infoRow('Zakat due on', _date(result.dueDate)),
            if (result.isPendingYear)
              _infoRow('Days left', '${result.daysToDue}'),
            if (result.completedYears > 1)
              _infoRow('Years completed', '${result.completedYears}'),
            if (result.isObligatory) ...[
              _infoRow('Wealth on due date', _rs(result.balanceOnDueDate)),
              _infoRow('Rate', '2.5% (1/40)'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _breakdownCard(ZakatResult result) {
    int valueOf(ZakatBucket bucket) => result.buckets[bucket] ?? 0;

    final assetBuckets = [
      ZakatBucket.cash,
      ZakatBucket.investment,
      ZakatBucket.gold,
      ZakatBucket.currency,
      ZakatBucket.savings,
      ZakatBucket.receivable,
    ];

    return BoxShadowWidget(
      boxShadowChild: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Zakatable wealth today',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 6),
            for (final bucket in assetBuckets)
              _infoRow(
                zakatBucketLabels[bucket]!,
                _rs(valueOf(bucket)),
                color: valueOf(bucket) == 0 ? Colors.black38 : null,
              ),
            _infoRow(
              zakatBucketLabels[ZakatBucket.payable]!,
              _rs(valueOf(ZakatBucket.payable)),
              color: valueOf(ZakatBucket.payable) == 0
                  ? Colors.black38
                  : errorRed,
            ),
            const Divider(height: 18),
            _infoRow('Net', _rs(result.netNow), bold: true),
            _infoRow('2.5% of net', _rs(result.zakatOnCurrentWealth)),
            const SizedBox(height: 4),
            const Text(
              'Gold and foreign currency are valued at the current rate for the '
              'whole year. Third-party money and your own house, car, clothes '
              'and tools are not counted.',
              style: TextStyle(fontSize: 10, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Zakat".toUpperCase(),
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: BlocBuilder<HomeBloc, HomeState>(
        bloc: homeBloc,
        builder: (context, state) {
          final result = _zakatFor(state);
          final needsRate = _goldRate <= 0 || _silverRate <= 0;
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (needsRate)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BoxShadowWidget(
                      color: primaryColor,
                      boxShadowChild: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Text(
                          'Set the gold and silver rate to work out nisab.',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                _haawlCard(result),
                const SizedBox(height: 12),
                _ratesCard(result),
                const SizedBox(height: 12),
                _breakdownCard(result),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
