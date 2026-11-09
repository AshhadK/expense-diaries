import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../../custom_widgets/home_icons.dart';
import '../../bloc/home_bloc.dart';

class InvestmentsPage extends StatefulWidget {
  const InvestmentsPage({super.key});

  @override
  State<InvestmentsPage> createState() => _InvestmentsPageState();
}

class _InvestmentsPageState extends State<InvestmentsPage>
    with SingleTickerProviderStateMixin {
  final HomeBloc homeBloc = HomeBloc();

  int? _expandedYear;
  String? _expandedMonthKey;
  bool _fiscal = false;
  static const List<String> _investmentTabs = ['All', 'Al Meezan', 'Pak Qatar'];
  static const Map<String, String> _investmentLogos = {
    'Al Meezan': 'assets/images/banks/almeezan.png',
    'Pak Qatar': 'assets/images/banks/pakqatar.png',
  };
  static final NumberFormat _money = NumberFormat('#,##0');
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
    _tabController = TabController(length: _investmentTabs.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        if (_tabController.indexIsChanging) {
          _expandedYear = null;
          _expandedMonthKey = null;
        }
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  static String _rs(int amount) => "Rs. ${_money.format(amount)}";

  // Pakistan fiscal year runs 1 July - 30 June
  int _groupYear(DateTime date) =>
      _fiscal ? (date.month >= 7 ? date.year : date.year - 1) : date.year;

  int _monthOrder(int month) => _fiscal ? (month + 6) % 12 : month - 1;

  int _monthYear(int groupYear, int month) =>
      _fiscal && month <= 6 ? groupYear + 1 : groupYear;

  String _groupLabel(int groupYear) => _fiscal
      ? 'FY $groupYear-${((groupYear + 1) % 100).toString().padLeft(2, '0')}'
      : '$groupYear';

  Widget _groupChip(String label, bool fiscal) {
    final selected = _fiscal == fiscal;
    final color = selected ? primaryColor : Colors.black38;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() {
        _fiscal = fiscal;
        _expandedYear = null;
        _expandedMonthKey = null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? primaryColor.withValues(alpha: 0.08) : null,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _groupingToggle() {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _groupChip('Calendar', false),
          const SizedBox(width: 8),
          _groupChip('Fiscal Year', true),
        ],
      ),
    );
  }

  static int _toInt(dynamic raw) => raw is int
      ? raw
      : raw is num
      ? raw.toInt()
      : int.tryParse(raw?.toString() ?? '') ?? 0;

  int calculateTotalAmount(List<Map<String, dynamic>> list) {
    int balance = 0;
    for (final account in list) {
      balance += _toInt(account['amount']);
    }
    return balance;
  }

  bool _isProfitLossEntry(Map<String, dynamic> item) {
    final title = (item['title']?.toString() ?? '').trim().toLowerCase();
    return title == 'profit' || title == 'loss';
  }

  int _sumProfitEntries(List<Map<String, dynamic>> list) {
    int sum = 0;
    for (final item in list) {
      final title = (item['title']?.toString() ?? '').trim().toLowerCase();
      if (title != 'profit') continue;
      final amount = _toInt(item['amount']);
      if (amount > 0) sum += amount;
    }
    return sum;
  }

  int _sumLossEntries(List<Map<String, dynamic>> list) {
    int sum = 0;
    for (final item in list) {
      final title = (item['title']?.toString() ?? '').trim().toLowerCase();
      if (title != 'loss') continue;
      final amount = _toInt(item['amount']);
      if (amount != 0) sum += amount.abs();
    }
    return sum;
  }

  int _sumPositiveNonProfit(List<Map<String, dynamic>> list) {
    int sum = 0;
    for (final item in list) {
      if (_isProfitLossEntry(item)) continue;
      final amount = _toInt(item['amount']);
      if (amount > 0) sum += amount;
    }
    return sum;
  }

  int _sumWithdrawnNonProfit(List<Map<String, dynamic>> list) {
    int sum = 0;
    for (final item in list) {
      if (_isProfitLossEntry(item)) continue;
      final amount = _toInt(item['amount']);
      if (amount < 0) sum += amount.abs();
    }
    return sum;
  }

  Widget _statCell(String label, int amount, Color color) {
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
            _rs(amount),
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

  Widget _statsCard(List<Widget> stats) {
    return BoxShadowWidget(
      boxShadowChild: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final stat in stats) ...[stat, const SizedBox(width: 8)],
          ],
        ),
      ),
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

  Future<void> _showEditInvestmentDialog(
    BuildContext context,
    Map<String, dynamic> item,
  ) async {
    final int currentAmount = _toInt(item['amount']);
    final bool isWithdrawal =
        currentAmount < 0 && (item['title']?.toString() ?? '') == 'Withdrawal';
    final isProfitLoss =
        (item['title']?.toString() ?? '') == 'Profit' ||
        (item['title']?.toString() ?? '') == 'Loss';

    final amountCtrl = TextEditingController(
      text: isWithdrawal
          ? currentAmount.abs().toString()
          : currentAmount.toString(),
    );
    final dateCtrl = TextEditingController(
      text: item['date']?.toString() ?? '',
    );
    final focusNode = FocusNode();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Investment Entry'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Title: ${item['title'] ?? ''}',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                'Account: ${item['name'] ?? ''}',
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                focusNode: focusNode,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: isWithdrawal
                      ? 'Withdrawal Amount'
                      : isProfitLoss
                      ? 'Amount'
                      : 'Investment Amount',
                  border: const OutlineInputBorder(),
                  prefixText: 'Rs. ',
                  helperText: isWithdrawal
                      ? 'Positive value (will be stored as negative)'
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              MyDateSelectorWidget(dateController: dateCtrl),
              const SizedBox(height: 12),
              Text(
                isProfitLoss
                    ? 'Edit: update amount for this entry'
                    : 'If amount is less than original, the difference will be refunded to the source account. If greater, source balance will be checked.',
                style: const TextStyle(fontSize: 11, color: Colors.black45),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (result != true) {
      amountCtrl.dispose();
      dateCtrl.dispose();
      focusNode.dispose();
      return;
    }
    final parsed = int.tryParse(amountCtrl.text.trim());
    final newDate = dateCtrl.text.trim();
    if (!context.mounted) {
      amountCtrl.dispose();
      dateCtrl.dispose();
      focusNode.dispose();
      return;
    }
    if (parsed == null || parsed <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: const Text('Enter a valid positive number'),
        ),
      );
      amountCtrl.dispose();
      dateCtrl.dispose();
      focusNode.dispose();
      return;
    }
    final newAmount = isWithdrawal ? -parsed : parsed;
    homeBloc.add(
      UpdateInvestmentEvent(
        originalEntry: item,
        updatedAmount: newAmount,
        updatedDate: newDate,
      ),
    );
    homeBloc.add(OnPageLoadEvents());
    Future.delayed(const Duration(milliseconds: 300), () {
      amountCtrl.dispose();
      dateCtrl.dispose();
      focusNode.dispose();
    });
  }

  Widget _entryTile(Map<String, dynamic> item) {
    final amount = _toInt(item['amount']);
    return Dismissible(
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          await _showEditInvestmentDialog(context, item);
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
      onDismissed: (direction) {
        if (direction == DismissDirection.startToEnd) {
          homeBloc.add(DeleteInvestmentAccount(item));
          homeBloc.add(OnPageLoadEvents());
        }
      },
      key: Key(item.toString()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: BoxShadowWidget(
          boxShadowChild: ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 2,
            ),
            leading: Icon(
              amount < 0 ? Icons.arrow_upward : Icons.arrow_downward,
              size: 18,
              color: amount < 0 ? errorRed : successGreen,
            ),
            title: Text(
              item['title']?.toString() ?? '',
              style: const TextStyle(
                fontFamily: 'Poppins',
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              "${item['date']} • ${item['name']}",
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
            trailing: Text(
              _rs(amount),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                color: amount < 0 ? errorRed : successGreen,
                fontSize: 13,
              ),
            ),
          ),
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
          "Investments".toUpperCase(),
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: primaryColor,
          tabs: _investmentTabs.map((name) => Tab(text: name)).toList(),
        ),
      ),
      body: BlocListener<HomeBloc, HomeState>(
        bloc: homeBloc,
        listenWhen: (prev, curr) =>
            prev.status != curr.status &&
            curr.status.isNotEmpty &&
            curr.message.isNotEmpty,
        listener: (context, state) {
          final color = state.status == 'error' ? errorRed : successGreen;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: color,
              content: Text(
                state.message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        },
        child: SingleChildScrollView(
          child: BlocBuilder<HomeBloc, HomeState>(
            bloc: homeBloc,
            builder: (context, state) {
              final selectedName = _investmentTabs[_tabController.index];
              final selectedLogo = selectedName == 'All'
                  ? ''
                  : (state.aggregatedInvestmentList
                            .firstWhere(
                              (a) =>
                                  (a['name']?.toString() ?? '') == selectedName,
                              orElse: () => {},
                            )['logo']
                            ?.toString() ??
                        (_investmentLogos[selectedName] ?? ''));
              final investments = selectedName == 'All'
                  ? List<Map<String, dynamic>>.from(state.investmentAccountList)
                  : state.investmentAccountList
                        .where(
                          (tx) =>
                              (tx['name']?.toString() ?? '') == selectedName,
                        )
                        .toList();

              final dateFormat = DateFormat('dd-MMMM-yyyy');

              int totalInvestment = calculateTotalAmount(investments);
              int totalProfitAmount = _sumProfitEntries(investments);
              int totalLossAmount = _sumLossEntries(investments);
              int totalInvestmentPrincipal =
                  totalInvestment - totalProfitAmount + totalLossAmount;

              Map<int, Map<int, List<Map<String, dynamic>>>>
              investmentsByYearAndMonth = {};

              for (var investment in investments) {
                try {
                  final dateValue = investment['date']?.toString();
                  if (dateValue == null || dateValue.isEmpty) continue;
                  DateTime date = dateFormat.parse(dateValue);
                  int year = _groupYear(date);
                  int month = date.month;

                  investmentsByYearAndMonth.putIfAbsent(year, () => {});
                  investmentsByYearAndMonth[year]!.putIfAbsent(month, () => []);
                  investmentsByYearAndMonth[year]![month]!.add(investment);
                } catch (e) {
                  debugPrint("Error parsing date: ${investment['date']} - $e");
                }
              }

              List<int> sortedYears = investmentsByYearAndMonth.keys.toList()
                ..sort((a, b) => b.compareTo(a));

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    if (selectedLogo.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 44,
                            height: 44,
                            child: Image.asset(
                              selectedLogo,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(
                                    Icons.help_outline,
                                    color: Colors.black54,
                                    size: 36,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            "$selectedName Investments",
                            style: TextStyle(
                              fontSize: 16,
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    // Hero summary: balance + key figures, always visible
                    BoxShadowWidget(
                      boxShadowChild: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Balance',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _rs(totalInvestment),
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: totalInvestment < 0
                                    ? errorRed
                                    : primaryColor,
                              ),
                            ),
                            const Divider(height: 24),
                            Row(
                              children: [
                                _statCell(
                                  'Invested',
                                  totalInvestmentPrincipal,
                                  Colors.black,
                                ),
                                const SizedBox(width: 8),
                                _statCell(
                                  'Profit',
                                  totalProfitAmount,
                                  successGreen,
                                ),
                                const SizedBox(width: 8),
                                _statCell('Loss', totalLossAmount, errorRed),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Actions
                    Row(
                      children: [
                        if (state.balanceValue != 0)
                          _actionButton(
                            icon: Icons.add_circle_outline,
                            label: 'Add Investment',
                            color: primaryColor,
                            onTap: () {
                              if (state.aggregatedAccountsList.isNotEmpty) {
                                homeBloc.add(
                                  OnChangedTransferFirstAccount(
                                    firstAccount:
                                        state.aggregatedAccountsList[0]['logo'],
                                  ),
                                );
                              }
                              if (selectedLogo.isNotEmpty) {
                                homeBloc.add(
                                  OnChangedTransferSecondAccount(
                                    secondAccount: selectedLogo,
                                  ),
                                );
                              } else if (state
                                  .aggregatedInvestmentList
                                  .isNotEmpty) {
                                homeBloc.add(
                                  OnChangedTransferSecondAccount(
                                    secondAccount: state
                                        .aggregatedInvestmentList[0]['logo'],
                                  ),
                                );
                              }
                              showAlertDialog(
                                context,
                                homeBloc,
                                "investment_transfer",
                              );
                            },
                          ),
                        _actionButton(
                          icon: Icons.money_off_outlined,
                          label: 'Withdraw',
                          color: errorRed,
                          onTap: () {
                            if (state.aggregatedInvestmentList.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: errorRed,
                                  content: const Text("Add investment first"),
                                ),
                              );
                              return;
                            }
                            homeBloc.add(
                              OnChangedTransferFirstAccount(
                                firstAccount: selectedLogo.isNotEmpty
                                    ? selectedLogo
                                    : state.aggregatedInvestmentList[0]['logo'],
                              ),
                            );
                            if (state.aggregatedAccountsList.isNotEmpty) {
                              homeBloc.add(
                                OnChangedTransferSecondAccount(
                                  secondAccount:
                                      state.aggregatedAccountsList[0]['logo'],
                                ),
                              );
                            }
                            showAlertDialog(
                              context,
                              homeBloc,
                              "withdraw_investments",
                            );
                          },
                        ),
                        _actionButton(
                          icon: Icons.swap_horiz,
                          label: 'Profit / Loss',
                          color: successGreen,
                          onTap: () {
                            showAlertDialog(context, homeBloc, "investments");
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _groupingToggle(),
                    const Padding(
                      padding: EdgeInsets.only(top: 6, bottom: 4),
                      child: Text(
                        'Tap a year or month to see details.\nSwipe an entry right to delete, left to edit.',
                        style: TextStyle(fontSize: 11, color: Colors.black45),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    // Year sections
                    ...sortedYears.map((year) {
                      List<int> monthsWithData =
                          investmentsByYearAndMonth[year]!.keys.toList()..sort(
                            (a, b) => _monthOrder(a).compareTo(_monthOrder(b)),
                          );

                      int yearTotalInvested = 0;
                      int yearTotalWithdrawn = 0;
                      int yearTotalProfit = 0;
                      int yearTotalLoss = 0;

                      investmentsByYearAndMonth[year]!.forEach((
                        month,
                        monthInvestments,
                      ) {
                        yearTotalProfit += _sumProfitEntries(monthInvestments);
                        yearTotalLoss += _sumLossEntries(monthInvestments);
                        yearTotalInvested += _sumPositiveNonProfit(
                          monthInvestments,
                        );
                        yearTotalWithdrawn += _sumWithdrawnNonProfit(
                          monthInvestments,
                        );
                      });
                      final yearNet = yearTotalInvested - yearTotalWithdrawn;
                      final yearExpanded = _expandedYear == year;

                      return Column(
                        key: Key('year-$year'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _expandedYear = yearExpanded ? null : year;
                                _expandedMonthKey = null;
                              });
                            },
                            child: BoxShadowWidget(
                              color: primaryColor,
                              boxShadowChild: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      _groupLabel(year),
                                      style: const TextStyle(
                                        fontSize: 17,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      "Net ${_rs(yearNet)}",
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      yearExpanded
                                          ? Icons.keyboard_arrow_up
                                          : Icons.keyboard_arrow_down,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (yearExpanded) ...[
                            const SizedBox(height: 8),
                            _statsCard([
                              _statCell(
                                'Invested',
                                yearTotalInvested,
                                Colors.black,
                              ),
                              _statCell(
                                'Withdrawn',
                                yearTotalWithdrawn,
                                Colors.black,
                              ),
                              _statCell(
                                'Profit',
                                yearTotalProfit,
                                successGreen,
                              ),
                              _statCell('Loss', yearTotalLoss, errorRed),
                            ]),
                            // Month sections
                            ...monthsWithData.map((month) {
                              List<Map<String, dynamic>> monthData =
                                  investmentsByYearAndMonth[year]![month]!;

                              int profitAmount = _sumProfitEntries(monthData);
                              int lossAmount = _sumLossEntries(monthData);
                              final investedAmount = _sumPositiveNonProfit(
                                monthData,
                              );
                              final withdrawnAmount = _sumWithdrawnNonProfit(
                                monthData,
                              );
                              final netAmount =
                                  investedAmount - withdrawnAmount;

                              String yearMonthKey = "$year-$month";
                              final monthExpanded =
                                  _expandedMonthKey == yearMonthKey;

                              return Padding(
                                key: Key(yearMonthKey),
                                padding: const EdgeInsets.only(
                                  top: 8,
                                  left: 10,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    BoxShadowWidget(
                                      boxShadowChild: InkWell(
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: () {
                                          setState(() {
                                            _expandedMonthKey = monthExpanded
                                                ? null
                                                : yearMonthKey;
                                          });
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.calendar_today_outlined,
                                                size: 16,
                                                color: primaryColor,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  "${state.monthNames[month - 1]} ${_monthYear(year, month)}",
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.black,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                _rs(netAmount),
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: netAmount < 0
                                                      ? errorRed
                                                      : successGreen,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                monthExpanded
                                                    ? Icons.keyboard_arrow_up
                                                    : Icons.keyboard_arrow_down,
                                                size: 20,
                                                color: primaryColor,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (monthExpanded) ...[
                                      const SizedBox(height: 8),
                                      _statsCard([
                                        _statCell(
                                          'Invested',
                                          investedAmount,
                                          Colors.black,
                                        ),
                                        _statCell(
                                          'Withdrawn',
                                          withdrawnAmount,
                                          Colors.black,
                                        ),
                                        _statCell(
                                          'Profit',
                                          profitAmount,
                                          successGreen,
                                        ),
                                        _statCell('Loss', lossAmount, errorRed),
                                      ]),
                                      const SizedBox(height: 8),
                                      ...monthData.map(_entryTile),
                                    ],
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      );
                    }),
                    const SizedBox(height: 30),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
