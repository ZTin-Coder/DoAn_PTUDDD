import 'package:flutter/foundation.dart';
import 'package:viet_du_ky/data/repositories/voucher_repository.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/voucher_model.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/services/booking_service.dart';
import 'package:viet_du_ky/services/loyalty_service.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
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
  final Map<String, VoucherModel> _activeVouchers = {};

  String? get appliedVoucherCode => _appliedVoucherCode;
  VoucherModel? get appliedVoucher =>
      _appliedVoucherCode == null ? null : _activeVouchers[_appliedVoucherCode];
  List<VoucherModel> get availableVouchers =>
      _activeVouchers.values.toList(growable: false);
  bool get useRewardPoints =>
      _useRewardPoints &&
      LoyaltyService.canRedeem(
        AuthController.instance.currentUser?.rewardPoints ?? 0,
      );
  String get selectedPaymentMethod => _selectedPaymentMethod;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;

  PriceCalculationResult get currentBreakdown {
    final base = BookingController.instance.getEstimatedPrice(
      useRewardPoints: useRewardPoints,
      paymentMethod: _selectedPaymentMethod,
    );
    final voucher = appliedVoucher;
    if (voucher == null ||
        !voucher.isUsable() ||
        !voucher.meetsMinOrder(base.grossTotalWithTax)) {
      return base;
    }
    return BookingController.instance.getEstimatedPrice(
      voucherCode: voucher.code,
      useRewardPoints: useRewardPoints,
      paymentMethod: _selectedPaymentMethod,
      voucherDiscountOverride: voucher.calculateDiscount(base.grossTotalWithTax),
    );
  }

  bool applyVoucher(String code) {
    final normalized = code.trim().toUpperCase();
    final voucher = _activeVouchers[normalized];
    if (voucher == null || !voucher.isUsable()) {
      _errorMessage = 'Mã ưu đãi "$code" không hợp lệ hoặc đã hết hạn.';
      notifyListeners();
      return false;
    }

    final grossTotal = BookingController.instance
        .getEstimatedPrice(
          useRewardPoints: useRewardPoints,
          paymentMethod: _selectedPaymentMethod,
        )
        .grossTotalWithTax;
    if (!voucher.meetsMinOrder(grossTotal)) {
      _errorMessage =
          'Đơn tối thiểu ${AppFormatters.formatCurrency(voucher.minOrderAmount)} '
          '(đã gồm VAT) mới áp dụng được mã ${voucher.code}.';
      notifyListeners();
      return false;
    }

    _appliedVoucherCode = normalized;
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  Future<void> loadVouchers() async {
    final vouchers = await _voucherRepository.getActiveVouchers();
    _activeVouchers
      ..clear()
      ..addAll({
        for (final voucher in vouchers) voucher.code.toUpperCase(): voucher,
      });
    final current = appliedVoucher;
    if (_appliedVoucherCode != null &&
        (current == null || !current.isUsable())) {
      _appliedVoucherCode = null;
    }
    notifyListeners();
  }

  void removeVoucher() {
    _appliedVoucherCode = null;
    notifyListeners();
  }

  void toggleRewardPoints(bool enabled) {
    final points = AuthController.instance.currentUser?.rewardPoints ?? 0;
    if (enabled && !LoyaltyService.canRedeem(points)) {
      _useRewardPoints = false;
      _errorMessage =
          'Cần tối thiểu ${LoyaltyService.redeemPoints} điểm để đổi '
          '(bạn đang có $points điểm).';
    } else {
      _useRewardPoints = enabled;
      _errorMessage = null;
    }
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

      final voucher = appliedVoucher;
      final grossTotal = bookingCtrl
          .getEstimatedPrice(
            useRewardPoints: useRewardPoints,
            paymentMethod: _selectedPaymentMethod,
          )
          .grossTotalWithTax;
      String? effectiveVoucherCode;
      int effectiveVoucherDiscount = 0;
      if (_appliedVoucherCode != null) {
        if (voucher == null || !voucher.isUsable()) {
          _appliedVoucherCode = null;
          throw StateError('Mã ưu đãi đã hết hạn hoặc không còn hiệu lực.');
        }
        if (!voucher.meetsMinOrder(grossTotal)) {
          _appliedVoucherCode = null;
          throw StateError(
            'Đơn tối thiểu ${AppFormatters.formatCurrency(voucher.minOrderAmount)} '
            '(đã gồm VAT) mới áp dụng được mã ${voucher.code}.',
          );
        }
        effectiveVoucherCode = voucher.code;
        effectiveVoucherDiscount = voucher.calculateDiscount(grossTotal);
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
        voucherCode: effectiveVoucherCode,
        useRewardPoints: useRewardPoints,
        paymentMethod: _selectedPaymentMethod,
        voucherDiscountOverride: effectiveVoucherDiscount,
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
      _useRewardPoints = false;
      return createdOrder;
    } catch (e) {
      final message = e
          .toString()
          .replaceFirst('Exception: ', '')
          .replaceFirst('Bad state: ', '');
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
