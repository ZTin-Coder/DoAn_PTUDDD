import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/providers/payment_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/payment/demo_payment_simulation_view.dart';

class BookingPaymentSimulationArgs {
  final String paymentMethod;
  final int amount;
  final String transactionCode;
  final String destinationName;
  final String bookingDate;
  final String guestSummary;

  const BookingPaymentSimulationArgs({
    required this.paymentMethod,
    required this.amount,
    required this.transactionCode,
    required this.destinationName,
    required this.bookingDate,
    required this.guestSummary,
  });
}

class BookingPaymentSimulationView extends StatelessWidget {
  final BookingPaymentSimulationArgs args;

  const BookingPaymentSimulationView({
    super.key,
    required this.args,
  });

  Future<bool> _handleConfirmPayment(
    BuildContext context,
    String sourceAccount,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!context.mounted) return false;

    final payCtrl = PaymentController.instance;
    final createdOrder = await payCtrl.confirmAndPay(
      sourceAccount: sourceAccount,
    );

    if (!context.mounted) return false;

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
      return false;
    }

    await showBookingSuccessDialog(
      context,
      createdOrder,
      fallbackMethod: args.paymentMethod,
    );
    return true;
  }

  static Future<void> showBookingSuccessDialog(
    BuildContext context,
    OrderModel order, {
    String? fallbackMethod,
  }) {
    final resolvedMethod =
        (order.paymentMethod ?? fallbackMethod ?? 'DEMO').toUpperCase();
    final isCash = resolvedMethod == 'CASH';
    final methodLabel = WalletTransactionModel.methodLabelFor(resolvedMethod);

    return showDialog<void>(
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
                'Mã đặt chỗ ${order.orderCode} đã được lưu và đang chờ quản trị viên duyệt, xuất vé. '
                'Bạn sẽ nhận điểm Ký Sự khi chuyến đi hoàn tất (0,02% giá trị đơn).'
                '${isCash ? ' Vui lòng thanh toán tiền mặt khi check-in.' : ''}',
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
                    _buildSummaryInfoRow(
                        'Phương thức thanh toán:', methodLabel),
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
                    'Xem Đơn Trong Tour Của Tôi',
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

  static Widget _buildSummaryInfoRow(String label, String value) {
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
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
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
    return DemoPaymentSimulationView(
      paymentMethod: args.paymentMethod,
      amount: args.amount,
      transactionCode: args.transactionCode,
      headerSubtitle: 'Số tiền thanh toán đặt tour',
      qrBadgeText: 'Quét mã VietQR để thanh toán đặt tour',
      cancelDialogTitle: 'Hủy thanh toán đặt tour?',
      cancelDialogContent:
          'Giao dịch ${args.transactionCode} sẽ bị hủy và đơn đặt tour chưa được tạo.',
      cancelDialogContinueText: 'Tiếp tục thanh toán',
      extraSummaryRows: [
        PaymentSummaryRow(
          label: 'Điểm đến',
          value: args.destinationName,
          bold: true,
        ),
        PaymentSummaryRow(
          label: 'Ngày khởi hành',
          value: args.bookingDate,
        ),
        PaymentSummaryRow(
          label: 'Số khách',
          value: args.guestSummary,
        ),
      ],
      onConfirm: (sourceAccount) =>
          _handleConfirmPayment(context, sourceAccount),
      onCancel: () async {
        if (context.mounted) {
          Navigator.pop(context, false);
        }
      },
    );
  }
}
