import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class ActionButton extends StatelessWidget {
  final Color? buttonColor;
  final Color? buttonTextColor;
  final String title;
  final VoidCallback? onPressed;
  final double fontSize;
  final IconData? buttonIcon;

  const ActionButton({
    super.key,
    this.buttonColor = ReallyColors.deepBlue,
    this.buttonTextColor = Colors.white,
    required this.title,
    required this.onPressed,
    this.fontSize = 14,
    this.buttonIcon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: buttonColor,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: fontSize,
            color: buttonTextColor,
          ),
        ),
      ),
    );
  }
}
