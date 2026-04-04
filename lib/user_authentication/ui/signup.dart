import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/constants.dart';
import '../../custom_widgets/custom_button.dart';
import '../../custom_widgets/custom_input.dart';
import '../../custom_widgets/custom_logo_widget.dart';
import '../bloc/user_auth_bloc.dart';
import 'login.dart';

class Signup extends StatefulWidget {
  const Signup({super.key});

  @override
  State<Signup> createState() => _SignupState();
}

class _SignupState extends State<Signup> {
  final UserAuthBloc userAuthBloc = UserAuthBloc();
  final FocusNode fullNameFocusNode = FocusNode();
  final FocusNode emailFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final TextEditingController controllerFullName = TextEditingController();
  final TextEditingController controllerEmail = TextEditingController();
  final TextEditingController controllerPassword = TextEditingController();

  @override
  void initState() {
    userAuthBloc.add(ResetCredentials());

    super.initState();
    getDoSwom();
    userAuthBloc.add(IsSavedEmailPassword());
  }

  Future<void> getDoSwom() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('savedAndAuth', false);
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            Positioned(
              top: 0,
              child: Container(
                width: screenSize.width,
                height: screenSize.height / 2.2,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color.fromARGB(255, 0, 0, 0),
                    width: 5,
                  ),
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
                          padding: const EdgeInsets.symmetric(horizontal: 35),
                          child: Text(
                            "Signup",
                            style: TextStyle(
                              color: white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 18),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          width: screenSize.width,
                          height: screenSize.height / 1.7,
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Let's create your Credentials",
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
                                    controllerEmail: controllerEmail,
                                  ),
                                  FullNameInput(
                                    userAuthBloc: userAuthBloc,
                                    fullNameFocusNode: fullNameFocusNode,
                                    controllerFullName: controllerFullName,
                                  ),
                                  PasswordInput(
                                    userAuthBloc: userAuthBloc,
                                    passwordFocusNode: passwordFocusNode,
                                    controllerPassword: controllerPassword,
                                    controllerEmail: controllerEmail,
                                  ),
                                ],
                              ),
                              MyButton(
                                userAuthBloc: userAuthBloc,
                                controllerPassword: controllerPassword,
                                controllerEmail: controllerEmail,
                                controllerFullName: controllerFullName,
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
                ],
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

class FullNameInput extends StatelessWidget {
  final UserAuthBloc userAuthBloc;
  final FocusNode fullNameFocusNode;
  final TextEditingController controllerFullName;

  const FullNameInput({
    super.key,
    required this.userAuthBloc,
    required this.fullNameFocusNode,
    required this.controllerFullName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UserAuthBloc, UserAuthState>(
      bloc: userAuthBloc,
      builder: (context, state) {
        return CustomInput(
          labelText: 'Full Name',
          hintText: 'Enter Full Name Here',
          onChanged: (String value) {
            userAuthBloc.add(OnChangedFullNameEvent(fullName: value));
          },
          focusNode: fullNameFocusNode,
          textInputAction: TextInputAction.next,
          onSubmitted: () {},
          controller: controllerFullName,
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
          page: 'Signup',
          onChanged: (String value) {
            userAuthBloc.add(OnChangedPasswordEvent(password: value));
          },
          onSubmitted: () {},
          controller: controllerPassword,
          // errorMessage: state.message == "" ? null : state.message.toString(),
        );
      },
    );
  }
}

class MyButton extends StatelessWidget {
  final UserAuthBloc userAuthBloc;
  final TextEditingController controllerEmail;
  final TextEditingController controllerPassword;
  final TextEditingController controllerFullName;

  const MyButton({
    super.key,
    required this.userAuthBloc,
    required this.controllerEmail,
    required this.controllerPassword,
    required this.controllerFullName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocListener<UserAuthBloc, UserAuthState>(
      bloc: userAuthBloc,
      listener: (context, state) {
        if (state.status == 'error') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(backgroundColor: errorRed, content: Text(state.message)),
          );
          userAuthBloc.add(ResetCredentials());
          controllerPassword.clear();
          userAuthBloc.add(const OnChangedPasswordEvent(password: ''));
        } else if (state.status == 'loading') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: successGreen,
              content: Text(state.message),
            ),
          );
        } else if (state.status == 'success') {
          controllerEmail.clear();
          controllerFullName.clear();
          userAuthBloc.add(const OnChangedEmailEvent(email: ''));
          userAuthBloc.add(OnChangedFullNameEvent(fullName: ''));
          controllerPassword.clear();
          userAuthBloc.add(const OnChangedPasswordEvent(password: ''));
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const Login()),
          );
          userAuthBloc.add(ResetCredentials());
        }
      },
      child: BlocBuilder<UserAuthBloc, UserAuthState>(
        bloc: userAuthBloc,
        builder: (context, state) {
          return CustomButton(
            buttonText: "Signup",
            routeText: 'Already Have an Account ? ',
            routeTextPage: 'Login',
            routePage: const Login(),
            loadingState: state.status == "loading",
            onPressed: () {
              userAuthBloc.add(SignupAuthEvent());
            },
          );
        },
      ),
    );
  }
}
