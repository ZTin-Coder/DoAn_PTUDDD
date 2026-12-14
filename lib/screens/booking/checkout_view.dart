import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/providers/payment_controller.dart';
import 'package:viet_du_ky/models/order_model.dart';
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

  static const List<Map<String, dynamic>> _paymentMethods = [
    {
      'code': 'DEMO',
      'title': 'Thanh toán mô phỏng',
      'subtitle': 'Không phát sinh giao dịch thực hoặc thu tiền.',
      'icon': Icons.science_rounded,
    },
  ];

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

  Future<void> _handleConfirmPayment() async {
    final payCtrl = PaymentController.instance;
    final createdOrder = await payCtrl.confirmAndPay();

    if (!mounted) return;

    if (createdOrder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            payCtrl.errorMessage ?? 'Không thể hoàn tất giao dịch đặt tour.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    _showBookingSuccessDialog(createdOrder);
  }

  void _showBookingSuccessDialog(OrderModel order) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 40,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Đặt Tour Thành Công!',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Mã đặt chỗ ${order.orderCode} đã được lưu vào Firebase. Bạn được cộng +150 điểm Ký Sự Ngọc Bích!',
                textAlign: TextAlign.center,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  height: 1.45,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildSummaryInfoRow('Mã đơn:', order.orderCode),
                    const SizedBox(height: 4),
                    _buildSummaryInfoRow('Ngày khởi hành:', order.bookingDate),
                    const SizedBox(height: 4),
                    _buildSummaryInfoRow('Số khách:', order.guestSummaryText),
                    const SizedBox(height: 4),
                    _buildSummaryInfoRow(
                      'Tổng thanh toán:',
                      AppFormatters.formatCurrency(order.totalAmount),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.myTours,
                      (route) => false,
                    );
                  },
                  child: Text(
                    'Xem Vé Điện Tử Trong Tour Của Tôi',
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
    );
  }

  Widget _buildSummaryInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.beVietnamPro(
            fontSize: 12,
            color: AppColors.outline,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.beVietnamPro(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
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
    final userPoints =
        AuthController.instance.currentUser?.rewardPoints ?? 1250;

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
          const Divider(height: 22, color: AppColors.surfaceContainer),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dùng 500 Điểm Ký Sự Gold (-100.000đ)',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Sử dụng điểm thưởng tạm thời bị vô hiệu hóa '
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
                value: payCtrl.useRewardPoints && userPoints >= 500,
                activeThumbColor: AppColors.primary,
                onChanged: null,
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
          Text(
            'Phương thức thanh toán',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          ..._paymentMethods.map((m) {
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
              'Đổi 500 Điểm Ký Sự',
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
        Text(
          label,
          style: GoogleFonts.beVietnamPro(
            fontSize: 12,
            color: AppColors.onSurfaceVariant,
          ),
        ),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'THANH TOÁN CUỐI CÙNG',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.outline,
                      ),
                    ),
                    Text(
                      AppFormatters.formatCurrency(finalTotal),
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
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
                        payCtrl.isProcessing ? null : _handleConfirmPayment,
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
                          : 'Xác Nhận Đặt Tour',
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
