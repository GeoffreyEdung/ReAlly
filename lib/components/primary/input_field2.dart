import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class InputField2 extends StatelessWidget {
  final String label;
  final String? value;
  final int maxLines;
  final String? hintText;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final void Function(String)? onChanged;

  const InputField2({
    super.key,
    required this.label,
    this.value,
    this.maxLines = 1,
    this.hintText,
    required this.controller,
    this.focusNode,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: maxLines > 1 ? 80 : 50,
          width: MediaQuery.of(context).size.width,
          child: TextFormField(
            initialValue: value,
            maxLines: maxLines,
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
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
              fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: ReallyColors.softBlueGrey,
                  width: 0.5,
                ),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(16)),
                borderSide: BorderSide(
                  color: ReallyColors.deepBlue2,
                  width: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
