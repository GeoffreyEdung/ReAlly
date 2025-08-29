import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class InputField extends StatelessWidget {
  final String fieldName;
  final String? hintText;
  final Icon? inputFieldIcon;
  final TextEditingController controller;
  final bool obscureText;
  final int maxLines;
  final bool readOnly;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;

  const InputField({
    super.key,
    required this.controller,
    required this.fieldName,
    this.inputFieldIcon,
    this.hintText,
    this.maxLines = 1,
    this.obscureText = false,
    this.readOnly = false,
    this.validator,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          fieldName,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: maxLines > 1 ? 80 : 50,
          width: MediaQuery.of(context).size.width,
          child: TextFormField(
            maxLines: maxLines,
            controller: controller,
            cursorColor: ReallyColors.deepBlue2,
            decoration: InputDecoration(
              hintStyle: const TextStyle(
                fontSize: 14,
                color: ReallyColors.semiTransparent2,
              ),
              hintText: hintText,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              filled: true,
              fillColor: ReallyColors.lightGray4,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: ReallyColors.deepBlue,
                  width: 0.5,
                ),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(16)),
                borderSide: BorderSide(
                  color: ReallyColors.deepBlue,
                  width: 1,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
