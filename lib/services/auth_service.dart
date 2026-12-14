import 'package:firebase_auth/firebase_auth.dart';
import 'package:viet_du_ky/data/repositories/auth_repository.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthResult {
  final bool success;
  final String message;
  final UserModel? user;

  const AuthResult({
    required this.success,
    required this.message,
    this.user,
  });
}

class AuthService {
  AuthService._internal();

  static final AuthService instance = AuthService._internal();
  final AuthRepository _repository = AuthRepository();

  Future<AuthResult> login({
    required String identifier,
    required String password,
    required bool isAdminPortal,
    required bool rememberMe,
  }) async {
    final email = identifier.trim();
    if (email.isEmpty || password.isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Vui lòng nhập email và mật khẩu.',
      );
    }
    if (!email.contains('@')) {
      return const AuthResult(
        success: false,
        message: 'Firebase Auth yêu cầu đăng nhập bằng email.',
      );
    }

    try {
      final user = await _repository.login(email: email, password: password);
      if (isAdminPortal && !user.isAdmin) {
        await _repository.logout();
        return const AuthResult(
          success: false,
          message: 'Tài khoản không có quyền truy cập cổng quản trị.',
        );
      }
      return AuthResult(
        success: true,
        message: 'Đăng nhập thành công!',
        user: user,
      );
    } on FirebaseAuthException catch (error) {
      return AuthResult(
        success: false,
        message: _authError(error.code),
      );
    } catch (error) {
      return AuthResult(success: false, message: error.toString());
    }
  }

  Future<AuthResult> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
    required bool isAdminRole,
    String? adminKey,
  }) async {
    if (isAdminRole) {
      return const AuthResult(
        success: false,
        message:
            'Tài khoản quản trị phải được chủ dự án cấp quyền trong Firestore.',
      );
    }
    if (fullName.trim().isEmpty ||
        email.trim().isEmpty ||
        phone.trim().isEmpty ||
        password.isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Vui lòng điền đầy đủ các trường bắt buộc.',
      );
    }
    if (password.length < 8 || password != confirmPassword) {
      return const AuthResult(
        success: false,
        message: 'Mật khẩu phải có ít nhất 8 ký tự và xác nhận phải khớp.',
      );
    }

    try {
      final user = await _repository.register(
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone.trim().replaceAll(' ', ''),
        password: password,
      );
      return AuthResult(
        success: true,
        message: 'Tài khoản Lữ Khách đã sẵn sàng.',
        user: user,
      );
    } on FirebaseAuthException catch (error) {
      return AuthResult(
        success: false,
        message: _authError(error.code),
      );
    } catch (error) {
      return AuthResult(success: false, message: error.toString());
    }
  }

  Future<UserModel?> restoreSession() => _repository.restoreSession();

  Future<void> clearSession() => _repository.logout();

  Future<void> updateProfile({
    required String uid,
    required String fullName,
    required String phone,
  }) =>
      _repository.updateProfile(
        uid: uid,
        fullName: fullName,
        phone: phone,
      );

  String _authError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Email không hợp lệ.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'Email hoặc mật khẩu không chính xác.';
      case 'wrong-password':
        return 'Mật khẩu không chính xác.';
      case 'email-already-in-use':
        return 'Email đã được đăng ký.';
      case 'weak-password':
        return 'Mật khẩu quá yếu.';
      case 'network-request-failed':
        return 'Không thể kết nối Firebase. Vui lòng kiểm tra mạng.';
      default:
        return 'Không thể hoàn tất xác thực Firebase ($code).';
    }
  }
  Future<AuthResult> loginWithGoogle() async {
  try {
    final user = await _repository.loginWithGoogle();

    return AuthResult(
      success: true,
      message: 'Đăng nhập Google thành công!',
      user: user,
    );
  } on GoogleSignInException catch (error) {
    if (error.code == GoogleSignInExceptionCode.canceled) {
      return const AuthResult(
        success: false,
        message: 'Bạn đã hủy đăng nhập Google.',
      );
    }

    return AuthResult(
      success: false,
      message: error.toString(),
    );
  } on FirebaseAuthException catch (error) {
    return AuthResult(
      success: false,
      message: _authError(error.code),
    );
  } catch (error) {
    return AuthResult(
      success: false,
      message: error.toString(),
    );
  }
}
}

