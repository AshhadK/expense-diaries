import 'package:flutter/material.dart';
import 'package:flutter_expense_app/user_authentication/ui/login.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'constants/constants.dart';
import 'firebase_options.dart';
import 'notifications/notification_service.dart';
import 'sync/firebase_auto_sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await NotificationService.instance.initialize();
  await NotificationService.instance.showWelcomeOnce();
  await FirebaseAutoSyncService.instance.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Expense Diaries',
      theme: ThemeData(
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: white,
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromRGBO(49, 89, 182, 1),
        ),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: Login(),
    );
  }
}
