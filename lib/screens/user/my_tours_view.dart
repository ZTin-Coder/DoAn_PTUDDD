import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/providers/favorite_controller.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/screens/user/write_review_view.dart';
import 'package:viet_du_ky/services/cancellation_policy.dart';
import 'package:viet_du_ky/services/ticket_image_saver.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';
import 'package:viet_du_ky/widgets/common/cancellation_policy_dialog.dart';
import 'package:viet_du_ky/widgets/common/traveler_bottom_nav.dart';

class MyToursView extends StatefulWidget {
  final bool initialHistory;
  final bool initialSaved;
  const MyToursView({
    super.key,
    this.initialHistory = false,
    this.initialSaved = false,
  });

  @override
  State<MyToursView> createState() => _MyToursViewState();
}

class _MyToursViewState extends State<MyToursView> {
  int _selectedTabIndex = 0; // 0: Sắp đi, 1: Đã lưu, 2: Lịch sử

  @override
  void initState() {
    super.initState();
    if (widget.initialHistory) {
      _selectedTabIndex = 2;
    } else if (widget.initialSaved) {
      _selectedTabIndex = 1;
    }
    BookingController.instance.addListener(_onChanged);
    FavoriteController.instance.addListener(_onChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      BookingController.instance.loadMyOrders();
      FavoriteController.instance.loadFavorites();
    });
  }

  @override
  void dispose() {
    BookingController.instance.removeListener(_onChanged);
    FavoriteController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _showETicketModal(OrderModel order) {
    final ticketBoundaryKey = GlobalKey();
    var isSavingImage = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => Dialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RepaintBoundary(
                  key: ticketBoundaryKey,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'VÉ ĐIỆN TỬ E-TICKET VIỆT DU KÝ',
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSecondaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          order.destinationName ?? 'Hành trình Di sản Việt Nam',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Mã đặt chỗ: ${order.orderCode} • Khởi hành: ${order.bookingDate}',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: 156,
                          height: 156,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primary.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.qr_code_2_rounded,
                                size: 104,
                                color: AppColors.primary,
                              ),
                              Text(
                                order.orderCode,
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              _buildTicketRow('Hành khách:', order.guestSummaryText),
                              const SizedBox(height: 4),
                              _buildTicketRow('Hạng dịch vụ:', order.cabinClass),
                              const SizedBox(height: 4),
                              _buildTicketRow('Điểm đón:', order.pickupPoint),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          onPressed: isSavingImage
                              ? null
                              : () async {
                                  setDialogState(() => isSavingImage = true);
                                  try {
                                    final savedPath =
                                        await TicketImageSaver.saveBoundaryToGallery(
                                      boundaryKey: ticketBoundaryKey,
                                      orderCode: order.orderCode,
                                    );
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: AppColors.secondary,
                                        content: Text(
                                          'Đã lưu ảnh vé vào $savedPath',
                                          style: GoogleFonts.beVietnamPro(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    );
                                  } catch (error) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: AppColors.error,
                                        content: Text(
                                          'Không thể lưu ảnh vé: $error',
                                          style: GoogleFonts.beVietnamPro(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    );
                                  } finally {
                                    if (dialogCtx.mounted) {
                                      setDialogState(() => isSavingImage = false);
                                    }
                                  }
                                },
                          icon: isSavingImage
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.download_rounded, size: 18),
                          label: Text(
                            isSavingImage ? 'Đang lưu...' : 'Lưu ảnh vé',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(
                            'Đóng Mã Vé',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showOrderDetails(OrderModel order) async {
    final orderId = order.orderId;
    if (orderId == null) return;
    final details = await BookingController.instance.loadOrderDetails(orderId);
    final payment = await BookingController.instance.loadPayment(orderId);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Chi tiết đơn ${order.orderCode}'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Ngày tham quan: ${order.bookingDate}'),
                Text('Voucher: ${order.voucherCode ?? 'Không'}'),
                if (order.cabinSurcharge > 0)
                  Text(
                    'Phụ thu hạng cabin: ${AppFormatters.formatCurrency(order.cabinSurcharge)}',
                  ),
                Text(
                  'Thuế: ${AppFormatters.formatCurrency(order.taxAmount)}',
                ),
                Text(
                  'Thanh toán DEMO: ${payment?.status ?? 'CHƯA XÁC ĐỊNH'}',
                ),
                const Divider(),
                for (final detail in details)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${detail.ticketName ?? 'Vé'} x${detail.quantity}',
                          style: GoogleFonts.beVietnamPro(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Đơn giá: ${AppFormatters.formatCurrency(detail.unitPrice)}',
                        ),
                        Text(
                          'Thành tiền: ${AppFormatters.formatCurrency(detail.subTotal)}',
                        ),
                      ],
                    ),
                  ),
                const Divider(),
                Text(
                  'Tổng: ${AppFormatters.formatCurrency(order.totalAmount)}',
                  style: GoogleFonts.beVietnamPro(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: GoogleFonts.beVietnamPro(
              fontSize: 11,
              color: AppColors.outline,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.beVietnamPro(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _requestCancelOrPostpone(OrderModel order) async {
    if (order.orderId == null) return;
    final estimate = CancellationPolicy.evaluate(
      orderStatus: order.status,
      totalAmount: order.totalAmount,
      departureDate: order.bookingDate,
      isCashUncollected: order.paymentMethod?.toUpperCase() == 'CASH',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Hủy đơn ${order.orderCode}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              estimate.tierTitle,
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              estimate.isCashUncollected
                  ? estimate.tierDescription
                  : estimate.refundAmount > 0
                      ? 'Hoàn ${estimate.refundPercent}% (${AppFormatters.formatCurrency(estimate.refundAmount)}) về Ví Du Ký Pay.'
                      : estimate.tierDescription,
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () => CancellationPolicyDialog.show(dialogCtx),
              child: Text(
                'Xem chi tiết chính sách Đặt và hủy tour',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Xác nhận hủy'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await BookingController.instance.cancelOrder(order.orderId!);
      if (!mounted) return;
      final refundText = estimate.isCashUncollected
          ? 'Đã hủy đơn tiền mặt ${order.orderCode} và hoàn tồn kho.'
          : estimate.refundAmount > 0
              ? 'Đã hủy đơn ${order.orderCode} và hoàn ${estimate.refundPercent}% (${AppFormatters.formatCurrency(estimate.refundAmount)}) về Ví Du Ký Pay.'
              : 'Đã hủy đơn ${order.orderCode}. Hủy trong 24h trước khởi hành nên không hoàn tiền.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.secondary,
          content: Text(
            refundText,
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Không thể hủy đơn: $error',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingCtrl = BookingController.instance;
    final favCtrl = FavoriteController.instance;

    final upcomingOrders = OrderModel.sortByStatusPriority(
      bookingCtrl.myOrders
          .where((o) => o.status == 'PENDING' || o.status == 'PAID'),
    );
    final historyOrders = OrderModel.sortByStatusPriority(
      bookingCtrl.myOrders
          .where((o) => o.status == 'COMPLETED' || o.status == 'CANCELLED'),
    );
    final savedDestinations = favCtrl.favoriteDestinations;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 10,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSegmentedTabs(
                  upcomingOrders.length,
                  savedDestinations.length,
                  historyOrders.length,
                ),
                const SizedBox(height: 16),
                if (_selectedTabIndex == 0)
                  _buildUpcomingTab(upcomingOrders, bookingCtrl.isLoadingOrders)
                else if (_selectedTabIndex == 1)
                  _buildSavedTab(savedDestinations, favCtrl)
                else
                  _buildHistoryTab(historyOrders),
              ],
            ),
          ),
          _buildFixedHeader(context),
        ],
      ),
      bottomNavigationBar: const TravelerBottomNav(currentIndex: 2),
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
              color: AppColors.surface.withOpacity(0.85),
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
                Text(
                  'Hành Trình Của Tôi',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.notifications),
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentedTabs(
    int upcomingCount,
    int savedCount,
    int historyCount,
  ) {
    final tabs = [
      'Sắp đi ($upcomingCount)',
      'Đã lưu ($savedCount)',
      'Lịch sử ($historyCount)',
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: List.generate(tabs.length, (idx) {
          final isSelected = _selectedTabIndex == idx;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTabIndex = idx),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  tabs[idx],
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? AppColors.onPrimary
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildUpcomingTab(List<OrderModel> orders, bool isLoading) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (orders.isEmpty) {
      return _buildEmptyState(
        icon: Icons.luggage_outlined,
        title: 'Chưa có hành trình sắp khởi hành',
        subtitle: 'Khám phá ngay các tour di sản đặc sắc và đặt vé điện tử QR.',
        actionLabel: 'Khám phá điểm đến',
        onAction: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
      );
    }

    return Column(
      children: orders.map((order) {
        final isPaid = order.status == 'PAID';
        final isCancelReq = order.subStatus == 'CANCEL_REQUESTED';

        Color badgeBg = AppColors.tertiaryFixed;
        Color badgeFg = AppColors.onTertiaryFixed;
        String badgeText = 'Chờ xác nhận vé';

        if (isCancelReq) {
          badgeBg = AppColors.errorContainer;
          badgeFg = AppColors.onErrorContainer;
          badgeText = 'Đang xử lý hoãn lịch';
        } else if (isPaid) {
          badgeBg = AppColors.secondaryContainer;
          badgeFg = AppColors.onSecondaryContainer;
          badgeText = 'Đã xuất vé E-Ticket';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF104C3D).withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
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
                    'Mã đơn: ${order.orderCode}',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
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
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  AppNetworkImage(
                    imageUrl:
                        order.destinationImage ?? AppConstants.haLongCardUrl,
                    width: 82,
                    height: 82,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.destinationName ?? 'Vịnh Hạ Long 3N2Đ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Khởi hành: ${order.bookingDate} • ${order.guestSummaryText}',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppFormatters.formatCurrency(order.totalAmount),
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        if (order.paymentMethod?.toUpperCase() == 'CASH')
                          Text(
                            'Thanh toán tiền mặt khi check-in',
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.tertiary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => _showOrderDetails(order),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Chi tiết đơn'),
              ),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: isPaid
                          ? ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              onPressed: () => _showETicketModal(order),
                              icon: const Icon(Icons.qr_code_rounded, size: 16),
                              label: Text(
                                'Xem Vé E-Ticket',
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          : Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.tertiaryFixed,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Chờ quản trị viên duyệt vé',
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onTertiaryFixed,
                                ),
                              ),
                            ),
                    ),
                  ),
                  if (!isCancelReq) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 40,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onSurfaceVariant,
                          side: const BorderSide(
                            color: AppColors.outlineVariant,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: () => _requestCancelOrPostpone(order),
                        child: Text(
                          'Hủy đơn DEMO',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSavedTab(
    List<DestinationModel> savedList,
    FavoriteController favCtrl,
  ) {
    if (savedList.isEmpty) {
      return _buildEmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'Danh sách yêu thích đang trống',
        subtitle: 'Nhấn biểu tượng trái tim trên các điểm đến để lưu lại đây.',
        actionLabel: 'Khám phá ngay',
        onAction: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
      );
    }

    return Column(
      children: savedList.map((dest) {
        return GestureDetector(
          onTap: () => Navigator.pushNamed(
            context,
            AppRoutes.destinationDetail,
            arguments: dest.destinationId,
          ),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Row(
              children: [
                AppNetworkImage(
                  imageUrl: dest.coverImagePath ?? AppConstants.phuQuocSavedUrl,
                  width: 86,
                  height: 86,
                  borderRadius: BorderRadius.circular(16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dest.provinceName ?? 'Việt Nam',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dest.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppFormatters.formatPriceSymbol(dest.basePrice),
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    if (dest.destinationId != null) {
                      favCtrl.toggleFavorite(dest.destinationId!);
                    }
                  },
                  icon: const Icon(
                    Icons.favorite_rounded,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHistoryTab(List<OrderModel> orders) {
    final booking = BookingController.instance;
    if (booking.isLoadingOrders) {
      return const Center(child: CircularProgressIndicator());
    }
    if (booking.reviewHistoryError != null) {
      return Column(children: [
        Text(booking.reviewHistoryError!),
        TextButton(
            onPressed: booking.loadMyOrders, child: const Text('Tải lại')),
      ]);
    }
    if (orders.isEmpty) {
      return _buildEmptyState(
        icon: Icons.history_rounded,
        title: 'Chưa có lịch sử chuyến đi',
        subtitle: 'Các hành trình đã hoàn thành sẽ hiển thị tại đây.',
        actionLabel: 'Đặt chuyến đi đầu tiên',
        onAction: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
      );
    }

    return Column(
      children: orders.map((order) {
        final isCompleted = order.status == 'COMPLETED';
        final review = BookingController.instance.reviewForOrder(order.orderId);
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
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
                    order.orderCode,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.outline,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppColors.secondaryContainer
                          : AppColors.errorContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isCompleted ? 'Đã hoàn thành' : 'Đã hủy / Bảo lưu',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isCompleted
                            ? AppColors.onSecondaryContainer
                            : AppColors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  AppNetworkImage(
                    imageUrl:
                        order.destinationImage ?? AppConstants.hueHistoryUrl,
                    width: 78,
                    height: 78,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.destinationName ?? 'Kinh Đô Cổ Kính Huế',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Thời gian: ${order.bookingDate}',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          AppFormatters.formatCurrency(order.totalAmount),
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => _showOrderDetails(order),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Chi tiết đơn'),
              ),
              if (isCompleted && review != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: review.status == 'HIDDEN'
                        ? AppColors.errorContainer
                        : AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (review.status) {
                          'PENDING' => 'Đánh giá đang chờ duyệt',
                          'HIDDEN' => 'Đánh giá đã bị ẩn',
                          _ => 'Đánh giá đã được duyệt',
                        },
                        style: GoogleFonts.beVietnamPro(
                          fontWeight: FontWeight.w700,
                          color: review.status == 'HIDDEN'
                              ? AppColors.onErrorContainer
                              : AppColors.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('${review.rating}★ · ${review.comment}'),
                      if (review.status == 'HIDDEN')
                        Text(
                            'Lý do: ${review.moderationNote ?? 'Chưa có lý do'}'),
                    ],
                  ),
                ),
              ],
              if (isCompleted &&
                  (review == null || review.status == 'HIDDEN') &&
                  order.orderId != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondaryContainer,
                      foregroundColor: AppColors.onSecondaryContainer,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => WriteReviewView(
                                  order: order,
                                  existingReview: review,
                                )),
                      );
                      if (mounted) {
                        await BookingController.instance.loadMyOrders();
                      }
                    },
                    icon: const Icon(Icons.star_outline_rounded, size: 17),
                    label: Text(
                      review == null
                          ? 'Viết đánh giá'
                          : 'Chỉnh sửa và gửi duyệt lại',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.secondary),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: onAction,
            child: Text(
              actionLabel,
              style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
