import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/utils/sanitizer.dart';

class PricingCalculator {
  // Platform fee percentages
  static double myAllyFeePercentage = 0.10;
  static double standardFeePercentage = 0.20;

  // Sign service charge added to Broker total for all jobs that involve sign work
  static double signServiceCharge = 59.00;

  // Photographer and Wrangler splits
  static double photographerSignBonus = 0.00;
  static double wranglerInstallPayout = 20.00;
  static double wranglerPickupPayout = 20.00;

  // Categories that do NOT trigger the $59 sign fee
  static const List<String> noSignFeeCategories = [
    'Headshots',
    'Headshot',
    'Social Media Videos',
    'Social Media Video',
    'Social Media',
  ];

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
        signServiceCharge = (data['signServiceCharge'] ?? 59.00).toDouble();
        photographerSignBonus =
            (data['photographerSignBonus'] ?? 0.00).toDouble();
        wranglerInstallPayout =
            (data['wranglerInstallPayout'] ?? 20.00).toDouble();
        wranglerPickupPayout =
            (data['wranglerPickupPayout'] ?? 20.00).toDouble();
        baseCoverageRadiusMiles =
            (data['baseCoverageRadiusMiles'] ?? 25.0).toDouble();
        distanceSurchargePerMile =
            (data['distanceSurchargePerMile'] ?? 1.50).toDouble();

        // Self-heal: if the old stale default of 15.0 is stored, reset it to 0.
        if (photographerSignBonus == 15.0) {
          photographerSignBonus = 0.00;
          await docRef.update({'photographerSignBonus': 0.00});
        }
      } else {
        await docRef.set(Sanitizer.sanitizeMap({
          'myAllyFeePercentage': myAllyFeePercentage,
          'standardFeePercentage': standardFeePercentage,
          'signServiceCharge': signServiceCharge,
          'photographerSignBonus': photographerSignBonus,
          'wranglerInstallPayout': wranglerInstallPayout,
          'wranglerPickupPayout': wranglerPickupPayout,
          'baseCoverageRadiusMiles': baseCoverageRadiusMiles,
          'distanceSurchargePerMile': distanceSurchargePerMile,
        }));
      }
    } catch (e) {
      // Keep defaults if fetch fails
    }
  }

  /// Returns true if this service category requires the $59 sign fee.
  /// Only triggers if the category name explicitly contains the word "sign".
  static bool requiresSignFee(String category) {
    return category.toLowerCase().contains('sign');
  }

  /// Returns true if ANY of the selected package categories requires a sign fee
  static bool selectedPackagesRequireSignFee(List<String> categories) {
    return categories.any((c) => requiresSignFee(c));
  }

  /// Calculate what the Broker pays (service price + $59 if sign required)
  /// The platform fee is invisible to the Broker — it's deducted from the payout
  static double calculateBrokerTotal(
    double baseServicePrice, {
    bool includeSignFee = false,
  }) {
    return baseServicePrice + (includeSignFee ? signServiceCharge : 0);
  }

  /// Calculate platform fee based on whether Ally is saved as "My Ally".
  /// Pass [customFeePercentage] to override the global rate for specific users.
  static double calculatePlatformFee(double basePrice, bool isMyAlly, {double? customFeePercentage}) {
    final feePercentage = customFeePercentage ?? (isMyAlly ? myAllyFeePercentage : standardFeePercentage);
    return basePrice * feePercentage;
  }

  /// Calculate Ally payout after platform fees.
  /// Pass [customFeePercentage] to apply a per-user admin-set rate instead of the global rate.
  static double calculateAllyPayout(double brokerTotal, bool isMyAlly,
      {bool includeSignService = false, double? customFeePercentage}) {
    final double baseServicePrice = includeSignService
        ? (brokerTotal - signServiceCharge)
        : brokerTotal;

    final platformFee = calculatePlatformFee(baseServicePrice, isMyAlly, customFeePercentage: customFeePercentage);
    double payout = baseServicePrice - platformFee;

    if (includeSignService) {
      payout += photographerSignBonus;
    }

    return payout;
  }

  /// Calculate Wrangler payout based on task (install or pickup)
  static double calculateWranglerPayout({required bool isInstall}) {
    return isInstall ? wranglerInstallPayout : wranglerPickupPayout;
  }

  // Distance surcharge thresholds — loaded from Firestore via initialize()
  static double baseCoverageRadiusMiles = 25.0;
  static double distanceSurchargePerMile = 1.50;

  /// Calculate distance surcharge for trips exceeding standard coverage radius (25 miles)
  static double calculateDistanceSurcharge(double distanceInMiles) {
    if (distanceInMiles <= baseCoverageRadiusMiles) return 0.0;
    final excessMiles = distanceInMiles - baseCoverageRadiusMiles;
    return excessMiles * distanceSurchargePerMile;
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
