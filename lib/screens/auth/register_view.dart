import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _adminKeyController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _agreeTerms = true;

  @override
  void initState() {
    super.initState();
    AuthController.instance.addListener(_onChanged);
    _passwordController.addListener(_onChanged);
  }

  @override
  void dispose() {
    AuthController.instance.removeListener(_onChanged);
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _adminKeyController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();
    if (!_agreeTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Vui lòng đồng ý với Điều khoản dịch vụ & Chính sách bảo mật Việt Du Ký.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    final authCtrl = AuthController.instance;
    final result = await authCtrl.register(
      fullName: _fullNameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
      confirmPassword: _confirmPasswordController.text,
      adminKey:
          authCtrl.isAdminRoleOnRegister ? _adminKeyController.text : null,
    );

    if (!mounted) return;

    if (!result.success) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Text(
            result.message,
            style: GoogleFonts.beVietnamPro(fontSize: 13),
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Text(
          result.message,
          style: GoogleFonts.beVietnamPro(fontSize: 13),
        ),
      ),
    );

    authCtrl.setLoginRoleMode(authCtrl.isAdminRoleOnRegister);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final authCtrl = AuthController.instance;
    final isAdminRole = authCtrl.isAdminRoleOnRegister;
    final strength =
        authCtrl.evaluatePasswordStrength(_passwordController.text);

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
                _buildIntroHeader(),
                const SizedBox(height: 16),
                _buildRoleSelectionCards(authCtrl, isAdminRole),
                const SizedBox(height: 18),
                _buildRegistrationFormCard(authCtrl, isAdminRole, strength),
                const SizedBox(height: 16),
                _buildBackToLoginRow(context),
              ],
            ),
          ),
          _buildFixedHeader(context),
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
                  'Đăng Ký Tài Khoản',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 18,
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
                    'Bước 1/1',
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

  Widget _buildIntroHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Khởi Tạo Hành Trình Mới',
          style: GoogleFonts.beVietnamPro(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.24,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Chọn vai trò tham gia hệ sinh thái Việt Du Ký và nhận ngay ưu đãi thành viên mới.',
          style: GoogleFonts.beVietnamPro(
            fontSize: 13,
            height: 1.45,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildRoleSelectionCards(
    AuthController authCtrl,
    bool isAdminRole,
  ) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => authCtrl.setRegisterRoleMode(false),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: !isAdminRole
                    ? AppColors.primary
                    : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF104C3D).withOpacity(0.06),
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
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: !isAdminRole
                              ? Colors.white.withOpacity(0.18)
                              : AppColors.secondaryContainer,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.explore_rounded,
                          size: 18,
                          color:
                              !isAdminRole ? Colors.white : AppColors.secondary,
                        ),
                      ),
                      Icon(
                        !isAdminRole
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: !isAdminRole
                            ? AppColors.secondaryFixed
                            : AppColors.outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Lữ Khách',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: !isAdminRole ? Colors.white : AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Đặt tour di sản & tích điểm Ký Sự',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      color: !isAdminRole
                          ? AppColors.primaryFixed
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: () => authCtrl.setRegisterRoleMode(true),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isAdminRole
                    ? AppColors.primaryContainer
                    : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF104C3D).withOpacity(0.06),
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
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isAdminRole
                              ? Colors.white.withOpacity(0.18)
                              : AppColors.tertiaryFixed,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.admin_panel_settings_rounded,
                          size: 18,
                          color: isAdminRole
                              ? AppColors.tertiaryFixed
                              : AppColors.tertiary,
                        ),
                      ),
                      Icon(
                        isAdminRole
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: isAdminRole
                            ? AppColors.tertiaryFixed
                            : AppColors.outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Quản Trị / Đối Tác',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isAdminRole ? Colors.white : AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Yêu cầu mã Admin Key cấp phép',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      color: isAdminRole
                          ? AppColors.tertiaryFixed
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRegistrationFormCard(
    AuthController authCtrl,
    bool isAdminRole,
    PasswordStrengthInfo strength,
  ) {
    Color strengthColor = AppColors.outlineVariant;
    if (strength.score == 1) strengthColor = AppColors.error;
    if (strength.score == 2) strengthColor = AppColors.tertiaryContainer;
    if (strength.score == 3) strengthColor = AppColors.secondary;
    if (strength.score >= 4) strengthColor = AppColors.emeraldPulse;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF104C3D).withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputLabel('Họ và tên đầy đủ *'),
          const SizedBox(height: 6),
          _buildTextField(
            controller: _fullNameController,
            icon: Icons.person_outline_rounded,
            hint: 'VD: Nguyễn Quốc Bảo',
          ),

          const SizedBox(height: 12),

          _buildInputLabel('Địa chỉ Email *'),
          const SizedBox(height: 6),
          _buildTextField(
            controller: _emailController,
            icon: Icons.mail_outline_rounded,
            hint: 'VD: quocbao.nguyen@vietduky.vn',
            keyboardType: TextInputType.emailAddress,
          ),

          const SizedBox(height: 12),

          _buildInputLabel('Số điện thoại liên hệ *'),
          const SizedBox(height: 6),
          _buildTextField(
            controller: _phoneController,
            icon: Icons.phone_outlined,
            hint: 'VD: 0909 123 456',
            keyboardType: TextInputType.phone,
          ),

          if (isAdminRole) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tertiaryFixed.withOpacity(0.35),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.vpn_key_rounded,
                        size: 16,
                        color: AppColors.tertiary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Mã số định danh quản trị (VIP Admin Key) *',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onTertiaryFixed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _adminKeyController,
                      textCapitalization: TextCapitalization.characters,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Nhập mã do HQ cấp (VD: VDK-ADM-2026)',
                        hintStyle: GoogleFonts.beVietnamPro(
                          fontSize: 12,
                          color: AppColors.outline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          _buildInputLabel('Mật khẩu (tối thiểu 8 ký tự) *'),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              style: GoogleFonts.beVietnamPro(fontSize: 14),
              decoration: InputDecoration(
                border: InputBorder.none,
                icon: const Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                hintText: 'Tạo mật khẩu an toàn',
                hintStyle: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  color: AppColors.outline,
                ),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: AppColors.outline,
                  ),
                ),
              ),
            ),
          ),

          // Password Strength 4-segment indicator
          const SizedBox(height: 8),
          Row(
            children: [
              ...List.generate(4, (idx) {
                final active = idx < strength.score;
                return Expanded(
                  child: Container(
                    height: 4,
                    margin: EdgeInsets.only(right: idx < 3 ? 6 : 0),
                    decoration: BoxDecoration(
                      color: active
                          ? strengthColor
                          : AppColors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              }),
              const SizedBox(width: 10),
              Text(
                strength.label,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: strengthColor,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _buildInputLabel('Xác nhận mật khẩu *'),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirm,
              style: GoogleFonts.beVietnamPro(fontSize: 14),
              decoration: InputDecoration(
                border: InputBorder.none,
                icon: const Icon(
                  Icons.verified_user_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                hintText: 'Nhập lại mật khẩu phía trên',
                hintStyle: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  color: AppColors.outline,
                ),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: AppColors.outline,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: _agreeTerms,
                  activeColor: AppColors.primary,
                  onChanged: (val) => setState(() => _agreeTerms = val ?? true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _agreeTerms = !_agreeTerms),
                  child: Text(
                    'Tôi đồng ý với Điều khoản dịch vụ, Chính sách bảo mật dữ liệu và Quy chuẩn bảo tồn di sản của Việt Du Ký.',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      height: 1.4,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                elevation: 4,
                shadowColor: AppColors.primary.withOpacity(0.25),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              onPressed: authCtrl.isLoading ? null : _handleRegister,
              child: authCtrl.isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isAdminRole
                              ? 'Xác Thực & Tạo Tài Khoản Quản Trị'
                              : 'Hoàn Tất Đăng Ký',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.check_circle_outline_rounded,
                            size: 19),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.beVietnamPro(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.onSurfaceVariant,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: GoogleFonts.beVietnamPro(
          fontSize: 14,
          color: AppColors.onSurface,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          icon: Icon(icon, size: 20, color: AppColors.primary),
          hintText: hint,
          hintStyle: GoogleFonts.beVietnamPro(
            fontSize: 13,
            color: AppColors.outline,
          ),
        ),
      ),
    );
  }

  Widget _buildBackToLoginRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Đã có tài khoản? ',
          style: GoogleFonts.beVietnamPro(
            fontSize: 13,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Text(
            'Quay lại đăng nhập',
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}
