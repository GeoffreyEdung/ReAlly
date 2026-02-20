import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/utils/really_colors.dart';

class SuccessDialog extends StatelessWidget {
  final String successMessage;
  final VoidCallback onTap;

  const SuccessDialog({
    super.key,
    required this.successMessage,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 100),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green,
              ),
              padding: const EdgeInsets.all(12),
              child: Icon(Icons.check,
                  color: Theme.of(context).colorScheme.surface, size: 32),
            ),
            const SizedBox(height: 25),
            Text(
              successMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 40),
            ActionButton(
              title: "Go home",
              buttonColor: Colors.transparent,
              buttonTextColor: ReallyColors.deepBlue,
              onPressed: onTap,
            ),
          ],
        ),
      ),
    );
  }
}

// Optional helper function
void showSuccessDialog({
  required BuildContext context,
  required String successMessage,
  required VoidCallback onTap,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => SuccessDialog(
      successMessage: successMessage,
      onTap: onTap,
    ),
  );
}
