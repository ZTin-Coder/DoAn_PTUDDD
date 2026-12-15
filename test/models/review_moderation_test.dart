import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/utils/review_moderation.dart';
import 'package:viet_du_ky/models/review_model.dart';

void main() {
  test('a negative review is not automatically spam', () {
    final risk = ReviewModeration.inspect('Dịch vụ chưa tốt, phòng không sạch và tôi thất vọng.');
    expect(risk.score, 0);
    expect(risk.label, 'Thấp');
  });
  test('promotional content and external URL raise priority', () {
    final risk = ReviewModeration.inspect('Mua ngay khuyến mãi tại https://example.test');
    expect(risk.label, 'Cao');
    expect(risk.reasons.length, greaterThanOrEqualTo(2));
  });
  test('repetitive text is flagged, not automatically hidden', () {
    final risk = ReviewModeration.inspect('spam spam spam spam spam spam spam spam spam');
    expect(risk.score, greaterThanOrEqualTo(2));
  });
  test('moderation hints preserve original review model', () {
    final review = ReviewModel.fromFirestore('order_42', {
      'legacyId': 42, 'orderId': 42, 'userId': 'traveler',
      'destinationId': 1, 'status': 'HIDDEN', 'rating': 2,
      'comment': 'Phòng chưa sạch, dịch vụ không ổn.',
      'moderationNote': 'Cần chỉnh sửa', 'revision': 2, 'moderationVersion': 3,
    });
    ReviewModeration.inspect(review.comment);
    expect(review.documentId, 'order_42');
    expect(review.revision, 2);
    expect(review.moderationVersion, 3);
    expect(review.status, 'HIDDEN');
    expect(review.moderationNote, 'Cần chỉnh sửa');
    expect(review.toFirestore()['revision'], 2);
  });
}
