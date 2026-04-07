import 'package:flutter/material.dart';
import '../constants/constants.dart';
import 'box_shadow_widget.dart';

class CustomBackupRestoreWidget extends StatelessWidget {
  final String heading;
  final String? imagePath;
  final IconData? iconData;

  const CustomBackupRestoreWidget({
    super.key,
    required this.heading,
    this.imagePath,
    this.iconData,
  }) : assert(
         imagePath != null || iconData != null,
         'Either imagePath or iconData must be provided.',
       );

  @override
  Widget build(BuildContext context) {
    Size screenSize = MediaQuery.of(context).size;

    Widget leadingWidget;
    if (imagePath != null) {
      leadingWidget = Image.asset(
        'assets/images/$imagePath.png',
        color: white,
        width: 20,
        height: 20,
      );
    } else {
      leadingWidget = Icon(iconData, color: white, size: 20);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: grey, thickness: 2),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            heading.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              color: Colors.black,
              fontSize: 16,
            ),
          ),
        ),
        Container(
          alignment: Alignment.center,
          child: BoxShadowWidget(
            width: screenSize.width / 1.6,
            color: primaryColor,
            boxShadowChild: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: leadingWidget,
                ),
                Text(
                  'Click Here to $heading',
                  style: TextStyle(
                    color: white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
