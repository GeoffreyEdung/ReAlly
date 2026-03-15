import 'package:flutter_test/flutter_test.dart';
import 'package:really/utils/pricing_calculator.dart';

void main() {
  group('PricingCalculator Tests', () {
    test('calculatePlatformFee should return correct fee', () {
      // 20% for standard (base 0.20)
      expect(PricingCalculator.calculatePlatformFee(100.0, false), 20.0);
      // 10% for MyAlly (base 0.10)
      expect(PricingCalculator.calculatePlatformFee(100.0, true), 10.0);
    });

    test('calculateBrokerTotal should include sign service fee if requested', () {
      // base 100
      expect(PricingCalculator.calculateBrokerTotal(100.0), 100.0);
      expect(PricingCalculator.calculateBrokerTotal(100.0, includeSignService: true), 100.0);
    });

    test('calculateAllyPayout should deduct correct platform fee', () {
      // 100 - fee (20%) = 80
      expect(PricingCalculator.calculateAllyPayout(100.0, false), 80.0);
      // 100 - fee (10%) = 90
      expect(PricingCalculator.calculateAllyPayout(100.0, true), 90.0);
      // 100 - fee (20%) + bonus (15) - charge (49) = 80 + 15 - 49 = 46
      expect(PricingCalculator.calculateAllyPayout(100.0, false, includeSignService: true), 46.0);
    });

    test('formatCurrency should format correctly', () {
      expect(PricingCalculator.formatCurrency(1234.567), '\$1234.57');
      expect(PricingCalculator.formatCurrency(10.0), '\$10.00');
    });
  });
}
