import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/ticket_model.dart';
import 'package:viet_du_ky/services/booking_service.dart';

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

  test('uses voucher override instead of hardcoded voucher list', () {
    final result = BookingService.instance.calculatePrice(
      destination: destination,
      tickets: tickets,
      adultCount: 1,
      childCount: 0,
      cabinClass: 'Deluxe Ocean View',
      voucherCode: 'TRAVEL50',
      useRewardPoints: false,
      availableUserPoints: 0,
      paymentMethod: 'DEMO',
      voucherDiscountOverride: 50000,
    );

    expect(result.voucherDiscount, 50000);
  });

  test('rejects voucher code without Firebase discount', () {
    expect(
      () => BookingService.instance.calculatePrice(
        destination: destination,
        tickets: tickets,
        adultCount: 1,
        childCount: 0,
        cabinClass: 'Deluxe Ocean View',
        voucherCode: 'TRAVEL50',
        useRewardPoints: false,
        availableUserPoints: 0,
        paymentMethod: 'DEMO',
      ),
      throwsStateError,
    );
  });
}
