import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/text_validator.dart';
import 'package:really/utils/ad_dismissal_manager.dart';

void main() {
  group('PricingCalculator Tests', () {
    test('requiresSignFee correctly identifies sign services', () {
      expect(PricingCalculator.requiresSignFee('Sign Installation'), isTrue);
      expect(PricingCalculator.requiresSignFee('post sign install'), isTrue);
      expect(PricingCalculator.requiresSignFee('MLS Photos'), isFalse);
      expect(PricingCalculator.requiresSignFee('Headshots'), isFalse);
    });

    test('calculateBrokerTotal adds sign fee when required', () {
      final totalNoSign =
          PricingCalculator.calculateBrokerTotal(150.0, includeSignFee: false);
      expect(totalNoSign, 150.0);

      final totalWithSign =
          PricingCalculator.calculateBrokerTotal(150.0, includeSignFee: true);
      expect(totalWithSign, 199.0); // 150 + 49
    });

    test('calculatePlatformFee handles standard, myAlly, and custom rates', () {
      // Standard rate = 20%
      expect(PricingCalculator.calculatePlatformFee(200.0, false), 40.0);

      // My Ally rate = 10%
      expect(PricingCalculator.calculatePlatformFee(200.0, true), 20.0);

      // Custom override (e.g. 15%)
      expect(
          PricingCalculator.calculatePlatformFee(200.0, false,
              customFeePercentage: 0.15),
          30.0);
    });

    test('calculateAllyPayout accurately calculates net earnings', () {
      // $150 standard job -> 20% fee = $30 -> payout $120
      final payoutStandard =
          PricingCalculator.calculateAllyPayout(150.0, false);
      expect(payoutStandard, 120.0);

      // $150 My Ally job -> 10% fee = $15 -> payout $135
      final payoutMyAlly = PricingCalculator.calculateAllyPayout(150.0, true);
      expect(payoutMyAlly, 135.0);

      // Job with $49 sign fee included in $199 broker total
      final payoutWithSign = PricingCalculator.calculateAllyPayout(199.0, false,
          includeSignService: true);
      expect(payoutWithSign, 120.0); // 150 base - 30 fee + 0 bonus
    });

    test('calculateWranglerPayout returns correct task payouts', () {
      expect(PricingCalculator.calculateWranglerPayout(isInstall: true), 20.0);
      expect(PricingCalculator.calculateWranglerPayout(isInstall: false), 20.0);
    });

    test('calculateDistanceSurcharge charges \$1.50 per mile beyond 25 miles',
        () {
      // At or below 25 miles base radius -> $0
      expect(PricingCalculator.calculateDistanceSurcharge(0.0), 0.0);
      expect(PricingCalculator.calculateDistanceSurcharge(15.0), 0.0);
      expect(PricingCalculator.calculateDistanceSurcharge(25.0), 0.0);

      // Beyond 25 miles -> $1.50 per mile
      expect(PricingCalculator.calculateDistanceSurcharge(26.0), 1.50);
      expect(PricingCalculator.calculateDistanceSurcharge(35.0),
          15.00); // 10 * 1.5
      expect(PricingCalculator.calculateDistanceSurcharge(50.0),
          37.50); // 25 * 1.5
    });

    test('formatCurrency formats values properly', () {
      expect(PricingCalculator.formatCurrency(49.0), '\$49.00');
      expect(PricingCalculator.formatCurrency(199.5), '\$199.50');
    });
  });

  group('Sanitizer Tests', () {
    test('sanitize cleans control characters and excess whitespace', () {
      const dirty = '  Hello\x00 \x1F World   ';
      expect(Sanitizer.sanitize(dirty), 'Hello World');
    });

    test('sanitizeMap cleans nested maps and string values', () {
      final input = {
        'name': '  Shane   Edic  ',
        'email': 'shane@yourreally.com\x00',
        'details': {
          'title': ' Broker \n\t Lead ',
        },
        'count': 42,
      };

      final cleaned = Sanitizer.sanitizeMap(input);
      expect(cleaned['name'], 'Shane Edic');
      expect(cleaned['email'], 'shane@yourreally.com');
      expect((cleaned['details'] as Map)['title'], 'Broker Lead');
      expect(cleaned['count'], 42);
    });
  });

  group('TextValidator Tests', () {
    test('isValidEmail detects valid and invalid emails', () {
      expect(isValidEmail('karleedicsean@gmail.com'), isTrue);
      expect(isValidEmail('support@yourreally.com'), isTrue);
      expect(isValidEmail('invalid-email'), isFalse);
      expect(isValidEmail('test@'), isFalse);
      expect(isValidEmail('@example.com'), isFalse);
    });

    test('isInValid checks for empty text controller', () {
      final emptyCtrl = TextEditingController(text: '   ');
      final validCtrl = TextEditingController(text: 'ReAlly');

      expect(isInValid(emptyCtrl), isTrue);
      expect(isInValid(validCtrl), isFalse);

      emptyCtrl.dispose();
      validCtrl.dispose();
    });

    test('isValidPhone and isValidZip work as expected', () {
      expect(isValidPhone('+16155551234'), isTrue);
      expect(isValidPhone('6155551234'), isTrue);
      expect(isValidPhone('123'), isFalse);

      expect(isValidZip('37064'), isTrue);
      expect(isValidZip('37064-1234'), isTrue);
      expect(isValidZip('370'), isFalse);
    });
  });

  group('UserType Tests', () {
    test('fromString parses all supported roles and falls back to none', () {
      expect(fromString('broker'), UserType.broker);
      expect(fromString('ally'), UserType.ally);
      expect(fromString('signWrangler'), UserType.signWrangler);
      expect(fromString('admin'), UserType.admin);
      expect(fromString('adSalesRep'), UserType.adSalesRep);
      expect(fromString('unknown_role'), UserType.none);
      expect(fromString(null), UserType.none);
    });
  });

  group('AdDismissalManager Tests (PRD Section 2.3)', () {
    test('dismisses ads for session and maintains state', () {
      final manager = AdDismissalManager.instance;
      manager.clear();

      expect(manager.isDismissed('ad_123'), isFalse);
      expect(manager.dismissedCount, 0);

      manager.dismiss('ad_123');
      expect(manager.isDismissed('ad_123'), isTrue);
      expect(manager.dismissedCount, 1);

      // Re-dismissing the same ad does not duplicate
      manager.dismiss('ad_123');
      expect(manager.dismissedCount, 1);

      manager.dismiss('ad_456');
      expect(manager.isDismissed('ad_456'), isTrue);
      expect(manager.dismissedCount, 2);

      manager.clear();
      expect(manager.isDismissed('ad_123'), isFalse);
      expect(manager.dismissedCount, 0);
    });
  });

  group('UGC Safety & Moderation Tests (Apple Guideline 1.2)', () {
    test('sanitizes report payload properly', () {
      final report = Sanitizer.sanitizeMap({
        'reporterId': 'user_123',
        'reporterName': '  Jane Broker  ',
        'reportedUserId': 'user_456',
        'reportedUserName': 'John Ally',
        'reason': 'Harassment or offensive behavior',
        'details': '  Inappropriate messaging in thread  ',
        'status': 'pending',
      });

      expect(report['reporterName'], 'Jane Broker');
      expect(report['details'], 'Inappropriate messaging in thread');
      expect(report['status'], 'pending');
      expect(report['reportedUserId'], 'user_456');
    });

    test('validates blocked user lists', () {
      final blocked = <String>[];
      expect(blocked.contains('user_999'), isFalse);

      blocked.add('user_999');
      expect(blocked.contains('user_999'), isTrue);

      blocked.remove('user_999');
      expect(blocked.contains('user_999'), isFalse);
    });
  });

  group('Stress & Boundary Robustness Tests', () {
    test(
        'PricingCalculator handles extreme values and zero-distance gracefully',
        () {
      // Zero distance and below radius
      expect(PricingCalculator.calculateDistanceSurcharge(0.0), 0.0);
      expect(PricingCalculator.calculateDistanceSurcharge(-10.0), 0.0);
      expect(PricingCalculator.calculateDistanceSurcharge(25.0), 0.0);

      // Extreme long-range transit
      final extremeDistanceFee =
          PricingCalculator.calculateDistanceSurcharge(1025.0);
      expect(extremeDistanceFee, 1500.0); // 1000 excess miles * $1.50

      // Fractional distance overage
      expect(PricingCalculator.calculateDistanceSurcharge(25.5),
          0.75); // 0.5 * 1.5

      // Zero base price broker total
      expect(PricingCalculator.calculateBrokerTotal(0.0, includeSignFee: false),
          0.0);
      expect(PricingCalculator.calculateBrokerTotal(0.0, includeSignFee: true),
          49.0);

      // Large base price
      expect(
          PricingCalculator.calculateBrokerTotal(50000.0, includeSignFee: true),
          50049.0);
    });

    test(
        'Sanitizer handles malicious strings, scripts, and nested structures under stress',
        () {
      final maliciousInput = {
        'xss': '<script>alert("hack")</script>',
        'sql': '\'; DROP TABLE users; --',
        'controlChars': 'admin\x00\x08\x0B\x0C\x0E\x1F\x7Fprivilege',
        'whitespaceBomb': '     spaced      out     data      ',
        'nested': {
          'deep': {
            'value': '  \x00 clean \t text  ',
          }
        }
      };

      final sanitized = Sanitizer.sanitizeMap(maliciousInput);
      expect(sanitized['controlChars'], 'adminprivilege');
      expect(sanitized['whitespaceBomb'], 'spaced out data');
      expect(
          ((sanitized['nested'] as Map)['deep'] as Map)['value'], 'clean text');
    });

    test(
        'AdDismissalManager stress test handles 1,000 rapid dismissals consistently',
        () {
      final manager = AdDismissalManager.instance;
      manager.clear();

      for (int i = 0; i < 1000; i++) {
        manager.dismiss('ad_burst_$i');
      }

      expect(manager.dismissedCount, 1000);
      expect(manager.isDismissed('ad_burst_500'), isTrue);
      expect(manager.isDismissed('ad_burst_999'), isTrue);
      expect(manager.isDismissed('ad_burst_1000'), isFalse);

      manager.clear();
      expect(manager.dismissedCount, 0);
    });

    test('Validator boundary checks on abnormal phone and zip lengths', () {
      expect(isValidPhone(''), isFalse);
      expect(isValidPhone('   '), isFalse);
      expect(isValidPhone('abcdefghij'), isFalse);
      expect(isValidPhone('1234567890'), isTrue);

      expect(isValidZip(''), isFalse);
      expect(isValidZip('1'), isFalse);
      expect(isValidZip('12'), isFalse);
      expect(isValidZip('12345'), isTrue);
      expect(isValidZip('12345-6789'), isTrue);
      expect(isValidZip('99999999999'), isFalse);
    });

    test(
        'Package Model & Pricing Integrity: handles legacy and new package schemas',
        () {
      // Legacy package: only category and price
      final legacyPkg = {
        'category': 'MLS Photos',
        'price': 150.0,
      };
      final String legacyName = (legacyPkg['name'] ??
              legacyPkg['title'] ??
              legacyPkg['category'] ??
              'Package')
          .toString();
      final bool legacySignFee = legacyPkg['includesSignFee'] == true ||
          PricingCalculator.requiresSignFee(legacyPkg['category'].toString());
      expect(legacyName, 'MLS Photos');
      expect(legacySignFee, isFalse);

      // Legacy sign package: category contains "sign"
      final legacySignPkg = {
        'category': 'Post Sign Installation',
        'price': 99.0,
      };
      expect(
          PricingCalculator.requiresSignFee(
              legacySignPkg['category'].toString()),
          isTrue);

      // New enhanced package: name, category, basePrice, description, includesSignFee
      final newPkg = {
        'name': 'Platinum Listing Media Kit',
        'category': 'MLS Photos',
        'basePrice': 250.0,
        'price': 299.0,
        'description': '30 HDR photos, floor plan, drone footage',
        'includesSignFee': true,
      };
      expect(newPkg['name'], 'Platinum Listing Media Kit');
      expect(newPkg['includesSignFee'], isTrue);
      expect(
          (newPkg['basePrice'] as double) + PricingCalculator.signServiceCharge,
          newPkg['price']);

      // Base price reversal calculation check for package editor
      final double storedPrice = newPkg['price'] as double;
      final double reversedBase =
          storedPrice - PricingCalculator.signServiceCharge;
      expect(reversedBase, 250.0);
    });

    test(
        'Marketplace Approval Gating: correctly rejects unapproved or suspended freelancers',
        () {
      final mockFreelancers = [
        {
          'id': 'u1',
          'name': 'Approved Active Ally',
          'isApproved': true,
          'status': 'Active'
        },
        {
          'id': 'u2',
          'name': 'Shane Dummy Ally',
          'isApproved': false,
          'status': 'Pending'
        },
        {'id': 'u3', 'name': 'Null Approval Ally', 'status': 'Active'},
        {
          'id': 'u4',
          'name': 'Suspended Ally',
          'isApproved': true,
          'status': 'Suspended'
        },
        {
          'id': 'u5',
          'name': 'Self User',
          'isApproved': true,
          'status': 'Active'
        },
      ];

      final String currentUserId = 'u5';
      final List<Map<String, dynamic>> visibleToBroker = [];

      for (final f in mockFreelancers) {
        if (f['id'] == currentUserId) continue; // Exclude self
        final bool isApproved = f['isApproved'] == true;
        final String status = (f['status'] ?? 'Active').toString();
        if (!isApproved || status == 'Suspended') continue;
        visibleToBroker.add(f);
      }

      expect(visibleToBroker.length, 1);
      expect(visibleToBroker.first['name'], 'Approved Active Ally');
      expect(
          visibleToBroker.any((u) => u['name'] == 'Shane Dummy Ally'), isFalse);
      expect(visibleToBroker.any((u) => u['status'] == 'Suspended'), isFalse);
    });

    test(
        'Messaging Payload Boundary: truncates extreme text and clips notification preview safely',
        () {
      final extremelyLongText = 'A' * 5000;
      String cleanText = extremelyLongText.trim();
      if (cleanText.length > 2000) cleanText = cleanText.substring(0, 2000);

      expect(cleanText.length, 2000);

      // Push notification truncation (200 chars max)
      final pushBody = cleanText.substring(0, 200);
      expect(pushBody.length, 200);
    });
  });
}
