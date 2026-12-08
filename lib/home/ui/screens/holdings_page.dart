import 'package:flutter/material.dart';

import '../../../constants/constants.dart';
import '../../bloc/home_bloc.dart';
import 'committee_page.dart';
import 'gold_page.dart';

/// Gold and BC live in one tabbed page so Savings stays a single entry point.
class HoldingsPage extends StatefulWidget {
  final int initialTab;

  const HoldingsPage({super.key, this.initialTab = 0});

  @override
  State<HoldingsPage> createState() => _HoldingsPageState();
}

class _HoldingsPageState extends State<HoldingsPage>
    with SingleTickerProviderStateMixin {
  final HomeBloc homeBloc = HomeBloc();
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());
    final requested = widget.initialTab;
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: requested < 0
          ? 0
          : requested > 1
          ? 1
          : requested,
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    homeBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Gold & BC".toUpperCase(),
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: primaryColor,
          labelColor: primaryColor,
          unselectedLabelColor: Colors.black54,
          labelStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          tabs: const [Tab(text: 'Gold'), Tab(text: 'BC')],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          GoldHoldingView(homeBloc: homeBloc),
          CommitteeHoldingView(homeBloc: homeBloc),
        ],
      ),
    );
  }
}
