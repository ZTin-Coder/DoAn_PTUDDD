import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/notification_controller.dart';
import 'package:viet_du_ky/models/notification_model.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_routes.dart';

class NotificationView extends StatefulWidget {
  const NotificationView({super.key});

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
      onTap: () {
        if (n.unread && n.notificationId != null) {
          notifCtrl.markAsRead(n.notificationId!);
        }
        if (n.labelTag == 'Kiểm duyệt' && n.relatedOrderId != null) {
          Navigator.pushNamed(context, AppRoutes.myTours, arguments: 'history');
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
            const SizedBox(height: 8),
            Text(
              n.title,
              style: GoogleFonts.beVietnamPro(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              n.content,
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                height: 1.45,
                color: AppColors.onSurfaceVariant,
              ),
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
