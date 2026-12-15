import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/providers/wallet_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/widgets/payment/demo_payment_simulation_view.dart';

export 'package:viet_du_ky/widgets/payment/demo_payment_simulation_view.dart'
    show CardNumberInputFormatter, ExpiryDateInputFormatter;

class WalletPaymentSimulationView extends StatefulWidget {
  final WalletTransactionModel transaction;

  const WalletPaymentSimulationView({
    super.key,
    required this.transaction,
  });

  @override
  State<WalletPaymentSimulationView> createState() =>
      _WalletPaymentSimulationViewState();
}

class _WalletPaymentSimulationViewState
    extends State<WalletPaymentSimulationView> {
  Future<bool> _handleConfirmPayment(String sourceAccount) async {
    try {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      final newBalance = await WalletController.instance.confirmTopUp(
        transactionId: widget.transaction.id,
        sourceAccount: sourceAccount,
      );
      if (!mounted) return false;

      await _showSuccessDialog(newBalance);
      if (!mounted) return true;
      Navigator.pop(context, true);
      return true;
    } catch (error) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Không thể hoàn tất nạp ví: $error',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return false;
    }
  }

  Future<void> _showSuccessDialog(double newBalance) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppColors.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 42,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Nạp Ví Thành Công!',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '+${AppFormatters.formatCurrency(widget.transaction.amount)} đã được cộng vào Ví Du Ký Pay và gửi thông báo.',
                textAlign: TextAlign.center,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  height: 1.45,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildDialogRow(
                      'Phương thức',
                      widget.transaction.paymentMethodLabel,
                    ),
                    const SizedBox(height: 8),
                    _buildDialogRow(
                      'Mã giao dịch',
                      widget.transaction.transactionCode,
                    ),
                    const SizedBox(height: 8),
                    _buildDialogRow(
                      'Số dư Du Ký Pay mới',
                      AppFormatters.formatCurrency(newBalance),
                      highlight: true,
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
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Hoàn tất',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 14,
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

  Widget _buildDialogRow(String label, String value, {bool highlight = false}) {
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
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.primary : AppColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleCancelTransaction() async {
    try {
      await WalletController.instance.cancelTopUp(widget.transaction.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.onSurfaceVariant,
          content: Text(
            'Đã hủy giao dịch ${widget.transaction.transactionCode}.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      Navigator.pop(context, false);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Không thể hủy giao dịch: $error',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    return DemoPaymentSimulationView(
      paymentMethod: tx.paymentMethod,
      amount: tx.amount,
      transactionCode: tx.transactionCode,
      beneficiary: tx.beneficiary,
      mode: tx.mode,
      headerSubtitle: 'Số tiền nạp vào Ví Du Ký Pay',
      qrBadgeText: 'Quét mã VietQR để nạp ví nhanh',
      cancelDialogTitle: 'Hủy giao dịch nạp ví?',
      cancelDialogContent:
          'Giao dịch ${tx.transactionCode} sẽ được cập nhật thành Đã hủy và không cộng tiền vào Ví Du Ký Pay.',
      cancelDialogContinueText: 'Tiếp tục nạp',
      onConfirm: _handleConfirmPayment,
      onCancel: _handleCancelTransaction,
    );
  }
}
