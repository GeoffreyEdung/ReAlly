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
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            buttonColor ?? ReallyColors.deepBlue,
            (buttonColor ?? ReallyColors.deepBlue).withValues(alpha: 0.8),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        boxShadow: [
          BoxShadow(
            color:
                (buttonColor ?? ReallyColors.deepBlue).withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: const Size.fromHeight(55),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: fontSize,
            color: buttonTextColor,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
