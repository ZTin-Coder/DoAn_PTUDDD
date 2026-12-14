import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/review_model.dart';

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
}
