import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/favorite_controller.dart';
import 'package:viet_du_ky/providers/search_controller.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/services/weather_service.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';
import 'package:viet_du_ky/widgets/common/traveler_bottom_nav.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final TextEditingController _searchInputController = TextEditingController();

  static const List<Map<String, String>> _regionOptions = [
    {'code': 'BAC', 'label': 'Bắc Bộ'},
    {'code': 'TRUNG', 'label': 'Trung Bộ'},
    {'code': 'NAM', 'label': 'Nam Bộ'},
  ];

  static const List<String> _styleOptions = [
    'Thiên nhiên hoang sơ',
    'Nghỉ dưỡng sang trọng',
    'Văn hóa tâm linh',
    'Khám phá ẩm thực',
    'Trekking leo núi',
  ];

  static const List<String> _durationOptions = [
    'Trong ngày',
    '2 ngày 1 đêm',
    '3 ngày 2 đêm',
    '4 ngày 3 đêm',
  ];

  @override
  void initState() {
    super.initState();
    final searchCtrl = SearchDestinationController.instance;
    _searchInputController.text = searchCtrl.keyword;
    searchCtrl.addListener(_onChanged);
    FavoriteController.instance.addListener(_onChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      searchCtrl.initSearchScreen();
    });
  }

  @override
  void dispose() {
    SearchDestinationController.instance.removeListener(_onChanged);
    FavoriteController.instance.removeListener(_onChanged);
    _searchInputController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final searchCtrl = SearchDestinationController.instance;
    final favCtrl = FavoriteController.instance;
    final results = searchCtrl.searchResults;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 68 + 10,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (searchCtrl.recentSearches.isNotEmpty) ...[
                  _buildRecentSearchesSection(searchCtrl),
                  const SizedBox(height: 18),
                ],
                _buildRegionFilterSection(searchCtrl),
                const SizedBox(height: 18),
                _buildTravelStylesSection(searchCtrl),
                const SizedBox(height: 18),
                _buildBudgetSliderSection(searchCtrl),
                const SizedBox(height: 18),
                _buildDurationSection(searchCtrl),
                const SizedBox(height: 22),
                _buildSearchResultsSection(searchCtrl, favCtrl, results),
              ],
            ),
          ),
          _buildFixedSearchHeader(context, searchCtrl),
        ],
      ),
      bottomNavigationBar: const TravelerBottomNav(currentIndex: 1),
    );
  }

  Widget _buildFixedSearchHeader(
    BuildContext context,
    SearchDestinationController searchCtrl,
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
            height: topPadding + 68,
            padding: EdgeInsets.only(
              top: topPadding + 6,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: 8,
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
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                        ),
                      ],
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
                            controller: _searchInputController,
                            onChanged: (val) => searchCtrl.setKeyword(val),
                            onSubmitted: (val) =>
                                searchCtrl.addRecentSearch(val),
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 13,
                              color: AppColors.onSurface,
                            ),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Tìm điểm đến, tỉnh thành, mã tour...',
                              hintStyle: GoogleFonts.beVietnamPro(
                                fontSize: 13,
                                color: AppColors.outline,
                              ),
                            ),
                          ),
                        ),
                        if (_searchInputController.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchInputController.clear();
                              searchCtrl.setKeyword('');
                            },
                            child: const Icon(
                              Icons.cancel_rounded,
                              size: 18,
                              color: AppColors.outline,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    _searchInputController.clear();
                    searchCtrl.resetAllFilters();
                  },
                  child: Text(
                    'Đặt lại',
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

  Widget _buildRecentSearchesSection(SearchDestinationController searchCtrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tìm kiếm gần đây',
              style: GoogleFonts.beVietnamPro(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            GestureDetector(
              onTap: () => searchCtrl.clearRecentSearches(),
              child: Text(
                'Xóa lịch sử',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.outline,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: searchCtrl.recentSearches.map((term) {
            return GestureDetector(
              onTap: () {
                _searchInputController.text = term;
                searchCtrl.setKeyword(term);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.history_rounded,
                      size: 14,
                      color: AppColors.outline,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      term,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRegionFilterSection(SearchDestinationController searchCtrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vùng miền khám phá',
          style: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: _regionOptions.map((item) {
            final code = item['code']!;
            final label = item['label']!;
            final isSelected = searchCtrl.selectedRegion == code;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: code != 'NAM' ? 8 : 0),
                child: GestureDetector(
                  onTap: () => searchCtrl.selectRegion(code),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? AppColors.onPrimary
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTravelStylesSection(SearchDestinationController searchCtrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Phong cách du lịch',
          style: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _styleOptions.map((style) {
            final isSelected = searchCtrl.selectedStyles.contains(style);
            return FilterChip(
              selected: isSelected,
              showCheckmark: false,
              backgroundColor: AppColors.surfaceContainerLowest,
              selectedColor: AppColors.secondaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.secondary
                      : AppColors.outlineVariant.withOpacity(0.4),
                ),
              ),
              label: Text(
                style,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.onSecondaryContainer
                      : AppColors.onSurfaceVariant,
                ),
              ),
              onSelected: (_) => searchCtrl.toggleTravelStyle(style),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBudgetSliderSection(SearchDestinationController searchCtrl) {
    return Container(
      padding: const EdgeInsets.all(14),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ngân sách tối đa / khách',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Text(
                AppFormatters.formatCurrency(searchCtrl.maxBudget),
                style: GoogleFonts.beVietnamPro(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
          Slider(
            year2023: false,
            value: searchCtrl.maxBudget.clamp(500000, 10000000),
            min: 500000,
            max: 10000000,
            divisions: 19,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.surfaceContainerHigh,
            onChanged: (val) => searchCtrl.setMaxBudget(val),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '500.000đ',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  color: AppColors.outline,
                ),
              ),
              Text(
                '10.000.000đ',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  color: AppColors.outline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDurationSection(SearchDestinationController searchCtrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Thời lượng hành trình',
          style: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _durationOptions.map((dur) {
            final isSelected = searchCtrl.selectedDuration == dur;
            return GestureDetector(
              onTap: () => searchCtrl.selectDuration(dur),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryContainer
                      : AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  dur,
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
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSearchResultsSection(
    SearchDestinationController searchCtrl,
    FavoriteController favCtrl,
    List<DestinationModel> results,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Kết quả phù hợp (${results.length})',
              style: GoogleFonts.beVietnamPro(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Đề xuất tốt nhất',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (searchCtrl.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (searchCtrl.errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  color: AppColors.error,
                  size: 36,
                ),
                const SizedBox(height: 8),
                Text(
                  searchCtrl.errorMessage!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 13,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => searchCtrl.executeSearch(forceReload: true),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          )
        else if (results.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  size: 36,
                  color: AppColors.outline,
                ),
                const SizedBox(height: 8),
                Text(
                  'Không tìm thấy tour phù hợp với bộ lọc hiện tại.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    _searchInputController.clear();
                    searchCtrl.resetAllFilters();
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Đặt lại bộ lọc'),
                ),
              ],
            ),
          )
        else
          ...results.map((dest) {
            final isFav = favCtrl.isFavorite(dest.destinationId ?? -1);
            return _SearchDestinationCard(
              key: ValueKey(dest.destinationId ?? dest.name),
              destination: dest,
              isFavorite: isFav,
              onOpen: () => Navigator.pushNamed(
                context,
                AppRoutes.destinationDetail,
                arguments: dest.destinationId,
              ),
              onToggleFavorite: () {
                if (dest.destinationId != null) {
                  favCtrl.toggleFavorite(dest.destinationId!);
                }
              },
            );
          }),
      ],
    );
  }
}

class _SearchDestinationCard extends StatefulWidget {
  const _SearchDestinationCard({
    super.key,
    required this.destination,
    required this.isFavorite,
    required this.onOpen,
    required this.onToggleFavorite,
  });

  final DestinationModel destination;
  final bool isFavorite;
  final VoidCallback onOpen;
  final VoidCallback onToggleFavorite;

  @override
  State<_SearchDestinationCard> createState() => _SearchDestinationCardState();
}

class _SearchDestinationCardState extends State<_SearchDestinationCard> {
  Future<CurrentWeather>? _weatherFuture;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  @override
  void didUpdateWidget(covariant _SearchDestinationCard oldWidget) {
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
    return FutureBuilder<CurrentWeather>(
      future: _weatherFuture,
      builder: (context, snapshot) {
        final weather = snapshot.data;
        final seasonBadge = _buildSeasonBadge(weather);
        final destination = widget.destination;

        return GestureDetector(
          onTap: widget.onOpen,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withOpacity(0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                AppNetworkImage(
                  imageUrl:
                      destination.coverImagePath ?? AppConstants.haLongCardUrl,
                  width: 92,
                  height: 92,
                  borderRadius: BorderRadius.circular(16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _WeatherSummary(
                              destination: destination,
                              weather: weather,
                              hasError: snapshot.hasError,
                            ),
                          ),
                          GestureDetector(
                            onTap: widget.onToggleFavorite,
                            child: Icon(
                              widget.isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 18,
                              color: widget.isFavorite
                                  ? AppColors.error
                                  : AppColors.outline,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        destination.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        destination.summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppFormatters.formatPriceSymbol(
                              destination.basePrice,
                            ),
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: AppColors.starGold,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                destination.avgRating.toStringAsFixed(1),
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (seasonBadge != null) ...[
                        const SizedBox(height: 5),
                        Align(
                          alignment: Alignment.centerRight,
                          child: seasonBadge,
                        ),
                      ],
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

  Widget? _buildSeasonBadge(CurrentWeather? weather) {
    final destination = widget.destination;
    final isOutdoor = destination.travelStyles
        .split(',')
        .map((style) => style.trim())
        .any(
          (style) =>
              style == 'Thiên nhiên hoang sơ' || style == 'Trekking leo núi',
        );

    if (isOutdoor && weather != null && weather.weatherCode >= 61) {
      return const _SeasonBadge(
        text: '⚠️ Đang có mưa',
        backgroundColor: Color(0xFFFFF3E0),
        foregroundColor: Color(0xFFE65100),
      );
    }

    if (destination.thangLyTuong.contains(DateTime.now().month)) {
      final label = destination.nhanMuaDep?.trim();
      return _SeasonBadge(
        text: label == null || label.isEmpty ? '✨ Mùa đẹp nhất' : label,
        backgroundColor: const Color(0xFFE8F3EE),
        foregroundColor: const Color(0xFF1B4332),
      );
    }

    return null;
  }
}

class _WeatherSummary extends StatelessWidget {
  const _WeatherSummary({
    required this.destination,
    required this.weather,
    required this.hasError,
  });

  final DestinationModel destination;
  final CurrentWeather? weather;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final locationAndDuration =
        '${destination.provinceName ?? 'Việt Nam'} • ${destination.duration}';
    final summary = weather == null
        ? locationAndDuration
        : '$locationAndDuration • ${weather!.displayText}';

    return Row(
      children: [
        Expanded(
          child: Text(
            summary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.beVietnamPro(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.secondary,
            ),
          ),
        ),
        if (hasError)
          const Tooltip(
            message: 'Không thể tải dữ liệu thời tiết.',
            child: Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(
                Icons.cloud_off_outlined,
                size: 14,
                color: AppColors.outline,
              ),
            ),
          ),
      ],
    );
  }
}

class _SeasonBadge extends StatelessWidget {
  const _SeasonBadge({
    required this.text,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String text;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.beVietnamPro(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: foregroundColor,
        ),
      ),
    );
  }
}
