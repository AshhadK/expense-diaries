// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../constants/constants.dart';
import '../../../custom_widgets/box_shadow_widget.dart';
import '../../../custom_widgets/custom_add_button.dart';
import '../../../custom_widgets/home_icons.dart';
import '../../bloc/home_bloc.dart';

class CardsPage extends StatefulWidget {
  const CardsPage({super.key});

  @override
  State<CardsPage> createState() => _CardsPageState();
}

class _CardsPageState extends State<CardsPage> {
  final HomeBloc homeBloc = HomeBloc();

  @override
  void initState() {
    homeBloc.add(OnPageLoadEvents());
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "cards".toUpperCase(),
          style: TextStyle(
              color: primaryColor,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w900,
              fontSize: 20),
        ),
      ),
      body: BlocBuilder<HomeBloc, HomeState>(
        bloc: homeBloc,
        builder: (context, state) {
          return ListView.builder(
            shrinkWrap: true,
            itemCount: state.cardsList.length + 1,
            itemBuilder: (context, index) {
              if (index == state.cardsList.length) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: () {
                      showAlertDialog(context, homeBloc, "cards");
                    },
                    child: const CustomAddButton(
                      btnText: 'Add Cards',
                    ),
                  ),
                );
              }
              final card = state.cardsList[index];
              final cardNumber = formatCardNumber(card['cardNumber']!);
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                width: screenSize.width,
                height: 250,
                child: BoxShadowWidget(
                  boxShadowChild: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              card['bank']!.toUpperCase(),
                              style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(
                              card['type'].toUpperCase(),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              cardNumber,
                              style: GoogleFonts.robotoMono(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2.0,
                              ),
                            ),
                            GestureDetector(
                              onTap: () async {
                                if (cardNumber.isNotEmpty) {
                                  try {
                                    await Clipboard.setData(
                                        ClipboardData(text: cardNumber));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text('Copied to Clipboard!')),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Failed to copy to clipboard.')),
                                    );
                                  }
                                }
                              },
                              child: Image.asset(
                                "assets/images/copytoclipboard.png",
                                width: 20,
                                height: 20,
                              ),
                            ),
                          ],
                        ),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Row(
                                children: [
                                  const Text("VALID\nFROM",
                                      style: TextStyle(fontSize: 8)),
                                  const SizedBox(
                                    width: 10,
                                  ),
                                  Text(
                                    card['validFrom']!,
                                    style: GoogleFonts.robotoMono(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2.0,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const Text("VALID\nTILL",
                                      style: TextStyle(fontSize: 8)),
                                  const SizedBox(
                                    width: 20,
                                  ),
                                  Text(
                                    card['validTill']!,
                                    style: GoogleFonts.robotoMono(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2.0,
                                    ),
                                  ),
                                ],
                              )
                            ]),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              state.fullName.toUpperCase(),
                              style: const TextStyle(
                                  letterSpacing: 2.0,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold),
                            ),
                            Image.asset(
                              card['logo']!,
                              width: 50,
                              height: 50,
                            )
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
