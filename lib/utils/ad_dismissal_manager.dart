import 'package:flutter/foundation.dart';

/// Manages session-level ad dismissals.
///
/// Per the PRD:
/// - When an ad is dismissed with 'X', it disappears from the screen.
/// - It should NOT reappear during the user's current app session,
///   even after navigating between tabs or screens.
/// - Dismissals are kept in-memory for the session and do not affect
///   the advertiser's billing or permanent inventory.
class AdDismissalManager extends ChangeNotifier {
  static final AdDismissalManager instance = AdDismissalManager._internal();

  AdDismissalManager._internal();

  final Set<String> _dismissedAdIds = <String>{};

  /// Returns true if the ad has been dismissed during this app session.
  bool isDismissed(String adId) => _dismissedAdIds.contains(adId);

  /// Dismisses an ad for the remainder of this session.
  void dismiss(String adId) {
    if (_dismissedAdIds.add(adId)) {
      notifyListeners();
    }
  }

  /// Clears all session dismissals (useful for testing or app restart).
  void clear() {
    _dismissedAdIds.clear();
    notifyListeners();
  }

  /// Returns total number of ads dismissed in this session.
  int get dismissedCount => _dismissedAdIds.length;
}
