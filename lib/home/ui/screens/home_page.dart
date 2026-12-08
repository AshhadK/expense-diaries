// import 'dart:async';

import '/custom_widgets/box_shadow_widget.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../constants/constants.dart';
import '../../../demo/demo_mode.dart';
import '../../../custom_widgets/budget.dart';
import '../../../custom_widgets/custom_backup_restore_widget.dart';
import '../../../custom_widgets/custom_wallet.dart';
import '../../../custom_widgets/dual_indicators.dart';
import '../../../custom_widgets/home_icons.dart';
import '../../../user_authentication/ui/login.dart';
import '../../bloc/home_bloc.dart';
import '../widgets/first_run_guide.dart';
import 'profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final HomeBloc homeBloc = HomeBloc();

  final GlobalKey _accountsKey = GlobalKey();
  final GlobalKey _addExpenseKey = GlobalKey();
  final GlobalKey _expensesKey = GlobalKey();

  bool _showGuide = false;
  bool _guideChecked = false;

  @override
  void initState() {
    super.initState();
    // Let the login -> home transition paint before the bloc starts decoding
    // and aggregating the stored lists, which used to freeze the login screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      homeBloc.add(OnPageLoadEvents());
    });
  }

  Future<void> _maybeShowGuide(String token) async {
    if (_guideChecked || token.isEmpty || isDemoAccount(token)) return;
    _guideChecked = true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('welcome_tour_done_$token') ?? false) return;
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _showGuide = true);
    });
  }

  Future<void> _finishGuide() async {
    final token = homeBloc.state.uuid;
    if (token.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('welcome_tour_done_$token', true);
    }
    if (mounted) setState(() => _showGuide = false);
  }

  // Future<void> _runTask() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   final token = prefs.getString('token');

  //   final hasRun = prefs.getBool('runTask$token') ?? false;
  //   final now = DateTime.now();
  //   final taskTime = DateTime(now.year, now.month, now.day, 17, 30, 0);

  //   if (hasRun || prefs.getString("account_key$token") == null) {
  //     // If the task has already been run, do nothing
  //     return;
  //   }

  //   if (now.isAfter(taskTime) || now.isAtSameMomentAs(taskTime)) {
  //     await _executeTask(prefs);
  //   } else {
  //     final durationUntilTask = taskTime.difference(now);
  //     Future.delayed(durationUntilTask, () async {
  //       await _executeTask(prefs);
  //     });
  //   }
  // }

  // Future<void> _executeTask(SharedPreferences prefs) async {
  //   await Firebase.initializeApp();
  //   homeBloc.add(OnBackupData());
  //   final token = prefs.getString('token');

  //   await prefs.setBool('runTask$token', true);
  // }

  @override
  void dispose() {
    // _timer?.cancel();
    homeBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return BlocListener<HomeBloc, HomeState>(
      bloc: homeBloc,
      listenWhen: (prev, curr) =>
          prev.uuid != curr.uuid ||
          (prev.status != curr.status &&
              curr.status.isNotEmpty &&
              curr.message.isNotEmpty),
      listener: (context, state) {
        if (state.uuid.isEmpty) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const Login()),
          );
          return;
        }
        _maybeShowGuide(state.uuid);
        if (state.status.isNotEmpty && state.message.isNotEmpty) {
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
        }
      },
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          automaticallyImplyLeading: false,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: BoxShadowWidget(
                boxShadowChild: Container(
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  width: screenSize.width / 3,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (BuildContext context) {
                                return const ProfilePage();
                              },
                            ),
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.account_circle_rounded,
                              color: primaryColor,
                            ),
                            BlocBuilder<HomeBloc, HomeState>(
                              bloc: homeBloc,
                              builder: (context, state) {
                                return Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Text(
                                    state.firstName,
                                    style: TextStyle(
                                      color: primaryColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          homeBloc.add(Logout());
                        },
                        child: Icon(
                          Icons.power_settings_new_sharp,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          title: Row(
            children: [
              const SizedBox(width: 5),
              SizedBox(
                width: 40,
                height: 40,
                child: Image.asset(
                  "assets/images/logo.png",
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                "Expense Diaries".toUpperCase(),
                style: TextStyle(
                  color: primaryColor,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        body: Stack(
          children: [
            RefreshIndicator(
              onRefresh: () async {
                homeBloc.add(OnPageLoadEvents());
              },
              child: SingleChildScrollView(
                child: SafeArea(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 20,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wallet(homeBloc: homeBloc),
                        const SizedBox(height: 30),
                        BlocBuilder<HomeBloc, HomeState>(
                          bloc: homeBloc,
                          builder: (context, state) {
                            return IconRowWidget(
                              homeBloc: homeBloc,
                              icons: state.icons,
                              iconKeys: {
                                'accounts': _accountsKey,
                                'add_expense': _addExpenseKey,
                                'expenses': _expensesKey,
                              },
                            );
                          },
                        ),
                        Divider(color: grey, thickness: 2),
                        Budget(homeBloc: homeBloc),
                        Divider(color: grey, thickness: 2),
                        BlocBuilder<HomeBloc, HomeState>(
                          bloc: homeBloc,
                          builder: (context, state) {
                            return DualIndicators(
                              heading: "CASH FLOW",
                              firstIndicatorValue: state.cashFlowEarnedValue,
                              secondIndicatorValue: state.cashFlowSpentValue,
                              firstValue:
                                  state.expenseValue + state.balanceValue,
                              secondValue: state.expenseValue,
                            );
                          },
                        ),
                        GestureDetector(
                          onTap: () async {
                            await Firebase.initializeApp();
                            homeBloc.add(OnBackupData());
                          },
                          child: const CustomBackupRestoreWidget(
                            heading: 'backup',
                            imagePath: 'backup',
                          ),
                        ),
                        GestureDetector(
                          onTap: () async {
                            await Firebase.initializeApp();
                            homeBloc.add(OnRestoreData());
                          },
                          child: const CustomBackupRestoreWidget(
                            heading: 'restore',
                            imagePath: 'restore',
                          ),
                        ),
                        // Excel Download Button (calls bloc event)
                        GestureDetector(
                          onTap: () async {
                            homeBloc.add(OnExportExcelData());
                          },
                          child: const CustomBackupRestoreWidget(
                            heading: 'Download',
                            iconData: Icons.file_download,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            BlocConsumer<HomeBloc, HomeState>(
              bloc: homeBloc,
              listener: (context, state) {
                if (state.status == 'error' || state.status == 'success') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: state.status == 'success'
                          ? successGreen
                          : errorRed,
                      content: Text(state.message),
                    ),
                  );
                  homeBloc.add(OnChangedStatus(status: 'initial'));
                }
              },
              builder: (context, state) {
                if (state.status == 'loading') {
                  return Container(
                    color: Colors.black.withValues(alpha: 0.8),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: CircularProgressIndicator(
                            color: white,
                            strokeCap: StrokeCap.round,
                            strokeWidth: 7,
                          ),
                        ),
                        const SizedBox(height: 50),
                        Text(
                          state.message,
                          style: TextStyle(
                            color: white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                } else {
                  return Container();
                }
              },
            ),
            if (_showGuide)
              Positioned.fill(
                child: FirstRunGuide(
                  userName: homeBloc.state.firstName,
                  targets: {
                    'accounts': _accountsKey,
                    'add_expense': _addExpenseKey,
                    'expenses': _expensesKey,
                  },
                  onFinished: _finishGuide,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
