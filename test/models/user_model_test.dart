import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/user_model.dart';

void main() {
  test('toFirestore omits password and preserves Firebase UID fields', () {
    const user = UserModel(
      firebaseUid: 'firebase-uid',
      email: 'traveler@example.com',
      passwordHash: '',
      fullName: 'Traveler',
      phone: '0900000000',
      role: 'TRAVELER',
      status: 'ACTIVE',
      createdAt: '',
      updatedAt: '',
    );

    final map = user.toFirestore();

    expect(map['email'], 'traveler@example.com');
    expect(map['fullName'], 'Traveler');
    expect(map['role'], 'TRAVELER');
    expect(map['status'], 'ACTIVE');
    expect(map.containsKey('PasswordHash'), isFalse);
    expect(map.containsKey('passwordHash'), isFalse);
  });

  test('normalizes unknown Firestore roles to traveler', () {
    final user = UserModel.fromFirestore('firebase-uid', {
      'email': 'traveler@example.com',
      'role': 'UNSUPPORTED',
      'status': 'ACTIVE',
    });

    expect(user.role, 'TRAVELER');
    expect(user.toFirestore()['role'], 'TRAVELER');
  });
}
