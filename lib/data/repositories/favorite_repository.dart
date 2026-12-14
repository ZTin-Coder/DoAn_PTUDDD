import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/data/repositories/destination_repository.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/favorite_model.dart';

class FavoriteRepository {
  FavoriteRepository({
    FirebaseFirestore? firestore,
    DestinationRepository? destinationRepository,
  })  : _firestoreOverride = firestore,
        _destinationRepository =
            destinationRepository ?? DestinationRepository();

  final FirebaseFirestore? _firestoreOverride;
  final DestinationRepository _destinationRepository;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<List<DestinationModel>> getFavoriteDestinations(String uid) async {
    final snapshot = await _firestore
        .collection('favorites')
        .where('userId', isEqualTo: uid)
        .get();
    final ids = snapshot.docs
        .map(
          (doc) =>
              FavoriteModel.fromFirestore(doc.id, doc.data()).destinationId,
        )
        .toList(growable: false);
    return getFavoriteDestinationsByIds(ids);
  }

  Future<List<DestinationModel>> getFavoriteDestinationsByIds(
    List<int> destinationIds,
  ) async {
    final destinations = await Future.wait(
      destinationIds.map(
        _destinationRepository.getDestinationByLegacyId,
      ),
    );
    return destinations.whereType<DestinationModel>().toList();
  }

  Stream<List<int>> watchFavoriteIds(String uid) {
    return _firestore
        .collection('favorites')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => FavoriteModel.fromFirestore(doc.id, doc.data())
                    .destinationId,
              )
              .toList(growable: false),
        );
  }

  Future<bool> toggleFavorite({
    required String uid,
    required int destinationId,
  }) async {
    final ref = _firestore.collection('favorites').doc('${uid}_$destinationId');
    return _firestore.runTransaction<bool>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (snapshot.exists) {
        transaction.delete(ref);
        return false;
      }
      transaction.set(ref, {
        'userId': uid,
        'destinationId': destinationId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }
}
