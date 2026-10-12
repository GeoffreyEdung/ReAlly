import 'package:flutter/material.dart';

class AuthOptionsBox extends StatelessWidget {
  final String? image;
  final IconData? icon;
  final String boxText;
  final VoidCallback onTap;

  const AuthOptionsBox({
    super.key,
    this.image,
    this.icon,
    required this.boxText,
    required this.onTap,
  }) : assert(image != null || icon != null, 'Either image or icon must be provided');

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 50,
        width: MediaQuery.of(context).size.width - 80,
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.1),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (image != null)
              Image.asset(image!, height: 18, width: 18)
            else if (icon != null)
              Icon(icon, size: 22, color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 8),
            Text(
              boxText,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            )
          ],
        ),
      ),
    );
  }
}
