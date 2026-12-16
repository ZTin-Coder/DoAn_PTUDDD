import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/models/notification_model.dart';
import 'package:viet_du_ky/models/order_detail_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/providers/destination_controller.dart';
import 'package:viet_du_ky/providers/notification_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';

class NotificationView extends StatefulWidget {
  const NotificationView({super.key});

  static int? resolveDestinationId(
    NotificationModel notification, {
    OrderModel? order,
    List<OrderDetailModel> details = const [],
  }) {
    final notificationDestId = notification.relatedDestinationId;
    if (notificationDestId != null && notificationDestId > 0) {
      return notificationDestId;
    }
    if (order != null && order.destinationId > 0) {
      return order.destinationId;
    }
    for (final detail in details) {
      if (detail.destinationId > 0) return detail.destinationId;
    }
    return null;
  }

  static String fallbackDialogTitle(NotificationModel notification) {
    final cleanedTitle = notification.title
        .replaceFirst('Đặt vé ', '')
        .replaceFirst(' thành công', '')
        .replaceFirst(' đã bị hủy', '')
        .trim();
    if (cleanedTitle.isNotEmpty &&
        !cleanedTitle.toLowerCase().contains('demo')) {
      return cleanedTitle;
    }
    return 'Chi tiết đơn đặt vé';
  }

  @override
  State<NotificationView> createState() => _NotificationViewState();
}

class _NotificationViewState extends State<NotificationView> {
  static const List<Map<String, String>> _categoryTabs = [
    {'code': 'all', 'label': 'Tất cả'},
    {'code': 'tour', 'label': 'Hành trình'},
    {'code': 'promo', 'label': 'Ưu đãi & Quà'},
    {'code': 'system', 'label': 'Hệ thống'},
  ];

  bool _isOpeningOrder = false;
  final Map<int, Future<String?>> _destinationImageFutures = {};
  final Map<String, Future<String?>> _notificationDestinationNames = {};

  @override
  void initState() {
    super.initState();
    NotificationController.instance.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationController.instance.loadNotifications();
    });
  }

  @override
  void dispose() {
    NotificationController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'tour':
        return Icons.luggage_rounded;
      case 'promo':
        return Icons.card_giftcard_rounded;
      default:
        return Icons.shield_outlined;
    }
  }

  Color _getCategoryBg(String category) {
    switch (category) {
      case 'tour':
        return AppColors.secondaryContainer;
      case 'promo':
        return AppColors.tertiaryFixed;
      default:
        return AppColors.surfaceContainerHigh;
    }
  }

  Color _getCategoryFg(String category) {
    switch (category) {
      case 'tour':
        return AppColors.onSecondaryContainer;
      case 'promo':
        return AppColors.onTertiaryFixed;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifCtrl = NotificationController.instance;
    final items = notifCtrl.notifications;

    final todayItems = items.where((n) => n.timeGroup == 'today').toList();
    final yesterdayItems =
        items.where((n) => n.timeGroup == 'yesterday').toList();
    final earlierItems = items.where((n) => n.timeGroup == 'earlier').toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 12,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCategoryFilterChips(notifCtrl),
                const SizedBox(height: 16),
                if (notifCtrl.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (items.isEmpty)
                  _buildEmptyNotificationsCard()
                else ...[
                  if (todayItems.isNotEmpty) ...[
                    _buildGroupSectionTitle('Hôm nay'),
                    const SizedBox(height: 8),
                    ...todayItems
                        .map((n) => _buildNotificationCard(n, notifCtrl)),
                    const SizedBox(height: 12),
                  ],
                  if (yesterdayItems.isNotEmpty) ...[
                    _buildGroupSectionTitle('Hôm qua'),
                    const SizedBox(height: 8),
                    ...yesterdayItems
                        .map((n) => _buildNotificationCard(n, notifCtrl)),
                    const SizedBox(height: 12),
                  ],
                  if (earlierItems.isNotEmpty) ...[
                    _buildGroupSectionTitle('Trước đó'),
                    const SizedBox(height: 8),
                    ...earlierItems
                        .map((n) => _buildNotificationCard(n, notifCtrl)),
                  ],
                ],
              ],
            ),
          ),
          _buildFixedHeader(context, notifCtrl),
        ],
      ),
    );
  }

  Widget _buildFixedHeader(
    BuildContext context,
    NotificationController notifCtrl,
  ) {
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
                      'Thông Báo',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                if (notifCtrl.unreadCount > 0)
                  TextButton.icon(
                    onPressed: () => notifCtrl.markAllAsRead(),
                    icon: const Icon(
                      Icons.done_all_rounded,
                      size: 16,
                      color: AppColors.secondary,
                    ),
                    label: Text(
                      'Đọc tất cả',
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

  Widget _buildCategoryFilterChips(NotificationController notifCtrl) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categoryTabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final item = _categoryTabs[idx];
          final code = item['code']!;
          final label = item['label']!;
          final isSelected = notifCtrl.selectedCategory == code;

          return GestureDetector(
            onTap: () => notifCtrl.loadNotifications(category: code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Text(
                label,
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

  Widget _buildGroupSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.beVietnamPro(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.outline,
      ),
    );
  }

  Widget _buildNotificationCard(
    NotificationModel n,
    NotificationController notifCtrl,
  ) {
    return GestureDetector(
      onTap: () async {
        if (n.unread && n.documentId != null) {
          try {
            await notifCtrl.markAsRead(n.documentId!);
          } catch (error) {
            if (mounted)
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Không thể đánh dấu đã đọc: $error')),
              );
            return;
          }
          if (!mounted) return;
        }
        if (n.labelTag == 'Kiểm duyệt' && n.relatedOrderId != null) {
          Navigator.pushNamed(context, AppRoutes.myTours, arguments: 'history');
        } else if (n.relatedWalletTxId != null ||
            n.labelTag == 'Ví Du Ký Pay') {
          Navigator.pushNamed(context, AppRoutes.walletHistory);
        } else if (n.relatedOrderId != null) {
          await _showOrderDetails(n);
        } else if (n.relatedDestinationId != null) {
          Navigator.pushNamed(
            context,
            AppRoutes.destinationDetail,
            arguments: n.relatedDestinationId,
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: n.unread
              ? AppColors.surfaceContainerLowest
              : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(22),
          border: n.unread
              ? Border.all(
                  color: AppColors.secondary.withOpacity(0.35),
                  width: 1.2,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF104C3D).withOpacity(0.04),
              blurRadius: 12,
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _getCategoryBg(n.category),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _getCategoryIcon(n.category),
                            size: 13,
                            color: _getCategoryFg(n.category),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            n.labelTag,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _getCategoryFg(n.category),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (n.unread) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.emeraldPulse,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                Flexible(
                  child: Text(
                    n.createdAt.split('T').first,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      color: AppColors.outline,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildNotificationTitle(n),
                const SizedBox(height: 5),
                Text(
                  n.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (n.ticketCode != null || n.seatInfo != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.confirmation_number_outlined,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Mã vé: ${n.ticketCode ?? ''} ${n.seatInfo != null ? '• ${n.seatInfo}' : ''}',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (n.voucherCode != null && n.voucherCode!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tertiaryFixed.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'MÃ: ${n.voucherCode}',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onTertiaryFixed,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 32,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: n.voucherCode!),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.secondary,
                            content: Text(
                              'Đã sao chép mã ${n.voucherCode} vào bộ nhớ tạm!',
                              style: GoogleFonts.beVietnamPro(fontSize: 12),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 13),
                      label: Text(
                        'Sao chép mã',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationTitle(NotificationModel notification) {
    final title = notification.title;
    if (!title.toLowerCase().contains('demo') ||
        notification.relatedOrderId == null) {
      return Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.beVietnamPro(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
      );
    }

    final isCancelled = title.toLowerCase().contains('hủy');
    final fallbackTitle =
        isCancelled ? 'Đặt vé đã bị hủy' : 'Đặt vé thành công';
    final futureKey =
        '${notification.relatedOrderId}:${notification.relatedDestinationId}';
    final destinationNameFuture = _notificationDestinationNames.putIfAbsent(
      futureKey,
      () => _loadNotificationDestinationName(notification),
    );

    return FutureBuilder<String?>(
      future: destinationNameFuture,
      builder: (context, snapshot) {
        final destinationName = snapshot.data;
        final resolvedTitle =
            destinationName == null || destinationName.trim().isEmpty
                ? fallbackTitle
                : isCancelled
                    ? 'Đặt vé $destinationName đã bị hủy'
                    : 'Đặt vé $destinationName thành công';
        return Text(
          resolvedTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.beVietnamPro(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        );
      },
    );
  }

  Future<String?> _loadNotificationDestinationName(
    NotificationModel notification,
  ) async {
    var destinationId = NotificationView.resolveDestinationId(notification);
    if (destinationId == null && notification.relatedOrderId != null) {
      final order = await BookingController.instance
          .loadOrder(notification.relatedOrderId!);
      if (order != null) {
        final orderName = order.destinationName?.trim();
        if (orderName != null && orderName.isNotEmpty) return orderName;
        destinationId = NotificationView.resolveDestinationId(
          notification,
          order: order,
        );
        if (destinationId == null) {
          final details = await BookingController.instance
              .loadOrderDetails(notification.relatedOrderId!);
          destinationId = NotificationView.resolveDestinationId(
            notification,
            order: order,
            details: details,
          );
        }
      }
    }
    if (destinationId == null) return null;
    return DestinationController.instance.loadDestinationName(destinationId);
  }

  Future<String> _resolveOrderDialogTitle(
    NotificationModel notification, {
    required OrderModel order,
    required int? destinationId,
  }) async {
    final orderName = order.destinationName?.trim();
    if (orderName != null && orderName.isNotEmpty) return orderName;

    if (destinationId != null) {
      try {
        final loadedName = await DestinationController.instance
            .loadDestinationName(destinationId);
        if (loadedName != null && loadedName.trim().isNotEmpty) {
          return loadedName.trim();
        }
      } catch (_) {}
    }

    return NotificationView.fallbackDialogTitle(notification);
  }

  Future<void> _showOrderDetails(NotificationModel notification) async {
    if (_isOpeningOrder) return;
    final orderId = notification.relatedOrderId;
    if (orderId == null) return;
    setState(() => _isOpeningOrder = true);

    try {
      final order = await BookingController.instance.loadOrder(orderId);
      if (!mounted) return;
      if (order == null) {
        _showOrderError('Không tìm thấy đơn đặt vé này.');
        return;
      }

      final details =
          await BookingController.instance.loadOrderDetails(orderId);
      final payment = await BookingController.instance.loadPayment(orderId);
      final destinationId = NotificationView.resolveDestinationId(
        notification,
        order: order,
        details: details,
      );
      final destinationName = await _resolveOrderDialogTitle(
        notification,
        order: order,
        destinationId: destinationId,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.84,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: ColoredBox(
                color: AppColors.surface,
                child: Column(
                  children: [
                    SizedBox(
                      height: 176,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildDestinationImage(
                            imageUrl: _firstNonEmptyImage([
                              order.destinationImage,
                              notification.relatedDestinationImage,
                            ]),
                            destinationId: destinationId,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x00000000),
                                  Color(0xCC000000),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: IconButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black45,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.close_rounded),
                              tooltip: 'Đóng',
                            ),
                          ),
                          Positioned(
                            left: 18,
                            right: 18,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  destinationName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.beVietnamPro(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Mã đơn: ${order.orderCode}',
                                  style: GoogleFonts.beVietnamPro(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTripSummary(order),
                            const SizedBox(height: 22),
                            _buildOrderStatusSection(order),
                            const SizedBox(height: 22),
                            _buildDetailHeading(
                              'Thông tin du khách',
                              Icons.person_outline_rounded,
                            ),
                            const SizedBox(height: 12),
                            _buildOrderInfoRow('Người đặt', order.contactName),
                            const SizedBox(height: 10),
                            _buildOrderInfoRow(
                              'Số điện thoại',
                              order.contactPhone,
                            ),
                            const SizedBox(height: 10),
                            _buildOrderInfoRow('Email', order.contactEmail),
                            if (order.specialRequest?.isNotEmpty ?? false) ...[
                              const SizedBox(height: 10),
                              _buildOrderInfoRow(
                                'Yêu cầu',
                                order.specialRequest!,
                              ),
                            ],
                            const SizedBox(height: 22),
                            _buildDetailHeading(
                              'Vé đã đặt',
                              Icons.confirmation_number_outlined,
                            ),
                            const SizedBox(height: 12),
                            for (var index = 0;
                                index < details.length;
                                index++) ...[
                              if (index > 0)
                                const Divider(height: 20, thickness: 0.7),
                              _buildTicketDetail(details[index]),
                            ],
                            const SizedBox(height: 22),
                            _buildDetailHeading(
                              'Thanh toán',
                              Icons.receipt_long_outlined,
                            ),
                            const SizedBox(height: 12),
                            _buildOrderInfoRow(
                              'Trạng thái',
                              payment?.status ?? 'CHƯA XÁC ĐỊNH',
                            ),
                            const SizedBox(height: 10),
                            _buildOrderInfoRow(
                              'Voucher',
                              order.voucherCode ?? 'Không sử dụng',
                            ),
                            if (order.cabinSurcharge > 0) ...[
                              const SizedBox(height: 10),
                              _buildOrderInfoRow(
                                'Phụ thu hạng cabin',
                                AppFormatters.formatCurrency(
                                  order.cabinSurcharge,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            _buildOrderInfoRow(
                              'Thuế',
                              AppFormatters.formatCurrency(order.taxAmount),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer
                                    .withOpacity(0.45),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Tổng thanh toán',
                                    style: GoogleFonts.beVietnamPro(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Text(
                                      AppFormatters.formatCurrency(
                                        order.totalAmount,
                                      ),
                                      textAlign: TextAlign.end,
                                      style: GoogleFonts.beVietnamPro(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        _showOrderError('Không thể tải chi tiết đơn: $error');
      }
    } finally {
      if (mounted) setState(() => _isOpeningOrder = false);
    }
  }

  Widget _buildDestinationImage({
    required String? imageUrl,
    required int? destinationId,
    double? width,
    double? height,
    BorderRadius? borderRadius,
  }) {
    final storedImage = _firstNonEmptyImage([imageUrl]);
    if (destinationId == null ||
        (storedImage != null && _isRemoteImage(storedImage))) {
      return AppNetworkImage(
        imageUrl: storedImage,
        width: width,
        height: height,
        borderRadius: borderRadius,
      );
    }

    return FutureBuilder<String?>(
      future: _destinationImageFutures.putIfAbsent(
        destinationId,
        () => DestinationController.instance.loadDestinationImage(
          destinationId,
        ),
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          if (storedImage != null) {
            return AppNetworkImage(
              imageUrl: storedImage,
              width: width,
              height: height,
              borderRadius: borderRadius,
            );
          }
          return Tooltip(
            message: 'Không thể tải ảnh địa danh.',
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: borderRadius,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.broken_image_outlined,
                color: AppColors.outline,
              ),
            ),
          );
        }
        return AppNetworkImage(
          imageUrl: snapshot.data ?? storedImage,
          width: width,
          height: height,
          borderRadius: borderRadius,
        );
      },
    );
  }

  String? _firstNonEmptyImage(List<String?> candidates) {
    for (final candidate in candidates) {
      final trimmed = candidate?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  bool _isRemoteImage(String image) =>
      image.startsWith('https://') || image.startsWith('http://');

  Widget _buildTripSummary(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildSummaryItem(
                  Icons.calendar_today_rounded,
                  'Ngày tham quan',
                  _formatBookingDate(order.bookingDate),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildSummaryItem(
                  Icons.group_outlined,
                  'Hành khách',
                  order.guestSummaryText,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          _buildOrderInfoRow('Hạng dịch vụ', order.cabinClass),
          const SizedBox(height: 10),
          _buildOrderInfoRow('Điểm đón', order.pickupPoint),
        ],
      ),
    );
  }

  Widget _buildOrderStatusSection(OrderModel order) {
    final status = order.status.trim().toUpperCase();
    final statusLabel = switch (status) {
      'PENDING' => 'Chờ duyệt',
      'PAID' => 'Đã xuất vé',
      'COMPLETED' => 'Đã hoàn thành',
      'CANCELLED' => 'Đã hủy',
      _ => status.isEmpty ? 'Chưa xác định' : status.replaceAll('_', ' '),
    };
    final subStatusLabel = switch (order.subStatus.trim().toUpperCase()) {
      'CHECKED_IN' => 'Đã check-in',
      'CANCEL_REQUESTED' => 'Đang chờ xử lý yêu cầu hủy',
      'RESERVE_APPROVED' => 'Đã duyệt hủy, bảo lưu giá trị đơn',
      _ => null,
    };
    final cancellationReason = order.cancelReason?.trim() ?? '';
    final isCancelled = status == 'CANCELLED';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDetailHeading(
            'Tình trạng vé',
            Icons.receipt_long_outlined,
          ),
          const SizedBox(height: 12),
          _buildOrderInfoRow('Trạng thái', statusLabel),
          if (subStatusLabel != null) ...[
            const SizedBox(height: 8),
            _buildOrderInfoRow('Cập nhật', subStatusLabel),
          ],
          if (isCancelled && cancellationReason.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildOrderInfoRow('Lý do hủy', cancellationReason),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryItem(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: AppColors.secondary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  color: AppColors.outline,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value.isEmpty ? 'Chưa cập nhật' : value,
          style: GoogleFonts.beVietnamPro(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailHeading(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 19, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.beVietnamPro(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildOrderInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              color: AppColors.outline,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value.isEmpty ? 'Chưa cập nhật' : value,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  String _formatBookingDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Widget _buildTicketDetail(OrderDetailModel detail) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${detail.ticketName ?? 'Vé'} × ${detail.quantity}',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              AppFormatters.formatCurrency(detail.subTotal),
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          'Đơn giá ${AppFormatters.formatCurrency(detail.unitPrice)}',
          style: GoogleFonts.beVietnamPro(
            fontSize: 11,
            color: AppColors.outline,
          ),
        ),
      ],
    );
  }

  void _showOrderError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildEmptyNotificationsCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.notifications_off_outlined,
            size: 38,
            color: AppColors.outline,
          ),
          const SizedBox(height: 8),
          Text(
            'Chưa có thông báo nào trong mục này.',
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
