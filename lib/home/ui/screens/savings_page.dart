import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/custom_dialogs.dart';
import '../../bloc/home_bloc.dart';
import 'custom_page.dart';
import 'holdings_page.dart';

class SavingsPage extends StatefulWidget {
  const SavingsPage({super.key});

  @override
  State<SavingsPage> createState() => _SavingsPageState();
}

class _SavingsPageState extends State<SavingsPage> {
  late TextEditingController amountController;
  late TextEditingController titleController;
  late FocusNode amountField;
  late FocusNode titleField;
  late ValueNotifier<List<Map<String, dynamic>>> selectedKey;

  @override
  void initState() {
    super.initState();
    homeBloc.add(OnPageLoadEvents());

    amountController = TextEditingController();
    titleController = TextEditingController();
    amountField = FocusNode();
    titleField = FocusNode();
    selectedKey = ValueNotifier<List<Map<String, dynamic>>>([]);
  }

  @override
  void dispose() {
    amountController.dispose();
    titleController.dispose();
    amountField.dispose();
    titleField.dispose();
    selectedKey.dispose();
    homeBloc.close();
    super.dispose();
  }

  final HomeBloc homeBloc = HomeBloc();

  Future<void> _openHoldings(int tab) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => HoldingsPage(initialTab: tab)),
    );
    homeBloc.add(ShowSavingsAccounts());
  }

  Widget _holdingButton({
    required String label,
    required String image,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(image, width: 24, height: 24),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// First-time entry points: each disappears once that holding exists, so the
  /// list rows take over. With neither present, both buttons show.
  Widget _holdingButtons(HomeState state) {
    final hasGold = state.savingsList.any(
      (item) => (item['holdingType']?.toString() ?? '') == 'gold',
    );
    final hasBc = state.savingsList.any(
      (item) => (item['holdingType']?.toString() ?? '') == 'bc',
    );
    if (hasGold && hasBc) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          if (!hasGold)
            Expanded(
              child: _holdingButton(
                label: 'Add Gold',
                image: 'assets/images/banks/gold.png',
                color: primaryColor,
                onTap: () => _openHoldings(0),
              ),
            ),
          if (!hasGold && !hasBc) const SizedBox(width: 10),
          if (!hasBc)
            Expanded(
              child: _holdingButton(
                label: 'Add BC',
                image: 'assets/images/banks/committee.png',
                color: successGreen,
                onTap: () => _openHoldings(1),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        final filteredSavings = state.savingsList.where((item) {
          final amountRaw = item['amount'];
          final int amount = amountRaw is int
              ? amountRaw
              : amountRaw is num
              ? amountRaw.toInt()
              : int.tryParse(amountRaw?.toString() ?? '') ?? 0;
          final holdingType = item['holdingType']?.toString() ?? '';
          if (holdingType.isNotEmpty) return true;
          return amount != 0;
        }).toList();

        return CustomPage(
          title: 'saving',
          list: filteredSavings,
          value: state.savingsBalance,
          onTap: () {
            showAddAccountDialog(
              context,
              homeBloc,
              amountField,
              titleField,
              'savings',
            );
          },
          homeBloc: homeBloc,
          header: _holdingButtons(state),
          onDismissed: (type) {
            homeBloc.add(RemoveSavingsAccount(account: type));
          },
        );
      },
    );
  }
}
