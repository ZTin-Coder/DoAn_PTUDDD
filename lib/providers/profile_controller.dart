import 'package:flutter/foundation.dart';
import 'package:viet_du_ky/data/repositories/profile_repository.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/services/auth_service.dart';

class ProfileController extends ChangeNotifier {
  static final ProfileController instance = ProfileController._internal();
  ProfileController._internal();

  int _provincesCount = 0;
  int _tripsCount = 0;
  int _reviewsCount = 0;
  int _activeOrdersCount = 0;
  bool _isLoading = false;

  int get provincesCount => _provincesCount;
  int get tripsCount => _tripsCount;
  int get reviewsCount => _reviewsCount;
  int get activeOrdersCount => _activeOrdersCount;
  bool get isLoading => _isLoading;

  final ProfileRepository _repository = ProfileRepository();

  Future<void> loadProfileStats() async {
    final user = AuthController.instance.currentUser;
    final uid = user?.firebaseUid;
    if (uid == null) {
      _provincesCount = 0;
      _tripsCount = 0;
      _reviewsCount = 0;
      _activeOrdersCount = 0;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      await AuthController.instance.refreshCurrentUser();
      final stats = await _repository.getStats(uid);
      _provincesCount = stats.provincesCount;
      _tripsCount = stats.tripsCount;
      _reviewsCount = stats.reviewsCount;
      _activeOrdersCount = stats.activeOrdersCount;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfileInfo({
    required String fullName,
    required String title,
    required String phone,
    required String email,
  }) async {
    final current = AuthController.instance.currentUser;
    final uid = current?.firebaseUid;
    if (uid == null) return false;

    final emailVerificationPending = await AuthService.instance.updateProfile(
      uid: uid,
      fullName: fullName.trim(),
      title: title.trim(),
      phone: phone.trim(),
      email: email.trim(),
    );
    await AuthController.instance.refreshCurrentUser();
    notifyListeners();
    return emailVerificationPending;
  }
}
