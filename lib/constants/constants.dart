import 'dart:ui';
import 'package:flutter/material.dart';

Color primaryColor = const Color.fromRGBO(49, 89, 182, 1);
Color secondaryColor = const Color.fromRGBO(3, 39, 68, 1);
Color grey = const Color.fromRGBO(147, 146, 146, 1);
Color lightGrey = const Color.fromRGBO(217, 217, 217, 1);
Color white = const Color.fromRGBO(255, 255, 255, 1);
Color successGreen = const Color.fromRGBO(22, 186, 38, 1);
Color errorRed = const Color.fromRGBO(255, 74, 74, 1);
Color textGrey = const Color.fromRGBO(188, 187, 187, 1);
Color lightBlue = const Color.fromRGBO(49, 89, 182, 0.1);

/// Pakistani gold tola, so weight entry can switch between g and tola.
const double goldGramsPerTola = 11.6638038;

extension StringCasingExtension on String {
  String toCapitalized() =>
      length > 0 ? '${this[0].toUpperCase()}${substring(1).toLowerCase()}' : '';
  String toTitleCase() => replaceAll(
    RegExp(' +'),
    ' ',
  ).split(' ').map((str) => str.toCapitalized()).join(' ');
}

String formatCardNumber(String cardNumber) {
  return cardNumber.replaceAllMapped(
    RegExp(r".{4}"),
    (match) => "${match.group(0)} ",
  );
}
