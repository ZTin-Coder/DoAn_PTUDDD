import 'package:flutter/foundation.dart';
import 'package:viet_du_ky/data/repositories/voucher_repository.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/services/booking_service.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/providers/home_controller.dart';
import 'package:viet_du_ky/providers/notification_controller.dart';
import 'package:viet_du_ky/providers/profile_controller.dart';

class PaymentController extends ChangeNotifier {
  static final PaymentController instance = PaymentController._internal();
  PaymentController._internal();

  String? _appliedVoucherCode;
  bool _useRewardPoints = false;
  String _selectedPaymentMethod = WalletTransactionModel.methodBankQr;
  bool _isProcessing = false;
  String? _errorMessage;
  int? _pendingOrderId;
  final VoucherRepository _voucherRepository = VoucherRepository();
  final Map<String, int> _voucherDiscounts = {};

  String? get appliedVoucherCode => _appliedVoucherCode;
  bool get useRewardPoints => _useRewardPoints;
  String get selectedPaymentMethod => _selectedPaymentMethod;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;

  PriceCalculationResult get currentBreakdown {
    return BookingController.instance.getEstimatedPrice(
      voucherCode: _appliedVoucherCode,
      useRewardPoints: _useRewardPoints,
      paymentMethod: _selectedPaymentMethod,
      voucherDiscountOverride: _appliedVoucherCode == null
          ? null
          : _voucherDiscounts[_appliedVoucherCode],
    );
  }

  bool applyVoucher(String code) {
    final normalized = code.trim().toUpperCase();
    if (_voucherDiscounts.containsKey(normalized)) {
      _appliedVoucherCode = normalized;
      _errorMessage = null;
      notifyListeners();
      return true;
    }

    _errorMessage = 'Mã ưu đãi "$code" không hợp lệ hoặc đã hết hạn.';
    notifyListeners();
    return false;
  }

  Future<void> loadVouchers() async {
    final vouchers = await _voucherRepository.getActiveVouchers();
    _voucherDiscounts
      ..clear()
      ..addAll({
        for (final voucher in vouchers)
          voucher.code.toUpperCase(): voucher.discountAmount,
      });
    if (_appliedVoucherCode != null &&
        !_voucherDiscounts.containsKey(_appliedVoucherCode)) {
      _appliedVoucherCode = null;
    }
    notifyListeners();
  }

  void removeVoucher() {
    _appliedVoucherCode = null;
    notifyListeners();
  }

  void toggleRewardPoints(bool enabled) {
    _useRewardPoints = false;
    _errorMessage =
        enabled ? 'Sử dụng điểm thưởng tạm thời bị vô hiệu hóa.' : null;
    notifyListeners();
  }

  void selectPaymentMethod(String methodCode) {
    _selectedPaymentMethod = methodCode;
    notifyListeners();
  }

  Future<OrderModel?> confirmAndPay({String? sourceAccount}) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    final appliedVoucherCode = _appliedVoucherCode;
    try {
      final bookingCtrl = BookingController.instance;
      final user = AuthController.instance.currentUser;
      if (user == null || user.firebaseUid == null) {
        throw StateError('Vui lòng đăng nhập để đặt vé.');
      }

      final dest = bookingCtrl.bookingDestination;
      if (dest == null) {
        throw StateError('Không có địa danh để đặt vé.');
      }

      _pendingOrderId ??= DateTime.now().microsecondsSinceEpoch;
      final createdOrder = await BookingService.instance.submitBooking(
        requestId: _pendingOrderId!,
        user: user,
        destination: dest,
        tickets: bookingCtrl.destinationTickets,
        bookingDate: bookingCtrl.departureDate,
        pickupPoint: bookingCtrl.pickupPoint,
        adultCount: bookingCtrl.adultCount,
        childCount: bookingCtrl.childCount,
        cabinClass: bookingCtrl.cabinClass,
        contactName: bookingCtrl.contactName,
        contactPhone: bookingCtrl.contactPhone,
        contactEmail: bookingCtrl.contactEmail,
        specialRequest: bookingCtrl.specialRequest,
        voucherCode: _appliedVoucherCode,
        useRewardPoints: _useRewardPoints,
        paymentMethod: _selectedPaymentMethod,
        voucherDiscountOverride: _appliedVoucherCode == null
            ? 0
            : _voucherDiscounts[_appliedVoucherCode] ?? 0,
        sourceAccount: sourceAccount,
      );

      // Đồng bộ toàn bộ dữ liệu liên quan sau khi tạo đơn thành công
      await Future.wait([
        AuthController.instance.refreshCurrentUser(),
        bookingCtrl.loadMyOrders(),
        HomeController.instance.loadHomeData(),
        NotificationController.instance.loadNotifications(),
        ProfileController.instance.loadProfileStats(),
      ]);

      _pendingOrderId = null;
      return createdOrder;
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');
      if (appliedVoucherCode != null &&
          (message.contains('voucher') ||
              message.contains('Voucher') ||
              message.contains('giảm giá') ||
              message.contains('Tổng tiền') ||
              message.contains('hết hạn'))) {
        await loadVouchers();
        _errorMessage =
            'Voucher đã thay đổi hoặc hết hạn. Giá đã được tải lại; '
            'vui lòng kiểm tra trước khi đặt lại.';
      } else {
        _errorMessage = message;
      }
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }
}
