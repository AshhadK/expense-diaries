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
import '../../../cards/card_scan_page.dart';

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
  void dispose() {
    homeBloc.close();
    super.dispose();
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
            fontSize: 20,
          ),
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
                      showModalBottomSheet(
                        context: context,
                        builder: (context) {
                          return SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.edit),
                                  title: const Text('Add Manually'),
                                  onTap: () {
                                    Navigator.pop(context);
                                    showAlertDialog(context, homeBloc, "cards");
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.document_scanner),
                                  title: const Text('Scan / Upload Card Image'),
                                  onTap: () {
                                    Navigator.pop(context);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            CardScanPage(homeBloc: homeBloc),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                    child: const CustomAddButton(btnText: 'Add Cards'),
                  ),
                );
              }
              final card = state.cardsList[index];
              final cardNumber = formatCardNumber(card['cardNumber']!);
              return Dismissible(
                key: ValueKey(
                  '${card['bank']}|${card['type']}|${card['cardNumber']}|${card['validFrom']}|${card['validTill']}',
                ),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) async {
                  return await showDialog<bool>(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            title: const Text('Delete Card'),
                            content: const Text(
                              'Do you want to delete this card?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Delete'),
                              ),
                            ],
                          );
                        },
                      ) ??
                      false;
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: errorRed,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) {
                  homeBloc.add(RemoveCardEvent(card: card));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  width: screenSize.width,
                  height: 250,
                  child: BoxShadowWidget(
                    boxShadowChild: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 20,
                      ),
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
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(card['type'].toUpperCase()),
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
                                  final raw = (card['cardNumber'] ?? '')
                                      .toString();
                                  if (raw.isEmpty) return;
                                  try {
                                    await Clipboard.setData(
                                      ClipboardData(text: raw),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Copied to Clipboard!'),
                                      ),
                                    );
                                  } catch (_) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Failed to copy to clipboard.',
                                        ),
                                      ),
                                    );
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
                                  const Text(
                                    "VALID\nFROM",
                                    style: TextStyle(fontSize: 8),
                                  ),
                                  const SizedBox(width: 10),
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
                                  const Text(
                                    "VALID\nTILL",
                                    style: TextStyle(fontSize: 8),
                                  ),
                                  const SizedBox(width: 20),
                                  Text(
                                    card['validTill']!,
                                    style: GoogleFonts.robotoMono(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2.0,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                state.fullName.toUpperCase(),
                                style: const TextStyle(
                                  letterSpacing: 2.0,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Image.asset(card['logo']!, width: 50, height: 50),
                            ],
                          ),
                        ],
                      ),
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
