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

  test('protects primary admin from demotion while allowing secondary admins to be revoked', () {
    final defaultPrimary = UserModel.fromFirestore('uid-primary', {
      'email': 'admin@vietduky.com',
      'fullName': 'Admin Chính',
      'role': 'ADMIN',
      'status': 'ACTIVE',
    });
    final flaggedPrimary = UserModel.fromFirestore('uid-flagged', {
      'email': 'backup-owner@vietduky.com',
      'fullName': 'Owner',
      'role': 'ADMIN',
      'status': 'ACTIVE',
      'isPrimaryAdmin': true,
    });
    final secondaryAdmin = UserModel.fromFirestore('uid-thinh', {
      'email': 'thinh@example.com',
      'fullName': 'Thịnh',
      'role': 'ADMIN',
      'status': 'ACTIVE',
    });

    expect(defaultPrimary.isPrimaryAdmin, isTrue);
    expect(defaultPrimary.canBeDemotedFromAdmin, isFalse);

    expect(flaggedPrimary.isPrimaryAdmin, isTrue);
    expect(flaggedPrimary.canBeDemotedFromAdmin, isFalse);

    expect(secondaryAdmin.isPrimaryAdmin, isFalse);
    expect(secondaryAdmin.isAdmin, isTrue);
    expect(secondaryAdmin.canBeDemotedFromAdmin, isTrue);
  });
}
