import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class MessageDialog extends StatelessWidget {
  final String title;
  final String message;
  final bool isError;
  final bool isConfirmation;
  final String? buttonText;
  final String? cancelText;
  final VoidCallback? onButtonPressed;
  final VoidCallback? onCancelPressed;

  const MessageDialog({
    super.key,
    required this.title,
    required this.message,
    this.isError = false,
    this.isConfirmation = false,
    this.buttonText,
    this.cancelText,
    this.onButtonPressed,
    this.onCancelPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (isError ? Colors.red : ReallyColors.primaryOrange).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isError ? Icons.error_outline : Icons.check_circle_outline,
                color: isError ? Colors.red : ReallyColors.primaryOrange,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (isConfirmation)
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: onCancelPressed ?? () => Navigator.of(context).pop(false),
                      child: Text(
                        cancelText ?? "Cancel",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isError ? Colors.red : ReallyColors.primaryOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: onButtonPressed ?? () => Navigator.of(context).pop(true),
                      child: Text(
                        buttonText ?? "Confirm",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isError ? Colors.red : ReallyColors.primaryOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed:
                      onButtonPressed ?? () => Navigator.of(context).pop(),
                  child: Text(
                    buttonText ?? "Got it",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<bool?> showMessageDialog({
  required BuildContext context,
  required String title,
  required String message,
  bool isError = false,
  bool isConfirmation = false,
  String? buttonText,
  String? cancelText,
  VoidCallback? onButtonPressed,
  VoidCallback? onCancelPressed,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => MessageDialog(
      title: title,
      message: message,
      isError: isError,
      isConfirmation: isConfirmation,
      buttonText: buttonText,
      cancelText: cancelText,
      onButtonPressed: onButtonPressed,
      onCancelPressed: onCancelPressed,
    ),
  );
}
