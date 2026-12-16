import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/providers/destination_controller.dart';
import 'package:viet_du_ky/providers/favorite_controller.dart';
import 'package:viet_du_ky/providers/review_controller.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/services/directions_service.dart';
import 'package:viet_du_ky/services/weather_service.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';
import 'package:viet_du_ky/widgets/common/destination_weather_widgets.dart';
import 'package:viet_du_ky/widgets/common/user_avatar.dart';

class DestinationDetailView extends StatefulWidget {
  final int? destinationId;

  const DestinationDetailView({
    super.key,
    this.destinationId,
  });

  @override
  State<DestinationDetailView> createState() => _DestinationDetailViewState();
}

class _DestinationDetailViewState extends State<DestinationDetailView> {
  int _selectedGalleryIndex = 0;
  bool _isDescriptionExpanded = false;
  bool _isOpeningDirections = false;
  late final int? _targetDestinationId;
  String? _weatherCoordKey;
  Future<CurrentWeather>? _weatherFuture;

  @override
  void initState() {
    super.initState();
    _targetDestinationId = widget.destinationId ?? DestinationController.instance.selectedDestination?.destinationId;
    DestinationController.instance.addListener(_onChanged);
    FavoriteController.instance.addListener(_onChanged);
    ReviewController.instance.addListener(_onChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final targetId = _targetDestinationId;
      if (!mounted || targetId == null) return;
      await DestinationController.instance.openDestinationDetail(targetId);
      if (mounted) await ReviewController.instance.loadReviewsForDestination(targetId);
    });
  }

  @override
  void dispose() {
    DestinationController.instance.removeListener(_onChanged);
    FavoriteController.instance.removeListener(_onChanged);
    ReviewController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _ensureWeatherFuture(DestinationModel dest) {
    final latitude = dest.latitude;
    final longitude = dest.longitude;
    final coordKey = '$latitude,$longitude';
    if (_weatherCoordKey == coordKey) return;
    _weatherCoordKey = coordKey;
    _weatherFuture = (latitude == null || longitude == null)
        ? null
        : WeatherService.instance.getCurrentWeather(latitude, longitude);
  }

  Future<void> _handleBookNow(DestinationModel dest) async {
    await BookingController.instance.initBookingSession(dest);
    if (!mounted) return;
    Navigator.pushNamed(context, AppRoutes.bookingDetail);
  }

  Future<void> _handleDirections(DestinationModel dest) async {
    final latitude = dest.latitude;
    final longitude = dest.longitude;
    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Địa điểm này chưa có tọa độ để chỉ đường.'),
        ),
      );
      return;
    }

    setState(() => _isOpeningDirections = true);
    try {
      await DirectionsService().chiDuongDenDiaDiem(latitude, longitude);
    } on DirectionsException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Không thể mở chỉ đường: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể mở chỉ đường lúc này.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isOpeningDirections = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final destCtrl = DestinationController.instance;
    final favCtrl = FavoriteController.instance;
    final reviewCtrl = ReviewController.instance;

    final dest = destCtrl.selectedDestination;
    if (destCtrl.isLoading || dest == null ||
        (_targetDestinationId == null || dest.destinationId != _targetDestinationId) ||
        destCtrl.errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết địa danh')),
        body: Center(child: destCtrl.isLoading
            ? const CircularProgressIndicator()
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(destCtrl.errorMessage ?? 'Không tìm thấy địa danh.'),
                TextButton(onPressed: () async {
                  final id = _targetDestinationId;
                  if (id == null) return;
                  await destCtrl.openDestinationDetail(id);
                  if (mounted) await reviewCtrl.loadReviewsForDestination(id);
                }, child: const Text('Thử lại')),
              ])),
      );
    }

    final galleryUrls = <String>[
      dest.coverImagePath ?? AppConstants.haLongHeroUrl,
      ...destCtrl.galleryImages.map((e) => e.imagePath),
    ];
    final activeHeroUrl =
        galleryUrls[_selectedGalleryIndex.clamp(0, galleryUrls.length - 1)];
    final isFav = favCtrl.isFavorite(dest.destinationId ?? 1);
    _ensureWeatherFuture(dest);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).padding.bottom + 112,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeroImageAndThumbnails(
                  context,
                  dest,
                  galleryUrls,
                  activeHeroUrl,
                  isFav,
                ),
                FutureBuilder<CurrentWeather>(
                  future: _weatherFuture,
                  builder: (context, weatherSnapshot) {
                    final weather = weatherSnapshot.data;
                    final hasWeatherError = weatherSnapshot.hasError;

                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.margin,
                        18,
                        AppConstants.margin,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTitleAndLocationHeader(
                            dest,
                            weather,
                            hasWeatherError,
                          ),
                          const SizedBox(height: 16),
                          _buildQuickInfoBentoRow(
                            dest,
                            weather,
                            hasWeatherError,
                          ),
                          const SizedBox(height: 20),
                          _buildOverviewDescriptionSection(dest),
                          const SizedBox(height: 20),
                          _buildHighlightsSection(dest),
                          const SizedBox(height: 20),
                          _buildMapLocationCard(dest),
                          const SizedBox(height: 20),
                          _buildReviewPreviewSection(dest, reviewCtrl),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          _buildFloatingTopBar(context, dest, isFav),
          _buildStickyBookingBottomBar(context, dest),
        ],
      ),
    );
  }

  Widget _buildFloatingTopBar(
    BuildContext context,
    DestinationModel dest,
    bool isFav,
  ) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Positioned(
      top: topPadding + 8,
      left: AppConstants.margin,
      right: AppConstants.margin,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildCircleGlassButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
          ),
          Row(
            children: [
              _buildCircleGlassButton(
                icon: Icons.share_outlined,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppColors.primary,
                      content: Text(
                        'Đã sao chép liên kết chia sẻ "${dest.name}"!',
                        style: GoogleFonts.beVietnamPro(fontSize: 12),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 10),
              _buildCircleGlassButton(
                icon: isFav
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                iconColor: isFav ? AppColors.error : AppColors.onSurface,
                onTap: () {
                  if (dest.destinationId != null) {
                    FavoriteController.instance
                        .toggleFavorite(dest.destinationId!);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCircleGlassButton({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = AppColors.onSurface,
  }) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.88),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 22, color: iconColor),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroImageAndThumbnails(
    BuildContext context,
    DestinationModel dest,
    List<String> galleryUrls,
    String activeHeroUrl,
    bool isFav,
  ) {
    return SizedBox(
      height: 360,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppNetworkImage(
            imageUrl: activeHeroUrl,
            fit: BoxFit.cover,
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  AppColors.surface,
                  Colors.transparent,
                  Colors.black.withOpacity(0.28),
                ],
                stops: const [0.0, 0.35, 1.0],
              ),
            ),
          ),
          if (galleryUrls.length > 1)
            Positioned(
              bottom: 14,
              left: AppConstants.margin,
              right: AppConstants.margin,
              child: SizedBox(
                height: 58,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: galleryUrls.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final isSelected = idx == _selectedGalleryIndex;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedGalleryIndex = idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 68,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                isSelected ? AppColors.primary : Colors.white,
                            width: isSelected ? 2.5 : 1.5,
                          ),
                        ),
                        child: AppNetworkImage(
                          imageUrl: galleryUrls[idx],
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTitleAndLocationHeader(
    DestinationModel dest,
    CurrentWeather? weather,
    bool hasWeatherError,
  ) {
    final seasonBadge = buildDestinationSeasonBadge(dest, weather);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ...dest.badgeList.map((badge) {
              final isUnesco = badge.contains('UNESCO');
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isUnesco
                      ? AppColors.tertiaryFixed
                      : AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isUnesco
                        ? AppColors.onTertiaryFixed
                        : AppColors.onSecondaryContainer,
                  ),
                ),
              );
            }),
            if (seasonBadge != null) seasonBadge,
          ],
        ),
        const SizedBox(height: 8),
        Text(
          dest.name,
          style: GoogleFonts.beVietnamPro(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      dest.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.destinationReview,
                arguments: dest.destinationId,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: AppColors.starGold,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    _reviewCountText(dest) == '0' || _reviewCountText(dest) == '…'
                        ? '—' : ReviewController.instance.visibleAverage.toStringAsFixed(1),
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Text(
                    ' (${_reviewCountText(dest)} đánh giá)',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickInfoBentoRow(
    DestinationModel dest,
    CurrentWeather? weather,
    bool hasWeatherError,
  ) {
    final weatherValue = weather != null
        ? weather.displayText
        : (hasWeatherError
            ? 'Không tải được'
            : (dest.latitude == null || dest.longitude == null
                ? 'Chưa có tọa độ'
                : 'Đang tải...'));

    return Row(
      children: [
        _buildInfoChipBox(
          icon: Icons.schedule_rounded,
          label: 'Thời lượng',
          value: dest.duration,
        ),
        const SizedBox(width: 10),
        _buildInfoChipBox(
          icon: Icons.event_available_rounded,
          label: 'Chỗ trống',
          value: 'Còn ${dest.remainingSeats} chỗ',
        ),
        const SizedBox(width: 10),
        _buildInfoChipBox(
          icon: hasWeatherError
              ? Icons.cloud_off_outlined
              : Icons.thermostat_rounded,
          label: 'Thời tiết',
          value: weatherValue,
        ),
      ],
    );
  }

  Widget _buildInfoChipBox({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.secondary),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.beVietnamPro(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.outline,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewDescriptionSection(DestinationModel dest) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Giới thiệu di sản & trải nghiệm',
            style: GoogleFonts.beVietnamPro(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            dest.description,
            maxLines: _isDescriptionExpanded ? null : 4,
            overflow: _isDescriptionExpanded
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              height: 1.55,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => setState(
              () => _isDescriptionExpanded = !_isDescriptionExpanded,
            ),
            child: Text(
              _isDescriptionExpanded ? 'Thu gọn' : 'Đọc thêm mô tả chi tiết',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightsSection(DestinationModel dest) {
    final items = dest.highlightList.isNotEmpty
        ? dest.highlightList
        : ['Chèo Kayak Hang Luồn', 'Du thuyền 5 Sao', 'Câu mực đêm'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Điểm nhấn hành trình bao gồm',
          style: GoogleFonts.beVietnamPro(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((h) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer.withOpacity(0.45),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    h,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMapLocationCard(DestinationModel dest) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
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
                'Vị trí địa lý & Tọa độ GPS',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Text(
                '${(dest.latitude ?? 20.9101).toStringAsFixed(4)}° N, ${(dest.longitude ?? 107.1839).toStringAsFixed(4)}° E',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 120,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const AppNetworkImage(
                    imageUrl: AppConstants.haLongMapUrl,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    color: AppColors.primary.withOpacity(0.18),
                  ),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: AppColors.tertiaryFixed,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            dest.address,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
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
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed:
                  _isOpeningDirections ? null : () => _handleDirections(dest),
              icon: _isOpeningDirections
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.directions_rounded),
              label: Text(
                _isOpeningDirections ? 'Đang lấy vị trí...' : 'Chỉ đường',
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _reviewCountText(DestinationModel dest) {
    final ctrl = ReviewController.instance;
    if (!ctrl.isForDestination(dest.destinationId) || ctrl.isLoading ||
        ctrl.errorMessage != null) return '…';
    return '${ctrl.allVisibleReviews.length}';
  }

  Widget _buildReviewPreviewSection(
    DestinationModel dest,
    ReviewController reviewCtrl,
  ) {
    final List<ReviewModel> reviews = reviewCtrl.isForDestination(dest.destinationId)
        ? reviewCtrl.allVisibleReviews : const [];
    final loading = !reviewCtrl.isForDestination(dest.destinationId) || reviewCtrl.isLoading;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Cảm nhận từ Lữ khách (${_reviewCountText(dest)})',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.destinationReview,
                  arguments: dest.destinationId,
                ),
                child: Text(
                  'Xem tất cả',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (loading)
            const Center(child: CircularProgressIndicator())
          else if (reviewCtrl.errorMessage != null)
            TextButton(onPressed: () => reviewCtrl.loadReviewsForDestination(dest.destinationId!),
                child: Text('${reviewCtrl.errorMessage} • Thử lại'))
          else if (reviews.isEmpty)
            Text(
              'Chưa có nhận xét nào. Hãy trải nghiệm và chia sẻ cảm nhận đầu tiên!',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            )
          else
            ...reviews.take(2).map((r) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              UserAvatar(
                                imageUrl: r.userAvatar,
                                size: 28,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  r.userFullName ?? 'Lữ khách Việt Du Ký',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.beVietnamPro(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: List.generate(
                            r.rating,
                            (_) => const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppColors.starGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      r.comment,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.onSurfaceVariant,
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

  Widget _buildStickyBookingBottomBar(
    BuildContext context,
    DestinationModel dest,
  ) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: EdgeInsets.only(
              left: AppConstants.margin,
              right: AppConstants.margin,
              top: 12,
              bottom: bottomPadding + 14,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest.withOpacity(0.95),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withOpacity(0.08),
                  blurRadius: 24,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'GIÁ TRỌN GÓI TỪ',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.outline,
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          AppFormatters.formatPriceSymbol(dest.basePrice),
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          '/khách',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: dest.isSoldOut
                          ? AppColors.surfaceContainerHigh
                          : AppColors.primary,
                      foregroundColor: dest.isSoldOut
                          ? AppColors.outline
                          : AppColors.onPrimary,
                      elevation: 3,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed:
                        dest.isSoldOut ? null : () => _handleBookNow(dest),
                    icon: const Icon(Icons.confirmation_number_outlined,
                        size: 18),
                    label: Text(
                      dest.isSoldOut ? 'Đã hết chỗ' : 'Đặt Tour Ngay',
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
      ),
    );
  }
}
