import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/ticket_model.dart';
import 'package:viet_du_ky/models/voucher_model.dart';
import 'package:viet_du_ky/services/booking_pricing.dart';
import 'package:viet_du_ky/services/booking_service.dart';
import 'package:viet_du_ky/services/ticket_image_saver.dart';

void main() {
  const destination = DestinationModel(
    destinationId: 1,
    provinceId: 1,
    categoryId: 1,
    name: 'Test',
    summary: '',
    description: '',
    address: '',
    createdAt: '',
    updatedAt: '',
  );
  const tickets = [
    TicketModel(
      ticketId: 11,
      destinationId: 1,
      ticketName: 'Vé người lớn',
      ticketType: 'ADULT',
      price: 1000000,
      stockQuantity: 5,
    ),
  ];

  PriceCalculationResult price({
    required bool usePoints,
    required int points,
    String cabin = BookingPricing.cabinStandard,
    String method = 'DEMO',
  }) =>
      BookingService.instance.calculatePrice(
        destination: destination,
        tickets: tickets,
        adultCount: 2,
        childCount: 0,
        cabinClass: cabin,
        useRewardPoints: usePoints,
        availableUserPoints: points,
        paymentMethod: method,
      );

  test('đổi 1000 điểm trừ đúng 100.000đ vào tổng thanh toán', () {
    final without = price(usePoints: false, points: 5000);
    final withPoints = price(usePoints: true, points: 5000);
    expect(withPoints.pointsDiscount, 100000);
    expect(withPoints.finalTotal, without.finalTotal - 100000);
  });

  test('không đủ 1000 điểm thì không được giảm giá', () {
    final result = price(usePoints: true, points: 999);
    expect(result.pointsDiscount, 0);
    expect(result.finalTotal, price(usePoints: false, points: 999).finalTotal);
  });

  test('phụ thu hạng phòng tính một lần cho mỗi đơn', () {
    final standard = price(usePoints: false, points: 0);
    final panorama = price(
      usePoints: false,
      points: 0,
      cabin: BookingPricing.cabinPanorama,
    );
    final royal = price(
      usePoints: false,
      points: 0,
      cabin: BookingPricing.cabinRoyal,
    );
    expect(panorama.subTotalBeforeTax - standard.subTotalBeforeTax, 300000);
    expect(royal.subTotalBeforeTax - standard.subTotalBeforeTax, 650000);
    expect(royal.cabinSurcharge, 650000);
    expect(royal.adultUnitPrice, 1000000);
  });

  test('thanh toán bằng Ví Du Ký Pay không bị trừ/ưu đãi theo phương thức', () {
    final wallet = price(usePoints: false, points: 0, method: 'WALLET');
    final demo = price(usePoints: false, points: 0, method: 'DEMO');
    expect(wallet.finalTotal, demo.finalTotal);
    expect(wallet.paymentMethodDiscount, 0);
  });

  test('tổng tiền không bao giờ âm', () {
    final result = BookingService.instance.calculatePrice(
      destination: destination,
      tickets: tickets,
      adultCount: 1,
      childCount: 0,
      cabinClass: BookingPricing.cabinStandard,
      voucherCode: 'BIG',
      useRewardPoints: true,
      availableUserPoints: 1000,
      paymentMethod: 'DEMO',
      voucherDiscountOverride: 5000000,
    );
    expect(result.finalTotal, 0);
  });

  test('đơn tối thiểu voucher kiểm tra trên tổng gồm VAT (grossTotalWithTax)', () {
    // 1 vé * 1.000.000đ + 8% VAT = 1.080.000đ -> đủ điều kiện đơn tối thiểu 1.050.000đ
    final oneTicket = BookingService.instance.calculatePrice(
      destination: destination,
      tickets: tickets,
      adultCount: 1,
      childCount: 0,
      cabinClass: BookingPricing.cabinStandard,
      useRewardPoints: false,
      availableUserPoints: 0,
      paymentMethod: 'DEMO',
    );
    expect(oneTicket.subTotalBeforeTax, 1000000);
    expect(oneTicket.taxAndServiceFee, 80000);
    expect(oneTicket.grossTotalWithTax, 1080000);

    final voucher = VoucherModel(
      code: 'VAT1050',
      discountAmount: 100000,
      minOrderAmount: 1050000,
      status: 'ACTIVE',
      validFrom: Timestamp.fromDate(DateTime(2026)),
      validUntil: Timestamp.fromDate(DateTime(2028)),
      description: 'Test VAT',
    );
    expect(voucher.meetsMinOrder(oneTicket.subTotalBeforeTax), isFalse);
    expect(voucher.meetsMinOrder(oneTicket.grossTotalWithTax), isTrue);
  });

  test('sanitizeFileName tạo tên file PNG an toàn cho E-Ticket', () {
    expect(TicketImageSaver.sanitizeFileName('#VDK-2026/01'), 'ETicket_VDK-2026_01.png');
    expect(TicketImageSaver.sanitizeFileName('///'), 'ETicket_ticket.png');
  });
}
