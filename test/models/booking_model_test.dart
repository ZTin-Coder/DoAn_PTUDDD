import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/payment_model.dart';

void main() {
  test('maps Firestore demo order and payment', () {
    final now = Timestamp.fromDate(DateTime.utc(2026, 12, 12));
    final order = OrderModel.fromFirestore('123', {
      'legacyId': 123,
      'userId': 'uid',
      'totalAmount': 1080,
      'bookingDate': now,
      'status': 'PAID',
      'orderCode': '#BK-123',
      'destinationId': 1,
      'contactName': 'Alice',
      'contactPhone': '0900000001',
      'contactEmail': 'alice@example.com',
      'paymentMode': 'DEMO',
      'createdAt': now,
      'updatedAt': now,
    });
    final payment = PaymentModel.fromFirestore('123', {
      'orderId': 123,
      'userId': 'uid',
      'paymentMethod': 'DEMO',
      'amount': 1080,
      'mode': 'DEMO',
      'status': 'SUCCESS',
      'createdAt': now,
    });

    expect(order.orderId, 123);
    expect(order.firebaseUid, 'uid');
    expect(order.status, 'PAID');
    expect(order.paymentMethod, 'DEMO');
    expect(order.toFirestore()['paymentMode'], 'DEMO');
    expect(payment.firebaseUid, 'uid');
    expect(payment.status, 'SUCCESS');
    expect(payment.toFirestore()['mode'], 'DEMO');
  });
}
