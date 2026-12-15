import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/wallet_controller.dart';
import 'package:viet_du_ky/screens/wallet/wallet_top_up_sheet.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';

class WalletHistoryView extends StatefulWidget {
  const WalletHistoryView({super.key});

  @override
  State<WalletHistoryView> createState() => _WalletHistoryViewState();
}

class _WalletHistoryViewState extends State<WalletHistoryView> {
  static const List<Map<String, String>> _filters = [
    {'code': 'all', 'label': 'Tất cả'},
    {'code': WalletTransactionModel.statusSuccess, 'label': 'Thành công'},
    {'code': WalletTransactionModel.statusPending, 'label': 'Đang xử lý'},
    {'code': WalletTransactionModel.statusCancelled, 'label': 'Đã hủy'},
  ];

  @override
  void initState() {
    super.initState();
    WalletController.instance.addListener(_onChanged);
    AuthController.instance.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WalletController.instance.watchWalletData();
    });
  }

  @override
  void dispose() {
    WalletController.instance.removeListener(_onChanged);
    AuthController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'Vừa tạo';
    return DateFormat('dd/MM/yyyy • HH:mm').format(date.toLocal());
  }

  Color _statusBg(String status) {
    switch (status) {
      case WalletTransactionModel.statusSuccess:
        return AppColors.secondaryContainer;
      case WalletTransactionModel.statusCancelled:
        return AppColors.errorContainer;
      default:
        return AppColors.tertiaryFixed;
    }
  }

  Color _statusFg(String status) {
    switch (status) {
      case WalletTransactionModel.statusSuccess:
        return AppColors.onSecondaryContainer;
      case WalletTransactionModel.statusCancelled:
        return AppColors.onErrorContainer;
      default:
        return AppColors.onTertiaryFixed;
    }
  }

  IconData _typeIcon(WalletTransactionModel tx) {
    switch (tx.type) {
      case WalletTransactionModel.typePayment:
        return Icons.payments_outlined;
      case WalletTransactionModel.typeRefund:
        return Icons.replay_rounded;
      default:
        return tx.isBankCard
            ? Icons.credit_card_rounded
            : Icons.qr_code_2_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletCtrl = WalletController.instance;
    final items = walletCtrl.transactions;
    final balance = AuthController.instance.currentUser?.walletBalance ?? 0;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 12,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildBalanceSummaryCard(balance),
                const SizedBox(height: 16),
                _buildFilterChips(walletCtrl),
                const SizedBox(height: 16),
                if (walletCtrl.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (walletCtrl.errorMessage != null)
                  _buildErrorCard(walletCtrl.errorMessage!)
                else if (items.isEmpty)
                  _buildEmptyCard()
                else
                  ...items.map(_buildTransactionCard),
              ],
            ),
          ),
          _buildFixedHeader(context),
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
              color: AppColors.surface.withValues(alpha: 0.88),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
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
                      'Lịch Sử Ví Du Ký Pay',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => WalletTopUpSheet.show(context),
                  icon: const Icon(
                    Icons.add_circle_outline_rounded,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  label: Text(
                    'Nạp ví',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary,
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

  Widget _buildBalanceSummaryCard(double balance) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primaryContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SỐ DƯ HIỆN TẠI',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: AppColors.primaryFixed,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppFormatters.formatCurrency(balance),
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondaryFixed,
              foregroundColor: AppColors.onSecondaryFixed,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => WalletTopUpSheet.show(context),
            icon: const Icon(Icons.add_card_rounded, size: 16),
            label: Text(
              'Nạp ví nhanh',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(WalletController walletCtrl) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final item = _filters[idx];
          final code = item['code']!;
          final label = item['label']!;
          final selected = walletCtrl.selectedFilter == code;

          return GestureDetector(
            onTap: () => walletCtrl.setFilter(code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary
                    : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Text(
                label,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.onPrimary
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTransactionCard(WalletTransactionModel tx) {
    final amountPrefix = tx.isIncoming ? '+' : '-';
    final amountColor = tx.isSuccess
        ? (tx.isIncoming ? AppColors.secondary : AppColors.onSurface)
        : AppColors.outline;
    final canResume = tx.isPending && (tx.isBankQr || tx.isBankCard);

    return GestureDetector(
      onTap: canResume
          ? () => Navigator.pushNamed(
                context,
                AppRoutes.walletPaymentSimulation,
                arguments: tx,
              )
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF104C3D).withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(
                _typeIcon(tx),
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          tx.typeLabel,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$amountPrefix${AppFormatters.formatCurrency(tx.amount)}',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: amountColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${tx.paymentMethodLabel} • ${tx.transactionCode}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDateTime(tx.createdAt),
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 11,
                          color: AppColors.outline,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _statusBg(tx.status),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tx.statusLabel,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _statusFg(tx.status),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (canResume) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Chạm để tiếp tục xác nhận hoặc hủy giao dịch →',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 40,
            color: AppColors.outline,
          ),
          const SizedBox(height: 8),
          Text(
            'Chưa có giao dịch Ví Du Ký Pay nào.',
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Bấm "Nạp ví nhanh" để nạp qua QR hoặc thẻ ngân hàng (DEMO).',
            textAlign: TextAlign.center,
            style: GoogleFonts.beVietnamPro(
              fontSize: 11,
              color: AppColors.outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        message,
        style: GoogleFonts.beVietnamPro(
          fontSize: 12,
          color: AppColors.onErrorContainer,
        ),
      ),
    );
  }
}
