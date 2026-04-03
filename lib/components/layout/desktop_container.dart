import 'package:flutter/material.dart';

/// A professional layout container that enforces a max-width on large screens.
/// Following Senior Design patterns (e.g. Instagram/Twitter), this ensures
/// the app doesn't stretch awkwardly on Desktop while remaining fluid on Mobile.
class DesktopContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final Color? backgroundColor;

  const DesktopContainer({
    super.key,
    required this.child,
    this.maxWidth = 500, // Ideal width for mobile-first apps on desktop
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Container(
            decoration: BoxDecoration(
              boxShadow: [
                if (MediaQuery.of(context).size.width > maxWidth)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 0),
                  ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
