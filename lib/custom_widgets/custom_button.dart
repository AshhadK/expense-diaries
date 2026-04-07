// ignore_for_file: use_build_context_synchronously

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../constants/constants.dart';
import '../user_authentication/bloc/user_auth_bloc.dart';

class CustomButton extends StatefulWidget {
  final String buttonText;
  final String? routeText;
  final String routeTextPage;
  final Widget? routePage;
  final Function onPressed;
  final bool loadingState;

  const CustomButton(
      {super.key,
      required this.buttonText,
      this.routeText,
      required this.routeTextPage,
      this.routePage,
      required this.onPressed,
      required this.loadingState});

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton> {
  final UserAuthBloc userAuthBloc = UserAuthBloc();
  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;

    return Column(
      children: [
        ElevatedButton(
          style: ButtonStyle(
            elevation: WidgetStateProperty.all<double>(0.0),
            backgroundColor: WidgetStateProperty.all<Color>(Colors.transparent),
            overlayColor: WidgetStateProperty.all<Color>(Colors.transparent),
          ),
          onPressed: () {
            widget.onPressed();
          },
          child: Container(
            width: screenSize.width / 1.6,
            height: screenSize.width / 9,
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            decoration: BoxDecoration(
                color: primaryColor, borderRadius: BorderRadius.circular(10)),
            child: Center(
              child: !widget.loadingState
                  ? Text(
                      widget.buttonText,
                      style: TextStyle(
                          color: white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    )
                  : const CircularProgressIndicator(
                      strokeCap: StrokeCap.round,
                      color: Colors.white,
                    ),
            ),
          ),
        ),
        const SizedBox(
          height: 30,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              widget.routeText ?? "",
              style: TextStyle(
                color: grey,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            GestureDetector(
              onTap: () async {
                if (widget.routePage != null) {
                  await Firebase.initializeApp();
                  userAuthBloc.add(GetAccountsFromFirebase());
                  userAuthBloc.add(FetchAuthList());
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => widget.routePage!,
                    ),
                  );
                }
              },
              child: Text(
                widget.routeTextPage,
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(
          height: 15,
        ),
      ],
    );
  }
}
