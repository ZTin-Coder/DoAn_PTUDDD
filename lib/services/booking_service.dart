import 'package:viet_du_ky/data/repositories/booking_repository.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/order_detail_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/ticket_model.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/services/booking_pricing.dart';
import 'package:viet_du_ky/services/booking_schedule.dart';
import 'package:viet_du_ky/services/loyalty_service.dart';

class PriceCalculationResult {
  final double adultUnitPrice;
  final double childUnitPrice;
  final double cabinSurcharge;
  final double adultTotal;
  final double childTotal;
  final double subTotalBeforeTax;
  final double taxAndServiceFee; // 8% VAT
  final double voucherDiscount;
  final double pointsDiscount;
  final double paymentMethodDiscount;
  final double totalDiscount;
  final double finalTotal;

  /// Tổng tiền đã gồm thuế 8% VAT (trước giảm giá), dùng để đối chiếu mức đơn
  /// tối thiểu của Voucher.
  double get grossTotalWithTax => subTotalBeforeTax + taxAndServiceFee;

  const PriceCalculationResult({
    required this.adultUnitPrice,
    required this.childUnitPrice,
    required this.cabinSurcharge,
    required this.adultTotal,
    required this.childTotal,
    required this.subTotalBeforeTax,
    required this.taxAndServiceFee,
    required this.voucherDiscount,
    required this.pointsDiscount,
    required this.paymentMethodDiscount,
    required this.totalDiscount,
    required this.finalTotal,
  });
}

class BookingService {
  static final BookingService instance = BookingService._internal();
  BookingService._internal();

  double getCabinSurcharge(String cabinClass) {
    return BookingPricing.cabinSurcharge(cabinClass).toDouble();
  }

  TicketModel? _findTicket(List<TicketModel> tickets, String ticketType) {
    for (final ticket in tickets) {
      final normalizedType = ticket.ticketType?.toUpperCase();
      final normalizedName = ticket.ticketName.toLowerCase();
      final isType = normalizedType == ticketType ||
          (ticketType == 'ADULT' &&
              (normalizedName.contains('người lớn') ||
                  normalizedName.contains('adult'))) ||
          (ticketType == 'CHILD' &&
              (normalizedName.contains('trẻ em') ||
                  normalizedName.contains('child')));
      if (isType) return ticket;
    }
    return null;
  }

  PriceCalculationResult calculatePrice({
    required DestinationModel destination,
    required List<TicketModel> tickets,
    required int adultCount,
    required int childCount,
    required String cabinClass,
    String? voucherCode,
    required bool useRewardPoints,
    required int availableUserPoints,
    required String paymentMethod,
    int? voucherDiscountOverride,
  }) {
    final adultTicket = _findTicket(tickets, 'ADULT');
    if (adultTicket == null) {
      throw StateError('Không tìm thấy vé người lớn.');
    }
    final childTicket = childCount > 0 ? _findTicket(tickets, 'CHILD') : null;
    if (childCount > 0 && childTicket == null) {
      throw StateError('Không tìm thấy vé trẻ em.');
    }

    final adultBase = adultTicket.price;
    final childBase = childTicket?.price ?? (adultBase * 0.65).roundToDouble();

    final surcharge = getCabinSurcharge(cabinClass);
    final adultUnit = adultBase;
    final adultTotal = adultUnit * adultCount;
    final childTotal = childBase * childCount;
    final subTotal = adultTotal + childTotal + surcharge;

    // Thuế & Phí dịch vụ du lịch (8% VAT chuẩn theo UI10: 3.850.000 * 8% = 308.000đ)
    final taxFee = BookingPricing.taxAmount(subTotal.round()).toDouble();
    final normalizedVoucher = voucherCode?.trim().toUpperCase();
    if (normalizedVoucher != null &&
        normalizedVoucher.isNotEmpty &&
        voucherDiscountOverride == null) {
      throw StateError('Không thể xác định giá trị voucher.');
    }
    final voucherDisc = (voucherDiscountOverride ?? 0).toDouble();

    // 1000 Điểm Ký Sự = -100.000đ (chỉ áp dụng khi đủ điểm).
    final pointsDisc = useRewardPoints
        ? BookingPricing.pointsDiscount(
            LoyaltyService.redeemPoints,
            availableUserPoints,
          ).toDouble()
        : 0.0;
    final methodDisc =
        BookingPricing.paymentMethodDiscount(paymentMethod).toDouble();

    final totalDisc = voucherDisc + pointsDisc + methodDisc;
    final finalAmount =
        (subTotal + taxFee - totalDisc).clamp(0.0, double.infinity);

    return PriceCalculationResult(
      adultUnitPrice: adultUnit,
      childUnitPrice: childBase,
      cabinSurcharge: surcharge,
      adultTotal: adultTotal,
      childTotal: childTotal,
      subTotalBeforeTax: subTotal,
      taxAndServiceFee: taxFee,
      voucherDiscount: voucherDisc,
      pointsDiscount: pointsDisc,
      paymentMethodDiscount: methodDisc,
      totalDiscount: totalDisc,
      finalTotal: finalAmount,
    );
  }

  Future<OrderModel> submitBooking({
    required int requestId,
    required UserModel user,
    required DestinationModel destination,
    required List<TicketModel> tickets,
    required String bookingDate,
    required String pickupPoint,
    required int adultCount,
    required int childCount,
    required String cabinClass,
    required String contactName,
    required String contactPhone,
    required String contactEmail,
    String? specialRequest,
    String? voucherCode,
    required bool useRewardPoints,
    required String
        paymentMethod, // 'DEMO' | 'BANK_QR' | 'BANK_CARD' | 'WALLET' | 'CASH'
    required int voucherDiscountOverride,
    String? sourceAccount,
  }) async {
    if (user.firebaseUid == null) {
      throw Exception('Phiên đăng nhập không hợp lệ. Vui lòng đăng nhập lại.');
    }

    final parsedDeparture = BookingSchedule.tryParse(bookingDate);
    if (parsedDeparture == null ||
        !BookingSchedule.isDepartureAfterToday(parsedDeparture)) {
      throw StateError('Ngày khởi hành phải sau ngày hiện tại.');
    }

    final totalGuests = adultCount + childCount;
    if (totalGuests <= 0) {
      throw Exception('Số lượng hành khách phải lớn hơn 0.');
    }

    if (destination.remainingSeats < totalGuests) {
      throw Exception(
        'Tour hiện chỉ còn ${destination.remainingSeats} chỗ trống, không đủ cho $totalGuests khách.',
      );
    }

    final calc = calculatePrice(
      destination: destination,
      tickets: tickets,
      adultCount: adultCount,
      childCount: childCount,
      cabinClass: cabinClass,
      voucherCode: voucherCode,
      useRewardPoints:
          useRewardPoints && LoyaltyService.canRedeem(user.rewardPoints),
      availableUserPoints: user.rewardPoints,
      paymentMethod: paymentMethod,
      voucherDiscountOverride: voucherDiscountOverride,
    );

    final nowIso = DateTime.now().toIso8601String();
    final uniqueOrderCode =
        '#BK-${(DateTime.now().millisecondsSinceEpoch % 9000 + 1000)}';

    final adultTicket = _findTicket(tickets, 'ADULT');
    final childTicket = childCount > 0 ? _findTicket(tickets, 'CHILD') : null;
    if (adultTicket?.ticketId == null) {
      throw StateError('Vé người lớn không có mã hợp lệ.');
    }
    if (childCount > 0 && childTicket?.ticketId == null) {
      throw StateError('Vé trẻ em không có mã hợp lệ.');
    }
    if ((adultTicket?.stockQuantity ?? 0) < adultCount) {
      throw StateError('Vé người lớn không đủ tồn kho.');
    }
    if (childCount > 0 && (childTicket?.stockQuantity ?? 0) < childCount) {
      throw StateError('Vé trẻ em không đủ tồn kho.');
    }

    final adultTicketId = adultTicket!.ticketId!;
    final childTicketId = childTicket?.ticketId;

    final details = <OrderDetailModel>[
      OrderDetailModel(
        orderId: 0,
        ticketId: adultTicketId.toString(),
        quantity: adultCount,
        unitPrice: calc.adultUnitPrice,
        subTotal: calc.adultTotal,
      ),
      if (childCount > 0)
        OrderDetailModel(
          orderId: 0,
          ticketId: childTicketId!.toString(),
          quantity: childCount,
          unitPrice: calc.childUnitPrice,
          subTotal: calc.childTotal,
        ),
    ];

    final upperMethod = paymentMethod.trim().toUpperCase();
    final normalizedMethod = (upperMethod == 'BANK_QR' ||
            upperMethod == 'BANK_CARD' ||
            upperMethod == 'WALLET' ||
            upperMethod == 'CASH' ||
            upperMethod == 'DEMO')
        ? upperMethod
        : 'DEMO';
    final redeemPoints =
        useRewardPoints && LoyaltyService.canRedeem(user.rewardPoints);

    final order = OrderModel(
      orderId: requestId,
      userId: user.userId ?? 0,
      firebaseUid: user.firebaseUid,
      totalAmount: calc.finalTotal,
      bookingDate: bookingDate,
      status: 'PENDING',
      createdAt: nowIso,
      updatedAt: nowIso,
      orderCode: uniqueOrderCode,
      destinationId: destination.destinationId ?? 1,
      adultCount: adultCount,
      childCount: childCount,
      cabinClass: cabinClass,
      cabinSurcharge: calc.cabinSurcharge,
      pickupPoint: pickupPoint,
      contactName: contactName.trim(),
      contactPhone: contactPhone.trim(),
      contactEmail: contactEmail.trim(),
      specialRequest: specialRequest?.trim(),
      voucherCode: voucherCode,
      discountAmount: calc.totalDiscount,
      pointsUsed: redeemPoints ? LoyaltyService.redeemPoints : 0,
      taxAmount: calc.taxAndServiceFee,
      subStatus: 'NONE',
      paymentMethod: normalizedMethod,
    );
    return BookingRepository().submitDemoBooking(
      requestId: requestId,
      uid: user.firebaseUid!,
      order: order,
      details: details,
      sourceAccount: sourceAccount,
    );
  }
}
