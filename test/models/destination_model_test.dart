import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/destination_model.dart';

void main() {
  test('maps Firestore destination fields without private manager email', () {
    final createdAt = Timestamp.fromDate(DateTime.utc(2026, 12, 12));
    final model = DestinationModel.fromFirestore('42', {
      'legacyId': 42,
      'provinceId': 1,
      'categoryId': 2,
      'name': 'Vịnh Hạ Long',
      'summary': 'Summary',
      'description': 'Description',
      'address': 'Quảng Ninh',
      'status': 'PUBLISHED',
      'basePrice': 3850000,
      'avgRating': 4.5,
      'reviewCount': 2,
      'isFeatured': true,
      'isUnesco': true,
      'badges': ['Di sản UNESCO'],
      'activities': ['Chèo kayak'],
      'travelStyles': ['Thiên nhiên'],
      'thangLyTuong': [4, 5, 5, 13, 0],
      'nhanMuaDep': '🌾 Mùa lúa chín',
      'createdAt': createdAt,
      'updatedAt': createdAt,
    });

    expect(model.destinationId, 42);
    expect(model.name, 'Vịnh Hạ Long');
    expect(model.status, 'PUBLISHED');
    expect(model.basePrice, 3850000);
    expect(model.badgeList, ['Di sản UNESCO']);
    expect(model.highlightList, ['Chèo kayak']);
    expect(model.thangLyTuong, [4, 5]);
    expect(model.nhanMuaDep, '🌾 Mùa lúa chín');

    final map = model.toFirestore();
    expect(map['legacyId'], 42);
    expect(map['basePrice'], 3850000);
    expect(map['thangLyTuong'], [4, 5]);
    expect(map['nhanMuaDep'], '🌾 Mùa lúa chín');
    expect(map.containsKey('managerEmail'), isFalse);
  });

  test('uses ticket stock as remaining-seat source', () {
    const destination = DestinationModel(
      destinationId: 1,
      provinceId: 1,
      categoryId: 1,
      name: 'Test',
      summary: '',
      description: '',
      address: '',
      createdAt: '',
      updatedAt: '',
      maxCapacity: 20,
      bookedCount: 14,
      ticketStockQuantity: 3,
    );

    expect(destination.remainingSeats, 3);
  });
}
