import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/providers/wallet_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';

class CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final clipped = digits.length > 16 ? digits.substring(0, 16) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(clipped[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class ExpiryDateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final clipped = digits.length > 4 ? digits.substring(0, 4) : digits;
    final text = clipped.length <= 2
        ? clipped
        : '${clipped.substring(0, 2)}/${clipped.substring(2)}';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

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
  static const String _bankName = 'Vietcombank (VCB)';
  static const String _bankAccount = '1029 8888 6868';
  static const String _bankAccountRaw = '102988886868';

  final _formKey = GlobalKey<FormState>();
  final _cardNumberCtrl = TextEditingController();
  final _cardHolderCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();

  bool _isProcessing = false;

  @override
  void dispose() {
    _cardNumberCtrl.dispose();
    _cardHolderCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  String get _vietQrUrl {
    final tx = widget.transaction;
    final addInfo = Uri.encodeComponent(tx.transactionCode);
    final accountName = Uri.encodeComponent(tx.beneficiary.toUpperCase());
    return 'https://img.vietqr.io/image/VCB-$_bankAccountRaw-compact2.png'
        '?amount=${tx.amount}&addInfo=$addInfo&accountName=$accountName';
  }

  void _fillTestCard() {
    setState(() {
      _cardNumberCtrl.text = '9704 3668 1234 5678';
      _cardHolderCtrl.text = 'NGUYEN VAN A';
      _expiryCtrl.text = '12/28';
      _cvvCtrl.text = '123';
    });
  }

  Future<void> _handleConfirmPayment() async {
    if (_isProcessing) return;

    String? sourceAccount;
    if (widget.transaction.isBankCard) {
      if (!(_formKey.currentState?.validate() ?? false)) return;
      final digits = _cardNumberCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      final last4 = digits.length >= 4 ? digits.substring(digits.length - 4) : digits;
      sourceAccount = 'Thẻ •••• $last4';
    } else {
      sourceAccount = '$_bankName • $_bankAccount';
    }

    setState(() => _isProcessing = true);

    try {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      final newBalance = await WalletController.instance.confirmTopUp(
        transactionId: widget.transaction.id,
        sourceAccount: sourceAccount,
      );
      if (!mounted) return;

      await _showSuccessDialog(newBalance);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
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
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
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
    if (_isProcessing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Hủy giao dịch nạp ví?',
          style: GoogleFonts.beVietnamPro(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        content: Text(
          'Giao dịch ${widget.transaction.transactionCode} sẽ được cập nhật thành Đã hủy và không cộng tiền vào Ví Du Ký Pay.',
          style: GoogleFonts.beVietnamPro(
            fontSize: 13,
            height: 1.45,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Tiếp tục nạp',
              style: GoogleFonts.beVietnamPro(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Đồng ý hủy',
              style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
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
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
        content: Text(
          'Đã sao chép $label: $text',
          style: GoogleFonts.beVietnamPro(fontSize: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final topPadding = MediaQuery.of(context).padding.top;
    final isQr = tx.isBankQr;

    return PopScope(
      canPop: !_isProcessing,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(12, topPadding + 8, 12, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.primaryContainer],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed:
                            _isProcessing ? null : _handleCancelTransaction,
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          isQr
                              ? 'Thanh Toán Chuyển Khoản QR'
                              : 'Thanh Toán Thẻ Ngân Hàng',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'DEMO',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondaryFixed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Số tiền nạp vào Ví Du Ký Pay',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      color: AppColors.primaryFixed,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppFormatters.formatCurrency(tx.amount),
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isQr) _buildBankQrBody(tx) else _buildBankCardBody(tx),
                    const SizedBox(height: 14),
                    _buildTransactionSummaryCard(tx),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                MediaQuery.of(context).padding.bottom + 14,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: _isProcessing ? null : _handleConfirmPayment,
                      child: _isProcessing
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.3,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Đang xác thực giao dịch (DEMO)...',
                                  style: GoogleFonts.beVietnamPro(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              isQr
                                  ? 'Tôi đã chuyển khoản'
                                  : 'Xác nhận thanh toán',
                              style: GoogleFonts.beVietnamPro(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: BorderSide(
                          color: AppColors.error.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed:
                          _isProcessing ? null : _handleCancelTransaction,
                      child: Text(
                        'Hủy giao dịch',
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
          ],
        ),
      ),
    );
  }

  Widget _buildBankQrBody(WalletTransactionModel tx) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF104C3D).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.secondaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Quét mã VietQR để nạp ví nhanh',
              style: GoogleFonts.beVietnamPro(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.15),
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                _vietQrUrl,
                width: 204,
                height: 204,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return SizedBox(
                    width: 204,
                    height: 204,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        value: progress.expectedTotalBytes != null
                            ? progress.cumulativeBytesLoaded /
                                progress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, __, ___) => SizedBox(
                  width: 204,
                  height: 204,
                  child: CustomPaint(
                    painter: _SimulatedQrPainter(seed: tx.transactionCode),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Sử dụng ứng dụng Ngân hàng hoặc Ví điện tử hỗ trợ VietQR để quét mã mô phỏng trên.',
            textAlign: TextAlign.center,
            style: GoogleFonts.beVietnamPro(
              fontSize: 11,
              height: 1.4,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const Divider(height: 24),
          _buildInfoRow('Đơn vị thụ hưởng', tx.beneficiary, bold: true),
          const SizedBox(height: 10),
          _buildInfoRow('Ngân hàng', _bankName),
          const SizedBox(height: 10),
          _buildCopyableRow(
            'Số tài khoản',
            _bankAccount,
            onCopy: () => _copyText(_bankAccountRaw, 'số tài khoản'),
          ),
          const SizedBox(height: 10),
          _buildCopyableRow(
            'Nội dung CK',
            tx.transactionCode,
            highlight: true,
            onCopy: () => _copyText(tx.transactionCode, 'nội dung chuyển khoản'),
          ),
        ],
      ),
    );
  }

  Widget _buildBankCardBody(WalletTransactionModel tx) {
    final previewCardNumber = _cardNumberCtrl.text.trim().isEmpty
        ? '•••• •••• •••• ••••'
        : _cardNumberCtrl.text.trim();
    final previewHolder = _cardHolderCtrl.text.trim().isEmpty
        ? 'CHỦ THẺ VIỆT DU KÝ'
        : _cardHolderCtrl.text.trim().toUpperCase();
    final previewExpiry =
        _expiryCtrl.text.trim().isEmpty ? 'MM/YY' : _expiryCtrl.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A4D3C), Color(0xFF1F7A63)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.2),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'BANK CARD • DEMO',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.secondaryFixed,
                    ),
                  ),
                  const Icon(
                    Icons.credit_card_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                previewCardNumber,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CHỦ THẺ',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 9,
                            color: AppColors.primaryFixed,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          previewHolder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'HẾT HẠN',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 9,
                          color: AppColors.primaryFixed,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        previewExpiry,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Thông tin thẻ giả định',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _isProcessing ? null : _fillTestCard,
                      icon: const Icon(
                        Icons.auto_fix_high_rounded,
                        size: 15,
                        color: AppColors.secondary,
                      ),
                      label: Text(
                        'Điền nhanh thẻ test',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _cardNumberCtrl,
                  enabled: !_isProcessing,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CardNumberInputFormatter()],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Số thẻ (16 chữ số)',
                    hintText: '9704 3668 1234 5678',
                    prefixIcon: Icon(Icons.credit_card_outlined),
                  ),
                  validator: (value) {
                    final digits =
                        (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    if (digits.length < 16) {
                      return 'Vui lòng nhập đủ 16 chữ số thẻ.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cardHolderCtrl,
                  enabled: !_isProcessing,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Tên chủ thẻ',
                    hintText: 'NGUYEN VAN A',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().length < 3) {
                      return 'Vui lòng nhập tên chủ thẻ.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _expiryCtrl,
                        enabled: !_isProcessing,
                        keyboardType: TextInputType.number,
                        inputFormatters: [ExpiryDateInputFormatter()],
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Ngày hết hạn',
                          hintText: 'MM/YY',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        validator: (value) {
                          final match = RegExp(r'^(\d{2})/(\d{2})$')
                              .firstMatch(value?.trim() ?? '');
                          if (match == null) return 'Định dạng MM/YY';
                          final month = int.tryParse(match.group(1)!) ?? 0;
                          if (month < 1 || month > 12) return 'Tháng 01-12';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _cvvCtrl,
                        enabled: !_isProcessing,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'CVV / CVC',
                          hintText: '123',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                        validator: (value) {
                          final digits = (value ?? '').trim();
                          if (digits.length < 3) return '3-4 chữ số';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionSummaryCard(WalletTransactionModel tx) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chi tiết giao dịch',
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const Divider(height: 20),
          _buildInfoRow('Đơn vị thụ hưởng', tx.beneficiary, bold: true),
          const SizedBox(height: 10),
          _buildInfoRow('Phương thức', tx.paymentMethodLabel),
          const SizedBox(height: 10),
          _buildInfoRow('Chế độ', tx.mode),
          const SizedBox(height: 10),
          _buildInfoRow('Mã giao dịch', tx.transactionCode, bold: true),
          const SizedBox(height: 10),
          _buildInfoRow(
            'Phí giao dịch',
            'Miễn phí / 0đ',
            valueColor: AppColors.secondary,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 124,
          child: Text(
            label,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              color: AppColors.outline,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: valueColor ?? AppColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCopyableRow(
    String label,
    String value, {
    bool highlight = false,
    required VoidCallback onCopy,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 124,
          child: Text(
            label,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              color: AppColors.outline,
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: onCopy,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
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
                const SizedBox(width: 4),
                const Icon(
                  Icons.copy_rounded,
                  size: 14,
                  color: AppColors.secondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SimulatedQrPainter extends CustomPainter {
  final String seed;

  const _SimulatedQrPainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    const gridCount = 21;
    final cell = size.width / gridCount;
    final paint = Paint()..color = const Color(0xFF004635);
    final rng = Random(seed.hashCode);

    bool inFinder(int r, int c) {
      final topLeft = r < 7 && c < 7;
      final topRight = r < 7 && c >= gridCount - 7;
      final bottomLeft = r >= gridCount - 7 && c < 7;
      return topLeft || topRight || bottomLeft;
    }

    void drawFinder(int startR, int startC) {
      canvas.drawRect(
        Rect.fromLTWH(startC * cell, startR * cell, 7 * cell, 7 * cell),
        paint,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          (startC + 1) * cell,
          (startR + 1) * cell,
          5 * cell,
          5 * cell,
        ),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          (startC + 2) * cell,
          (startR + 2) * cell,
          3 * cell,
          3 * cell,
        ),
        paint,
      );
    }

    drawFinder(0, 0);
    drawFinder(0, gridCount - 7);
    drawFinder(gridCount - 7, 0);

    for (var r = 0; r < gridCount; r++) {
      for (var c = 0; c < gridCount; c++) {
        if (inFinder(r, c)) continue;
        if (rng.nextBool()) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell * 0.92, cell * 0.92),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SimulatedQrPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
