import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/data/repositories/booking_repository.dart';
import 'package:viet_du_ky/data/repositories/destination_repository.dart';
import 'package:viet_du_ky/data/repositories/profile_repository.dart';
import 'package:viet_du_ky/data/repositories/review_repository.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/review_model.dart';

class _BookingRepositoryStub extends BookingRepository {
  String? requestedUid;

  @override
  Future<List<OrderModel>> getOrdersByUid(String uid) async {
    requestedUid = uid;
    return const [
      OrderModel(
        orderId: 1,
        userId: 0,
        firebaseUid: 'uid-1',
        totalAmount: 1080,
        bookingDate: '',
        status: 'PAID',
        createdAt: '',
        updatedAt: '',
        orderCode: '#BK-1',
        destinationId: 1,
        contactName: '',
        contactPhone: '',
        contactEmail: '',
      ),
      OrderModel(
        orderId: 2,
        userId: 0,
        firebaseUid: 'uid-1',
        totalAmount: 1080,
        bookingDate: '',
        status: 'PENDING',
        createdAt: '',
        updatedAt: '',
        orderCode: '#BK-2',
        destinationId: 2,
        contactName: '',
        contactPhone: '',
        contactEmail: '',
      ),
      OrderModel(
        orderId: 3,
        userId: 0,
        firebaseUid: 'uid-1',
        totalAmount: 1080,
        bookingDate: '',
        status: 'CANCELLED',
        createdAt: '',
        updatedAt: '',
        orderCode: '#BK-3',
        destinationId: 3,
        contactName: '',
        contactPhone: '',
        contactEmail: '',
      ),
    ];
  }
}

class _ReviewRepositoryStub extends ReviewRepository {
  @override
  Future<List<ReviewModel>> getReviewsByUid(String uid) async {
    return const [
      ReviewModel(
        destinationId: 1,
        userId: 0,
        firebaseUid: 'uid-1',
        rating: 5,
        comment: 'Đáng nhớ',
        createdAt: '',
        updatedAt: '',
      ),
      ReviewModel(
        destinationId: 2,
        userId: 0,
        firebaseUid: 'uid-1',
        rating: 4,
        comment: 'Tốt',
        createdAt: '',
        updatedAt: '',
      ),
    ];
  }
}

class _DestinationRepositoryStub extends DestinationRepository {
  @override
  Future<List<DestinationModel>> getDestinations({
    String? keyword,
    String? region,
    bool onlyUnesco = false,
    bool includeHidden = false,
    double? maxPrice,
    String? duration,
    List<String>? travelStyles,
    int? categoryId,
  }) async {
    return const [
      DestinationModel(
        destinationId: 1,
        provinceId: 10,
        categoryId: 1,
        name: 'A',
        summary: '',
        description: '',
        address: '',
        createdAt: '',
        updatedAt: '',
      ),
      DestinationModel(
        destinationId: 2,
        provinceId: 20,
        categoryId: 1,
        name: 'B',
        summary: '',
        description: '',
        address: '',
        createdAt: '',
        updatedAt: '',
      ),
      DestinationModel(
        destinationId: 3,
        provinceId: 10,
        categoryId: 1,
        name: 'C',
        summary: '',
        description: '',
        address: '',
        createdAt: '',
        updatedAt: '',
      ),
    ];
  }
}

void main() {
  test('maps profile stats by Firebase UID', () async {
    final booking = _BookingRepositoryStub();
    final repository = ProfileRepository(
      bookingRepository: booking,
      reviewRepository: _ReviewRepositoryStub(),
      destinationRepository: _DestinationRepositoryStub(),
    );

    final stats = await repository.getStats('uid-1');

    expect(booking.requestedUid, 'uid-1');
    expect(stats.provincesCount, 2);
    expect(stats.tripsCount, 1);
    expect(stats.reviewsCount, 2);
    expect(stats.activeOrdersCount, 2);
  });
}
