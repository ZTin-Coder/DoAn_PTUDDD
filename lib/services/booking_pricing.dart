class BookingPricing {
  static int cabinSurcharge(String cabinClass) {
    if (cabinClass.contains('Royal Suite') ||
        cabinClass.contains('Tổng Thống')) {
      return 650000;
    }
    if (cabinClass.contains('Panorama') || cabinClass.contains('VIP')) {
      return 300000;
    }
    return 0;
  }

  static int pointsDiscount(int pointsUsed, int availablePoints) {
    if (pointsUsed == 500 && availablePoints >= 500) {
      return 100000;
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
