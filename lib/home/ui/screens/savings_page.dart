import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../custom_widgets/custom_dialogs.dart';
import '../../bloc/home_bloc.dart';
import 'custom_page.dart';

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
    super.dispose();
  }

  final HomeBloc homeBloc = HomeBloc();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: homeBloc,
      builder: (context, state) {
        return CustomPage(
          title: 'saving',
          list: state.savingsList,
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
          onDismissed: (type) {
            homeBloc.add(RemoveSavingsAccount(account: type));
          },
        );
      },
    );
  }
}
