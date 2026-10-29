import '/custom_widgets/custom_widgets.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../constants/constants.dart';
import '../../bloc/home_bloc.dart';

class BackupRestorationWidget extends StatefulWidget {
  const BackupRestorationWidget({super.key});

  @override
  State<BackupRestorationWidget> createState() =>
      _BackupRestorationWidgetState();
}

class _BackupRestorationWidgetState extends State<BackupRestorationWidget> {
  final HomeBloc homeBloc = HomeBloc();
  @override
  void initState() {
    homeBloc.add(OnPageLoadEvents());
    super.initState();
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
          "backup & restore".toUpperCase(),
          style: TextStyle(
            color: primaryColor,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BlocConsumer<HomeBloc, HomeState>(
              bloc: homeBloc,
              builder: (context, state) {
                return state.status == 'loading'
                    ? const CircularProgressIndicator()
                    : Container();
              },
              listener: (context, state) {
                if (state.status == 'error') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: errorRed,
                      content: Text(state.message),
                    ),
                  );
                  homeBloc.add(OnChangedStatus(status: 'initial'));
                } else if (state.status == 'loading') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: successGreen,
                      content: Text(state.message),
                    ),
                  );
                } else if (state.status == 'success') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: successGreen,
                      content: Text(state.message),
                    ),
                  );
                  homeBloc.add(OnChangedStatus(status: 'initial'));
                }
              },
            ),
            const Text("Click Here to Backup your data"),
            GestureDetector(
              onTap: () async {
                await Firebase.initializeApp();
                homeBloc.add(OnBackupData());
              },
              child: BlueBoxShadowWithText(text: "Backup", color: primaryColor),
            ),
            const Text("Click Here to Restore your data"),
            GestureDetector(
              onTap: () async {
                await Firebase.initializeApp();
                homeBloc.add(OnRestoreData());
              },
              child: BlueBoxShadowWithText(
                text: "Restore",
                color: primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
