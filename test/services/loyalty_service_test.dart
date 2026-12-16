import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/services/booking_pricing.dart';
import 'package:viet_du_ky/services/loyalty_service.dart';

void main() {
  group('LoyaltyService.tierForPoints', () {
    test('maps thresholds to tiers', () {
      expect(LoyaltyService.tierForPoints(0), 'ĐỒNG');
      expect(LoyaltyService.tierForPoints(499), 'ĐỒNG');
      expect(LoyaltyService.tierForPoints(500), 'BẠC');
      expect(LoyaltyService.tierForPoints(999), 'BẠC');
      expect(LoyaltyService.tierForPoints(1000), 'VÀNG');
      expect(LoyaltyService.tierForPoints(1999), 'VÀNG');
      expect(LoyaltyService.tierForPoints(2000), 'BẠCH KIM');
      expect(LoyaltyService.tierForPoints(99999), 'BẠCH KIM');
    });

    test('resolveTier promotes but never demotes after spending points', () {
      expect(LoyaltyService.resolveTier('ĐỒNG', 500), 'BẠC');
      expect(LoyaltyService.resolveTier('VÀNG', 200), 'VÀNG');
      expect(LoyaltyService.resolveTier(null, 1200), 'VÀNG');
      expect(LoyaltyService.resolveTier('khác', 0), 'ĐỒNG');
    });
  });

  group('LoyaltyService.completionPoints (0,02% tổng tiền)', () {
    test('floors using integer math', () {
      expect(LoyaltyService.completionPoints(5000000), 1000);
      expect(LoyaltyService.completionPoints(4999999), 999);
      expect(LoyaltyService.completionPoints(3850000), 770);
      expect(LoyaltyService.completionPoints(4999), 0);
      expect(LoyaltyService.completionPoints(0), 0);
      expect(LoyaltyService.completionPoints(-10), 0);
    });

    test('is stable for double inputs', () {
      expect(LoyaltyService.completionPoints(5000000.0), 1000);
      expect(LoyaltyService.completionPoints(1234567.6), 246);
    });
  });

  group('LoyaltyService progress', () {
    test('points to next tier and progress', () {
      expect(LoyaltyService.pointsToNextTier(0), 500);
      expect(LoyaltyService.pointsToNextTier(1250), 750);
      expect(LoyaltyService.pointsToNextTier(2000), isNull);
      expect(LoyaltyService.tierProgress(0), 0);
      expect(LoyaltyService.tierProgress(750), closeTo(0.5, 1e-9));
      expect(LoyaltyService.tierProgress(2500), 1);
    });
  });

  group('Đổi điểm 1000 = -100.000đ', () {
    test('canRedeem requires at least 1000 points', () {
      expect(LoyaltyService.canRedeem(999), isFalse);
      expect(LoyaltyService.canRedeem(1000), isTrue);
    });

    test('pointsDiscount only for exactly 1000 points with enough balance', () {
      expect(BookingPricing.pointsDiscount(1000, 1000), 100000);
      expect(BookingPricing.pointsDiscount(1000, 999), 0);
      expect(BookingPricing.pointsDiscount(500, 5000), 0);
      expect(BookingPricing.pointsDiscount(0, 5000), 0);
    });
  });

  group('Phụ thu hạng phòng', () {
    test('canonical cabin names map to expected surcharge', () {
      expect(BookingPricing.cabinSurcharge(BookingPricing.cabinStandard), 0);
      expect(BookingPricing.cabinSurcharge(BookingPricing.cabinPanorama),
          300000);
      expect(BookingPricing.cabinSurcharge(BookingPricing.cabinRoyal), 650000);
    });
  });
}
