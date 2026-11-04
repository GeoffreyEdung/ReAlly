import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:really/utils/really_colors.dart';

class ActionButton extends StatefulWidget {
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
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  int _lastClickTime = 0;
  bool _isPressed = false;

  void _handleTap() {
    if (widget.onPressed == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastClickTime < 600) {
      return; // Debounce rapid double-tap
    }
    _lastClickTime = now;
    HapticFeedback.lightImpact();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveColor = widget.buttonColor ?? ReallyColors.deepBlue;
    return GestureDetector(
      onTapDown: widget.onPressed != null ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: widget.onPressed != null ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: widget.onPressed != null ? () => setState(() => _isPressed = false) : null,
      child: AnimatedScale(
        scale: _isPressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 55),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [
                effectiveColor,
                effectiveColor.withValues(alpha: 0.85),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: [
              BoxShadow(
                color: effectiveColor.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: widget.onPressed != null ? _handleTap : null,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.buttonIcon != null) ...[
                  Icon(widget.buttonIcon, color: widget.buttonTextColor ?? Colors.white, size: 18),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: widget.fontSize,
                      color: widget.buttonTextColor,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
