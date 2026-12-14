import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/order_detail_model.dart';

void main() {
  test('serializes ticketId as string and reads legacy int', () {
    final detail = OrderDetailModel(
      orderId: 123,
      destinationId: 1,
      ticketId: '11',
      quantity: 2,
      unitPrice: 1000,
      subTotal: 2000,
      ticketName: 'Vé người lớn',
    );

    final payload = detail.toFirestore();
    expect(payload['ticketId'], '11');
    expect(payload['ticketName'], 'Vé người lớn');

    final restored = OrderDetailModel.fromFirestore('11', {
      ...payload,
      'ticketId': 11,
    });
    expect(restored.ticketId, '11');
    expect(restored.ticketName, 'Vé người lớn');
  });
}
