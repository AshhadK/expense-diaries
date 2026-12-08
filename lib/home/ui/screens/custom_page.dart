import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_add_button.dart';
import '../../../custom_widgets/custom_dialogs.dart';
import '../../../custom_widgets/custom_widgets.dart';
import '../../bloc/home_bloc.dart';
import 'holdings_page.dart';
import 'home_page.dart';

class CustomPage extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> list;
  final int value;
  final Function onTap;
  final List<List<Color>>? gradientColorsList;
  final HomeBloc homeBloc;
  final void Function(Map<String, dynamic>) onDismissed;
  final Widget? header;

  const CustomPage({
    super.key,
    required this.title,
    required this.list,
    required this.value,
    required this.onTap,
    required this.homeBloc,
    this.gradientColorsList,
    required this.onDismissed,
    this.header,
  });

  @override
  CustomPageState createState() => CustomPageState();
}

class CustomPageState extends State<CustomPage> {
  String? selectedCategory;

  String _rowId(Map<String, dynamic> item) => item['id']?.toString() ?? '';

  int _amountOf(Map<String, dynamic> item) {
    final raw = item['amount'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  /// Gold and BC each open their own page; the value set there is what savings
  /// totals up, so the list is reloaded once that page closes.
  VoidCallback? _onRowTap(Map<String, dynamic> item) {
    if (widget.title != 'saving') {
      return () {
        widget.homeBloc.add(OnChangeExpenseType(expenseType: item["name"]));
      };
    }
    final holdingType = item['holdingType']?.toString() ?? '';
    if (holdingType != 'gold' && holdingType != 'bc') return null;
    return () async {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              HoldingsPage(initialTab: holdingType == 'bc' ? 1 : 0),
        ),
      );
      widget.homeBloc.add(ShowSavingsAccounts());
    };
  }

  List<Map<String, dynamic>> _displayList(List<Map<String, dynamic>> list) {
    if (widget.title != 'saving') return list;
    var display = _mergeHoldings(list, 'gold', minRows: 2);
    display = _mergeHoldings(display, 'bc', minRows: 1);
    return display;
  }

  List<Map<String, dynamic>> _mergeHoldings(
    List<Map<String, dynamic>> list,
    String holdingType, {
    required int minRows,
  }) {
    final holdings = list
        .where((item) => item['holdingType']?.toString() == holdingType)
        .toList();
    if (holdings.isEmpty || holdings.length < minRows) return list;

    final merged = Map<String, dynamic>.from(holdings.first)
      ..['amount'] = holdings.fold(0, (sum, item) => sum + _amountOf(item))
      ..['id'] = '';
    if (holdingType == 'bc') {
      merged['name'] = 'Committee';
      merged['logo'] = 'assets/images/banks/committee.png';
    }

    final display = <Map<String, dynamic>>[];
    var mergedShown = false;
    for (final item in list) {
      if (item['holdingType']?.toString() == holdingType) {
        if (!mergedShown) {
          display.add(merged);
          mergedShown = true;
        }
        continue;
      }
      display.add(item);
    }
    return display;
  }

  bool _isDeletable(Map<String, dynamic> item) {
    final name = item['name']?.toString() ?? '';
    if (name == 'Al Meezan' || name == 'Pak Qatar') return false;
    // The Gold row shown before any holding exists is not stored yet.
    return widget.title != 'saving' || _rowId(item).isNotEmpty;
  }

  Future<void> _onCheckInPkr(
    BuildContext context,
    HomeState state,
    Map<String, dynamic> item,
  ) async {
    if (!state.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('Connect to internet'),
        ),
      );
      return;
    }

    final holdingType = item['holdingType']?.toString() ?? '';
    final savingsId = item['id']?.toString() ?? '';
    if (holdingType.isEmpty || savingsId.isEmpty) return;

    if (holdingType == 'gold') {
      final rateController = TextEditingController();
      final double? rate = await showDialog<double>(
        context: context,
        barrierColor: const Color.fromARGB(220, 0, 0, 0),
        builder: (ctx) {
          return AlertDialog(
            backgroundColor: primaryColor,
            title: const Text(
              'Gold Rate (24K)',
              style: TextStyle(color: Colors.white),
            ),
            content: TextField(
              controller: rateController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'PKR per gram (24K)',
              ),
            ),
            actions: [
              SizedBox(
                width: 110,
                child: ElevatedButton(
                  onPressed: () {
                    final parsed = double.tryParse(rateController.text.trim());
                    Navigator.pop(ctx, parsed);
                  },
                  child: Text('Convert', style: TextStyle(color: primaryColor)),
                ),
              ),
              SizedBox(
                width: 110,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Cancel', style: TextStyle(color: primaryColor)),
                ),
              ),
            ],
          );
        },
      );
      if (rate == null || rate <= 0) return;
      widget.homeBloc.add(
        ConvertHoldingToPkr(savingsId: savingsId, goldRatePkrPerGram24k: rate),
      );
      return;
    }

    widget.homeBloc.add(ConvertHoldingToPkr(savingsId: savingsId));
  }

  Widget _trailingForItem(HomeState state, Map<String, dynamic> item) {
    final holdingType = item['holdingType']?.toString() ?? '';
    final int amount = _amountOf(item);

    if (widget.title == 'saving') {
      final savingsName = item["name"]?.toString() ?? '';
      final isInvestment =
          savingsName == 'Al Meezan' || savingsName == 'Pak Qatar';

      if (holdingType.isNotEmpty) {
        return SizedBox(
          width: 140,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount == 0 ? '-' : "Rs. $amount",
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  color: amount < 0 ? errorRed : successGreen,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              if (_rowId(item).isNotEmpty)
                InkWell(
                  onTap: () => _onCheckInPkr(context, state, item),
                  child: Text(
                    'Check in PKR',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        );
      } else {
        return SizedBox(
          width: 140,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "Rs. $amount",
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  color: successGreen,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              if (!isInvestment)
                InkWell(
                  onTap: () {
                    showWithdrawFromSavingsDialog(
                      context,
                      widget.homeBloc,
                      item,
                    );
                  },
                  child: Text(
                    'Withdraw',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        );
      }
    }

    return widget.title != 'expense'
        ? Text(
            "Rs. ${item["amount"]}",
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              color: successGreen,
              fontSize: 14,
            ),
          )
        : Text(
            "Rs. ${item["amount"]}",
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              color: errorRed,
              fontSize: 14,
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    final list = _displayList(widget.list);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "${widget.title.toUpperCase()}S",
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const HomePage()),
            );
          },
        ),
      ),
      body: SingleChildScrollView(
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 15,
                  horizontal: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    widget.title == 'expense'
                        ? BlocBuilder<HomeBloc, HomeState>(
                            bloc: widget.homeBloc,
                            builder: (context, state) {
                              return FilterOptionsWidget(
                                homeBloc: widget.homeBloc,
                                page: widget.title,
                              );
                            },
                          )
                        : Container(),
                    if (widget.header != null) widget.header!,
                    BlocBuilder<HomeBloc, HomeState>(
                      bloc: widget.homeBloc,
                      builder: (context, state) {
                        return Flexible(
                          child: Column(
                            children: [
                              list.isEmpty
                                  ? BoxShadowWidget(
                                      boxShadowChild: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 15,
                                          ),
                                          child: const Text(
                                            "No Data to Display",
                                          ),
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      itemCount: list.length,
                                      itemBuilder: (context, index) {
                                        final type = list[index];
                                        String subtitleText = '';

                                        double percentage = widget.value != 0
                                            ? (type["amount"] /
                                                  widget.value *
                                                  100)
                                            : 0;
                                        subtitleText =
                                            "${percentage.toStringAsFixed(1)}%";
                                        return Column(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 5,
                                                  ),
                                              child: widget.title != 'expense'
                                                  ? _isDeletable(type)
                                                        ? Dismissible(
                                                            key: ValueKey(
                                                              '${widget.title}_${index}_${type["name"]}_${type["amount"]}_${type["date"] ?? ''}_${type["time"] ?? ''}',
                                                            ),
                                                            direction:
                                                                DismissDirection
                                                                    .startToEnd,
                                                            background: Container(
                                                              color: errorRed,
                                                              alignment: Alignment
                                                                  .centerLeft,
                                                              padding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        20,
                                                                  ),
                                                              child: const Icon(
                                                                Icons.delete,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                            onDismissed: (_) {
                                                              widget
                                                                  .onDismissed(
                                                                    type,
                                                                  );
                                                            },
                                                            child: BoxShadowWidget(
                                                              boxShadowChild: ListTile(
                                                                title: Text(
                                                                  type["name"],
                                                                  style: const TextStyle(
                                                                    fontFamily:
                                                                        'Poppins',
                                                                    color: Colors
                                                                        .black,
                                                                    fontSize:
                                                                        16,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                  ),
                                                                ),
                                                                subtitle:
                                                                    widget.title ==
                                                                        'expense'
                                                                    ? Text(
                                                                        subtitleText,
                                                                      )
                                                                    : null,
                                                                leading:
                                                                    widget.title ==
                                                                        'expense'
                                                                    ? Container(
                                                                        height:
                                                                            55,
                                                                        width:
                                                                            55,
                                                                        padding:
                                                                            const EdgeInsets.all(
                                                                              10,
                                                                            ),
                                                                        decoration: BoxDecoration(
                                                                          gradient: LinearGradient(
                                                                            colors:
                                                                                widget.gradientColorsList![index],
                                                                            begin:
                                                                                Alignment.topCenter,
                                                                            end:
                                                                                Alignment.bottomCenter,
                                                                            stops: const [
                                                                              0.3,
                                                                              1.0,
                                                                            ],
                                                                          ),
                                                                          borderRadius: BorderRadius.circular(
                                                                            50,
                                                                          ),
                                                                        ),
                                                                        child: Image.asset(
                                                                          type["logo"],
                                                                          fit: BoxFit
                                                                              .fill,
                                                                        ),
                                                                      )
                                                                    : SizedBox(
                                                                        height:
                                                                            55,
                                                                        width:
                                                                            55,
                                                                        child: Image.asset(
                                                                          type["logo"],
                                                                          fit: BoxFit
                                                                              .fill,
                                                                        ),
                                                                      ),
                                                                trailing:
                                                                    _trailingForItem(
                                                                      state,
                                                                      type,
                                                                    ),
                                                                onTap:
                                                                    _onRowTap(
                                                                      type,
                                                                    ),
                                                              ),
                                                            ),
                                                          )
                                                        : BoxShadowWidget(
                                                            boxShadowChild: ListTile(
                                                              title: Text(
                                                                type["name"],
                                                                style: const TextStyle(
                                                                  fontFamily:
                                                                      'Poppins',
                                                                  color: Colors
                                                                      .black,
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                ),
                                                              ),
                                                              subtitle:
                                                                  widget.title ==
                                                                      'expense'
                                                                  ? Text(
                                                                      subtitleText,
                                                                    )
                                                                  : null,
                                                              leading:
                                                                  widget.title ==
                                                                      'expense'
                                                                  ? Container(
                                                                      height:
                                                                          55,
                                                                      width: 55,
                                                                      padding:
                                                                          const EdgeInsets.all(
                                                                            10,
                                                                          ),
                                                                      decoration: BoxDecoration(
                                                                        gradient: LinearGradient(
                                                                          colors:
                                                                              widget.gradientColorsList![index],
                                                                          begin:
                                                                              Alignment.topCenter,
                                                                          end: Alignment
                                                                              .bottomCenter,
                                                                          stops: const [
                                                                            0.3,
                                                                            1.0,
                                                                          ],
                                                                        ),
                                                                        borderRadius:
                                                                            BorderRadius.circular(
                                                                              50,
                                                                            ),
                                                                      ),
                                                                      child: Image.asset(
                                                                        type["logo"],
                                                                        fit: BoxFit
                                                                            .fill,
                                                                      ),
                                                                    )
                                                                  : SizedBox(
                                                                      height:
                                                                          55,
                                                                      width: 55,
                                                                      child: Image.asset(
                                                                        type["logo"],
                                                                        fit: BoxFit
                                                                            .fill,
                                                                      ),
                                                                    ),
                                                              trailing:
                                                                  _trailingForItem(
                                                                    state,
                                                                    type,
                                                                  ),
                                                              onTap: _onRowTap(
                                                                type,
                                                              ),
                                                            ),
                                                          )
                                                  : BoxShadowWidget(
                                                      boxShadowChild: ListTile(
                                                        title: Text(
                                                          type["name"],
                                                          style:
                                                              const TextStyle(
                                                                fontFamily:
                                                                    'Poppins',
                                                                color: Colors
                                                                    .black,
                                                                fontSize: 16,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                        ),
                                                        subtitle:
                                                            widget.title ==
                                                                'expense'
                                                            ? Text(subtitleText)
                                                            : null,
                                                        leading:
                                                            widget.title ==
                                                                'expense'
                                                            ? Container(
                                                                height: 55,
                                                                width: 55,
                                                                padding:
                                                                    const EdgeInsets.all(
                                                                      10,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  gradient: LinearGradient(
                                                                    colors: widget
                                                                        .gradientColorsList![index],
                                                                    begin: Alignment
                                                                        .topCenter,
                                                                    end: Alignment
                                                                        .bottomCenter,
                                                                    stops:
                                                                        const [
                                                                          0.3,
                                                                          1.0,
                                                                        ],
                                                                  ),
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        50,
                                                                      ),
                                                                ),
                                                                child: Image.asset(
                                                                  type["logo"],
                                                                  fit: BoxFit
                                                                      .fill,
                                                                ),
                                                              )
                                                            : SizedBox(
                                                                height: 55,
                                                                width: 55,
                                                                child: Image.asset(
                                                                  type["logo"],
                                                                  fit: BoxFit
                                                                      .fill,
                                                                ),
                                                              ),
                                                        trailing:
                                                            _trailingForItem(
                                                              state,
                                                              type,
                                                            ),
                                                        onTap: _onRowTap(type),
                                                      ),
                                                    ),
                                            ),
                                            if (state.expenseType ==
                                                type["name"])
                                              ListView.builder(
                                                physics:
                                                    const NeverScrollableScrollPhysics(),
                                                shrinkWrap: true,
                                                itemCount: state
                                                    .newExpenseListWithType
                                                    .length,
                                                itemBuilder: (context, index) {
                                                  final type = state
                                                      .newExpenseListWithType[index];

                                                  return Container(
                                                    margin:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 10,
                                                        ),
                                                    padding:
                                                        const EdgeInsets.only(
                                                          left: 20,
                                                        ),
                                                    child: BoxShadowWidget(
                                                      boxShadowChild: ListTile(
                                                        title: Text(
                                                          "${type['title']}",
                                                          style:
                                                              const TextStyle(
                                                                fontFamily:
                                                                    'Poppins',
                                                                color: Colors
                                                                    .black,
                                                                fontSize: 15,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                        ),
                                                        subtitle: Text(
                                                          "${type['date']}",
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 12,
                                                              ),
                                                        ),
                                                        trailing: Text(
                                                          "Rs. ${type["amount"]}",
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: errorRed,
                                                            fontSize: 14,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                          ],
                                        );
                                      },
                                    ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Colors.grey,
                                      width: 1.0,
                                    ),
                                  ),
                                ),
                                child: ListTile(
                                  title: Text(
                                    "${widget.title.toCapitalized()} Balance",
                                  ),
                                  trailing: Text(
                                    "Rs. ${widget.value}",
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w600,
                                      color: widget.title == 'expense'
                                          ? errorRed
                                          : successGreen,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  widget.onTap();
                                },
                                child: CustomAddButton(
                                  btnText:
                                      'Add ${widget.title.toCapitalized()}',
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(),
            ],
          ),
        ),
      ),
    );
  }
}
