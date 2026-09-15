import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class InputField extends StatefulWidget {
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
  final TextInputAction? textInputAction;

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
    this.textInputAction,
  });

  @override
  State<InputField> createState() => _InputFieldState();
}

class _InputFieldState extends State<InputField> {
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        // Automatically sanitize trailing and leading white spaces
        if (widget.controller.text.isNotEmpty) {
          widget.controller.text = widget.controller.text.trim();
        }
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.fieldName,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: widget.maxLines > 1 ? 80 : 50,
          width: MediaQuery.of(context).size.width,
          child: TextFormField(
            maxLines: widget.maxLines,
            controller: widget.controller,
            focusNode: _focusNode,
            obscureText: widget.obscureText,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            cursorColor: ReallyColors.deepBlue2,
            readOnly: widget.readOnly,
            validator: widget.validator,
            decoration: InputDecoration(
              hintStyle: TextStyle(
                fontSize: 14,
                color: Theme.of(context).hintColor,
              ),
              hintText: widget.hintText,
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
              suffixIcon: widget.suffixIcon != null
                  ? IconButton(
                      icon: widget.suffixIcon!,
                      onPressed: widget.onSuffixIconPressed,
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
