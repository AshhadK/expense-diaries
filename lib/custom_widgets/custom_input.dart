import 'package:flutter/material.dart';
import '../constants/constants.dart';


class CustomInput extends StatefulWidget {
  final bool? isObscure;
  final String labelText;
  final String? hintText;
  final String? page;
  final Function(String) onChanged;
  final VoidCallback onSubmitted;
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputAction textInputAction;
  final StatelessWidget? widget;
  final String? widgetText;

  const CustomInput({
    super.key,
    this.isObscure,
    required this.labelText,
    this.hintText,
    this.page,
    required this.onChanged,
    required this.focusNode,
    required this.textInputAction,
    required this.onSubmitted,
    required this.controller,
    this.widget,
    this.widgetText,
  });

  @override
  State<CustomInput> createState() => _CustomInputState();
}

class _CustomInputState extends State<CustomInput> {
  bool view = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.labelText,
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(
          height: 10,
        ),
        TextField(
          controller: widget.controller,
          onSubmitted: (_) => widget.onSubmitted(),
          textInputAction: widget.textInputAction,
          focusNode: widget.focusNode,
          onChanged: (value) {
            widget.onChanged(value);
          },
          obscureText: widget.isObscure == true && !view,
          decoration: InputDecoration(
            // errorText: widget.errorMessage,
            // errorBorder: OutlineInputBorder(
            //   borderSide: const BorderSide(color: Colors.red, width: 3.0),
            //   borderRadius: BorderRadius.circular(10.0),
            // ),
            // focusedErrorBorder: OutlineInputBorder(
            //   borderSide: const BorderSide(color: Colors.red, width: 3.0),
            //   borderRadius: BorderRadius.circular(10.0),
            // ),
            hintText: widget.hintText ?? "",
            hintStyle: TextStyle(
                fontSize: 14.0, color: lightGrey, fontWeight: FontWeight.w100),
            suffixIcon: widget.isObscure == true
                ? IconButton(
                    onPressed: () {
                      setState(() {
                        view = !view;
                      });
                    },
                    icon: Icon(view ? Icons.visibility : Icons.visibility_off),
                  )
                : null,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 12.0, horizontal: 10.0),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.0),
              borderSide: const BorderSide(
                width: 3.0,
                color: Colors.grey,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.0),
              borderSide: const BorderSide(
                width: 3.0,
                color: Colors.grey,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.0),
              borderSide: BorderSide(
                width: 3.0,
                color: primaryColor,
              ),
            ),
          ),
        ),
        widget.isObscure != null && widget.page == "Login"
            ? Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      widget.widget ?? Container(),
                    ],
                  ),
                  Padding(
                    padding: (widget.widget == Container())
                        ? const EdgeInsets.only(top: 8.0)
                        : const EdgeInsets.only(top: 0.0),
                    child: Text(
                      "Forgot Password?",
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              )
            : Container(),
        const SizedBox(
          height: 30,
        ),
      ],
    );
  }
}
