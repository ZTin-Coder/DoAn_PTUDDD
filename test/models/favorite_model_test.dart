import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/favorite_model.dart';

void main() {
  test('maps Firebase favorite UID and destination ID', () {
    final model = FavoriteModel.fromFirestore('uid_42', {
      'userId': 'uid',
      'destinationId': 42,
    });

    expect(model.firebaseUid, 'uid');
    expect(model.destinationId, 42);
    expect(model.toFirestore()['userId'], 'uid');
  });
}
