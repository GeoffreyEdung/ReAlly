import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:really/utils/really_colors.dart';

class FunctionButton extends StatefulWidget {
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
  State<FunctionButton> createState() => _FunctionButtonState();
}

class _FunctionButtonState extends State<FunctionButton> {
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
    return GestureDetector(
      onTapDown: widget.onPressed != null ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: widget.onPressed != null ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: widget.onPressed != null ? () => setState(() => _isPressed = false) : null,
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 58),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [
                ReallyColors.deepBlue,
                ReallyColors.deepBlue.withValues(alpha: 0.85),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: [
              BoxShadow(
                color: ReallyColors.deepBlue.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: InkWell(
            onTap: widget.onPressed != null ? _handleTap : null,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Image.asset(widget.icon!, width: 22, height: 22, color: Colors.white),
                    const SizedBox(width: 12),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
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
      ),
    );
  }
}
