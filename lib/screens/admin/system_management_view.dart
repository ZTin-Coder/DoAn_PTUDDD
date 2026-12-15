import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/utils/review_moderation.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/services/review_moderation_service.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/admin_bottom_nav.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';

class SystemManagementView extends StatefulWidget {
  const SystemManagementView({super.key});

  @override
  State<SystemManagementView> createState() => _SystemManagementViewState();
}

class _SystemManagementViewState extends State<SystemManagementView> {
  final Set<String> _moderatingIds = {};
  final Set<String> _scanningIds = {};
  String _reviewFilter = 'ALL';

  Future<void> _scanReviewWithAi(
    AdminController adminCtrl,
    ReviewModel review,
  ) async {
    final id = review.documentId;
    if (id == null ||
        _scanningIds.contains(id) ||
        _moderatingIds.contains(id)) {
      return;
    }
    setState(() => _scanningIds.add(id));
    final ModerationResult result;
    try {
      result = await ReviewModerationService.instance.checkReview(review.comment);
    } finally {
      if (mounted) setState(() => _scanningIds.remove(id));
    }
    if (!mounted) return;

    final statusLabel = switch (result.status) {
      'APPROVED' => 'Hợp lệ',
      'REJECTED' => 'Vi phạm tiêu chuẩn',
      _ => 'Cần xem xét thêm',
    };
    final statusColor = switch (result.status) {
      'APPROVED' => AppColors.secondary,
      'REJECTED' => AppColors.error,
      _ => AppColors.tertiary,
    };

    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: statusColor, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Kết quả quét AI: $statusLabel',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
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
              'Độ tin cậy: ${(result.confidence * 100).round()}%',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              result.reason,
              style: GoogleFonts.beVietnamPro(
                fontSize: 13,
                color: AppColors.onSurface,
              ),
            ),
            if (result.violationLabels.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final label in result.violationLabels)
                    Chip(
                      label: Text(
                        label,
                        style: GoogleFonts.beVietnamPro(fontSize: 11),
                      ),
                      backgroundColor: AppColors.errorContainer,
                    ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đóng'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'VISIBLE'),
            child: const Text('Duyệt ngay'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, 'HIDDEN'),
            child: const Text('Ẩn với lý do AI'),
          ),
        ],
      ),
    );

    if (!mounted || action == null) return;
    setState(() => _moderatingIds.add(id));
    try {
      final rawReason = result.reason.trim();
      final aiReason = rawReason.isEmpty
          ? 'Đánh giá không phù hợp với tiêu chuẩn cộng đồng.'
          : (rawReason.length > 500
              ? rawReason.substring(0, 500)
              : rawReason);
      await adminCtrl.moderateReview(
        review,
        action,
        reason: action == 'HIDDEN' ? aiReason : null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(action == 'HIDDEN'
            ? 'Đã ẩn đánh giá theo lý do AI.'
            : 'Đã duyệt đánh giá và thông báo cho khách.'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kiểm duyệt thất bại: $error')),
      );
    } finally {
      if (mounted) setState(() => _moderatingIds.remove(id));
    }
  }

  Future<void> _changeReviewStatus(
    AdminController adminCtrl,
    ReviewModel review,
    String status,
  ) async {
    final id = review.documentId;
    if (id == null || _moderatingIds.contains(id)) return;
    setState(() => _moderatingIds.add(id));
    try {
      String? reason;
      if (status == 'HIDDEN') {
        reason = await showDialog<String>(
          context: context,
          builder: (context) => const _HideReviewDialog(),
        );
        if (reason == null || !mounted) return;
      }
      await adminCtrl.moderateReview(review, status, reason: reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(status == 'HIDDEN'
            ? 'Đã ẩn đánh giá và gửi lý do cho khách.'
            : 'Đã duyệt đánh giá và thông báo cho khách.'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kiểm duyệt thất bại: $error')),
      );
    } finally {
      if (mounted) setState(() => _moderatingIds.remove(id));
    }
  }

  @override
  void initState() {
    super.initState();
    AdminController.instance.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AdminController.instance.loadAdminData();
    });
  }

  @override
  void dispose() {
    AdminController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _confirmPromoteToAdmin(
    AdminController adminCtrl,
    UserModel user,
  ) async {
    final uid = user.firebaseUid;
    if (uid == null ||
        user.role.toUpperCase() != 'TRAVELER' ||
        user.status.toUpperCase() != 'ACTIVE') {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cấp quyền ADMIN?'),
        content: Text(
          'Tài khoản ${user.fullName} (${user.email}) sẽ có quyền quản trị.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await adminCtrl.updateUserRoleStatus(
        uid: uid,
        role: 'ADMIN',
        status: 'ACTIVE',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã cấp quyền ADMIN cho ${user.fullName}.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể cấp quyền ADMIN: $error')),
      );
    }
  }

  Future<void> _handleBackupDatabase(AdminController adminCtrl) async {
    final path = await adminCtrl.triggerLocalBackup();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        content: Text(
          'Sao lưu Firebase thành công tại: ${path.split('/').last}',
          style: GoogleFonts.beVietnamPro(fontSize: 12),
        ),
      ),
    );
  }

  Future<void> _handleAdminLogout() async {
    await AuthController.instance.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminCtrl = AdminController.instance;
    final users = adminCtrl.users;
    final reviews = adminCtrl.moderationReviews;
    final logs = adminCtrl.activityLogs;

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
                _buildSecurityAndBackupCard(adminCtrl),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.voucherManagement,
                  ),
                  icon: const Icon(Icons.local_offer_outlined),
                  label: const Text('Quản lý voucher'),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.metadataManagement,
                  ),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Quản lý tỉnh thành & danh mục'),
                ),
                const SizedBox(height: 18),
                _buildUserManagementSection(adminCtrl, users),
                const SizedBox(height: 18),
                _buildReviewModerationSection(adminCtrl, reviews),
                const SizedBox(height: 18),
                _buildActivityLogsSection(logs),
                const SizedBox(height: 18),
                _buildLogoutButton(),
              ],
            ),
          ),
          _buildFixedHeader(context),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AdminBottomNav(currentIndex: 3),
          ),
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
                Text(
                  'Hệ Thống & Phân Quyền',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 19,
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
                    color: AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'ISO-27001',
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

  Widget _buildSecurityAndBackupCard(AdminController adminCtrl) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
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
          Text(
            'Bảo mật & Sao lưu Dữ liệu Firebase',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Xác thực 2 lớp bắt buộc (2FA)',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Áp dụng cho toàn bộ tài khoản Quản trị viên',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: adminCtrl.twoFactorMandatory,
                activeThumbColor: AppColors.primary,
                onChanged: (val) => adminCtrl.toggleTwoFactorMandatory(val),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.surfaceContainer),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bản sao lưu gần nhất',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        color: AppColors.outline,
                      ),
                    ),
                    Text(
                      adminCtrl.lastBackupInfo,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () => _handleBackupDatabase(adminCtrl),
                icon: const Icon(Icons.backup_outlined, size: 16),
                label: Text(
                  'Sao lưu ngay',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserManagementSection(
    AdminController adminCtrl,
    List<UserModel> users,
  ) {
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
            'Quản lý tài khoản (${users.length})',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          ...users.map((user) {
            final canPromote = user.role.toUpperCase() == 'TRAVELER' &&
                user.status.toUpperCase() == 'ACTIVE' &&
                user.firebaseUid != null;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  AppNetworkImage(
                    imageUrl: user.avatarPath ?? AppConstants.adminAvatarUrl,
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
                          '${user.fullName} (${user.userCode})',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        Text(
                          '${user.email} • ${user.role} • ${user.status}',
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
                  if (canPromote)
                    TextButton(
                      onPressed: () => _confirmPromoteToAdmin(adminCtrl, user),
                      child: const Text('Cấp ADMIN'),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildReviewModerationSection(
    AdminController adminCtrl,
    List<ReviewModel> reviews,
  ) {
    final pending = reviews.where((r) => r.status == 'PENDING').length;
    final risks = {for (final r in reviews) r.documentId: ReviewModeration.inspect(r.comment)};
    final filtered = reviews
        .where((r) => _reviewFilter == 'ALL' || r.status == _reviewFilter)
        .toList()
      ..sort((a, b) {
        final priorityA = a.status == 'PENDING' ? 0 : 1;
        final priorityB = b.status == 'PENDING' ? 0 : 1;
        final priority = priorityA.compareTo(priorityB);
        if (priority != 0) return priority;
        if (a.status == 'PENDING' && b.status == 'PENDING') {
          final risk = (risks[b.documentId]?.score ?? 0)
              .compareTo(risks[a.documentId]?.score ?? 0);
          if (risk != 0) return risk;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
    const filters = {
      'ALL': 'Tất cả',
      'PENDING': 'Chờ duyệt',
      'VISIBLE': 'Đã duyệt',
      'HIDDEN': 'Đã ẩn',
    };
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
            'Kiểm duyệt Đánh giá Cộng đồng ($pending chờ duyệt)',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Tải lại đánh giá'),
              onPressed: () async {
                try {
                  await adminCtrl.refreshModerationReviews();
                } catch (error) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Không tải được đánh giá: $error')),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: [
              for (final entry in filters.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: _reviewFilter == entry.key,
                  onSelected: (_) => setState(() => _reviewFilter = entry.key),
                ),
            ],
          ),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Không có đánh giá trong mục này.'),
            ),
          ...filtered.map((r) {
            final isPending = r.status == 'PENDING';
            final isHidden = r.status == 'HIDDEN';
            final busy = _moderatingIds.contains(r.documentId);
            final scanning = _scanningIds.contains(r.documentId);
            final risk = risks[r.documentId]!;
            return Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${r.userFullName ?? 'Lữ khách'} • ${r.rating}★',
                    style: GoogleFonts.beVietnamPro(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    '${r.destinationName ?? 'Điểm đến #${r.destinationId}'}'
                    ' • ${r.orderId == null ? 'Đánh giá mẫu' : 'Đơn #${r.orderId}'}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isPending
                        ? 'Chờ duyệt'
                        : isHidden
                            ? 'Đã ẩn'
                            : 'Đã duyệt',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isHidden ? AppColors.error : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (r.revision > 0) Text('Đã gửi lại ${r.revision} lần'),
                  if (isPending) ...[
                    const SizedBox(height: 6),
                    Text('Gợi ý kiểm tra: ${risk.label} (${risk.score} điểm)',
                        style: TextStyle(fontWeight: FontWeight.w600,
                            color: risk.score >= 4 ? AppColors.error : AppColors.primary)),
                    Text(risk.reasons.isEmpty ? 'Chưa phát hiện dấu hiệu bất thường.'
                        : risk.reasons.join(' • ')),
                    const Text('Chỉ là gợi ý; admin tự quyết định.',
                        style: TextStyle(fontSize: 11)),
                  ],
                  // Hiển thị toàn bộ nội dung để admin có thể kiểm duyệt.
                  Text(r.comment),
                  if (r.imageList.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 80,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: r.imageList.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, index) => InkWell(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (context) => Dialog(
                              child: AppNetworkImage(
                                imageUrl: r.imageList[index],
                                fit: BoxFit.contain,
                                height: 320,
                              ),
                            ),
                          ),
                          child: AppNetworkImage(
                            imageUrl: r.imageList[index],
                            width: 80,
                            height: 80,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (isHidden) ...[
                    const SizedBox(height: 8),
                    Text(
                        'Lý do đã gửi: ${r.moderationNote ?? 'Chưa có lý do'}'),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (isPending || isHidden)
                        FilledButton(
                          onPressed: busy || r.documentId == null
                              ? null
                              : () =>
                                  _changeReviewStatus(adminCtrl, r, 'VISIBLE'),
                          child: Text(isHidden ? 'Hiện lại' : 'Duyệt'),
                        ),
                      if (!isHidden)
                        OutlinedButton.icon(
                          onPressed: busy || r.documentId == null
                              ? null
                              : () =>
                                  _changeReviewStatus(adminCtrl, r, 'HIDDEN'),
                          icon: const Icon(Icons.visibility_off_outlined),
                          label: const Text('Ẩn và gửi lý do'),
                        ),
                      if (isPending)
                        OutlinedButton.icon(
                          onPressed: busy || scanning || r.documentId == null
                              ? null
                              : () => _scanReviewWithAi(adminCtrl, r),
                          icon: scanning
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome_outlined),
                          label: Text(scanning ? 'Đang quét...' : 'Quét AI'),
                        ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildActivityLogsSection(List<Map<String, dynamic>> logs) {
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
            'Nhật ký Kiểm toán Hệ thống (Audit Logs)',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          ...logs.take(5).map((log) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.history_toggle_off_rounded,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (log['Action'] ?? '').toString(),
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        if (log['Detail'] != null)
                          Text(
                            log['Detail'].toString(),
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
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      height: 50,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: BorderSide(color: AppColors.error.withOpacity(0.45)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        onPressed: _handleAdminLogout,
        icon: const Icon(Icons.logout_rounded, size: 19),
        label: Text(
          'Đăng Xuất Cổng Quản Trị',
          style: GoogleFonts.beVietnamPro(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// Lý do là thông báo riêng, không phải phản hồi công khai của admin.
class _HideReviewDialog extends StatefulWidget {
  const _HideReviewDialog();

  @override
  State<_HideReviewDialog> createState() => _HideReviewDialogState();
}

class _HideReviewDialogState extends State<_HideReviewDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Gửi lý do hủy / ẩn đánh giá'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Đánh giá sẽ không xuất hiện công khai. '
                'Khách nhận được lý do trong mục Thông báo.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final preset in const [
                    'Spam hoặc quảng cáo',
                    'Ngôn từ không phù hợp',
                    'Nội dung không liên quan chuyến đi',
                  ])
                    ActionChip(
                      label: Text(preset),
                      onPressed: () => _reason.text = preset,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reason,
                maxLength: 500,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Lý do (bắt buộc)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final reason = value?.trim() ?? '';
                  if (reason.isEmpty) return 'Vui lòng nhập lý do.';
                  if (reason.length > 500) return 'Tối đa 500 ký tự.';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Quay lại'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.pop(context, _reason.text.trim());
            }
          },
          child: const Text('Xác nhận và gửi lý do'),
        ),
      ],
    );
  }
}
