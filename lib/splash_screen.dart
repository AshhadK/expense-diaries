// ignore_for_file: use_build_context_synchronously

import 'constants/constants.dart';
import 'user_authentication/ui/login.dart';
import 'package:flutter/material.dart';
import 'package:slide_to_act/slide_to_act.dart';
import '../custom_widgets/custom_logo_widget.dart';
import 'package:flutter/services.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    Future.delayed(const Duration(seconds: 3), () {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const Login()));
    });
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            top: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.33, 0.86],
                  colors: [primaryColor, secondaryColor],
                ),
              ),
            ),
          ),
          // Positioned(
          //   bottom: 110,
          //   right: 55,
          //   child: SizedBox(
          //       width: 60,
          //       height: 50,
          //       child: Image.asset("assets/images/tripple-arrows.png")),
          // ),
          Positioned(
            bottom: 100,
            child: SizedBox(
              width: screenSize.width,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 30),
                child: SlideAction(
                  onSubmit: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (BuildContext context) => const Login(),
                    ),
                  ),
                  sliderRotate: false,
                  text: "Get Started",
                  textStyle: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: white,
                    fontSize: 20,
                  ),
                  outerColor: const Color.fromARGB(40, 217, 217, 217),
                  innerColor: white,
                  sliderButtonIcon: Icon(
                    Icons.arrow_forward_ios,
                    color: secondaryColor,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: screenSize.width,
            height: screenSize.height,
            child: Container(
              margin: EdgeInsets.only(top: 100, bottom: screenSize.height / 2),
              // decoration: BoxDecoration(
              //     border: Border.all(color: white, width: 3)),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(
                    "Expense\nDiaries",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFE7E7E7),
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  CustomLogoWidget(size: 127.01),
                  Text(
                    "Keep Your Expense\nTracked",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFE7E7E7),
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
