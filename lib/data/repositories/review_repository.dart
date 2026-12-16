import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/models/review_model.dart';

class ReviewRepository {
  ReviewRepository({FirebaseFirestore? firestore}) : _firestoreOverride = firestore;
  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Stream<List<ReviewModel>> watchVisibleReviews(int destinationId) => _firestore
      .collection('reviews')
      .where('destinationId', isEqualTo: destinationId)
      .where('status', isEqualTo: 'VISIBLE')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => ReviewModel.fromFirestore(d.id, d.data())).toList());

  Stream<List<ReviewModel>> watchReviewsByUid(String uid) => _firestore
      .collection('reviews').where('userId', isEqualTo: uid).snapshots()
      .map((s) => s.docs.map((d) => ReviewModel.fromFirestore(d.id, d.data())).toList());

  Future<List<ReviewModel>> getReviewsByUid(String uid) async {
    final s = await _firestore.collection('reviews').where('userId', isEqualTo: uid).get();
    return s.docs.map((d) => ReviewModel.fromFirestore(d.id, d.data())).toList();
  }

  Future<void> submitReview(ReviewModel review, {ReviewModel? existing}) async {
    final orderId = review.orderId;
    final uid = review.firebaseUid;
    if (orderId == null || uid == null || review.comment.trim().length < 10 ||
        review.comment.trim().length > 1000) {
      throw StateError('Đánh giá hoặc chuyến đi không hợp lệ.');
    }
    final collection = _firestore.collection('reviews');
    // Prevent duplicate submissions of legacy timestamp-ID reviews in the app.
    // Migrate legacy order-linked documents before enabling the new rules in production.
    if (existing == null) {
      final old = await collection.where('userId', isEqualTo: uid).get();
      if (old.docs.any((d) => d.data()['orderId'] == orderId)) {
        throw StateError('Chuyến đi đã có đánh giá. Vui lòng tải lại lịch sử.');
      }
    }
    final ref = collection.doc(existing?.documentId ?? 'order_$orderId');
    final order = _firestore.collection('orders').doc('$orderId');
    await _firestore.runTransaction((tx) async {
      final trip = (await tx.get(order)).data();
      // A new document is created with set; rules enforce deterministic ID
      // and reject updates that try to overwrite an existing review.
      if (trip == null || trip['userId'] != uid || trip['status'] != 'COMPLETED' ||
          trip['destinationId'] != review.destinationId) {
        throw StateError('Chỉ đánh giá chuyến đi đã hoàn thành của bạn.');
      }
      if (existing == null) {
        final data = review.toFirestore()
          ..['legacyId'] = orderId
          ..['status'] = 'PENDING'
          ..['moderationNote'] = null
          ..['aiNote'] = review.aiNote
          ..['isRewarded'] = false
          ..['createdAt'] = FieldValue.serverTimestamp()
          ..['updatedAt'] = FieldValue.serverTimestamp();
        tx.set(ref, data);
        return;
      }
      final before = (await tx.get(ref)).data();
      if (before == null || before['userId'] != uid || before['orderId'] != orderId ||
          before['destinationId'] != review.destinationId ||
          before['status'] != 'HIDDEN' ||
          (before['revision'] ?? 0) != existing.revision ||
          (before['moderationVersion'] ?? 0) != existing.moderationVersion) {
        throw StateError('Đánh giá đã thay đổi. Vui lòng tải lại lịch sử.');
      }
      tx.update(ref, {
        'rating': review.rating,
        'comment': review.comment,
        'imageUrl': review.imagePath,
        'sceneryRating': review.sceneryRating,
        'serviceRating': review.serviceRating,
        'foodRating': review.foodRating,
        'safetyRating': review.safetyRating,
        'tripType': review.tripType,
        'status': 'PENDING',
        'moderationNote': null,
        'aiNote': review.aiNote,
        'revision': existing.revision + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<bool> watchHelpful(String reviewId, String uid) => _firestore
      .collection('reviews').doc(reviewId).collection('helpfulVotes').doc(uid)
      .snapshots().map((s) => s.exists);

  Future<void> toggleHelpful(String reviewId, String uid) async {
    final ref = _firestore.collection('reviews').doc(reviewId);
    final vote = ref.collection('helpfulVotes').doc(uid);
    await _firestore.runTransaction((tx) async {
      final review = (await tx.get(ref)).data();
      final existingVote = await tx.get(vote);
      if (review == null || review['status'] != 'VISIBLE') {
        throw StateError('Đánh giá không còn hiển thị.');
      }
      final count = (review['helpfulCount'] as num?)?.toInt() ?? 0;
      if (existingVote.exists) {
        if (count <= 0) throw StateError('Số lượt hữu ích không hợp lệ.');
        tx.delete(vote);
      } else {
        tx.set(vote, {'createdAt': FieldValue.serverTimestamp()});
      }
      tx.update(ref, {
        'helpfulCount': count + (existingVote.exists ? -1 : 1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
