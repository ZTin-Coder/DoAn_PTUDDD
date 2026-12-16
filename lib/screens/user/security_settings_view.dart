import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/services/auth_service.dart';
import 'package:viet_du_ky/utils/app_colors.dart';

class SecuritySettingsView extends StatefulWidget {
  const SecuritySettingsView({super.key, this.section});

  final String? section;

  @override
  State<SecuritySettingsView> createState() => _SecuritySettingsViewState();
}

class _SecuritySettingsViewState extends State<SecuritySettingsView> {
  final _gatePasswordController = TextEditingController();
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFormKey = GlobalKey<FormState>();
  final _contactFormKey = GlobalKey<FormState>();
  late final TextEditingController _contactNameController;
  late final TextEditingController _contactEmailController;
  late final TextEditingController _contactPhoneController;

  bool _isVerified = false;
  bool _isBusy = false;
  bool _obscurePasswords = true;
  bool _demoMfaEnabled = false;
  String? _demoMfaMethod;
  String? _demoMfaError;
  String? _gateError;

  UserModel? get _user => AuthController.instance.currentUser;
  AuthService get _authService => AuthService.instance;

  @override
  void initState() {
    super.initState();
    if (widget.section == 'contact') {
      _contactNameController =
          TextEditingController(text: _user?.fullName ?? '');
      _contactEmailController = TextEditingController(text: _user?.email ?? '');
      _contactPhoneController = TextEditingController(text: _user?.phone ?? '');
    }
    if (widget.section == 'twoFactor') _loadDemoMfaState();
  }

  @override
  void dispose() {
    _gatePasswordController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    if (widget.section == 'contact') {
      _contactNameController.dispose();
      _contactEmailController.dispose();
      _contactPhoneController.dispose();
    }
    super.dispose();
  }

  Future<void> _verifyWithPassword() async {
    await _verify(_authService.reauthenticateWithPassword(
      _gatePasswordController.text,
    ));
  }

  Future<void> _verifyWithGoogle() async {
    await _verify(_authService.reauthenticateWithGoogle());
  }

  Future<void> _verify(Future<void> verification) async {
    setState(() {
      _isBusy = true;
      _gateError = null;
    });
    try {
      await verification;
      if (mounted) setState(() => _isVerified = true);
    } catch (error) {
      if (mounted) {
        setState(() => _gateError = _authService.messageForError(error));
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _changePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;

    setState(() => _isBusy = true);
    try {
      await _authService.changePassword(
        oldPassword: _oldPasswordController.text,
        newPassword: _newPasswordController.text,
      );
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã đổi mật khẩu thành công.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_authService.messageForError(error))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _saveContactInfo() async {
    if (!_contactFormKey.currentState!.validate()) return;
    final user = _user;
    final uid = user?.firebaseUid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy tài khoản đăng nhập.')),
      );
      return;
    }

    setState(() => _isBusy = true);
    try {
      final emailVerificationPending = await _authService.updateProfile(
        uid: uid,
        fullName: _contactNameController.text.trim(),
        email: _contactEmailController.text.trim(),
        phone: _contactPhoneController.text.trim(),
      );
      await AuthController.instance.refreshCurrentUser();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            emailVerificationPending
                ? 'Đã lưu họ tên và số điện thoại. Hãy xác nhận liên kết gửi tới email mới để đổi email tài khoản.'
                : 'Đã cập nhật thông tin liên hệ.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_authService.messageForError(error))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _showForgotPasswordPhoneDialog() async {
    final phoneController = TextEditingController();
    final registeredPhone = _user?.phone?.trim() ?? '';
    String? validationError;
    String? serverError;
    bool isResetting = false;
    String? resetPasswordResult;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            'Quên mật khẩu?',
            style: GoogleFonts.beVietnamPro(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Nhập đúng số điện thoại đã đăng ký tài khoản để xác nhận. Hệ thống sẽ tự động đặt lại mật khẩu mới chính là số điện thoại đăng ký của bạn.',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  height: 1.45,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              if (registeredPhone.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Số điện thoại gợi ý: ${_maskPhone(registeredPhone)}',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                enabled: !isResetting,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Số điện thoại đăng ký',
                  hintText: 'Ví dụ: 0988123410',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  errorText: validationError,
                  errorMaxLines: 2,
                ),
                onChanged: (_) {
                  if (validationError != null || serverError != null) {
                    setDialogState(() {
                      validationError = null;
                      serverError = null;
                    });
                  }
                },
              ),
              if (serverError != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    serverError!,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11.5,
                      height: 1.4,
                      color: AppColors.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed:
                  isResetting ? null : () => Navigator.pop(dialogContext),
              child: Text(
                'Hủy',
                style: GoogleFonts.beVietnamPro(color: AppColors.outline),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
              ),
              onPressed: isResetting
                  ? null
                  : () async {
                      final input = phoneController.text.trim();
                      if (input.isEmpty) {
                        setDialogState(
                          () => validationError =
                              'Vui lòng nhập số điện thoại đã đăng ký.',
                        );
                        return;
                      }

                      setDialogState(() {
                        isResetting = true;
                        validationError = null;
                        serverError = null;
                      });

                      try {
                        final newPassword =
                            await _authService.resetPasswordToRegisteredPhone(
                          confirmedPhone: input,
                          fallbackPhone: registeredPhone,
                        );
                        resetPasswordResult = newPassword;
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                      } on FirebaseAuthException catch (error) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() {
                          isResetting = false;
                          if (error.code == 'requires-recent-login') {
                            serverError =
                                'Số điện thoại đã khớp, nhưng Firebase Auth chặn đổi mật khẩu trực tiếp từ app vì phiên đăng nhập hiện tại đã cũ (requires-recent-login). Để đổi mật khẩu không phụ thuộc phiên đăng nhập, cần xử lý qua Cloud Function (Firebase Admin SDK) trên server.';
                          } else {
                            validationError =
                                _authService.messageForError(error);
                          }
                        });
                      } catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            isResetting = false;
                            validationError =
                                _authService.messageForError(error);
                          });
                        }
                      }
                    },
              child: isResetting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    );
    phoneController.dispose();

    if (!mounted) return;
    if (resetPasswordResult != null) {
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      await _showPasswordResetSuccessDialog(resetPasswordResult!);
    }
  }

  Future<void> _showPasswordResetSuccessDialog(String newPassword) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.secondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Đặt lại mật khẩu thành công',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Mật khẩu mới của tài khoản đã được tự động đặt lại thành số điện thoại đăng ký: $newPassword.\n\n'
          'Bạn có thể dùng mật khẩu này để đăng nhập hoặc đổi lại mật khẩu mới ở phía trên.',
          style: GoogleFonts.beVietnamPro(
            fontSize: 13,
            height: 1.45,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  String? get _demoMfaPreferencesKey {
    final uid = _user?.firebaseUid;
    return uid == null ? null : 'demo_mfa_$uid';
  }

  Future<void> _loadDemoMfaState() async {
    final key = _demoMfaPreferencesKey;
    if (key == null) return;

    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _demoMfaEnabled = preferences.getBool('${key}_enabled') ?? false;
        _demoMfaMethod = preferences.getString('${key}_method');
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _demoMfaError =
              'Không tải được trạng thái: ${_authService.messageForError(error)}';
        });
      }
    }
  }

  Future<void> _toggleDemoMfa(bool enabled) async {
    if (enabled || !_demoMfaEnabled) return;
    final key = _demoMfaPreferencesKey;
    if (key == null) return;

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('${key}_enabled', false);
      await preferences.remove('${key}_method');
      if (mounted) {
        setState(() {
          _demoMfaEnabled = false;
          _demoMfaMethod = null;
          _demoMfaError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Không lưu được trạng thái: ${_authService.messageForError(error)}',
            ),
          ),
        );
      }
    }
  }

  Future<void> _selectDemoMfaMethod(String method) async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _demoMfaError = null;
    });

    try {
      String? phoneToSave;
      if (method == 'sms') {
        phoneToSave = await _confirmDemoPhone();
        if (phoneToSave == null) return;
      } else if (!await _confirmDemoMethod(method)) {
        return;
      }

      if (phoneToSave != null) {
        final user = _user;
        final uid = user?.firebaseUid;
        if (user == null || uid == null) {
          throw StateError('Không tìm thấy tài khoản đăng nhập.');
        }
        await _authService.updateProfile(
          uid: uid,
          fullName: user.fullName,
          phone: phoneToSave,
          email: user.email,
        );
        await AuthController.instance.refreshCurrentUser();
      }

      final key = _demoMfaPreferencesKey;
      if (key == null) {
        throw StateError('Không tìm thấy tài khoản đăng nhập.');
      }
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('${key}_method', method);
      await preferences.setBool('${key}_enabled', true);
      if (!mounted) return;
      setState(() {
        _demoMfaMethod = method;
        _demoMfaEnabled = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu phương thức xác thực.')),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _demoMfaError = _authService.messageForError(error);
        });
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<String?> _confirmDemoPhone() async {
    final controller = TextEditingController(text: _user?.phone ?? '');
    String? validationError;
    final phone = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Xác nhận số điện thoại'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Số điện thoại',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  errorText: validationError,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Số này sẽ được lưu vào thông tin liên hệ.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();
                if (!RegExp(r'^\+?[0-9][0-9\s()-]{7,19}$').hasMatch(value)) {
                  setDialogState(
                    () =>
                        validationError = 'Vui lòng nhập số điện thoại hợp lệ.',
                  );
                  return;
                }
                Navigator.pop(context, value);
              },
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return phone;
  }

  Future<bool> _confirmDemoMethod(String method) async {
    final isAuthenticator = method == 'authenticator';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isAuthenticator ? 'Bật ứng dụng xác thực?' : 'Bật mã khôi phục?',
        ),
        content: Text(
          isAuthenticator
              ? 'Xác nhận lựa chọn ứng dụng xác thực?'
              : 'Xác nhận lựa chọn mã khôi phục?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (widget.section) {
      'contact' => 'Thông tin liên hệ',
      'password' => 'Đổi mật khẩu',
      'twoFactor' => 'Bảo mật hai yếu tố',
      _ => 'Bảo mật & thông tin định danh',
    };
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          title,
          style: GoogleFonts.beVietnamPro(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        backgroundColor: AppColors.surface,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: widget.section == 'twoFactor' && !_isVerified
          ? _buildVerificationGate()
          : _buildSettings(),
    );
  }

  Widget _buildVerificationGate() {
    final hasPassword = _authService.hasPasswordProvider;
    final hasGoogle = _authService.hasGoogleProvider;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 44,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  'Xác minh danh tính',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Xác minh lại mỗi lần mở mục bảo mật.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                if (hasPassword) ...[
                  TextField(
                    controller: _gatePasswordController,
                    obscureText: true,
                    enabled: !_isBusy,
                    decoration: const InputDecoration(
                      labelText: 'Mật khẩu hiện tại',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                    onSubmitted: (_) => _verifyWithPassword(),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _isBusy ? null : _verifyWithPassword,
                    child: Text(_isBusy ? 'Đang xác minh...' : 'Xác minh'),
                  ),
                ],
                if (hasPassword && hasGoogle)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Hoặc'),
                  ),
                if (hasGoogle)
                  OutlinedButton.icon(
                    onPressed: _isBusy ? null : _verifyWithGoogle,
                    icon: const Icon(Icons.account_circle_outlined),
                    label: const Text('Xác minh bằng Google'),
                  ),
                if (!hasPassword && !hasGoogle)
                  Text(
                    'Không tìm thấy phiên đăng nhập hợp lệ. Hãy đăng nhập lại '
                    'rồi thử mở mục này.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.beVietnamPro(
                      color: AppColors.error,
                      fontSize: 13,
                    ),
                  ),
                if (_gateError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _gateError!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.beVietnamPro(
                      color: AppColors.error,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettings() {
    switch (widget.section) {
      case 'contact':
        return _buildContactInfo();
      case 'password':
        return _buildPasswordSettings();
      case 'twoFactor':
        return _buildDemoMfaSettings();
      default:
        return _buildSectionMenu();
    }
  }

  Widget _buildSectionMenu() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: _card(
        child: Column(
          children: [
            _sectionMenuTile(
              icon: Icons.contact_mail_outlined,
              title: 'Thông tin liên hệ',
              subtitle: 'Xem thông tin cá nhân của khách hàng',
              section: 'contact',
            ),
            const Divider(height: 1),
            _sectionMenuTile(
              icon: Icons.password_rounded,
              title: 'Đổi mật khẩu',
              subtitle: 'Cập nhật mật khẩu đăng nhập',
              section: 'password',
            ),
            const Divider(height: 1),
            _sectionMenuTile(
              icon: Icons.security_outlined,
              title: 'Bảo mật hai yếu tố',
              subtitle: 'Quản lý các phương thức xác minh',
              section: 'twoFactor',
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String section,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: GoogleFonts.beVietnamPro(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.beVietnamPro(
          fontSize: 12,
          color: AppColors.onSurfaceVariant,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.outline,
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SecuritySettingsView(section: section),
        ),
      ),
    );
  }

  Widget _buildContactInfo() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle('Thông tin liên hệ'),
          _card(
            child: Form(
              key: _contactFormKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _contactNameController,
                    enabled: !_isBusy,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Họ và tên',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Vui lòng nhập họ và tên.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _contactEmailController,
                    enabled: !_isBusy,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (value) {
                      final email = (value ?? '').trim();
                      return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(email)
                          ? null
                          : 'Vui lòng nhập email hợp lệ.';
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _contactPhoneController,
                    enabled: !_isBusy,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (value) {
                      final phone = (value ?? '').trim();
                      return RegExp(r'^\+?[0-9][0-9\s()-]{7,19}$')
                              .hasMatch(phone)
                          ? null
                          : 'Vui lòng nhập số điện thoại hợp lệ.';
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isBusy ? null : _saveContactInfo,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        _isBusy ? 'Đang cập nhật...' : 'Cập nhật thông tin',
                      ),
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

  Widget _buildPasswordSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle('Đổi mật khẩu'),
          if (_authService.hasPasswordProvider)
            _buildPasswordCard()
          else
            _card(
              child: Text(
                'Tài khoản này đăng nhập bằng Google và chưa có mật khẩu '
                'riêng trong ứng dụng. Quản lý mật khẩu trong tài khoản Google.',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDemoMfaSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _demoMfaEnabled
                ? 'Tính năng xác thực 2 yếu tố đang bật'
                : 'Tính năng xác thực 2 yếu tố đang tắt',
            style: GoogleFonts.beVietnamPro(
              fontSize: 25,
              height: 1.25,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Chọn cách nhận mã đăng nhập khi cần xác minh tài khoản.',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              height: 1.45,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Cách nhận mã đăng nhập',
            style: GoogleFonts.beVietnamPro(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          _buildDemoMfaCard(),
          const SizedBox(height: 28),
          Text(
            'Đăng nhập hợp lệ',
            style: GoogleFonts.beVietnamPro(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          _buildTrustedDevicesCard(),
        ],
      ),
    );
  }

  Widget _buildTrustedDevicesCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: const Icon(
          Icons.devices_outlined,
          size: 28,
          color: AppColors.onSurface,
        ),
        title: Text(
          'Thiết bị đáng tin cậy',
          style: GoogleFonts.beVietnamPro(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
        subtitle: Text(
          'Xem danh sách thiết bị được tin cậy.',
          style: GoogleFonts.beVietnamPro(
            fontSize: 13,
            height: 1.35,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
        onTap: () {
          showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Thiết bị đáng tin cậy'),
              content: const Text('Chưa có thiết bị nào trong danh sách.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Đóng'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPasswordCard() {
    return _card(
      child: Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nhập mật khẩu hiện tại, sau đó xác nhận mật khẩu mới.',
              style: GoogleFonts.beVietnamPro(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            _passwordField(
              controller: _oldPasswordController,
              label: 'Mật khẩu hiện tại',
            ),
            const SizedBox(height: 12),
            _passwordField(
              controller: _newPasswordController,
              label: 'Mật khẩu mới (ít nhất 8 ký tự)',
              validator: (value) {
                if ((value ?? '').length < 8) {
                  return 'Mật khẩu cần ít nhất 8 ký tự.';
                }
                if (value == _oldPasswordController.text) {
                  return 'Mật khẩu mới phải khác mật khẩu hiện tại.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _passwordField(
              controller: _confirmPasswordController,
              label: 'Xác nhận mật khẩu mới',
              validator: (value) => value != _newPasswordController.text
                  ? 'Mật khẩu xác nhận chưa khớp.'
                  : null,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _isBusy ? null : _changePassword,
              child: Text(_isBusy ? 'Đang cập nhật...' : 'Cập nhật mật khẩu'),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Du khách quên mật khẩu? ',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: _isBusy ? null : _showForgotPasswordPhoneDialog,
                  child: Text(
                    'Quên mật khẩu',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: _obscurePasswords,
      enabled: !_isBusy,
      validator: validator ??
          (value) => (value ?? '').isEmpty ? 'Vui lòng nhập $label.' : null,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: IconButton(
          onPressed: () =>
              setState(() => _obscurePasswords = !_obscurePasswords),
          icon: Icon(
            _obscurePasswords
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }

  Widget _buildDemoMfaCard() {
    final phone = _user?.phone?.trim();
    final maskedPhone = phone == null || phone.isEmpty
        ? 'Chưa cập nhật số điện thoại'
        : _maskPhone(phone);
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            border: Border.all(color: AppColors.outline.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              _buildMfaMethodTile(
                method: 'authenticator',
                icon: Icons.qr_code_2_rounded,
                title: 'Ứng dụng xác thực',
                subtitle: 'Nhận mã đăng nhập từ ứng dụng xác thực.',
                isFirst: true,
              ),
              _buildMfaMethodTile(
                method: 'sms',
                icon: Icons.sms_outlined,
                title: 'SMS hoặc WhatsApp',
                subtitle: 'Số điện thoại $maskedPhone.',
              ),
              _buildMfaMethodTile(
                method: 'recovery',
                icon: Icons.password_rounded,
                title: 'Mã khôi phục',
                subtitle: 'Dùng khi không truy cập được điện thoại.',
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            border: Border.all(color: AppColors.outline.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            value: _demoMfaEnabled,
            onChanged: _demoMfaEnabled && !_isBusy ? _toggleDemoMfa : null,
            title: Text(
              'Tắt bảo mật hai yếu tố',
              style: GoogleFonts.beVietnamPro(fontSize: 14),
            ),
          ),
        ),
        if (_demoMfaError != null) ...[
          const SizedBox(height: 8),
          Text(
            _demoMfaError!,
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMfaMethodTile({
    required String method,
    required IconData icon,
    required String title,
    required String subtitle,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final selected = _demoMfaMethod == method;
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: Icon(
            icon,
            size: 28,
            color: selected ? AppColors.primary : AppColors.onSurface,
          ),
          title: Text(
            title,
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              height: 1.35,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          trailing: Icon(
            selected ? Icons.check_circle_outline_rounded : Icons.chevron_right,
            color: selected ? AppColors.primary : AppColors.outline,
          ),
          onTap: _isBusy
              ? null
              : () {
                  _selectDemoMfaMethod(method);
                },
        ),
        if (!isLast)
          Divider(
            height: 1,
            indent: isFirst ? 0 : 16,
            endIndent: 16,
            color: AppColors.outline.withValues(alpha: 0.2),
          ),
      ],
    );
  }

  String _maskPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 2) return phone;
    final prefix = phone.trim().startsWith('+') ? '+' : '';
    return '$prefix${List<String>.filled(digits.length - 2, '*').join()}'
        '${digits.substring(digits.length - 2)}';
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.beVietnamPro(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
