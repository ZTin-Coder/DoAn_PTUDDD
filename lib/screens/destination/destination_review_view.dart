import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/destination_controller.dart';
import 'package:viet_du_ky/providers/review_controller.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';

class DestinationReviewView extends StatefulWidget {
  final int? destinationId;

  const DestinationReviewView({
    super.key,
    this.destinationId,
  });

  @override
  State<DestinationReviewView> createState() => _DestinationReviewViewState();
}

class _DestinationReviewViewState extends State<DestinationReviewView> {

  static const List<String> _filterOptions = [
    'Tất cả',
    'Có ảnh',
    'Gia đình',
    'Cặp đôi',
    'Đi một mình',
  ];

  late final int _targetDestId;

  @override
  void initState() {
    super.initState();
    _targetDestId = widget.destinationId ?? DestinationController.instance.selectedDestination?.destinationId ?? 0;
    ReviewController.instance.addListener(_onChanged);
    DestinationController.instance.addListener(_onChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ReviewController.instance.loadReviewsForDestination(
        _targetDestId,
        filter: 'Tất cả',
      );
    });
  }

  @override
  void dispose() {
    ReviewController.instance.removeListener(_onChanged);
    DestinationController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reviewCtrl = ReviewController.instance;
    final dest = DestinationController.instance.selectedDestination;
    final matches = reviewCtrl.isForDestination(_targetDestId);
    final List<ReviewModel> reviews = matches ? reviewCtrl.reviews : const [];
    final List<ReviewModel> allReviews = matches ? reviewCtrl.allVisibleReviews : const [];

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 12,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 96,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildRatingOverviewBentoCard(allReviews),
                const SizedBox(height: 16),
                _buildFilterChipsRow(reviewCtrl),
                const SizedBox(height: 16),
                if (!matches || reviewCtrl.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (reviewCtrl.errorMessage != null)
                  TextButton(
                    onPressed: () => reviewCtrl.loadReviewsForDestination(_targetDestId),
                    child: Text('${reviewCtrl.errorMessage} • Thử lại'),
                  )
                else if (reviews.isEmpty)
                  _buildEmptyReviewsCard()
                else
                  ...reviews.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildReviewCard(r),
                    ),
                  ),
              ],
            ),
          ),
          _buildFixedHeader(context, dest?.destinationId == _targetDestId ? dest!.name : 'Đánh giá địa danh'),
          _buildStickyWriteReviewBar(context),
        ],
      ),
    );
  }

  Widget _buildFixedHeader(BuildContext context, String destName) {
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
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Đánh Giá & Cảm Nhận',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        destName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Đánh giá đã duyệt',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 10,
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

  Widget _buildRatingOverviewBentoCard(List<ReviewModel> reviews) {
    final totalCount = reviews.length;
    String average(double Function(ReviewModel) value) => totalCount == 0
        ? '—'
        : (reviews.fold<double>(0, (sum, review) => sum + value(review)) /
                totalCount)
            .toStringAsFixed(1);
    final avgRating = totalCount == 0
        ? 0.0
        : reviews.fold<int>(0, (sum, review) => sum + review.rating) /
            totalCount;
    final starBars = [
      for (var star = 5; star >= 1; star--)
        {
          'star': '$star★',
          'ratio': totalCount == 0
              ? 0.0
              : reviews.where((review) => review.rating == star).length /
                  totalCount,
        },
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF104C3D).withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Column(
                children: [
                  Text(
                    totalCount == 0 ? '—' : avgRating.toStringAsFixed(1),
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: List.generate(
                      5,
                      (index) => Icon(
                        index < avgRating.round()
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 16,
                        color: AppColors.starGold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$totalCount lượt đánh giá',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: starBars.map((bar) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              bar['star'] as String,
                              style: GoogleFonts.beVietnamPro(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: bar['ratio'] as double,
                                minHeight: 7,
                                backgroundColor: AppColors.surfaceContainer,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.secondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.surfaceContainer, height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSubCriteriaChip(
                  'Cảnh quan', average((r) => r.sceneryRating)),
              _buildSubCriteriaChip('Dịch vụ', average((r) => r.serviceRating)),
              _buildSubCriteriaChip('Ẩm thực', average((r) => r.foodRating)),
              _buildSubCriteriaChip('An toàn', average((r) => r.safetyRating)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubCriteriaChip(String label, String score) {
    return Column(
      children: [
        Text(
          score,
          style: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.secondary,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.beVietnamPro(
            fontSize: 11,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChipsRow(ReviewController reviewCtrl) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filterOptions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = _filterOptions[index];
          final isSelected = reviewCtrl.selectedFilter == option;
          return GestureDetector(
            onTap: () => reviewCtrl.loadReviewsForDestination(
              _targetDestId,
              filter: option,
            ),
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
                option,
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

  Widget _buildReviewCard(ReviewModel r) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF104C3D).withOpacity(0.04),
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
              Expanded(
                child: Row(
                  children: [
                    AppNetworkImage(
                      imageUrl: r.userAvatar ?? AppConstants.defaultAvatarUrl,
                      width: 40,
                      height: 40,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.userFullName ?? 'Lữ khách Việt Du Ký',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            r.reviewerLocation,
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
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  r.orderId != null && r.documentId == 'order_${r.orderId}'
                      ? 'Hành trình đã xác thực' : 'Đánh giá cộng đồng',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ...List.generate(
                r.rating,
                (_) => const Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: AppColors.starGold,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppFormatters.formatRelativeTime(r.createdAt),
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  color: AppColors.outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            r.comment,
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              height: 1.5,
              color: AppColors.onSurface,
            ),
          ),
          if (r.imageList.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 82,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: r.imageList.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  return AppNetworkImage(
                    imageUrl: r.imageList[idx],
                    width: 82,
                    height: 82,
                    borderRadius: BorderRadius.circular(14),
                  );
                },
              ),
            ),
          ],
          if (r.replyContent != null && r.replyContent!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Phản hồi từ Ban Quản Trị Việt Du Ký',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.replyContent!,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          _HelpfulReviewButton(
            key: ValueKey('${r.documentId}_${AuthController.instance.currentUser?.firebaseUid}'),
            review: r,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyReviewsCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.rate_review_outlined,
            size: 36,
            color: AppColors.outline,
          ),
          const SizedBox(height: 8),
          Text(
            'Chưa có đánh giá thuộc bộ lọc này.',
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyWriteReviewBar(BuildContext context) {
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
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.myTours,
                  arguments: 'history',
                ),
                icon: const Icon(Icons.edit_note_rounded, size: 20),
                label: Text(
                  'Đánh giá chuyến đi đã hoàn thành',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpfulReviewButton extends StatefulWidget {
  final ReviewModel review;
  const _HelpfulReviewButton({super.key, required this.review});
  @override
  State<_HelpfulReviewButton> createState() => _HelpfulReviewButtonState();
}

class _HelpfulReviewButtonState extends State<_HelpfulReviewButton> {
  Stream<bool>? _votes;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final uid = AuthController.instance.currentUser?.firebaseUid;
    final id = widget.review.documentId;
    if (uid != null && id != null) {
      _votes = ReviewController.instance.watchHelpful(id, uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _votes,
      builder: (context, snapshot) {
        final voted = snapshot.data ?? false;
        return OutlinedButton.icon(
          onPressed: _busy || _votes == null || snapshot.hasError || !snapshot.hasData
              ? null : () async {
                  setState(() => _busy = true);
                  try {
                    await ReviewController.instance.toggleHelpful(widget.review.documentId!);
                  } catch (error) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Không thể bình chọn: $error')));
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
          icon: Icon(voted ? Icons.thumb_up_rounded : Icons.thumb_up_outlined, size: 16),
          label: Text(snapshot.hasError ? 'Không tải được bình chọn'
              : 'Hữu ích (${widget.review.helpfulCount})'),
        );
      },
    );
  }
}
