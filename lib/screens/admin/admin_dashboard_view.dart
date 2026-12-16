import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/services/dashboard_stats.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/admin_bottom_nav.dart';
import 'package:viet_du_ky/widgets/common/user_avatar.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key});

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  static const List<DashboardPeriod> _timePeriods = DashboardPeriod.values;

  @override
  void initState() {
    super.initState();
    AdminController.instance.addListener(_onChanged);
    AuthController.instance.addListener(_onChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AdminController.instance.loadAdminData();
    });
  }

  @override
  void dispose() {
    AdminController.instance.removeListener(_onChanged);
    AuthController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final adminCtrl = AdminController.instance;
    final adminUser = AuthController.instance.currentUser;
    final stats = adminCtrl.dashboard;
    final pendingCount = stats.pendingCount;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => adminCtrl.loadAdminData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 64 + 12,
                left: AppConstants.margin,
                right: AppConstants.margin,
                bottom: MediaQuery.of(context).padding.bottom + 104,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTimePeriodSelector(adminCtrl),
                  const SizedBox(height: 16),
                  _buildRevenueHeroCard(
                    stats.revenue,
                    pendingCount,
                    adminCtrl.dashboardPeriod.label,
                  ),
                  const SizedBox(height: 16),
                  _buildOperationalBentoGrid(stats),
                  const SizedBox(height: 20),
                  _buildWeeklyPerformanceChartCard(stats),
                  const SizedBox(height: 20),
                  _buildQuickAdminShortcuts(context, pendingCount),
                  const SizedBox(height: 20),
                  _buildRecentPendingOrdersPreview(context, adminCtrl),
                ],
              ),
            ),
          ),
          _buildFixedHeader(
              context, adminUser?.fullName, adminUser?.avatarPath),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AdminBottomNav(currentIndex: 0),
          ),
        ],
      ),
    );
  }

  Widget _buildFixedHeader(
    BuildContext context,
    String? fullName,
    String? avatarPath,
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
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.emeraldPulse,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'TRUNG TÂM ĐIỀU HÀNH DI SẢN',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.beVietnamPro(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: AppColors.secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        fullName ?? 'Trần Hoàng Long',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(
                          context, AppRoutes.addDestination),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.add_location_alt_outlined,
                              size: 16,
                              color: AppColors.onPrimary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Thêm Tour',
                              style: GoogleFonts.beVietnamPro(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.systemManagement,
                      ),
                      child: UserAvatar(
                        imageUrl: avatarPath,
                        size: 36,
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

  Widget _buildTimePeriodSelector(AdminController adminCtrl) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _timePeriods.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final period = _timePeriods[idx];
          final isSelected = adminCtrl.dashboardPeriod == period;
          return GestureDetector(
            onTap: () => adminCtrl.setDashboardPeriod(period),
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
                period.label,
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

  Widget _buildRevenueHeroCard(
    double totalRevenue,
    int pendingCount,
    String periodLabel,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primaryContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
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
                'TỔNG DOANH THU LỮ HÀNH',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.primaryFixed,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondaryFixed,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      size: 14,
                      color: AppColors.onSecondaryFixed,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      periodLabel,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSecondaryFixed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppFormatters.formatCurrency(totalRevenue),
            style: GoogleFonts.beVietnamPro(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.pending_actions_rounded,
                size: 16,
                color: AppColors.tertiaryFixed,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Hiện có $pendingCount đơn đặt vé đang chờ duyệt xuất E-Ticket',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    color: AppColors.tertiaryFixed,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOperationalBentoGrid(DashboardStats stats) {
    final totalOrders = stats.totalOrders;
    final totalGuests = stats.totalGuests;
    final pendingCount = stats.pendingCount;
    final avgRating = stats.avgRating;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildKpiBox(
                icon: Icons.confirmation_number_rounded,
                label: 'Tổng đơn đặt chỗ',
                value: '$totalOrders',
                subText: stats.completedCount + stats.paidCount == 0
                    ? 'Chưa có chuyến đã thanh toán'
                    : '${(stats.completionRate * 100).toStringAsFixed(1)}% tỷ lệ hoàn tất',
                accentColor: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildKpiBox(
                icon: Icons.groups_rounded,
                label: 'Lượt lữ khách',
                value: '$totalGuests',
                subText: 'Khách của đơn đã thanh toán trong kỳ',
                accentColor: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildKpiBox(
                icon: Icons.hourglass_top_rounded,
                label: 'Đơn chờ xử lý',
                value: '$pendingCount',
                subText: 'Cần phê duyệt ngay',
                accentColor: AppColors.tertiaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildKpiBox(
                icon: Icons.star_rounded,
                label: 'Chỉ số hài lòng',
                value: avgRating == null
                    ? 'Chưa có'
                    : '${avgRating.toStringAsFixed(1)} / 5.0',
                subText: stats.ratingCount == 0
                    ? 'Chưa có đánh giá hiển thị'
                    : 'Từ ${stats.ratingCount} đánh giá đã duyệt',
                accentColor: AppColors.starGold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKpiBox({
    required IconData icon,
    required String label,
    required String value,
    required String subText,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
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
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: accentColor),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: GoogleFonts.beVietnamPro(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subText,
            style: GoogleFonts.beVietnamPro(
              fontSize: 10,
              color: AppColors.secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyPerformanceChartCard(DashboardStats stats) {
    final days = [
      for (final d in stats.dailyDates) DashboardCalculator.weekdayLabel(d),
    ];
    final maxValue = stats.dailyRevenue.fold<double>(0, (a, b) => a > b ? a : b);
    final ratios = [
      for (final v in stats.dailyRevenue) maxValue <= 0 ? 0.04 : (v / maxValue).clamp(0.04, 1.0),
    ];
    final peakIndex = maxValue <= 0 ? -1 : stats.dailyRevenue.indexOf(maxValue);

    return Container(
      padding: const EdgeInsets.all(18),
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
                'Doanh thu 7 ngày gần nhất',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Text(
                'Đơn vị: Triệu đ',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  color: AppColors.outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(days.length, (idx) {
                final isPeak = idx == peakIndex;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      (stats.dailyRevenue[idx] / 1000000).toStringAsFixed(1),
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 9,
                        color: AppColors.outline,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      width: 26,
                      height: 70 * ratios[idx],
                      decoration: BoxDecoration(
                        color: isPeak
                            ? AppColors.primary
                            : AppColors.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      days[idx],
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
                        color: isPeak
                            ? AppColors.primary
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAdminShortcuts(BuildContext context, int pendingCount) {
    return Row(
      children: [
        Expanded(
          child: _buildShortcutButton(
            icon: Icons.add_circle_outline_rounded,
            label: 'Thêm Địa Danh',
            onTap: () => Navigator.pushNamed(context, AppRoutes.addDestination),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildShortcutButton(
            icon: Icons.fact_check_outlined,
            label: 'Duyệt Đơn ($pendingCount)',
            onTap: () => Navigator.pushReplacementNamed(
              context,
              AppRoutes.bookingManagement,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildShortcutButton(
            icon: Icons.admin_panel_settings_outlined,
            label: 'Phân Quyền',
            onTap: () => Navigator.pushReplacementNamed(
              context,
              AppRoutes.systemManagement,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShortcutButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: AppColors.primary),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.beVietnamPro(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentPendingOrdersPreview(
    BuildContext context,
    AdminController adminCtrl,
  ) {
    final recentOrders = adminCtrl.recentOrders;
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Đơn đặt tour mới nhất',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => Navigator.pushReplacementNamed(
                  context,
                  AppRoutes.bookingManagement,
                ),
                child: Text(
                  'Quản lý tất cả',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (recentOrders.isEmpty)
            Text(
              'Chưa có đơn đặt tour nào trên hệ thống.',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            )
          else
            ...recentOrders.map((o) {
              final statusLabel = switch (o.status.toUpperCase()) {
                'PENDING' => 'Chờ duyệt',
                'PAID' => 'Đã duyệt',
                'COMPLETED' => 'Hoàn thành',
                'CANCELLED' => 'Đã hủy',
                _ => o.status,
              };
              final timeLabel = o.createdAt.isEmpty
                  ? ''
                  : ' • ${AppFormatters.formatRelativeTime(o.createdAt)}';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${o.orderCode} • ${o.contactName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            '${o.destinationName ?? 'Tour du lịch'} (${o.guestSummaryText}) • $statusLabel$timeLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppFormatters.formatCurrency(o.totalAmount),
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
