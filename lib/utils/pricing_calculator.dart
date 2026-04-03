import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/utils/sanitizer.dart';

class PricingCalculator {
  // Platform fee percentages
  static double myAllyFeePercentage = 0.10; // 10%
  static double standardFeePercentage = 0.20; // 20%

  // Sign service charge
  static double signServiceCharge = 49.00;

  // Photographer and Wrangler splits (Milestone 8)
  static double photographerSignBonus = 15.00;
  static double wranglerInstallPayout = 20.00;
  static double wranglerPickupPayout = 20.00;

  /// Fetch configuration from Firestore
  static Future<void> initialize() async {
    try {
      final docRef =
          FirebaseFirestore.instance.collection('settings').doc('pricing');
      final docSnap = await docRef.get();

      if (docSnap.exists) {
        final data = docSnap.data()!;
        myAllyFeePercentage = (data['myAllyFeePercentage'] ?? 0.10).toDouble();
        standardFeePercentage =
            (data['standardFeePercentage'] ?? 0.20).toDouble();
        signServiceCharge = (data['signServiceCharge'] ?? 49.00).toDouble();
        photographerSignBonus =
            (data['photographerSignBonus'] ?? 15.00).toDouble();
        wranglerInstallPayout =
            (data['wranglerInstallPayout'] ?? 20.00).toDouble();
        wranglerPickupPayout =
            (data['wranglerPickupPayout'] ?? 20.00).toDouble();
      } else {
        // Create document with default values if it doesn't exist
        await docRef.set(Sanitizer.sanitizeMap({
          'myAllyFeePercentage': myAllyFeePercentage,
          'standardFeePercentage': standardFeePercentage,
          'signServiceCharge': signServiceCharge,
          'photographerSignBonus': photographerSignBonus,
          'wranglerInstallPayout': wranglerInstallPayout,
          'wranglerPickupPayout': wranglerPickupPayout,
        }));
      }
    } catch (e) {
      // Keep defaults if fetch fails
    }
  }

  /// Calculate platform fee based on whether Ally is saved as "My Ally"
  static double calculatePlatformFee(double basePrice, bool isMyAlly) {
    final feePercentage =
        isMyAlly ? myAllyFeePercentage : standardFeePercentage;
    return basePrice * feePercentage;
  }

  static double calculateBrokerTotal(double basePrice,
      {bool includeSignService = false}) {
    return basePrice;
  }

  /// Calculate Ally payout after platform fees and sign service charge
  static double calculateAllyPayout(double basePrice, bool isMyAlly,
      {bool includeSignService = false}) {
    final platformFee = calculatePlatformFee(basePrice, isMyAlly);
    double payout = basePrice - platformFee;

    if (includeSignService) {
      payout += photographerSignBonus;
      payout -= signServiceCharge;
    }

    return payout;
  }

  /// Calculate Wrangler payout based on specific task (pickup/install)
  static double calculateWranglerPayout({required bool isInstall}) {
    // $20 for installation, $20 for pickup
    return isInstall ? wranglerInstallPayout : wranglerPickupPayout;
  }

  /// Get fee percentage display text
  static String getFeePercentageText(bool isMyAlly) {
    return isMyAlly
        ? '${(myAllyFeePercentage * 100).toStringAsFixed(0)}%'
        : '${(standardFeePercentage * 100).toStringAsFixed(0)}%';
  }

  /// Format currency
  static String formatCurrency(double amount) {
    return '\$${amount.toStringAsFixed(2)}';
  }
}
