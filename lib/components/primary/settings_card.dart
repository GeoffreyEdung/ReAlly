import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class SettingsCard extends StatelessWidget {
  final String cardText;
  final String icon;
  final Color textColor;
  final VoidCallback onPressed;

  const SettingsCard({
    super.key,
    required this.cardText,
    required this.icon,
    required this.onPressed,
    this.textColor = Colors.black,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onPressed,
          child: Container(
            margin: const EdgeInsets.only(bottom: 25),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: ReallyColors.lightGray3,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Image.asset(icon, width: 25, height: 25,),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    cardText,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
