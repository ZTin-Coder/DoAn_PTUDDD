import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/providers/favorite_controller.dart';
import 'package:viet_du_ky/providers/home_controller.dart';
import 'package:viet_du_ky/providers/notification_controller.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/voucher_model.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/services/weather_service.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';
import 'package:viet_du_ky/widgets/common/destination_weather_widgets.dart';
import 'package:viet_du_ky/widgets/common/traveler_bottom_nav.dart';
import 'package:viet_du_ky/widgets/common/user_avatar.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const List<Map<String, dynamic>> _categoryChips = [
    {'name': 'Tất cả', 'icon': Icons.apps_rounded},
    {'name': 'Di sản UNESCO', 'icon': Icons.temple_buddhist_outlined},
    {'name': 'Vịnh đảo', 'icon': Icons.sailing_outlined},
    {'name': 'Núi & Đèo', 'icon': Icons.landscape_outlined},
    {'name': 'Ẩm thực phố', 'icon': Icons.ramen_dining_outlined},
    {'name': 'Sinh thái', 'icon': Icons.nature_people_outlined},
  ];

  final PageController _voucherPageController = PageController();
  Timer? _voucherAutoSlideTimer;
  int _currentVoucherPage = 0;

  @override
  void initState() {
    super.initState();
    HomeController.instance.addListener(_onChanged);
    FavoriteController.instance.addListener(_onChanged);
    NotificationController.instance.addListener(_onChanged);
    AuthController.instance.addListener(_onChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (HomeController.instance.popularDestinations.isEmpty) {
        HomeController.instance.loadHomeData();
      }
      FavoriteController.instance.loadFavorites();
      NotificationController.instance.loadNotifications();
      _startVoucherAutoSlide();
    });
  }

  void _startVoucherAutoSlide() {
    _voucherAutoSlideTimer?.cancel();
    _voucherAutoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final vouchers = HomeController.instance.activeVouchers;
      if (vouchers.length <= 1 || !_voucherPageController.hasClients) return;
      final nextPage = (_currentVoucherPage + 1) % vouchers.length;
      _voucherPageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _voucherAutoSlideTimer?.cancel();
    _voucherPageController.dispose();
    HomeController.instance.removeListener(_onChanged);
    FavoriteController.instance.removeListener(_onChanged);
    NotificationController.instance.removeListener(_onChanged);
    AuthController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _showLocationFilterSheet(HomeController homeCtrl) {
    final locations = ['Việt Nam', 'Miền Bắc', 'Miền Trung', 'Miền Nam'];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Chọn vùng khám phá di sản',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 12),
              ...locations.map((loc) {
                final isSelected = homeCtrl.selectedLocationLabel == loc;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.location_on_rounded,
                    color: isSelected ? AppColors.primary : AppColors.outline,
                  ),
                  title: Text(
                    loc,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 15,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color:
                          isSelected ? AppColors.primary : AppColors.onSurface,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.secondary,
                        )
                      : null,
                  onTap: () {
                    homeCtrl.setLocationFilter(loc);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleToggleFavorite(DestinationModel dest) async {
    if (dest.destinationId == null) return;
    final isNowFav =
        await FavoriteController.instance.toggleFavorite(dest.destinationId!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        duration: const Duration(seconds: 2),
        content: Text(
          isNowFav
              ? 'Đã thêm "${dest.name}" vào danh sách Yêu thích!'
              : 'Đã bỏ "${dest.name}" khỏi danh sách Yêu thích.',
          style: GoogleFonts.beVietnamPro(fontSize: 12),
        ),
      ),
    );
  }

  void _openDestinationDetail(DestinationModel dest) {
    Navigator.pushNamed(
      context,
      AppRoutes.destinationDetail,
      arguments: dest.destinationId,
    );
  }

  Future<void> _quickBookDestination(DestinationModel dest) async {
    await BookingController.instance.initBookingSession(dest);
    if (!mounted) return;
    Navigator.pushNamed(context, AppRoutes.bookingDetail);
  }

  @override
  Widget build(BuildContext context) {
    final homeCtrl = HomeController.instance;
    final favCtrl = FavoriteController.instance;
    final notifCtrl = NotificationController.instance;
    final user = AuthController.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => homeCtrl.loadHomeData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 64 + 10,
                bottom: MediaQuery.of(context).padding.bottom + 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildGreetingAndSearchSection(
                    context,
                    user?.fullName ?? 'Hà Phương',
                  ),
                  const SizedBox(height: 16),
                  _buildCategoryChipsSection(homeCtrl),
                  const SizedBox(height: 18),
                  _buildActiveVoucherCarousel(
                    context,
                    homeCtrl.activeVouchers,
                  ),
                  if (homeCtrl.activeVouchers.isNotEmpty)
                    const SizedBox(height: 22),
                  _buildPopularDestinationsSection(homeCtrl, favCtrl),
                  const SizedBox(height: 22),
                  _buildHeritageStoryCard(context, homeCtrl),
                ],
              ),
            ),
          ),
          _buildFixedHeader(context, homeCtrl, notifCtrl, user?.avatarPath),
        ],
      ),
      bottomNavigationBar: const TravelerBottomNav(currentIndex: 0),
    );
  }

  Widget _buildFixedHeader(
    BuildContext context,
    HomeController homeCtrl,
    NotificationController notifCtrl,
    String? avatarUrl,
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
              color: AppColors.surface.withOpacity(0.85),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withOpacity(0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () => _showLocationFilterSheet(homeCtrl),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          homeCtrl.selectedLocationLabel,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.expand_more_rounded,
                          size: 18,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.notifications),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(
                              Icons.notifications_none_rounded,
                              size: 24,
                              color: AppColors.onSurface,
                            ),
                            if (notifCtrl.unreadCount > 0)
                              Positioned(
                                top: 9,
                                right: 9,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${notifCtrl.unreadCount}',
                                    style: GoogleFonts.beVietnamPro(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.profile,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryFixed,
                          shape: BoxShape.circle,
                        ),
                        child: UserAvatar(
                          imageUrl: avatarUrl,
                          size: 32,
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

  Widget _buildGreetingAndSearchSection(
    BuildContext context,
    String fullName,
  ) {
    final shortName = fullName.split(' ').last;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chào buổi sáng, $shortName 🌿',
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Khám phá Việt Nam\ntinh khôi & bản sắc',
            style: GoogleFonts.beVietnamPro(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.2,
              letterSpacing: -0.3,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.search),
            child: Container(
              height: 52,
              padding: const EdgeInsets.only(left: 16, right: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF104C3D).withOpacity(0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    size: 22,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Bạn muốn khám phá di sản nào hôm nay?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        color: AppColors.outline,
                      ),
                    ),
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChipsSection(HomeController homeCtrl) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppConstants.margin),
        scrollDirection: Axis.horizontal,
        itemCount: _categoryChips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = _categoryChips[index];
          final name = item['name'] as String;
          final icon = item['icon'] as IconData;
          final isSelected = homeCtrl.selectedCategoryName == name;

          return GestureDetector(
            onTap: () => homeCtrl.filterByCategory(name),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 17,
                    color: isSelected ? AppColors.onPrimary : AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    name,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.onPrimary
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActiveVoucherCarousel(
    BuildContext context,
    List<VoucherModel> vouchers,
  ) {
    if (vouchers.isEmpty) {
      return const SizedBox.shrink();
    }
    final safeCurrentPage =
        _currentVoucherPage >= vouchers.length ? 0 : _currentVoucherPage;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 184,
          child: PageView.builder(
            controller: _voucherPageController,
            itemCount: vouchers.length,
            onPageChanged: (index) {
              if (!mounted) return;
              setState(() => _currentVoucherPage = index);
            },
            itemBuilder: (context, index) => _buildVoucherCarouselCard(
              context,
              vouchers[index],
            ),
          ),
        ),
        if (vouchers.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(vouchers.length, (index) {
              final isSelected = index == safeCurrentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3.5),
                width: isSelected ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.primary.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildVoucherCarouselCard(
    BuildContext context,
    VoucherModel voucher,
  ) {
    final exp = voucher.validUntil.toDate();
    final expStr =
        '${exp.day.toString().padLeft(2, '0')}/${exp.month.toString().padLeft(2, '0')}/${exp.year}';
    final minOrderText = voucher.minOrderAmount > 0
        ? 'Đơn từ ${AppFormatters.formatCurrency(voucher.minOrderAmount)}'
        : 'Mọi đơn hàng';
    final discountText =
        voucher.formatDiscountLabel(AppFormatters.formatCurrency).toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.margin),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF104C3D).withOpacity(0.14),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const AppNetworkImage(
              imageUrl: AppConstants.seasonalBannerUrl,
              fit: BoxFit.cover,
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    AppColors.primary.withOpacity(0.94),
                    AppColors.primaryContainer.withOpacity(0.78),
                    AppColors.primary.withOpacity(0.35),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tertiaryFixed,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'ƯU ĐÃI ĐANG MỞ • $discountText',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: AppColors.onTertiaryFixed,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        voucher.description.trim().isNotEmpty
                            ? voucher.description.trim()
                            : 'Ưu đãi đặt tour Việt Du Ký',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$minOrderText • HSD $expStr',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 12,
                          color: AppColors.primaryFixed,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 34,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondaryFixed,
                        foregroundColor: AppColors.onSecondaryFixed,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: voucher.code),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.secondary,
                            content: Text(
                              'Đã sao chép mã ưu đãi ${voucher.code}!',
                              style: GoogleFonts.beVietnamPro(fontSize: 12),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.content_copy_rounded, size: 14),
                      label: Text(
                        'Nhận mã ${voucher.code}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 12,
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

  Widget _buildPopularDestinationsSection(
    HomeController homeCtrl,
    FavoriteController favCtrl,
  ) {
    final destinations = homeCtrl.popularDestinations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.margin),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Điểm đến thịnh hành',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    'Được cộng đồng Ký Sự bình chọn cao nhất',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () =>
                    Navigator.pushReplacementNamed(context, AppRoutes.search),
                child: Text(
                  'Xem tất cả',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (homeCtrl.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (homeCtrl.errorMessage != null)
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppConstants.margin),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.errorContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: AppColors.error,
                    size: 36,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    homeCtrl.errorMessage!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 13,
                      color: AppColors.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: homeCtrl.loadHomeData,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          )
        else if (destinations.isEmpty)
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppConstants.margin),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.explore_off_outlined,
                    size: 36,
                    color: AppColors.outline,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Chưa có điểm đến phù hợp với bộ lọc này.',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding:
                const EdgeInsets.symmetric(horizontal: AppConstants.margin),
            itemCount: destinations.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final dest = destinations[index];
              final isFav = favCtrl.isFavorite(dest.destinationId ?? -1);
              return _HomeDestinationHeroCard(
                key: ValueKey(dest.destinationId ?? dest.name),
                destination: dest,
                isFavorite: isFav,
                onOpen: () => _openDestinationDetail(dest),
                onToggleFavorite: () => _handleToggleFavorite(dest),
                onQuickBook: () => _quickBookDestination(dest),
              );
            },
          ),
      ],
    );
  }

  Widget _buildHeritageStoryCard(
    BuildContext context,
    HomeController homeCtrl,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.margin),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.secondaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.auto_stories_rounded,
                size: 24,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cẩm nang Du lịch Di sản Bền vững',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Mỗi chuyến đi cùng Việt Du Ký đóng góp 2% vào quỹ bảo tồn thiên nhiên & làng nghề địa phương.',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.onSurfaceVariant,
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
}

class _HomeDestinationHeroCard extends StatefulWidget {
  const _HomeDestinationHeroCard({
    super.key,
    required this.destination,
    required this.isFavorite,
    required this.onOpen,
    required this.onToggleFavorite,
    required this.onQuickBook,
  });

  final DestinationModel destination;
  final bool isFavorite;
  final VoidCallback onOpen;
  final VoidCallback onToggleFavorite;
  final VoidCallback onQuickBook;

  @override
  State<_HomeDestinationHeroCard> createState() =>
      _HomeDestinationHeroCardState();
}

class _HomeDestinationHeroCardState extends State<_HomeDestinationHeroCard> {
  Future<CurrentWeather>? _weatherFuture;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  @override
  void didUpdateWidget(covariant _HomeDestinationHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.destination.latitude != widget.destination.latitude ||
        oldWidget.destination.longitude != widget.destination.longitude) {
      _loadWeather();
    }
  }

  void _loadWeather() {
    final latitude = widget.destination.latitude;
    final longitude = widget.destination.longitude;
    _weatherFuture = latitude == null || longitude == null
        ? null
        : WeatherService.instance.getCurrentWeather(latitude, longitude);
  }

  @override
  Widget build(BuildContext context) {
    final dest = widget.destination;
    final isFav = widget.isFavorite;

    return FutureBuilder<CurrentWeather>(
      future: _weatherFuture,
      builder: (context, snapshot) {
        final weather = snapshot.data;
        final seasonBadge = buildDestinationSeasonBadge(dest, weather);

        return GestureDetector(
          onTap: widget.onOpen,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withOpacity(0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 205,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppNetworkImage(
                        imageUrl:
                            dest.coverImagePath ?? AppConstants.haLongCardUrl,
                        fit: BoxFit.cover,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withOpacity(0.55),
                              Colors.transparent,
                              Colors.black.withOpacity(0.18),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: dest.isUnesco == 1
                                ? AppColors.tertiaryFixed
                                : AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                dest.isUnesco == 1
                                    ? Icons.verified_rounded
                                    : Icons.eco_rounded,
                                size: 13,
                                color: dest.isUnesco == 1
                                    ? AppColors.onTertiaryFixed
                                    : AppColors.onSecondaryContainer,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                dest.isUnesco == 1
                                    ? 'Di sản UNESCO'
                                    : (dest.categoryName ?? 'Khám phá'),
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: dest.isUnesco == 1
                                      ? AppColors.onTertiaryFixed
                                      : AppColors.onSecondaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: GestureDetector(
                          onTap: widget.onToggleFavorite,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.92),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              isFav
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 20,
                              color:
                                  isFav ? AppColors.error : AppColors.onSurface,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 12,
                        left: 12,
                        right: 12,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    size: 15,
                                    color: AppColors.secondaryFixed,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      dest.provinceName ?? 'Việt Nam',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.beVietnamPro(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (weather != null) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.55),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      weather.displayText,
                                      style: GoogleFonts.beVietnamPro(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ] else if (snapshot.hasError) ...[
                                  Tooltip(
                                    message: 'Không thể tải dữ liệu thời tiết.',
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.55),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: const Icon(
                                        Icons.cloud_off_outlined,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.55),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    dest.duration,
                                    style: GoogleFonts.beVietnamPro(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              dest.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.beVietnamPro(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tertiaryFixed.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 15,
                                  color: AppColors.starGold,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  dest.avgRating.toStringAsFixed(1),
                                  style: GoogleFonts.beVietnamPro(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onTertiaryFixed,
                                  ),
                                ),
                                Text(
                                  ' (${dest.reviewCount})',
                                  style: GoogleFonts.beVietnamPro(
                                    fontSize: 11,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dest.summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 13,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      if (seasonBadge != null) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: seasonBadge,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Giá trọn gói từ',
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 11,
                                  color: AppColors.outline,
                                ),
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    AppFormatters.formatPriceSymbol(
                                      dest.basePrice,
                                    ),
                                    style: GoogleFonts.beVietnamPro(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    '/khách',
                                    style: GoogleFonts.beVietnamPro(
                                      fontSize: 11,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: dest.isSoldOut
                                    ? AppColors.surfaceContainerHigh
                                    : AppColors.primary,
                                foregroundColor: dest.isSoldOut
                                    ? AppColors.outline
                                    : AppColors.onPrimary,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 18),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              onPressed: dest.isSoldOut
                                  ? widget.onOpen
                                  : widget.onQuickBook,
                              child: Text(
                                dest.isSoldOut ? 'Hết chỗ' : 'Đặt Tour Ngay',
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
