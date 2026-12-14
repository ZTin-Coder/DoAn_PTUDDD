import 'package:viet_du_ky/data/repositories/booking_repository.dart';
import 'package:viet_du_ky/data/repositories/destination_repository.dart';
import 'package:viet_du_ky/data/repositories/review_repository.dart';

class ProfileStats {
  final int provincesCount;
  final int tripsCount;
  final int reviewsCount;
  final int activeOrdersCount;

  const ProfileStats({
    required this.provincesCount,
    required this.tripsCount,
    required this.reviewsCount,
    required this.activeOrdersCount,
  });
}

class ProfileRepository {
  ProfileRepository({
    BookingRepository? bookingRepository,
    ReviewRepository? reviewRepository,
    DestinationRepository? destinationRepository,
  })  : _bookingRepository = bookingRepository ?? BookingRepository(),
        _reviewRepository = reviewRepository ?? ReviewRepository(),
        _destinationRepository =
            destinationRepository ?? DestinationRepository();

  final BookingRepository _bookingRepository;
  final ReviewRepository _reviewRepository;
  final DestinationRepository _destinationRepository;

  Future<ProfileStats> getStats(String uid) async {
    final orders = await _bookingRepository.getOrdersByUid(uid);
    final reviews = await _reviewRepository.getReviewsByUid(uid);
    final destinations = await _destinationRepository.getDestinations();
    final destinationProvinceMap = {
      for (final destination in destinations)
        destination.destinationId: destination.provinceId,
    };
    final provinces = orders
        .map((order) => destinationProvinceMap[order.destinationId])
        .where((provinceId) => provinceId != null)
        .toSet();
    return ProfileStats(
      provincesCount: provinces.length,
      tripsCount: orders
          .where(
            (order) => order.status == 'PAID' || order.status == 'COMPLETED',
          )
          .length,
      reviewsCount: reviews.length,
      activeOrdersCount: orders
          .where(
            (order) => order.status == 'PENDING' || order.status == 'PAID',
          )
          .length,
    );
  }
}
