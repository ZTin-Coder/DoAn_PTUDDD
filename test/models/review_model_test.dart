import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/screens/user/write_review_view.dart';

void main() {
  test('maps Firestore review UID and PENDING status', () {
    final now = Timestamp.fromDate(DateTime.utc(2026, 12, 12));
    final model = ReviewModel.fromFirestore('42', {
      'legacyId': 42,
      'destinationId': 7,
      'userId': 'uid',
      'userName': 'Traveler',
      'rating': 5,
      'comment': 'Rất đáng nhớ',
      'status': 'PENDING',
      'createdAt': now,
      'updatedAt': now,
    });

    expect(model.reviewId, 42);
    expect(model.firebaseUid, 'uid');
    expect(model.status, 'PENDING');
    expect(model.rating, 5);
    expect(model.toFirestore()['userId'], 'uid');
  });

  test('verifies order ownership by Firebase UID and legacy userId fallback',
      () {
    const firestoreUser = UserModel(
      userId: null,
      firebaseUid: 'uid-1',
      email: 'traveler@example.com',
      passwordHash: '',
      fullName: 'Traveler',
      createdAt: '',
      updatedAt: '',
    );
    const matchingOrder = OrderModel(
      orderId: 101,
      userId: 0,
      firebaseUid: 'uid-1',
      totalAmount: 1000000,
      bookingDate: '15/12/2026',
      status: 'COMPLETED',
      createdAt: '',
      updatedAt: '',
      orderCode: '#BK-101',
      destinationId: 1,
      contactName: 'Traveler',
      contactPhone: '0900000001',
      contactEmail: 'traveler@example.com',
    );
    const otherUserOrder = OrderModel(
      orderId: 102,
      userId: 0,
      firebaseUid: 'uid-2',
      totalAmount: 1000000,
      bookingDate: '15/12/2026',
      status: 'COMPLETED',
      createdAt: '',
      updatedAt: '',
      orderCode: '#BK-102',
      destinationId: 1,
      contactName: 'Other',
      contactPhone: '0900000002',
      contactEmail: 'other@example.com',
    );
    const legacyUser = UserModel(
      userId: 7,
      firebaseUid: null,
      email: 'legacy@example.com',
      passwordHash: '',
      fullName: 'Legacy',
      createdAt: '',
      updatedAt: '',
    );
    const legacyOrderMatch = OrderModel(
      orderId: 103,
      userId: 7,
      firebaseUid: null,
      totalAmount: 1000000,
      bookingDate: '15/12/2026',
      status: 'COMPLETED',
      createdAt: '',
      updatedAt: '',
      orderCode: '#BK-103',
      destinationId: 1,
      contactName: 'Legacy',
      contactPhone: '0900000003',
      contactEmail: 'legacy@example.com',
    );
    const legacyOrderMismatch = OrderModel(
      orderId: 104,
      userId: 8,
      firebaseUid: null,
      totalAmount: 1000000,
      bookingDate: '15/12/2026',
      status: 'COMPLETED',
      createdAt: '',
      updatedAt: '',
      orderCode: '#BK-104',
      destinationId: 1,
      contactName: 'Legacy Other',
      contactPhone: '0900000004',
      contactEmail: 'legacy2@example.com',
    );

    expect(
      WriteReviewView.isOrderOwnedByUser(firestoreUser, matchingOrder),
      isTrue,
    );
    expect(
      WriteReviewView.isOrderOwnedByUser(firestoreUser, otherUserOrder),
      isFalse,
    );
    expect(
      WriteReviewView.isOrderOwnedByUser(legacyUser, legacyOrderMatch),
      isTrue,
    );
    expect(
      WriteReviewView.isOrderOwnedByUser(legacyUser, legacyOrderMismatch),
      isFalse,
    );
    expect(
      WriteReviewView.isOrderOwnedByUser(firestoreUser, legacyOrderMismatch),
      isFalse,
    );
    expect(
      WriteReviewView.isOrderOwnedByUser(null, matchingOrder),
      isFalse,
    );
  });
}
