import 'dart:ui';
import 'dart:convert';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:viet_du_ky/providers/destination_controller.dart';
import 'package:viet_du_ky/providers/review_controller.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/services/review_moderation_service.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';

class WriteReviewView extends StatefulWidget {
  final OrderModel order;
  final ReviewModel? existingReview;

  const WriteReviewView({
    super.key,
    required this.order,
    this.existingReview,
  });

  static bool isOrderOwnedByUser(UserModel? user, OrderModel order) {
    if (user == null) return false;
    final currentUid = user.firebaseUid?.trim();
    final orderUid = order.firebaseUid?.trim();
    if (currentUid != null &&
        currentUid.isNotEmpty &&
        orderUid != null &&
        orderUid.isNotEmpty) {
      return currentUid == orderUid;
    }
    return user.userId != null && user.userId == order.userId;
  }

  @override
  State<WriteReviewView> createState() => _WriteReviewViewState();
}

class _WriteReviewViewState extends State<WriteReviewView> {
  final TextEditingController _commentController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  int _overallRating = 5;
  double _sceneryRating = 5.0;
  double _serviceRating = 5.0;
  double _foodRating = 5.0;
  double _safetyRating = 5.0;
  String _selectedTripType = 'Cặp đôi';
  final List<String> _attachedImages = [];
  bool _isSubmitting = false;
  bool _isPicking = false;
  bool get _isEditing => widget.existingReview != null;

  static const List<String> _tripTypes = [
    'Cặp đôi',
    'Gia đình',
    'Đi một mình',
  ];

  static const List<String> _quickTags = [
    'Cảnh sắc tuyệt đẹp',
    'Hướng dẫn viên tận tâm',
    'Ẩm thực đặc sắc',
    'Lịch trình hợp lý',
    'Du thuyền sạch sẽ',
  ];

  int get _targetDestId => widget.order.destinationId;
  int get _orderId => widget.order.orderId!;
  bool get _isOwnedByCurrentUser => WriteReviewView.isOrderOwnedByUser(
        AuthController.instance.currentUser,
        widget.order,
      );
  bool get _canWriteReview =>
      _isOwnedByCurrentUser &&
      widget.order.orderId != null &&
      widget.order.status.toUpperCase() == 'COMPLETED';

  @override
  void initState() {
    super.initState();
    final old = widget.existingReview;
    if (old != null) {
      _commentController.text = old.comment;
      _overallRating = old.rating.clamp(1, 5).toInt();
      _sceneryRating = old.sceneryRating.clamp(1.0, 5.0).toDouble();
      _serviceRating = old.serviceRating.clamp(1.0, 5.0).toDouble();
      _foodRating = old.foodRating.clamp(1.0, 5.0).toDouble();
      _safetyRating = old.safetyRating.clamp(1.0, 5.0).toDouble();
      if (_tripTypes.contains(old.tripType)) _selectedTripType = old.tripType;
      _attachedImages.addAll(old.imageList.where((s) =>
          (s.startsWith('vdkimg:') && s.length <= 120007) ||
          (s.startsWith('https://') && s.length <= 2048)).take(2));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await DestinationController.instance
            .openDestinationDetail(_targetDestId);
      } catch (error) {
        debugPrint('Không tải được điểm đến: $error');
      }
      if (!mounted) return;
      if (_canWriteReview) {
        try {
          final draft =
              await ReviewController.instance.loadSavedDraft(_orderId);
          if (draft.isNotEmpty && mounted && (_commentController.text.isEmpty ||
              _commentController.text == widget.existingReview?.comment)) {
            _commentController.text = draft;
          }
        } catch (error) {
          debugPrint('Không đọc được nháp: $error');
        }
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickGalleryImage() async {
    if (_isPicking || _attachedImages.length >= 2) return;
    setState(() => _isPicking = true);
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 55,
        maxWidth: 640,
        maxHeight: 640,
      );
      if (file != null && mounted) {
        if (await file.length() > 90000) {
          throw StateError('Ảnh vượt 90 KB sau khi thu nhỏ. Hãy chọn ảnh nhỏ hơn.');
        }
        final bytes = await file.readAsBytes();
        if (bytes.length > 90000) throw StateError('Ảnh vượt 90 KB.');
        if (mounted && _attachedImages.length < 2) {
          setState(() => _attachedImages.add('vdkimg:${base64Encode(bytes)}'));
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể chọn ảnh: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<void> _handleSaveDraft() async {
    if (!_canWriteReview) {
      return;
    }
    await ReviewController.instance
        .saveDraft(_orderId, _commentController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        content: Text(
          'Đã lưu nháp bài đánh giá vào bộ nhớ thiết bị!',
          style: GoogleFonts.beVietnamPro(fontSize: 12),
        ),
      ),
    );
  }

  Future<void> _handleSubmitReview() async {
    if (_isSubmitting || _isPicking) return;
    final trimmedComment = _commentController.text.trim();
    if (trimmedComment.length < 10 || trimmedComment.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Vui lòng nhập cảm nhận từ 10 đến 1000 ký tự.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      if (!_isOwnedByCurrentUser) {
        throw StateError('Chuyến đi không thuộc tài khoản của bạn.');
      }
      if (widget.order.orderId == null ||
          widget.order.status.toUpperCase() != 'COMPLETED') {
        throw StateError('Chỉ có thể đánh giá các chuyến đi đã hoàn thành.');
      }
      final destinationName =
          DestinationController.instance.selectedDestination?.name ??
              widget.order.destinationName;
      final moderation = await ReviewController.instance.submitReview(
        destinationId: _targetDestId,
        orderId: _orderId,
        overallRating: _overallRating,
        sceneryRating: _sceneryRating,
        serviceRating: _serviceRating,
        foodRating: _foodRating,
        safetyRating: _safetyRating,
        comment: _commentController.text,
        imagePaths: _attachedImages,
        tripType: _selectedTripType,
        existing: widget.existingReview,
        destinationName: destinationName,
      );

      if (!mounted) return;
      final successMsg = _isEditing
          ? (moderation.status == 'APPROVED'
              ? 'Đánh giá chỉnh sửa đã qua kiểm duyệt AI và đang chờ duyệt lại!'
              : 'Đã gửi kiểm duyệt lại! Quản trị viên sẽ xem xét sớm.')
          : (moderation.status == 'APPROVED'
              ? 'Đánh giá đã qua kiểm duyệt AI và đang chờ quản trị viên phê duyệt!'
              : 'Đã gửi đánh giá! Hệ thống đã chuyển quản trị viên kiểm tra thêm.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.secondary,
          content: Text(
            successMsg,
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      Navigator.pop(context, true);
    } on ReviewModerationException catch (e) {
      if (!mounted) return;
      await _showModerationRejectedDialog(e.result);
    } catch (error) {
      if (!mounted) return;
      final cleanError = error.toString().replaceFirst('Bad state: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: AppColors.error,
        content: Text('Không thể gửi đánh giá: $cleanError'),
      ));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _showModerationRejectedDialog(ModerationResult result) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(
              Icons.gpp_bad_outlined,
              color: AppColors.error,
              size: 24,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Đánh giá chưa đạt tiêu chuẩn',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.error,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              result.reason,
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                height: 1.45,
                color: AppColors.onSurface,
              ),
            ),
            if (result.violationLabels.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final label in result.violationLabels)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.errorContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        label,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onErrorContainer,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Chỉnh sửa đánh giá',
              style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = DestinationController.instance.selectedDestination;
    final dest = selected?.destinationId == _targetDestId
        ? selected!
        : DestinationModel(
            destinationId: _targetDestId,
            provinceId: 1,
            categoryId: 1,
            name: widget.order.destinationName ??
                'Chuyến đi ${widget.order.orderCode}',
            summary: widget.order.orderCode,
            description: '',
            address: '',
            createdAt: '',
            updatedAt: '',
            coverImagePath: widget.order.destinationImage,
          );

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 12,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 104,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildRewardBanner(),
                if (_isEditing) ...[
                  const SizedBox(height: 12),
                  Text('Lý do bị ẩn: ${widget.existingReview?.moderationNote ?? 'Chưa có lý do'}',
                      style: const TextStyle(color: AppColors.error)),
                ],
                const SizedBox(height: 14),
                _buildDestinationInfoCard(dest),
                const SizedBox(height: 8),
                Text(
                  'Mã chuyến đi: ${widget.order.orderCode} · ${widget.order.bookingDate}',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _buildStarRatingCard(),
                const SizedBox(height: 16),
                _buildSubCriteriaSlidersCard(),
                const SizedBox(height: 16),
                _buildTripTypeAndCommentCard(),
                const SizedBox(height: 16),
                _buildMediaUploadCard(),
              ],
            ),
          ),
          _buildFixedHeader(context),
          _buildStickySubmitBar(context),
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
                      _isEditing ? 'Chỉnh sửa đánh giá' : 'Viết Ký Sự & Đánh Giá',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: _handleSaveDraft,
                  child: Text(
                    'Lưu nháp',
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

  Widget _buildRewardBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.tertiaryFixed.withOpacity(0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.workspace_premium_rounded,
            size: 20,
            color: AppColors.tertiary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Đánh giá sẽ được công khai sau khi quản trị viên duyệt.',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onTertiaryFixed,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDestinationInfoCard(DestinationModel dest) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          AppNetworkImage(
            imageUrl: dest.coverImagePath ?? AppConstants.haLongCardUrl,
            width: 64,
            height: 64,
            borderRadius: BorderRadius.circular(14),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dest.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dest.summary,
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
        ],
      ),
    );
  }

  Widget _buildStarRatingCard() {
    final labels = [
      'Rất tệ',
      'Chưa hài lòng',
      'Bình thường',
      'Hài lòng',
      'Tuyệt vời!'
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Text(
            'Trải nghiệm tổng thể của bạn thế nào?',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (idx) {
              final starValue = idx + 1;
              final active = starValue <= _overallRating;
              return IconButton(
                onPressed: () => setState(() => _overallRating = starValue),
                icon: Icon(
                  active ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 36,
                  color: active ? AppColors.starGold : AppColors.outlineVariant,
                ),
              );
            }),
          ),
          Text(
            labels[(_overallRating - 1).clamp(0, 4)],
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubCriteriaSlidersCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Đánh giá chi tiết 4 tiêu chí',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          _buildCriteriaSlider(
            'Cảnh quan & Di sản',
            _sceneryRating,
            (val) => setState(() => _sceneryRating = val),
          ),
          _buildCriteriaSlider(
            'Chất lượng phục vụ',
            _serviceRating,
            (val) => setState(() => _serviceRating = val),
          ),
          _buildCriteriaSlider(
            'Ẩm thực địa phương',
            _foodRating,
            (val) => setState(() => _foodRating = val),
          ),
          _buildCriteriaSlider(
            'Mức độ an toàn',
            _safetyRating,
            (val) => setState(() => _safetyRating = val),
          ),
        ],
      ),
    );
  }

  Widget _buildCriteriaSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            Text(
              '${value.toStringAsFixed(1)} / 5.0',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        Slider(
          year2023: false,
          value: value,
          min: 1.0,
          max: 5.0,
          divisions: 8,
          activeColor: AppColors.secondary,
          inactiveColor: AppColors.surfaceContainerHigh,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildTripTypeAndCommentCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bạn đồng hành cùng ai?',
            style: GoogleFonts.beVietnamPro(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _tripTypes.map((type) {
              final isSelected = _selectedTripType == type;
              return ChoiceChip(
                label: Text(
                  type,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.onPrimary
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                selected: isSelected,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surfaceContainerLow,
                onSelected: (_) => setState(() => _selectedTripType = type),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(
            'Cảm nhận chi tiết về chuyến đi *',
            style: GoogleFonts.beVietnamPro(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _quickTags.map((tag) {
              return GestureDetector(
                onTap: () {
                  final current = _commentController.text;
                  _commentController.text =
                      current.isEmpty ? '$tag. ' : '$current $tag.';
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '+ $tag',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSecondaryContainer,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              maxLength: 1000,
              controller: _commentController,
              maxLines: 5,
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                height: 1.5,
                color: AppColors.onSurface,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText:
                    'Chia sẻ điều bạn ấn tượng nhất về cảnh đẹp, lịch trình, hướng dẫn viên...',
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

  Widget _buildMediaUploadCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hình ảnh kỷ niệm hành trình (${_attachedImages.length}/2)',
            style: GoogleFonts.beVietnamPro(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text('Tối đa 2 ảnh thu nhỏ, 90 KB/ảnh sau khi nén.',
              style: TextStyle(fontSize: 11)),
          const SizedBox(height: 10),
          SizedBox(
            height: 82,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                if (_attachedImages.length < 2 && !_isPicking)
                  GestureDetector(
                    onTap: _pickGalleryImage,
                    child: Container(
                      width: 82,
                      height: 82,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.35),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_a_photo_outlined,
                            size: 24,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Thêm ảnh',
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ...List.generate(_attachedImages.length, (idx) {
                  return Stack(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(right: 10),
                        child: AppNetworkImage(
                          imageUrl: _attachedImages[idx],
                          width: 82,
                          height: 82,
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 14,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _attachedImages.removeAt(idx)),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickySubmitBar(BuildContext context) {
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
                onPressed: _isSubmitting ? null : _handleSubmitReview,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  _isSubmitting
                      ? 'Đang kiểm duyệt AI & gửi...'
                      : (_isEditing
                          ? 'Gửi kiểm duyệt lại'
                          : 'Gửi đánh giá chờ duyệt'),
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
