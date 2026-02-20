import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SettingsCard extends StatelessWidget {
  final String cardText;
  final dynamic icon;
  final Color? textColor;
  final Widget? trailing;
  final VoidCallback onPressed;

  const SettingsCard({
    super.key,
    required this.cardText,
    required this.icon,
    required this.onPressed,
    this.textColor,
    this.trailing,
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
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                if (icon is IconData)
                  Icon(
                    icon as IconData,
                    size: 25,
                    color: Theme.of(context).iconTheme.color,
                  )
                else if (icon is String && (icon as String).endsWith('.svg'))
                  SvgPicture.asset(icon as String,
                      width: 25,
                      height: 25,
                      colorFilter: ColorFilter.mode(
                        Theme.of(context).iconTheme.color!,
                        BlendMode.srcIn,
                      ))
                else if (icon is String)
                  Image.asset(icon as String,
                      width: 25,
                      height: 25,
                      color: Theme.of(context).iconTheme.color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    cardText,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color:
                          textColor ?? Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
