import 'package:viet_du_ky/services/loyalty_service.dart';

class BookingPricing {
  /// Tên hạng phòng chuẩn. UI, tính giá và Firestore Rules phải dùng đúng các
  /// chuỗi này (khi viết lại rules hãy so khớp chính xác theo hằng số này).
  static const String cabinStandard = 'Deluxe Ocean View';
  static const String cabinPanorama = 'Panorama Balcony VIP';
  static const String cabinRoyal = 'Royal Suite Tổng Thống';

  static const int panoramaSurcharge = 300000;
  static const int royalSurcharge = 650000;

  static int cabinSurcharge(String cabinClass) {
    if (cabinClass.contains('Royal Suite') ||
        cabinClass.contains('Tổng Thống')) {
      return royalSurcharge;
    }
    if (cabinClass.contains('Panorama') || cabinClass.contains('VIP')) {
      return panoramaSurcharge;
    }
    return 0;
  }

  /// 1000 điểm = -100.000đ. Chỉ hợp lệ khi đổi đúng 1000 điểm và đủ số dư.
  static int pointsDiscount(int pointsUsed, int availablePoints) {
    if (pointsUsed == LoyaltyService.redeemPoints &&
        availablePoints >= LoyaltyService.redeemPoints) {
      return LoyaltyService.redeemDiscountAmount;
    }
    return 0;
  }

  static int paymentMethodDiscount(String paymentMethod) {
    return paymentMethod.toUpperCase() == 'VNPAY' ? 50000 : 0;
  }

  static int taxAmount(int subTotal) {
    return (subTotal * 0.08).round();
  }
}
