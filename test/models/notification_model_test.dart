import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/notification_model.dart';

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
    expect(model.unread, isTrue);
    expect(model.toFirestore()['userId'], 'uid');
    expect(
      model.toFirestore()['destinationImage'],
      'https://example.com/destination.jpg',
    );
  });
}
