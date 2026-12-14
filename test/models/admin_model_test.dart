import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/user_model.dart';

void main() {
  test('maps Firestore admin profile and role', () {
    final now = Timestamp.fromDate(DateTime.utc(2026, 12, 12));
    final model = UserModel.fromFirestore('admin-uid', {
      'email': 'admin@example.com',
      'fullName': 'Admin',
      'phone': '0900000001',
      'role': 'ADMIN',
      'status': 'ACTIVE',
      'createdAt': now,
      'updatedAt': now,
    });

    expect(model.firebaseUid, 'admin-uid');
    expect(model.isAdmin, isTrue);
    expect(model.isActive, isTrue);
    expect(model.toFirestore()['role'], 'ADMIN');
  });
}
