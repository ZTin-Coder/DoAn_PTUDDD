import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:viet_du_ky/data/repositories/booking_repository.dart';
import 'package:viet_du_ky/data/repositories/destination_repository.dart';
import 'package:viet_du_ky/data/repositories/review_repository.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/order_detail_model.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/models/ticket_model.dart';
import 'package:viet_du_ky/services/booking_service.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';

class BookingController extends ChangeNotifier {
  static final BookingController instance = BookingController._internal();
  BookingController._internal();

  DestinationModel? _bookingDestination;
  List<TicketModel> _destinationTickets = [];

  String _departureDate = '15/11/2026';
  String _returnDate = '17/11/2026';
  String _pickupPoint = '08:00 Sáng • Đón tại Nhà Hát Lớn Hà Nội';
  int _adultCount = 2;
  int _childCount = 1;
  String _cabinClass = 'Deluxe Ocean View';
  String _contactName = 'Lê Nguyễn Hà Phương';
  String _contactPhone = '0988 123 410';
  String _contactEmail = 'phuong.traveler@vietduky.vn';
  String _specialRequest = '';

  List<OrderModel> _myOrders = [];
  Map<int, ReviewModel> _myReviewsByOrder = {};
  String? _ordersOwnerUid;
  StreamSubscription<List<ReviewModel>>? _reviewSubscription;
  int _ordersRequest = 0;
  String? _reviewHistoryError;
  String? get reviewHistoryError => _reviewHistoryError;
  bool _isLoadingOrders = false;

  DestinationModel? get bookingDestination => _bookingDestination;
  List<TicketModel> get destinationTickets => _destinationTickets;
  String get departureDate => _departureDate;
  String get returnDate => _returnDate;
  String get pickupPoint => _pickupPoint;
  int get adultCount => _adultCount;
  int get childCount => _childCount;
  String get cabinClass => _cabinClass;
  String get contactName => _contactName;
  String get contactPhone => _contactPhone;
  String get contactEmail => _contactEmail;
  String get specialRequest => _specialRequest;
  List<OrderModel> get myOrders =>
      _ordersOwnerUid == AuthController.instance.currentUser?.firebaseUid
          ? _myOrders
          : const [];
  ReviewModel? reviewForOrder(int? orderId) =>
      _ordersOwnerUid == AuthController.instance.currentUser?.firebaseUid
          ? _myReviewsByOrder[orderId]
          : null;
  bool get isLoadingOrders => _isLoadingOrders;

  final BookingRepository _bookingRepository = BookingRepository();
  final DestinationRepository _destinationRepository = DestinationRepository();
  final ReviewRepository _reviewRepository = ReviewRepository();

  Future<void> initBookingSession(DestinationModel destination) async {
    _bookingDestination = destination;
    if (destination.destinationId != null) {
      _destinationTickets = await _destinationRepository
          .getTicketsForDestination(destination.destinationId!);
      final ticketStock = _destinationTickets.fold<int>(
        0,
        (total, ticket) => total + ticket.stockQuantity,
      );
      _bookingDestination =
          destination.copyWith(ticketStockQuantity: ticketStock);
    } else {
      _destinationTickets = [];
      _bookingDestination = destination;
    }

    final user = AuthController.instance.currentUser;
    if (user != null) {
      _contactName = user.fullName;
      _contactPhone = user.phone ?? '0988 123 410';
      _contactEmail = user.email;
    }

    _adultCount = 2;
    _childCount = 1;
    _cabinClass = 'Deluxe Ocean View';
    _pickupPoint = '08:00 Sáng • Đón tại Nhà Hát Lớn Hà Nội';
    _specialRequest = '';
    notifyListeners();
  }

  void setDepartureDates(String start, String end) {
    _departureDate = start;
    _returnDate = end;
    notifyListeners();
  }

  void setPickupPoint(String pickup) {
    _pickupPoint = pickup;
    notifyListeners();
  }

  void updateAdultCount(int delta) {
    final maxSeats = _bookingDestination?.remainingSeats ?? 20;
    final next = _adultCount + delta;
    if (next < 1) return;
    if (next + _childCount > maxSeats) return;
    _adultCount = next;
    notifyListeners();
  }

  void updateChildCount(int delta) {
    final maxSeats = _bookingDestination?.remainingSeats ?? 20;
    final next = _childCount + delta;
    if (next < 0) return;
    if (_adultCount + next > maxSeats) return;
    _childCount = next;
    notifyListeners();
  }

  void setCabinClass(String cabin) {
    _cabinClass = cabin;
    notifyListeners();
  }

  void updateContactInfo({
    required String name,
    required String phone,
    required String email,
  }) {
    _contactName = name;
    _contactPhone = phone;
    _contactEmail = email;
    notifyListeners();
  }

  void setSpecialRequest(String request) {
    _specialRequest = request;
    notifyListeners();
  }

  PriceCalculationResult getEstimatedPrice({
    String? voucherCode,
    bool useRewardPoints = false,
    String paymentMethod = 'CASH',
    int? voucherDiscountOverride,
  }) {
    final dest = _bookingDestination;
    if (dest == null) {
      throw StateError('Không có địa danh để tính giá.');
    }
    final userPoints =
        AuthController.instance.currentUser?.rewardPoints ?? 1250;

    return BookingService.instance.calculatePrice(
      destination: dest,
      tickets: _destinationTickets,
      adultCount: _adultCount,
      childCount: _childCount,
      cabinClass: _cabinClass,
      voucherCode: voucherCode,
      useRewardPoints: useRewardPoints,
      availableUserPoints: userPoints,
      paymentMethod: paymentMethod,
      voucherDiscountOverride: voucherDiscountOverride,
    );
  }

  Future<void> loadMyOrders() async {
    final request = ++_ordersRequest;
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (_ordersOwnerUid != uid || uid == null) {
      _myOrders = [];
      _myReviewsByOrder = {};
      _ordersOwnerUid = uid;
    }
    _isLoadingOrders = true;
    _reviewHistoryError = null;
    notifyListeners();

    try {
      final old = _reviewSubscription;
      _reviewSubscription = null;
      await old?.cancel();
      if (request != _ordersRequest || uid == null) return;
      final orders = await _bookingRepository.getOrdersByUid(uid);
      final reviews = await _reviewRepository.getReviewsByUid(uid);
      if (request != _ordersRequest ||
          AuthController.instance.currentUser?.firebaseUid != uid) return;
      _myOrders = orders;
      _setReviewHistory(reviews);
      _reviewSubscription = _reviewRepository.watchReviewsByUid(uid).listen(
        (items) {
          if (request != _ordersRequest ||
              AuthController.instance.currentUser?.firebaseUid != uid) return;
          _reviewHistoryError = null;
          _setReviewHistory(items);
          notifyListeners();
        },
        onError: (Object error) {
          if (request != _ordersRequest) return;
          _reviewHistoryError = 'Không thể đồng bộ đánh giá. Hãy tải lại.';
          notifyListeners();
        },
      );
    } catch (error) {
      if (request == _ordersRequest) {
        _reviewHistoryError = 'Không thể tải lịch sử chuyến đi. Hãy thử lại.';
      }
      debugPrint('Không thể tải lịch sử: $error');
    } finally {
      if (request == _ordersRequest) {
        _isLoadingOrders = false;
        notifyListeners();
      }
    }
  }

  void _setReviewHistory(List<ReviewModel> reviews) {
    final sorted = [...reviews]..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    _myReviewsByOrder = {
      for (final review in sorted)
        if (review.orderId != null) review.orderId!: review,
    };
  }

  Future<void> cancelReviewHistory() async {
    ++_ordersRequest;
    final old = _reviewSubscription;
    _reviewSubscription = null;
    _myOrders = [];
    _myReviewsByOrder = {};
    _ordersOwnerUid = null;
    _reviewHistoryError = null;
    _isLoadingOrders = false;
    await old?.cancel();
    notifyListeners();
  }

  Future<void> cancelOrder(int orderId) async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) {
      throw StateError('Vui lòng đăng nhập để hủy đơn.');
    }
    await _bookingRepository.cancelDemoOrder(uid: uid, orderId: orderId);
    await loadMyOrders();
  }

  Future<OrderModel?> loadOrder(int orderId) {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) {
      throw StateError('Vui lòng đăng nhập để xem đơn đặt vé.');
    }
    return _bookingRepository.getOrderById(uid: uid, orderId: orderId);
  }

  Future<List<OrderDetailModel>> loadOrderDetails(int orderId) =>
      _bookingRepository.getOrderDetails(orderId);

  Future<PaymentModel?> loadPayment(int orderId) =>
      _bookingRepository.getPaymentByOrderId(orderId);
}
