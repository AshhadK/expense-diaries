import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_dialogs.dart';
import '../../bloc/home_bloc.dart';
import '../../gold_rate_service.dart';

class GoldPage extends StatefulWidget {
  const GoldPage({super.key});

  @override
  State<GoldPage> createState() => _GoldPageState();
}

class _GoldPageState extends State<GoldPage> {
  final HomeBloc homeBloc = HomeBloc();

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Gold".toUpperCase(),
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: GoldHoldingView(homeBloc: homeBloc),
    );
  }
}

/// Shared by the standalone page and the Gold tab of [HoldingsPage].
class GoldHoldingView extends StatefulWidget {
  final HomeBloc homeBloc;

  const GoldHoldingView({super.key, required this.homeBloc});

  @override
  State<GoldHoldingView> createState() => _GoldHoldingViewState();
}

class _GoldHoldingViewState extends State<GoldHoldingView> {
  HomeBloc get homeBloc => widget.homeBloc;

  bool _rateLoading = false;
  String _rateNote = '';

  static final NumberFormat _money = NumberFormat('#,##0');
  static final NumberFormat _grams = NumberFormat('#,##0.###');

  static double _num(dynamic raw) => raw is num
      ? raw.toDouble()
      : double.tryParse(raw?.toString() ?? '') ?? 0.0;

  static int _int(dynamic raw) => raw is int
      ? raw
      : raw is num
      ? raw.toInt()
      : int.tryParse(raw?.toString() ?? '') ?? 0;

  static String _str(dynamic raw) => raw?.toString() ?? '';

  static double _pureGrams(Map<String, dynamic> holding) =>
      _num(holding['grams']) * (_int(holding['karat']) / 24.0);

  static double _rate(Map<String, dynamic> holding) =>
      _num(holding['goldRate24kPerGramPkr']);

  static double _paid(Map<String, dynamic> holding) =>
      _num(holding['buyingPricePkr']) > 0
      ? _num(holding['buyingPricePkr'])
      : _pureGrams(holding) * _num(holding['buyingRate24kPerGramPkr']);

  static double _today(Map<String, dynamic> holding) =>
      _rate(holding) > 0 ? _pureGrams(holding) * _rate(holding) : 0;

  static String _rs(num value) => "Rs. ${_money.format(value.round())}";

  static const String _dash = '—';

  static String _weightText(Map<String, dynamic> holding) {
    final grams = _num(holding['grams']);
    return _str(holding['weightUnit']) == 'tola'
        ? '${_grams.format(grams / goldGramsPerTola)} tola'
        : '${_grams.format(grams)} g';
  }

  static String _stamp(dynamic raw) {
    final parsed = DateTime.tryParse(_str(raw));
    return parsed == null
        ? ''
        : DateFormat('dd-MMMM, hh:mm a').format(parsed.toLocal());
  }

  static String _title(Map<String, dynamic> holding) =>
      '${_weightText(holding)} · ${_int(holding['karat'])}K';

  List<Map<String, dynamic>> _goldHoldings(HomeState state) {
    return state.savingsList
        .where(
          (item) =>
              _str(item['holdingType']) == 'gold' && _num(item['grams']) > 0,
        )
        .toList();
  }

  Future<void> _refreshLiveRate() async {
    if (_rateLoading) return;
    setState(() {
      _rateLoading = true;
      _rateNote = '';
    });

    final rupeesPerGram = await GoldRateService.fetchRupeesPer24kGram();

    if (!mounted) return;
    setState(() {
      _rateLoading = false;
      _rateNote = rupeesPerGram == null ? 'Could not fetch the rate' : '';
    });
    if (rupeesPerGram == null) return;

    homeBloc.add(
      UpdateAllGoldRates(
        rupeesPer24kGram: rupeesPerGram,
        fetchedAt: DateTime.now().toIso8601String(),
      ),
    );
  }

  void _openDialog({Map<String, dynamic>? holding}) {
    showGoldDialog(context, homeBloc, holding: holding);
  }

  Widget _detailRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDetails(Map<String, dynamic> holding) {
    final paid = _paid(holding);
    final pure = _pureGrams(holding);
    final rate = _rate(holding);
    final today = _today(holding);
    final rated = today > 0;
    final gain = today - paid;
    final live = _stamp(holding['goldRateFetchedAt']);
    final deltaText = rated && paid > 0
        ? '${_rs(gain.abs())} (${(gain.abs() / paid * 100).toStringAsFixed(1)}%)'
        : rated
        ? _rs(gain.abs())
        : _dash;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: white,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _title(holding),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(),
              _detailRow('Pure gold', '${_grams.format(pure)} g', Colors.black),
              _detailRow('Paid', _rs(paid), Colors.black),
              _detailRow(
                'Paid per gram',
                pure > 0 ? '${_rs(paid / pure)}/g' : _dash,
                Colors.black,
              ),
              _detailRow(
                "Today's rate",
                rated
                    ? '${_rs(rate)}/g${live.isEmpty ? '' : ' · live'}'
                    : _dash,
                primaryColor,
              ),
              _detailRow(
                'Value today',
                rated ? _rs(today) : _dash,
                Colors.black,
              ),
              _detailRow(
                rated && gain < 0 ? 'Loss' : 'Gain',
                deltaText,
                !rated
                    ? Colors.black54
                    : gain >= 0
                    ? successGreen
                    : errorRed,
              ),
              _detailRow(
                'Date',
                _str(holding['date']).isEmpty ? _dash : _str(holding['date']),
                Colors.black,
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _actions() {
    return Row(
      children: [
        _actionButton(
          icon: Icons.add_circle_outline,
          label: 'Add Gold',
          color: primaryColor,
          onTap: _openDialog,
        ),
        _actionButton(
          icon: Icons.refresh,
          label: 'Live Rate',
          color: successGreen,
          onTap: _refreshLiveRate,
        ),
      ],
    );
  }

  Widget _statCell(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(List<Map<String, dynamic>> holdings) {
    var today = 0.0;
    var ratedPaid = 0.0;
    var totalPaid = 0.0;
    var rate = 0.0;
    for (final holding in holdings) {
      final paid = _paid(holding);
      totalPaid += paid;
      final value = _today(holding);
      if (value <= 0) continue;
      today += value;
      ratedPaid += paid;
      if (rate <= 0) rate = _rate(holding);
    }

    final rated = today > 0;
    final gain = today - ratedPaid;

    return BoxShadowWidget(
      boxShadowChild: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              rated ? "Today's Value" : 'Total Paid',
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _rs(rated ? today : totalPaid),
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: rated && gain < 0 ? errorRed : primaryColor,
              ),
            ),
            const SizedBox(width: double.infinity, child: Divider(height: 24)),
            Row(
              children: [
                _statCell('Paid', _rs(totalPaid), Colors.black),
                const SizedBox(width: 8),
                _statCell(
                  rated ? (gain >= 0 ? 'Gain' : 'Loss') : 'Gain',
                  rated ? _rs(gain.abs()) : _rs(0),
                  gain >= 0 ? successGreen : errorRed,
                ),
                const SizedBox(width: 8),
                _statCell(
                  'Rate',
                  rate > 0 ? '${_rs(rate)}/g' : '—',
                  primaryColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _entryTile(Map<String, dynamic> holding) {
    final paid = _paid(holding);
    final today = _today(holding);
    final rated = today > 0;
    final gain = today - paid;
    final date = _str(holding['date']);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('gold_${_str(holding['id'])}'),
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.endToStart) {
            _openDialog(holding: holding);
            return false;
          }
          return true;
        },
        background: Container(
          color: errorRed,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        secondaryBackground: Container(
          color: primaryColor,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Icon(Icons.edit, color: Colors.white),
        ),
        onDismissed: (_) =>
            homeBloc.add(RemoveSavingsAccount(account: holding)),
        child: BoxShadowWidget(
          boxShadowChild: ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 2,
            ),
            leading: Icon(
              rated
                  ? (gain >= 0 ? Icons.arrow_upward : Icons.arrow_downward)
                  : Icons.remove,
              size: 18,
              color: rated
                  ? (gain >= 0 ? successGreen : errorRed)
                  : Colors.black38,
            ),
            title: Text(
              _title(holding),
              style: const TextStyle(
                fontFamily: 'Poppins',
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              date,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
            trailing: Text(
              rated ? _rs(today) : '—',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: rated
                    ? (gain >= 0 ? successGreen : errorRed)
                    : Colors.black38,
              ),
            ),
            onTap: () => _showDetails(holding),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SingleChildScrollView(
            child: BlocBuilder<HomeBloc, HomeState>(
              bloc: homeBloc,
              builder: (context, state) {
                final holdings = _goldHoldings(state);

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      if (holdings.isNotEmpty) ...[
                        _summaryCard(holdings),
                        const SizedBox(height: 12),
                      ],
                      _actions(),
                      if (_rateNote.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _rateNote,
                            style: TextStyle(
                              fontSize: 11,
                              color: errorRed,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      if (holdings.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 20),
                          child: Text(
                            'No gold yet',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      const Padding(
                        padding: EdgeInsets.only(top: 10, bottom: 6),
                        child: Text(
                          'Tap for details · swipe left to edit, right to delete',
                          style: TextStyle(fontSize: 11, color: Colors.black45),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      ...holdings.map(_entryTile),
                      const SizedBox(height: 30),
                    ],
                  ),
                );
              },
            ),
          ),
          if (_rateLoading) const _RateLoadingOverlay(),
        ],
    );
  }
}

class _RateLoadingOverlay extends StatelessWidget {
  const _RateLoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return const Positioned.fill(
      child: ColoredBox(
        color: Color.fromARGB(150, 255, 255, 255),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
