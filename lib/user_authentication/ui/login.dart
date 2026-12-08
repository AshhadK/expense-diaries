import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../constants/constants.dart';
import '../../custom_widgets/custom_button.dart';
import '../../custom_widgets/custom_input.dart';
import '../../custom_widgets/custom_logo_widget.dart';
import '../../custom_widgets/custom_switch.dart';
import '../../demo/demo_mode.dart';
import '../../home/ui/screens/home_page.dart';
import '../bloc/user_auth_bloc.dart';
import 'signup.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _UserAuthState();
}

class _UserAuthState extends State<Login> {
  final UserAuthBloc userAuthBloc = UserAuthBloc();
  final FocusNode emailFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final TextEditingController _controllerEmail = TextEditingController();
  final TextEditingController _controllerPassword = TextEditingController();
  bool _demoLoading = false;

  // List to hold all users fetched from Firestore (after deduplication)
  List<Map<String, dynamic>> allUsers = [];

  // Future<void> onLoad() async {
  //
  // }

  @override
  void initState() {
    super.initState();
    initializeFirebase();
    userAuthBloc.add(IsSavedEmailPassword());
  }

  Future<void> initializeFirebase() async {
    await Firebase.initializeApp();
    userAuthBloc.add(GetAccountsFromFirebase());
    await fetchAndCleanUsers();
  }

  // Fetch all users, remove duplicates by email, delete duplicates from Firestore, and update state
  Future<void> fetchAndCleanUsers() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('key-user-credentials')
        .get();
    final users = snapshot.docs.map((doc) {
      final data = doc.data();
      data['docId'] = doc.id;
      return data;
    }).toList();

    // Deduplicate by email (keep first occurrence)
    final Map<String, String> emailToDocId = {};
    final List<String> docIdsToDelete = [];
    final List<Map<String, dynamic>> uniqueUsers = [];
    for (var user in users) {
      final email = user['email']?.toString().toLowerCase();
      final docId = user['docId'];
      if (email == null) continue;
      if (!emailToDocId.containsKey(email)) {
        emailToDocId[email] = docId;
        uniqueUsers.add(user);
      } else {
        docIdsToDelete.add(docId);
      }
    }
    // Delete duplicates from Firestore
    for (final docId in docIdsToDelete) {
      await FirebaseFirestore.instance
          .collection('key-user-credentials')
          .doc(docId)
          .delete();
    }
    // Update local storage with the cleaned user list
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('key-user-credentials', jsonEncode(uniqueUsers));
    // Update the BLoC state with the new user list
    userAuthBloc.add(FetchAuthList());
    // Only call setState if still mounted
    if (!mounted) return;
    setState(() {
      allUsers = uniqueUsers;
    });
  }

  Future<void> _openDemo() async {
    if (_demoLoading) return;
    setState(() => _demoLoading = true);
    try {
      await ensureDemoAccount();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', demoAccountToken);
      await prefs.setString('current_email', demoAccountEmail);
      await prefs.setString('current_fullName', demoAccountName);
      await prefs.setBool('savedAndAuth', false);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _demoLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: errorRed,
          content: Text('Could not prepare the demo: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Scaffold(
      body: BlocBuilder<UserAuthBloc, UserAuthState>(
        bloc: userAuthBloc,
        builder: (context, state) {
          final isBusy =
              _demoLoading ||
              state.status == 'loading' ||
              state.status == 'authenticating' ||
              (state.status == 'success' && state.token.isNotEmpty);
          return Stack(
            children: [
              SingleChildScrollView(
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      child: Container(
                        width: screenSize.width,
                        height: screenSize.height / 2.2,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(60),
                            bottomRight: Radius.circular(60),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [primaryColor, secondaryColor],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: screenSize.width,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          const SizedBox(height: 100),
                          const CustomLogoWidget(),
                          const SizedBox(height: 20),
                          Text(
                            "Expense Diaries",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 35),
                          SizedBox(
                            height: screenSize.height / 1.6,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 35,
                                  ),
                                  child: Text(
                                    "Login",
                                    style: TextStyle(
                                      color: white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                    ),
                                  ),
                                ),
                                Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 14,
                                  ),
                                  width: screenSize.width,
                                  height: screenSize.height / 1.9,
                                  decoration: ShapeDecoration(
                                    color: white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    shadows: const [
                                      BoxShadow(
                                        color: Color(0x3F000000),
                                        blurRadius: 12,
                                        offset: Offset(4, 4),
                                        spreadRadius: 3,
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "Enter Your Credentials",
                                        style: TextStyle(
                                          color: primaryColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Column(
                                        children: [
                                          EmailInput(
                                            userAuthBloc: userAuthBloc,
                                            emailFocusNode: emailFocusNode,
                                            controllerEmail: _controllerEmail,
                                          ),
                                          PasswordInput(
                                            userAuthBloc: userAuthBloc,
                                            passwordFocusNode:
                                                passwordFocusNode,
                                            controllerPassword:
                                                _controllerPassword,
                                            controllerEmail: _controllerEmail,
                                          ),
                                        ],
                                      ),
                                      MyButton(
                                        userAuthBloc: userAuthBloc,
                                        controllerPassword: _controllerPassword,
                                        controllerEmail: _controllerEmail,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "Welcome",
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          // Show all users with their uuid (token) for debug/demo
                          /*
                  if (allUsers.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'All Users (email + uuid):',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                    SizedBox(
                      height: 200,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: allUsers.length,
                        itemBuilder: (context, index) {
                          final user = allUsers[index];
                          return ListTile(
                            title: Text(user['email'] ?? ''),
                            subtitle: Text(user['token'] ?? ''),
                          );
                        },
                      ),
                    ),
                  ],
                  */
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 12,
                right: 18,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _demoLoading ? null : _openDemo,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.play_circle_outline,
                            color: white,
                            size: 16,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            "Demo",
                            style: TextStyle(
                              color: white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (isBusy)
                LoginLoadingOverlay(
                  message: _demoLoading
                      ? 'Preparing demo data...'
                      : state.message,
                ),
            ],
          );
        },
      ),
    );
  }
}

class LoginLoadingOverlay extends StatelessWidget {
  final String message;

  const LoginLoadingOverlay({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.8),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 80,
              height: 80,
              child: CircularProgressIndicator(
                color: white,
                strokeCap: StrokeCap.round,
                strokeWidth: 6,
              ),
            ),
            const SizedBox(height: 30),
            Text(
              message,
              style: TextStyle(
                color: white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmailInput extends StatelessWidget {
  final UserAuthBloc userAuthBloc;
  final FocusNode emailFocusNode;
  final TextEditingController controllerEmail;

  const EmailInput({
    super.key,
    required this.userAuthBloc,
    required this.emailFocusNode,
    required this.controllerEmail,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UserAuthBloc, UserAuthState>(
      bloc: userAuthBloc,
      builder: (context, state) {
        return CustomInput(
          labelText: 'Email',
          hintText: 'Enter Email Here',
          onChanged: (String value) {
            userAuthBloc.add(OnChangedEmailEvent(email: value));
          },
          focusNode: emailFocusNode,
          textInputAction: TextInputAction.next,
          onSubmitted: () {},
          controller: controllerEmail,
        );
      },
    );
  }
}

class PasswordInput extends StatelessWidget {
  final UserAuthBloc userAuthBloc;

  final FocusNode passwordFocusNode;
  final TextEditingController controllerPassword;
  final TextEditingController controllerEmail;

  const PasswordInput({
    super.key,
    required this.userAuthBloc,
    required this.passwordFocusNode,
    required this.controllerPassword,
    required this.controllerEmail,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UserAuthBloc, UserAuthState>(
      bloc: userAuthBloc,
      builder: (context, state) {
        return CustomInput(
          textInputAction: TextInputAction.done,
          focusNode: passwordFocusNode,
          isObscure: true,
          labelText: "Password",
          hintText: "Enter Password Here",
          page: 'Login',
          onChanged: (String value) {
            userAuthBloc.add(OnChangedPasswordEvent(password: value));
          },
          widget: CustomSwitchBloc(userAuthBloc: userAuthBloc),
          onSubmitted: () {
            // Handle password submit if needed
          },
          controller: controllerPassword,
        );
      },
    );
  }
}

class CustomSwitchBloc extends StatelessWidget {
  final UserAuthBloc userAuthBloc;

  const CustomSwitchBloc({super.key, required this.userAuthBloc});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UserAuthBloc, UserAuthState>(
      bloc: userAuthBloc,
      builder: (context, state) {
        if (state.savedEmailPassword) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                iconSize: 30,
                color: primaryColor,
                icon: const Icon(Icons.fingerprint),
                onPressed: () {
                  userAuthBloc.add(LoginAuthViaDeviceCredentials());
                },
              ),
            ],
          );
        } else {
          return Row(
            children: [
              CustomSwitch(
                onChanged: (value) {
                  userAuthBloc.add(
                    OnChangedAlternateLoginEvent(isAlternateLogin: value),
                  );
                },
                isAlternateValue: state.isAlternateLogin,
              ),
              Text(
                "Alternate Login",
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          );
        }
      },
    );
  }
}

class MyButton extends StatelessWidget {
  final UserAuthBloc userAuthBloc;
  final TextEditingController controllerEmail;
  final TextEditingController controllerPassword;

  const MyButton({
    super.key,
    required this.userAuthBloc,
    required this.controllerEmail,
    required this.controllerPassword,
  });

  @override
  Widget build(BuildContext context) {
    return BlocListener<UserAuthBloc, UserAuthState>(
      bloc: userAuthBloc,
      listener: (context, state) {
        if (state.status == 'error') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: errorRed,
              content: Text(state.message),
              duration: const Duration(milliseconds: 1000),
            ),
          );
          userAuthBloc.add(ResetCredentials());
          controllerPassword.clear();
          userAuthBloc.add(const OnChangedPasswordEvent(password: ''));
        } else if (state.status == 'success' && state.token.isNotEmpty) {
          controllerEmail.clear();
          controllerPassword.clear();
          // Do not dispatch email/password change events here: each of them
          // re-emits a state that still has status 'success', which re-fires
          // this listener and pushed a second and third HomePage instance.
          userAuthBloc.add(ResetCredentials());

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomePage()),
          );
        }
      },
      child: BlocBuilder<UserAuthBloc, UserAuthState>(
        bloc: userAuthBloc,
        builder: (context, state) {
          return CustomButton(
            buttonText: "Login",
            routeTextPage: 'Signup',
            routePage: Signup(),
            routeText: "Dont't have an Account ? ",
            onPressed: () {
              userAuthBloc.add(LoginAuthEvent());
            },
            loadingState: state.status == "loading",
          );
        },
      ),
    );
  }
}
