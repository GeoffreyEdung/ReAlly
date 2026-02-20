class PricingCalculator {
  // Platform fee percentages
  static const double myAllyFeePercentage = 0.10; // 10%
  static const double standardFeePercentage = 0.20; // 20%

  // Sign service charge
  static const double signServiceCharge = 49.00;

  // Photographer and Wrangler splits (Milestone 8)
  static const double photographerSignBonus = 15.00;
  static const double wranglerBasePayout = 10.00;
  static const double wranglerFullPayout = 20.00;

  /// Calculate platform fee based on whether Ally is saved as "My Ally"
  static double calculatePlatformFee(double basePrice, bool isMyAlly) {
    final feePercentage =
        isMyAlly ? myAllyFeePercentage : standardFeePercentage;
    return basePrice * feePercentage;
  }

  /// Calculate total cost for broker (base price only, no platform fee shown)
  static double calculateBrokerTotal(double basePrice,
      {bool includeSignService = false}) {
    // Broker sees only the base price
    // Sign service charge is deducted from Ally payout, not added to broker cost
    return basePrice;
  }

  /// Calculate Ally payout after platform fees and sign service charge
  static double calculateAllyPayout(double basePrice, bool isMyAlly,
      {bool includeSignService = false}) {
    final platformFee = calculatePlatformFee(basePrice, isMyAlly);
    double payout = basePrice - platformFee;

    if (includeSignService) {
      // Bonus provided to photographer for managing the sign install
      payout += photographerSignBonus;
      // Deduct the sign service charge from Ally payout
      payout -= signServiceCharge;
    }

    return payout;
  }

  /// Calculate Wrangler payout based on specific task (pickup/install)
  static double calculateWranglerPayout({required bool isInstall}) {
    // $20 for installation, $10 for base/pickup tasks
    return isInstall ? wranglerFullPayout : wranglerBasePayout;
  }

  /// Get fee percentage display text
  static String getFeePercentageText(bool isMyAlly) {
    return isMyAlly ? '10%' : '20%';
  }

  /// Format currency
  static String formatCurrency(double amount) {
    return '\$${amount.toStringAsFixed(2)}';
  }
}
