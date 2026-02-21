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

  final Widget? suffixIcon;
  final VoidCallback? onSuffixIconPressed;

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
    this.suffixIcon,
    this.onSuffixIconPressed,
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
            obscureText: obscureText,
            cursorColor: ReallyColors.deepBlue2,
            decoration: InputDecoration(
              hintStyle: TextStyle(
                fontSize: 14,
                color: Theme.of(context).hintColor,
              ),
              hintText: hintText,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 0.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.all(Radius.circular(16)),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 1,
                ),
              ),
              suffixIcon: suffixIcon != null
                  ? IconButton(
                      icon: suffixIcon!,
                      onPressed: onSuffixIconPressed,
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
