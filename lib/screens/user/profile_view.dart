import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/notification_controller.dart';
import 'package:viet_du_ky/providers/profile_controller.dart';
import 'package:viet_du_ky/providers/wallet_controller.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/screens/user/security_settings_view.dart';
import 'package:viet_du_ky/screens/wallet/wallet_top_up_sheet.dart';
import 'package:viet_du_ky/services/loyalty_service.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/traveler_bottom_nav.dart';
import 'package:viet_du_ky/widgets/common/user_avatar.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  @override
  void initState() {
    super.initState();
    ProfileController.instance.addListener(_onChanged);
    AuthController.instance.addListener(_onChanged);
    NotificationController.instance.addListener(_onChanged);
    WalletController.instance.addListener(_onChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ProfileController.instance.loadProfileStats();
      NotificationController.instance.loadNotifications();
      WalletController.instance.watchWalletData();
    });
  }

  @override
  void dispose() {
    ProfileController.instance.removeListener(_onChanged);
    AuthController.instance.removeListener(_onChanged);
    NotificationController.instance.removeListener(_onChanged);
    WalletController.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _showEditProfileModal(UserModel user) {
    final nameCtrl = TextEditingController(text: user.fullName);
    final titleCtrl = TextEditingController(text: user.title);
    final phoneCtrl = TextEditingController(text: user.phone ?? '0988 123 410');
    final emailCtrl = TextEditingController(text: user.email);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Chỉnh sửa hồ sơ cá nhân',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Họ và tên',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Danh hiệu / Giới thiệu ngắn',
                prefixIcon: Icon(Icons.auto_awesome_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Số điện thoại',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email liên hệ',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final emailVerificationPending =
                      await ProfileController.instance.updateProfileInfo(
                    fullName: nameCtrl.text,
                    title: titleCtrl.text,
                    phone: phoneCtrl.text,
                    email: emailCtrl.text,
                  );
                  if (!mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppColors.secondary,
                      content: Text(
                        emailVerificationPending
                            ? 'Đã lưu hồ sơ. Hãy xác nhận liên kết gửi tới email mới để đổi email tài khoản.'
                            : 'Đã cập nhật thông tin liên hệ.',
                        style: GoogleFonts.beVietnamPro(fontSize: 12),
                      ),
                    ),
                  );
                },
                child: Text(
                  'Lưu Thay Đổi',
                  style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openTopUpSheet() async {
    await WalletTopUpSheet.show(context);
  }

  Future<void> _handleLogout() async {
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
    final profileCtrl = ProfileController.instance;
    final notifCtrl = NotificationController.instance;
    final user = AuthController.instance.currentUser ??
        const UserModel(
          userId: 2,
          email: 'phuong.traveler@vietduky.vn',
          passwordHash: '',
          fullName: 'Lê Nguyễn Hà Phương',
          phone: '0988 123 410',
          createdAt: '',
          updatedAt: '',
          userCode: '#VDK-202',
          title: 'Travel Blogger & Nhiếp ảnh gia',
          memberTier: 'VÀNG',
          rewardPoints: 1250,
          walletBalance: 1500000,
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
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildUserHeaderCard(user),
                const SizedBox(height: 16),
                _buildJourneyStatsBento(profileCtrl),
                const SizedBox(height: 16),
                _buildMembershipAndWalletCard(user),
                const SizedBox(height: 20),
                _buildMenuActionGroup(
                  context,
                  user,
                  notifCtrl.unreadCount,
                ),
                const SizedBox(height: 18),
                _buildLogoutButton(),
              ],
            ),
          ),
          _buildFixedHeader(context, user),
        ],
      ),
      bottomNavigationBar: const TravelerBottomNav(currentIndex: 3),
    );
  }

  Widget _buildFixedHeader(BuildContext context, UserModel user) {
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hồ Sơ Lữ Khách',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => _showEditProfileModal(user),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Chỉnh sửa',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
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
    );
  }

  Widget _buildUserHeaderCard(UserModel user) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF104C3D).withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.secondary, width: 2),
                ),
                child: UserAvatar(
                  imageUrl: user.avatarPath,
                  size: 68,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    size: 14,
                    color: AppColors.tertiaryFixed,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tertiaryFixed,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'HỘI VIÊN ${LoyaltyService.resolveTier(user.memberTier, user.rewardPoints)}',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onTertiaryFixed,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      user.userCode,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${user.email} • ${user.phone ?? '0988 123 410'}',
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
    );
  }

  Widget _buildJourneyStatsBento(ProfileController profileCtrl) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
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
      child: Row(
        children: [
          _buildStatColumn(
            value: '${profileCtrl.provincesCount}/63',
            label: 'Tỉnh thành',
            icon: Icons.map_outlined,
          ),
          _buildVerticalDivider(),
          _buildStatColumn(
            value: '${profileCtrl.tripsCount}',
            label: 'Hành trình',
            icon: Icons.luggage_outlined,
          ),
          _buildVerticalDivider(),
          _buildStatColumn(
            value: '${profileCtrl.reviewsCount}',
            label: 'Ký sự viết',
            icon: Icons.rate_review_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: AppColors.secondary),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.beVietnamPro(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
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
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      width: 1,
      height: 36,
      color: AppColors.surfaceContainer,
    );
  }

  Widget _buildMembershipAndWalletCard(UserModel user) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primaryContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                size: 20,
                color: AppColors.tertiaryFixed,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Ký Sự Ngọc Bích • Hạng ${LoyaltyService.resolveTier(user.memberTier, user.rewardPoints)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.tertiaryFixed,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${AppFormatters.formatNumber(user.rewardPoints)} điểm',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.beVietnamPro(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: LoyaltyService.tierProgress(user.rewardPoints),
              minHeight: 6,
              backgroundColor: Colors.white.withOpacity(0.18),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.secondaryFixed,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            LoyaltyService.pointsToNextTier(user.rewardPoints) == null
                ? 'Bạn đang ở hạng cao nhất - Bạch Kim. Cảm ơn bạn đã đồng hành cùng Việt Du Ký!'
                : 'Tích thêm ${LoyaltyService.pointsToNextTier(user.rewardPoints)} điểm để thăng hạng tiếp theo. '
                    '${LoyaltyService.redeemPoints} điểm = -${AppFormatters.formatCurrency(LoyaltyService.redeemDiscountAmount)} khi đặt tour.',
            style: GoogleFonts.beVietnamPro(
              fontSize: 11,
              color: AppColors.primaryFixed,
            ),
          ),
          const Divider(color: Colors.white24, height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SỐ DƯ VÍ DU KÝ PAY',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.primaryFixed,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.formatCurrency(user.walletBalance),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.walletHistory,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Lịch sử giao dịch',
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.secondaryFixed,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: AppColors.secondaryFixed,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 38,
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
                  onPressed: _openTopUpSheet,
                  icon: const Icon(Icons.add_card_rounded, size: 16),
                  label: Text(
                    'Nạp ví nhanh',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuActionGroup(
    BuildContext context,
    UserModel user,
    int unreadNotifications,
  ) {
    return Container(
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
        children: [
          _buildMenuTile(
            icon: Icons.luggage_rounded,
            title: 'Quản lý Tour & Vé E-Ticket',
            subtitle: 'Xem lịch khởi hành, mã QR và lịch sử chuyến đi',
            onTap: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.myTours),
          ),
          _buildDivider(),
          _buildMenuTile(
            icon: Icons.favorite_rounded,
            title: 'Điểm đến Di sản đã lưu',
            subtitle: 'Danh sách địa danh yêu thích của bạn',
            onTap: () => Navigator.pushReplacementNamed(
              context,
              AppRoutes.myTours,
              arguments: 'saved',
            ),
          ),
          _buildDivider(),
          _buildMenuTile(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Lịch sử giao dịch Ví Du Ký Pay',
            subtitle: 'Theo dõi giao dịch nạp QR, thẻ và thanh toán',
            onTap: () => Navigator.pushNamed(context, AppRoutes.walletHistory),
          ),
          _buildDivider(),
          _buildMenuTile(
            icon: Icons.notifications_active_outlined,
            title: 'Trung tâm Thông báo & Ưu đãi',
            subtitle: 'Nhắc lịch khởi hành và mã voucher độc quyền',
            badgeCount: unreadNotifications,
            onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
          ),
          _buildDivider(),
          _buildMenuTile(
            icon: Icons.rate_review_outlined,
            title: 'Viết Ký Sự & Đánh giá hành trình',
            subtitle: 'Đánh giá chuyến đã hoàn thành, theo dõi kiểm duyệt',
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.myTours,
              arguments: 'history',
            ),
          ),
          _buildDivider(),
          _buildMenuTile(
            icon: Icons.shield_outlined,
            title: 'Bảo mật & Thông tin định danh',
            subtitle: 'Thông tin liên hệ, mật khẩu và xác minh hai lớp',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const SecuritySettingsView(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    int badgeCount = 0,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.secondaryContainer.withOpacity(0.55),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 20, color: AppColors.primary),
      ),
      title: Text(
        title,
        style: GoogleFonts.beVietnamPro(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.beVietnamPro(
          fontSize: 11,
          color: AppColors.onSurfaceVariant,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badgeCount > 0)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$badgeCount',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.outline,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, color: AppColors.surfaceContainer),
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
        onPressed: _handleLogout,
        icon: const Icon(Icons.logout_rounded, size: 19),
        label: Text(
          'Đăng Xuất Tài Khoản',
          style: GoogleFonts.beVietnamPro(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
