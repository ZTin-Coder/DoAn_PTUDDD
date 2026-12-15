import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/notification_model.dart';
import 'package:viet_du_ky/models/order_detail_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/screens/user/notification_view.dart';

void main() {
  test('maps Firestore notification UID and read state', () {
    final now = Timestamp.fromDate(DateTime.utc(2026, 12, 12));
    final model = NotificationModel.fromFirestore('42', {
      'legacyId': 42,
      'userId': 'uid',
      'relatedDestinationId': 7,
      'destinationImage': 'https://example.com/destination.jpg',
      'title': 'Đã đặt vé',
      'content': 'Đơn đã được xác nhận',
      'isRead': false,
      'type': 'tour',
      'createdAt': now,
    });

    expect(model.notificationId, 42);
    expect(model.firebaseUid, 'uid');
    expect(
        model.relatedDestinationImage, 'https://example.com/destination.jpg');
    expect(model.labelTag, 'Hành trình');
    expect(model.unread, isTrue);
    expect(model.toFirestore()['userId'], 'uid');
    expect(
      model.toFirestore()['destinationImage'],
      'https://example.com/destination.jpg',
    );
  });

  test('resolves destinationId from order or details when notification lacks it', () {
    const notification = NotificationModel(
      userId: 0,
      title: 'Đơn DEMO đã được hủy',
      content: 'Tồn kho đã được hoàn.',
      createdAt: '',
      relatedOrderId: 8088,
    );
    const orderWithDestination = OrderModel(
      userId: 0,
      totalAmount: 3888000,
      bookingDate: '',
      createdAt: '',
      updatedAt: '',
      orderCode: '#BK-8088',
      destinationId: 12,
      contactName: 'Tester',
      contactPhone: '0123456789',
      contactEmail: 'test@example.com',
    );
    const orderWithoutDestination = OrderModel(
      userId: 0,
      totalAmount: 3888000,
      bookingDate: '',
      createdAt: '',
      updatedAt: '',
      orderCode: '#BK-8088',
      destinationId: 0,
      contactName: 'Tester',
      contactPhone: '0123456789',
      contactEmail: 'test@example.com',
    );
    const details = [
      OrderDetailModel(
        orderId: 8088,
        destinationId: 15,
        ticketId: '1',
        quantity: 2,
        unitPrice: 1800000,
        subTotal: 3600000,
      ),
    ];

    expect(
      NotificationView.resolveDestinationId(
        notification,
        order: orderWithDestination,
        details: details,
      ),
      12,
    );
    expect(
      NotificationView.resolveDestinationId(
        notification,
        order: orderWithoutDestination,
        details: details,
      ),
      15,
    );
    expect(
      NotificationView.fallbackDialogTitle(notification),
      'Chi tiết đơn đặt vé',
    );
  });
}
