import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class FunctionButton extends StatelessWidget {
  final String label;
  final String? icon;
  final VoidCallback? onPressed;

  const FunctionButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        height: 60,
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: ReallyColors.deepBlue,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Image.asset(icon!, width: 20, height: 20),
              const SizedBox(width: 10),
            ],
            Text(
              label,
              style: const TextStyle(fontSize: 14, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
