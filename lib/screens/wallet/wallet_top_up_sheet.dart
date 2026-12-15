import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/data/repositories/wallet_repository.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/wallet_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final parsed = int.tryParse(digitsOnly);
    if (parsed == null) return oldValue;

    final formatted = AppFormatters.formatNumber(parsed);

    final rawCursor = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsToRight = newValue.text
        .substring(rawCursor)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;

    var targetOffset = formatted.length;
    if (digitsToRight > 0) {
      var seenDigits = 0;
      for (var i = formatted.length - 1; i >= 0; i--) {
        if (RegExp(r'[0-9]').hasMatch(formatted[i])) {
          seenDigits++;
          if (seenDigits == digitsToRight) {
            targetOffset = i;
            break;
          }
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: targetOffset),
    );
  }
}

class WalletTopUpSheet extends StatefulWidget {
  const WalletTopUpSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const WalletTopUpSheet(),
    );
  }

  static int parseFormattedAmount(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  static String? validateAmount(int amount) {
    if (amount <= 0) {
      return 'Vui lòng nhập hoặc chọn số tiền muốn nạp.';
    }
    if (amount < WalletRepository.minTopUpAmount) {
      return 'Số tiền nạp tối thiểu là 50.000đ.';
    }
    return null;
  }

  @override
  State<WalletTopUpSheet> createState() => _WalletTopUpSheetState();
}

class _WalletTopUpSheetState extends State<WalletTopUpSheet> {
  static const List<int> _quickAmounts = [
    100000,
    200000,
    500000,
    1000000,
    2000000,
  ];

  static const List<Map<String, dynamic>> _paymentMethods = [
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
  ];

  final TextEditingController _amountController = TextEditingController(
    text: AppFormatters.formatNumber(500000),
  );

  String _selectedMethod = WalletTransactionModel.methodBankQr;
  String? _validationError;
  bool _isCreating = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int get _currentAmount =>
      WalletTopUpSheet.parseFormattedAmount(_amountController.text);

  void _selectQuickAmount(int amount) {
    final formatted = AppFormatters.formatNumber(amount);
    setState(() {
      _amountController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
      _validationError = null;
    });
  }

  Future<void> _handleContinue() async {
    final amount = _currentAmount;
    final error = WalletTopUpSheet.validateAmount(amount);
    if (error != null) {
      setState(() => _validationError = error);
      return;
    }

    setState(() {
      _validationError = null;
      _isCreating = true;
    });

    try {
      final pendingTx = await WalletController.instance.createPendingTopUp(
        amount: amount,
        paymentMethod: _selectedMethod,
      );
      if (!mounted) return;

      final navigator = Navigator.of(context);
      navigator.pop(true);
      await navigator.pushNamed(
        AppRoutes.walletPaymentSimulation,
        arguments: pendingTx,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _validationError = error.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthController.instance.currentUser;
    final currentAmount = _currentAmount;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nạp Ví Du Ký Pay',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Số dư hiện tại: ${AppFormatters.formatCurrency(user?.walletBalance ?? 0)}',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: _isCreating ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Số tiền muốn nạp',
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              enabled: !_isCreating,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorInputFormatter(),
              ],
              style: GoogleFonts.beVietnamPro(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
              onChanged: (_) {
                setState(() {
                  if (_validationError != null) {
                    _validationError =
                        WalletTopUpSheet.validateAmount(_currentAmount);
                  }
                });
              },
              decoration: InputDecoration(
                hintText: 'Nhập số tiền (tối thiểu 50.000đ)',
                hintStyle: GoogleFonts.beVietnamPro(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.outline,
                ),
                prefixIcon: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.primary,
                ),
                suffixText: 'VNĐ',
                suffixStyle: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurfaceVariant,
                ),
                errorText: _validationError,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Chọn nhanh mệnh giá',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickAmounts.map((amount) {
                final selected = currentAmount == amount;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _isCreating ? null : () => _selectQuickAmount(amount),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : AppColors.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      AppFormatters.formatCurrency(amount),
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.onPrimary
                            : AppColors.onSurface,
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Phương thức thanh toán (DEMO)',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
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
                    'Trực tuyến',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._paymentMethods.map((method) {
              final code = method['code'] as String;
              final title = method['title'] as String;
              final subtitle = method['subtitle'] as String;
              final icon = method['icon'] as IconData;
              final selected = _selectedMethod == code;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _isCreating
                      ? null
                      : () => setState(() => _selectedMethod = code),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.secondaryContainer.withValues(alpha: 0.35)
                          : AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : AppColors.outlineVariant.withValues(alpha: 0.45),
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            icon,
                            size: 22,
                            color: selected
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
                                title,
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 11,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: selected ? AppColors.primary : AppColors.outline,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 10),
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
                onPressed: _isCreating ? null : _handleContinue,
                child: _isCreating
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Tiếp tục thanh toán',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
