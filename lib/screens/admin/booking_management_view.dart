import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/widgets/common/admin_bottom_nav.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';

class BookingManagementView extends StatefulWidget {
  const BookingManagementView({super.key});

  @override
  State<BookingManagementView> createState() => _BookingManagementViewState();
}

class _BookingManagementViewState extends State<BookingManagementView> {
  final TextEditingController _searchController = TextEditingController();

  static const List<Map<String, String>> _statusTabs = [
    {'code': 'all', 'label': 'Tất cả'},
    {'code': 'pending', 'label': 'Chờ duyệt'},
    {'code': 'paid', 'label': 'Đã duyệt vé'},
    {'code': 'checkedin', 'label': 'Hoàn thành'},
    {'code': 'cancel', 'label': 'Hoãn / Hủy'},
  ];

  @override
  void initState() {
    super.initState();
    AdminController.instance.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AdminController.instance.loadManagedOrders();
    });
  }

  @override
  void dispose() {
    AdminController.instance.removeListener(_onChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _handleBulkApprove(AdminController adminCtrl) async {
    final approvedCount = await adminCtrl.bulkApproveSelectedOrders();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
        content: Text(
          approvedCount > 0
              ? 'Đã duyệt & xuất E-Ticket hàng loạt cho $approvedCount đơn đặt chỗ!'
              : 'Không có đơn trạng thái Chờ duyệt trong danh sách đã chọn.',
          style: GoogleFonts.beVietnamPro(fontSize: 12),
        ),
      ),
    );
  }

  void _showRejectOrderDialog(AdminController adminCtrl, OrderModel order) {
    final noteCtrl = TextEditingController(
      text:
          'Tạm hết suất khởi hành khung giờ này, đơn được hoàn 100% tiền đã thanh toán.',
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Từ chối / Hủy đơn ${order.orderCode}',
          style: GoogleFonts.beVietnamPro(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.error,
          ),
        ),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Lý do gửi thông báo cho khách hàng',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Đóng',
              style: GoogleFonts.beVietnamPro(color: AppColors.outline),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final nav = Navigator.of(ctx);
              try {
                if (order.orderId != null) {
                  await adminCtrl.rejectOrCancelOrder(
                    order.orderId!,
                    note: noteCtrl.text.trim(),
                  );
                }
              } catch (error) {
                messenger.showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppColors.error,
                    content: Text(
                      'Không thể hủy đơn: $error',
                      style: GoogleFonts.beVietnamPro(fontSize: 12),
                    ),
                  ),
                );
                return;
              }

              nav.pop();
              messenger.showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.error,
                  content: Text(
                    'Đã hủy đơn ${order.orderCode}, hoàn tiền và trả lại suất trống.',
                    style: GoogleFonts.beVietnamPro(fontSize: 12),
                  ),
                ),
              );
            },
            child: Text(
              'Xác nhận hủy đơn',
              style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showOrderDetails(
    AdminController adminCtrl,
    OrderModel order,
  ) async {
    final orderId = order.orderId;
    if (orderId == null) return;
    final details = await adminCtrl.loadOrderDetails(orderId);
    final payment = await adminCtrl.loadPayment(orderId);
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

  @override
  Widget build(BuildContext context) {
    final adminCtrl = AdminController.instance;
    final orders = OrderModel.sortByStatusPriority(adminCtrl.adminOrders);
    final selectedCount = adminCtrl.selectedOrderIds.length;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => adminCtrl.loadManagedOrders(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 64 + 12,
                left: AppConstants.margin,
                right: AppConstants.margin,
                bottom: MediaQuery.of(context).padding.bottom +
                    (selectedCount > 0 ? 156 : 104),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSearchBar(adminCtrl),
                  const SizedBox(height: 12),
                  _buildStatusFilterTabs(adminCtrl),
                  const SizedBox(height: 12),
                  _buildSelectAllHeader(adminCtrl, orders),
                  const SizedBox(height: 10),
                  if (orders.isEmpty)
                    _buildEmptyOrdersCard()
                  else
                    ...orders.map(
                      (order) => _buildOrderManagementCard(adminCtrl, order),
                    ),
                ],
              ),
            ),
          ),
          _buildFixedHeader(context, orders.length),
          if (selectedCount > 0)
            _buildBulkActionBanner(context, adminCtrl, selectedCount),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AdminBottomNav(currentIndex: 2),
          ),
        ],
      ),
    );
  }

  Widget _buildFixedHeader(BuildContext context, int totalOrders) {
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
                Text(
                  'Quản Lý Đơn Đặt Chỗ',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$totalOrders đơn hàng',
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

  Widget _buildSearchBar(AdminController adminCtrl) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (val) => adminCtrl.setOrderSearchQuery(val),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: 'Tìm mã #BK-..., tên khách, SĐT, điểm đến...',
                hintStyle: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  color: AppColors.outline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilterTabs(AdminController adminCtrl) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _statusTabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final item = _statusTabs[idx];
          final code = item['code']!;
          final isSelected = adminCtrl.orderStatusFilter == code;

          return GestureDetector(
            onTap: () => adminCtrl.setOrderStatusFilter(code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                item['label']!,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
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

  Widget _buildSelectAllHeader(
    AdminController adminCtrl,
    List<OrderModel> orders,
  ) {
    final allSelected = orders.isNotEmpty &&
        orders.every(
          (o) =>
              o.orderId != null &&
              adminCtrl.selectedOrderIds.contains(o.orderId),
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: () => adminCtrl.toggleSelectAllOrders(!allSelected),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: allSelected,
                  activeColor: AppColors.primary,
                  onChanged: (val) =>
                      adminCtrl.toggleSelectAllOrders(val ?? false),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Chọn tất cả đơn hiển thị',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (adminCtrl.selectedOrderIds.isNotEmpty)
          GestureDetector(
            onTap: () => adminCtrl.toggleSelectAllOrders(false),
            child: Text(
              'Bỏ chọn (${adminCtrl.selectedOrderIds.length})',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOrderManagementCard(
    AdminController adminCtrl,
    OrderModel order,
  ) {
    final orderId = order.orderId ?? 0;
    final isSelected = adminCtrl.selectedOrderIds.contains(orderId);
    final isCancelRequested = order.subStatus == 'CANCEL_REQUESTED';

    Color badgeBg = AppColors.tertiaryFixed;
    Color badgeFg = AppColors.onTertiaryFixed;
    String statusLabel = 'Chờ duyệt vé';

    if (isCancelRequested) {
      badgeBg = AppColors.errorContainer;
      badgeFg = AppColors.onErrorContainer;
      statusLabel = 'Yêu cầu hoãn / bảo lưu';
    } else if (order.status == 'PAID') {
      badgeBg = AppColors.secondaryContainer;
      badgeFg = AppColors.onSecondaryContainer;
      statusLabel = 'Đã xuất vé E-Ticket';
    } else if (order.status == 'COMPLETED') {
      badgeBg = AppColors.primaryFixed;
      badgeFg = AppColors.onPrimaryFixed;
      statusLabel = 'Đã hoàn thành';
    } else if (order.status == 'CANCELLED') {
      badgeBg = AppColors.surfaceContainerHigh;
      badgeFg = AppColors.outline;
      statusLabel = order.subStatus == 'RESERVE_APPROVED'
          ? 'Đã duyệt bảo lưu cọc'
          : 'Đã hủy / Hoàn tiền';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: isSelected
            ? Border.all(color: AppColors.primary, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF104C3D).withOpacity(0.05),
            blurRadius: 14,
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
              Row(
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: isSelected,
                      activeColor: AppColors.primary,
                      onChanged: (_) => adminCtrl.toggleSelectOrder(orderId),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    order.orderCode,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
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
                  statusLabel,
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
                imageUrl: order.destinationImage ?? AppConstants.haLongCardUrl,
                width: 74,
                height: 74,
                borderRadius: BorderRadius.circular(14),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.destinationName ?? 'Vịnh Hạ Long',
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
                      'Trưởng đoàn: ${order.contactName} • ${order.contactPhone}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Ngày đi: ${order.bookingDate} • ${order.guestSummaryText}',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.surfaceContainer),
          if (order.items.isNotEmpty) ...[
            Text(
              'Chi tiết vé',
              style: GoogleFonts.beVietnamPro(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${item['ticketName'] ?? 'Vé'} x${item['quantity']} '
                  '• ${AppFormatters.formatCurrency((item['subTotal'] as num?)?.toDouble() ?? 0)}',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
          TextButton.icon(
            onPressed: () => _showOrderDetails(adminCtrl, order),
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text('Chi tiết đơn'),
          ),
          Text(
            'Thanh toán: ${PaymentModel.labelForMethod(order.paymentMethod)} '
            '• ${PaymentModel.labelForStatus(order.paymentStatus)}',
            style: GoogleFonts.beVietnamPro(
              fontSize: 10,
              color: AppColors.outline,
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  AppFormatters.formatCurrency(order.totalAmount),
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                if (isCancelRequested)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.tertiaryContainer,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () async {
                      await adminCtrl.approveDepositReserve(orderId);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppColors.secondary,
                          content: Text(
                            'Đã duyệt phiếu bảo lưu cọc 90 ngày cho đơn ${order.orderCode}!',
                            style: GoogleFonts.beVietnamPro(fontSize: 12),
                          ),
                        ),
                      );
                    },
                    child: Text(
                      'Duyệt bảo lưu cọc',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (order.status == 'PENDING')
                  Row(
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: BorderSide(
                            color: AppColors.error.withOpacity(0.45),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: () =>
                            _showRejectOrderDialog(adminCtrl, order),
                        child: Text(
                          'Từ chối',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: () async {
                          await adminCtrl.approveSingleOrder(orderId);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppColors.secondary,
                              content: Text(
                                'Đã duyệt & xuất vé QR cho đơn ${order.orderCode}!',
                                style: GoogleFonts.beVietnamPro(fontSize: 12),
                              ),
                            ),
                          );
                        },
                        child: Text(
                          'Duyệt & Xuất vé',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  )
                else if (order.status == 'PAID')
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondaryContainer,
                      foregroundColor: AppColors.onSecondaryContainer,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () async {
                      final isCash =
                          order.paymentMethod?.toUpperCase() == 'CASH';
                      await adminCtrl.markOrderCompleted(orderId);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppColors.primary,
                          content: Text(
                            isCash
                                ? 'Đã thu tiền mặt và xác nhận hoàn thành tour cho đơn ${order.orderCode}!'
                                : 'Đã xác nhận hoàn thành tour cho đơn ${order.orderCode}!',
                            style: GoogleFonts.beVietnamPro(fontSize: 12),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded,
                        size: 15),
                    label: Text(
                      order.paymentMethod?.toUpperCase() == 'CASH'
                          ? 'Thu tiền mặt & Check-in'
                          : 'Check-in Hoàn tất',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActionBanner(
    BuildContext context,
    AdminController adminCtrl,
    int selectedCount,
  ) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Positioned(
      left: AppConstants.margin,
      right: AppConstants.margin,
      bottom: bottomPadding + 78,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Đã chọn $selectedCount đơn',
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondaryFixed,
                foregroundColor: AppColors.onSecondaryFixed,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              onPressed: () => _handleBulkApprove(adminCtrl),
              child: Text(
                'Duyệt Hàng Loạt',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyOrdersCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.confirmation_number_outlined,
            size: 38,
            color: AppColors.outline,
          ),
          const SizedBox(height: 8),
          Text(
            'Không có đơn đặt chỗ nào thuộc trạng thái này.',
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
