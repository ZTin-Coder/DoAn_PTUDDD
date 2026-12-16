import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/providers/payment_controller.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/screens/booking/booking_payment_simulation_view.dart';
import 'package:viet_du_ky/screens/wallet/wallet_top_up_sheet.dart';
import 'package:viet_du_ky/services/loyalty_service.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';

class CheckoutView extends StatefulWidget {
  const CheckoutView({super.key});

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  final TextEditingController _voucherController = TextEditingController();

  List<Map<String, dynamic>> _paymentMethods() {
    final balance = AuthController.instance.currentUser?.walletBalance ?? 0;
    return [
      {
        'code': WalletTransactionModel.methodWallet,
        'title': 'Ví Du Ký Pay',
        'subtitle': 'Số dư hiện tại: ${AppFormatters.formatCurrency(balance)}',
        'icon': Icons.account_balance_wallet_rounded,
      },
      {
        'code': WalletTransactionModel.methodBankQr,
        'title': 'Chuyển khoản / Quét mã QR',
        'subtitle': 'Quét mã VietQR theo số tiền • Miễn phí (DEMO)',
        'icon': Icons.qr_code_2_rounded,
      },
      {
        'code': WalletTransactionModel.methodBankCard,
        'title': 'Thẻ ngân hàng / Thẻ quốc tế',
        'subtitle': 'ATM nội địa, Visa, Mastercard • Miễn phí (DEMO)',
        'icon': Icons.credit_card_rounded,
      },
      {
        'code': PaymentModel.methodCash,
        'title': 'Tiền mặt khi khởi hành',
        'subtitle':
            'Thanh toán cho hướng dẫn viên khi check-in • Không cần trả trước',
        'icon': Icons.payments_rounded,
      },
    ];
  }

  @override
  void initState() {
    super.initState();
    _voucherController.text =
        PaymentController.instance.appliedVoucherCode ?? '';
    PaymentController.instance.addListener(_onChanged);
    BookingController.instance.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PaymentController.instance.loadVouchers();
    });
  }

  @override
  void dispose() {
    PaymentController.instance.removeListener(_onChanged);
    BookingController.instance.removeListener(_onChanged);
    _voucherController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _handleProceedToPayment() async {
    final bookingCtrl = BookingController.instance;
    final payCtrl = PaymentController.instance;
    final breakdown = payCtrl.currentBreakdown;

    if (bookingCtrl.bookingDestination == null || breakdown.finalTotal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Không thể tiếp tục thanh toán vì thông tin đặt tour chưa hợp lệ.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    final selectedMethod = payCtrl.selectedPaymentMethod;
    if (selectedMethod == WalletTransactionModel.methodWallet) {
      await _payWithWallet(payCtrl, breakdown.finalTotal);
      return;
    }
    if (selectedMethod == PaymentModel.methodCash) {
      await _payWithCash(payCtrl, breakdown.finalTotal);
      return;
    }
    final method = (selectedMethod == WalletTransactionModel.methodBankQr ||
            selectedMethod == WalletTransactionModel.methodBankCard)
        ? selectedMethod
        : WalletTransactionModel.methodBankQr;
    if (payCtrl.selectedPaymentMethod != method) {
      payCtrl.selectPaymentMethod(method);
    }

    final suffix = DateTime.now().millisecondsSinceEpoch % 1000000;
    final transactionCode = 'VDKTOUR$suffix';
    final guestSummary = bookingCtrl.childCount > 0
        ? '${bookingCtrl.adultCount} Lớn, ${bookingCtrl.childCount} Trẻ em'
        : '${bookingCtrl.adultCount} Người lớn';

    await Navigator.pushNamed(
      context,
      AppRoutes.bookingPaymentSimulation,
      arguments: BookingPaymentSimulationArgs(
        paymentMethod: method,
        amount: breakdown.finalTotal.round(),
        transactionCode: transactionCode,
        destinationName: bookingCtrl.bookingDestination!.name,
        bookingDate: bookingCtrl.departureDate,
        guestSummary: guestSummary,
      ),
    );
  }

  Future<void> _payWithWallet(
    PaymentController payCtrl,
    double total,
  ) async {
    final balance = AuthController.instance.currentUser?.walletBalance ?? 0;
    if (balance < total) {
      final topUp = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Số dư Ví Du Ký Pay không đủ'),
          content: Text(
            'Cần ${AppFormatters.formatCurrency(total)} nhưng số dư hiện tại '
            'chỉ còn ${AppFormatters.formatCurrency(balance)}. '
            'Bạn có muốn nạp thêm tiền không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Để sau'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Nạp thêm tiền'),
            ),
          ],
        ),
      );
      if (topUp == true && mounted) {
        await WalletTopUpSheet.show(context);
        if (mounted) setState(() {});
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thanh toán bằng Ví Du Ký Pay'),
        content: Text(
          'Trừ ${AppFormatters.formatCurrency(total)} từ ví.\n'
          'Số dư sau thanh toán: '
          '${AppFormatters.formatCurrency(balance - total)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận thanh toán'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final order = await payCtrl.confirmAndPay(sourceAccount: 'Ví Du Ký Pay');
    if (!mounted) return;
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            payCtrl.errorMessage ?? 'Không thể thanh toán bằng Ví Du Ký Pay.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }
    await BookingPaymentSimulationView.showBookingSuccessDialog(
      context,
      order,
      fallbackMethod: WalletTransactionModel.methodWallet,
    );
  }

  Future<void> _payWithCash(
    PaymentController payCtrl,
    double total,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thanh toán tiền mặt khi khởi hành'),
        content: Text(
          'Bạn sẽ thanh toán ${AppFormatters.formatCurrency(total)} '
          'cho hướng dẫn viên khi check-in. '
          'Đơn sẽ được gửi đến quản trị viên để duyệt trước.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận đặt tour'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final order = await payCtrl.confirmAndPay(sourceAccount: 'Tiền mặt');
    if (!mounted) return;
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            payCtrl.errorMessage ?? 'Không thể đặt tour thanh toán tiền mặt.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }
    await BookingPaymentSimulationView.showBookingSuccessDialog(
      context,
      order,
      fallbackMethod: PaymentModel.methodCash,
    );
  }

  Widget _buildSummaryInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.beVietnamPro(
            fontSize: 12,
            color: AppColors.outline,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingCtrl = BookingController.instance;
    final payCtrl = PaymentController.instance;
    final breakdown = payCtrl.currentBreakdown;
    final userPoints = AuthController.instance.currentUser?.rewardPoints ?? 0;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 12,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 114,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildBookingRecapCard(bookingCtrl),
                const SizedBox(height: 16),
                _buildVoucherAndPointsCard(payCtrl, userPoints),
                const SizedBox(height: 16),
                _buildPaymentMethodSelector(payCtrl),
                const SizedBox(height: 16),
                _buildPriceBreakdownCard(bookingCtrl, breakdown),
              ],
            ),
          ),
          _buildFixedHeader(context),
          _buildStickyPayBottomBar(context, payCtrl, breakdown.finalTotal),
        ],
      ),
    );
  }

  Widget _buildFixedHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: topPadding + 64,
            padding: EdgeInsets.only(
              top: topPadding,
              left: AppConstants.margin,
              right: AppConstants.margin,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface.withOpacity(0.88),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withOpacity(0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Transform.translate(
                  offset: const Offset(-8, 0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.pop(context),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        size: 24,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ),
                Text(
                  'Thanh Toán An Toàn',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Bước 2/2',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBookingRecapCard(BookingController ctrl) {
    final destName = ctrl.bookingDestination?.name ?? 'Vịnh Hạ Long';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                size: 18,
                color: AppColors.secondary,
              ),
              const SizedBox(width: 6),
              Text(
                'Xác nhận thông tin hành trình',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: AppColors.surfaceContainer),
          _buildSummaryInfoRow('Điểm đến:', destName),
          const SizedBox(height: 6),
          _buildSummaryInfoRow(
            'Lịch trình:',
            '${ctrl.departureDate} - ${ctrl.returnDate}',
          ),
          const SizedBox(height: 6),
          _buildSummaryInfoRow('Hạng phòng:', ctrl.cabinClass),
          const SizedBox(height: 6),
          _buildSummaryInfoRow(
            'Khách hàng:',
            '${ctrl.contactName} (${ctrl.contactPhone})',
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherAndPointsCard(
    PaymentController payCtrl,
    int userPoints,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ưu đãi & Điểm Ký Sự Ngọc Bích',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TextField(
                    controller: _voucherController,
                    textCapitalization: TextCapitalization.characters,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Nhập mã (VD: VIETDUKY20)',
                      hintStyle: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        color: AppColors.outline,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    final ok = payCtrl.applyVoucher(_voucherController.text);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor:
                            ok ? AppColors.secondary : AppColors.error,
                        content: Text(
                          ok
                              ? 'Đã áp dụng mã ưu đãi ${_voucherController.text.toUpperCase()}!'
                              : (payCtrl.errorMessage ?? 'Mã không hợp lệ'),
                          style: GoogleFonts.beVietnamPro(fontSize: 12),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    'Áp dụng',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (payCtrl.appliedVoucher != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_offer_rounded,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final v = payCtrl.appliedVoucher!;
                        final actualDiscount =
                            payCtrl.currentBreakdown.voucherDiscount.round();
                        final suffix = v.isPercent
                            ? ' • ${v.discountAmount}%'
                            : '';
                        return Text(
                          'Đang áp dụng ${v.code} (-${AppFormatters.formatCurrency(actualDiscount)}$suffix)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSecondaryContainer,
                          ),
                        );
                      },
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      _voucherController.clear();
                      payCtrl.removeVoucher();
                    },
                    child: const Text('Bỏ mã'),
                  ),
                ],
              ),
            ),
          ] else if (payCtrl.availableVouchers.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: payCtrl.availableVouchers.take(4).map((v) {
                final minText = v.minOrderAmount > 0
                    ? ' (từ ${AppFormatters.formatCurrency(v.minOrderAmount)})'
                    : '';
                return ActionChip(
                  label: Text(
                    '${v.code} • ${v.formatDiscountLabel(AppFormatters.formatCurrency)}$minText',
                    style: GoogleFonts.beVietnamPro(fontSize: 11),
                  ),
                  onPressed: () {
                    _voucherController.text = v.code;
                    final ok = payCtrl.applyVoucher(v.code);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor:
                            ok ? AppColors.secondary : AppColors.error,
                        content: Text(
                          ok
                              ? 'Đã áp dụng mã ưu đãi ${v.code}!'
                              : (payCtrl.errorMessage ?? 'Không thể áp dụng mã'),
                          style: GoogleFonts.beVietnamPro(fontSize: 12),
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            ),
          ],
          const Divider(height: 22, color: AppColors.surfaceContainer),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dùng ${AppFormatters.formatNumber(LoyaltyService.redeemPoints)} '
                      'Điểm Ký Sự (-${AppFormatters.formatCurrency(LoyaltyService.redeemDiscountAmount)})',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      LoyaltyService.canRedeem(userPoints)
                          ? 'Đang có ${AppFormatters.formatNumber(userPoints)} điểm'
                          : 'Cần thêm ${AppFormatters.formatNumber(LoyaltyService.redeemPoints - userPoints)} điểm '
                              '(đang có ${AppFormatters.formatNumber(userPoints)} điểm)',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: payCtrl.useRewardPoints,
                activeThumbColor: AppColors.primary,
                onChanged: LoyaltyService.canRedeem(userPoints)
                    ? payCtrl.toggleRewardPoints
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodSelector(PaymentController payCtrl) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Phương thức thanh toán (DEMO)',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'DEMO',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ..._paymentMethods().map((m) {
            final code = m['code'] as String;
            final isSelected = payCtrl.selectedPaymentMethod == code;
            return GestureDetector(
              onTap: () => payCtrl.selectPaymentMethod(code),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.secondaryContainer.withOpacity(0.4)
                      : AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        m['icon'] as IconData,
                        size: 20,
                        color: isSelected
                            ? AppColors.onPrimary
                            : AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m['title'] as String,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            m['subtitle'] as String,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: isSelected ? AppColors.primary : AppColors.outline,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPriceBreakdownCard(
    BookingController bookingCtrl,
    dynamic breakdown,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chi tiết biểu phí thanh toán',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          _buildPriceRow(
            'Người lớn (${bookingCtrl.adultCount}x)',
            AppFormatters.formatCurrency(breakdown.adultTotal),
          ),
          if (bookingCtrl.childCount > 0) ...[
            const SizedBox(height: 6),
            _buildPriceRow(
              'Trẻ em (${bookingCtrl.childCount}x)',
              AppFormatters.formatCurrency(breakdown.childTotal),
            ),
          ],
          if (breakdown.cabinSurcharge > 0) ...[
            const SizedBox(height: 6),
            _buildPriceRow(
              'Phụ thu hạng cabin (1 lần/đơn)',
              AppFormatters.formatCurrency(breakdown.cabinSurcharge),
            ),
          ],
          const SizedBox(height: 6),
          _buildPriceRow(
            'Thuế & Phí dịch vụ (8% VAT)',
            AppFormatters.formatCurrency(breakdown.taxAndServiceFee),
          ),
          if (breakdown.voucherDiscount > 0) ...[
            const SizedBox(height: 6),
            _buildPriceRow(
              'Mã ưu đãi (${payCtrlVoucherLabel()})',
              '-${AppFormatters.formatCurrency(breakdown.voucherDiscount)}',
              isDiscount: true,
            ),
          ],
          if (breakdown.pointsDiscount > 0) ...[
            const SizedBox(height: 6),
            _buildPriceRow(
              'Đổi ${AppFormatters.formatNumber(LoyaltyService.redeemPoints)} Điểm Ký Sự',
              '-${AppFormatters.formatCurrency(breakdown.pointsDiscount)}',
              isDiscount: true,
            ),
          ],
          if (breakdown.paymentMethodDiscount > 0) ...[
            const SizedBox(height: 6),
            _buildPriceRow(
              'Ưu đãi VNPAY-QR',
              '-${AppFormatters.formatCurrency(breakdown.paymentMethodDiscount)}',
              isDiscount: true,
            ),
          ],
          const Divider(height: 20, color: AppColors.surfaceContainer),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tổng thanh toán',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              Text(
                AppFormatters.formatCurrency(breakdown.finalTotal),
                style: GoogleFonts.beVietnamPro(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String payCtrlVoucherLabel() {
    return PaymentController.instance.appliedVoucherCode ?? 'VOUCHER';
  }

  Widget _buildPriceRow(
    String label,
    String value, {
    bool isDiscount = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: GoogleFonts.beVietnamPro(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isDiscount ? AppColors.secondary : AppColors.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildStickyPayBottomBar(
    BuildContext context,
    PaymentController payCtrl,
    double finalTotal,
  ) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: EdgeInsets.only(
              left: AppConstants.margin,
              right: AppConstants.margin,
              top: 12,
              bottom: bottomPadding + 14,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest.withOpacity(0.95),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withOpacity(0.08),
                  blurRadius: 24,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'THANH TOÁN CUỐI CÙNG',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.outline,
                        ),
                      ),
                      Text(
                        AppFormatters.formatCurrency(finalTotal),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed:
                        payCtrl.isProcessing ? null : _handleProceedToPayment,
                    icon: payCtrl.isProcessing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : const Icon(Icons.lock_rounded, size: 18),
                    label: Text(
                      payCtrl.isProcessing
                          ? 'Đang xử lý...'
                          : 'Tiếp Tục Thanh Toán',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
