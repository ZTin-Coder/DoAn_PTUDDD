import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/models/review_model.dart';

class ReviewRepository {
  ReviewRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Stream<List<ReviewModel>> watchVisibleReviews(int destinationId) {
    return _firestore
        .collection('reviews')
        .where('destinationId', isEqualTo: destinationId)
        .where('status', isEqualTo: 'VISIBLE')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => ReviewModel.fromFirestore(doc.id, doc.data()),
              )
              .toList(growable: false),
        );
  }

  Future<List<ReviewModel>> getReviewsByUid(String uid) async {
    final snapshot = await _firestore
        .collection('reviews')
        .where('userId', isEqualTo: uid)
        .get();
    return snapshot.docs
        .map((doc) => ReviewModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }

  Future<void> submitReview(ReviewModel review) async {
    final legacyId = DateTime.now().microsecondsSinceEpoch;
    final data = review.toFirestore()
      ..['legacyId'] = legacyId
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await _firestore.collection('reviews').doc('$legacyId').set(data);
  }

  Future<void> incrementHelpful(int reviewId) async {
    final ref = _firestore.collection('reviews').doc('$reviewId');
    await _firestore.runTransaction((transaction) async {
      transaction.update(ref, {
        'helpfulCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
