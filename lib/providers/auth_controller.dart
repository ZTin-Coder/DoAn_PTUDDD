import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/services/auth_service.dart';
import 'package:viet_du_ky/providers/home_controller.dart';
import 'package:viet_du_ky/providers/favorite_controller.dart';
import 'package:viet_du_ky/providers/review_controller.dart';
import 'package:viet_du_ky/providers/notification_controller.dart';
import 'package:viet_du_ky/providers/wallet_controller.dart';

class PasswordStrengthInfo {
  final int score; // 0..4
  final String label;

  const PasswordStrengthInfo({
    required this.score,
    required this.label,
  });
}

class AuthController extends ChangeNotifier {
  static final AuthController instance = AuthController._internal();
  AuthController._internal();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isAdminModeOnLogin =
      false; // Tab Lữ Khách (false) vs Quản Trị Viên (true) ở UI1
  bool _isAdminRoleOnRegister =
      false; // Thẻ Lữ Khách (false) vs Đối Tác & Quản Trị (true) ở UI2

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAdminModeOnLogin => _isAdminModeOnLogin;
  bool get isAdminRoleOnRegister => _isAdminRoleOnRegister;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  void setLoginRoleMode(bool isAdminMode) {
    _isAdminModeOnLogin = isAdminMode;
    _errorMessage = null;
    notifyListeners();
  }

  void setRegisterRoleMode(bool isAdminRole) {
    _isAdminRoleOnRegister = isAdminRole;
    _errorMessage = null;
    notifyListeners();
  }

  // Đánh giá độ mạnh mật khẩu khớp chính xác logic JS trong UI2.txt
  PasswordStrengthInfo evaluatePasswordStrength(String val) {
    if (val.isEmpty) {
      return const PasswordStrengthInfo(score: 0, label: 'Chưa nhập');
    }
    int score = 0;
    if (val.length >= 6) score++;
    if (val.length >= 8) score++;
    if (RegExp(r'[0-9]').hasMatch(val) && RegExp(r'[a-zA-Z]').hasMatch(val)) {
      score++;
    }
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(val) && val.length >= 10) {
      score++;
    }

    switch (score) {
      case 1:
        return const PasswordStrengthInfo(score: 1, label: 'Yếu');
      case 2:
        return const PasswordStrengthInfo(score: 2, label: 'Trung bình');
      case 3:
        return const PasswordStrengthInfo(score: 3, label: 'Khá mạnh');
      default:
        return PasswordStrengthInfo(
          score: score >= 4 ? 4 : 1,
          label: score >= 4 ? 'Rất an toàn' : 'Yếu',
        );
    }
  }

  Future<bool> tryRestoreSession() async {
    final user = await AuthService.instance.restoreSession();
    if (user != null) {
      _currentUser = user;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<AuthResult> login({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await AuthService.instance.login(
        identifier: identifier,
        password: password,
        isAdminPortal: _isAdminModeOnLogin,
        rememberMe: rememberMe,
      );
      if (result.success && result.user != null) {
        _currentUser = result.user;
      } else {
        _errorMessage = result.message;
      }
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AuthResult> loginWithGoogle() async {
    if (_isLoading) {
      return const AuthResult(
        success: false,
        message: 'Đang xử lý, vui lòng thử lại.',
      );
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await AuthService.instance.loginWithGoogle();
      if (result.success && result.user != null) {
        _currentUser = result.user;
      } else {
        _errorMessage = result.message;
      }
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AuthResult> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
    String? adminKey,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await AuthService.instance.register(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
        confirmPassword: confirmPassword,
        isAdminRole: _isAdminRoleOnRegister,
        adminKey: adminKey,
      );
      if (!result.success) {
        _errorMessage = result.message;
      }
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshCurrentUser() async {
    final fresh = await AuthService.instance.restoreSession();
    if (fresh != null) {
      _currentUser = fresh;
      notifyListeners();
    }
  }

  void updateLocalWalletBalance(double walletBalance) {
    final current = _currentUser;
    if (current == null || current.walletBalance == walletBalance) return;
    _currentUser = current.copyWith(walletBalance: walletBalance);
    notifyListeners();
  }

  Future<void> logout() async {
    await AuthService.instance.clearSession();
    await AdminController.instance.cancelRealtime();
    await HomeController.instance.cancelRealtime();
    await FavoriteController.instance.cancelRealtime();
    await ReviewController.instance.cancelRealtime();
    await BookingController.instance.cancelReviewHistory();
    await NotificationController.instance.cancelRealtime();
    await WalletController.instance.cancelRealtime();
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }
}
