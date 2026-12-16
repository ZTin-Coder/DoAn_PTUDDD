import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viet_du_ky/data/repositories/review_repository.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/services/review_moderation_service.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';

class ReviewController extends ChangeNotifier {
  static final ReviewController instance = ReviewController._internal();
  ReviewController._internal();

  List<ReviewModel> _reviews = [];
  List<ReviewModel> _allVisibleReviews = [];
  String _selectedFilter = 'Tất cả';
  bool _isLoading = false;
  int? _loadedDestinationId;
  int _loadRequest = 0;
  StreamSubscription<List<ReviewModel>>? _watchSubscription;
  String? _errorMessage;

  List<ReviewModel> get reviews => _reviews;
  List<ReviewModel> get allVisibleReviews => _allVisibleReviews;
  String get selectedFilter => _selectedFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool isForDestination(int? id) => id != null && _loadedDestinationId == id;
  double get visibleAverage => _allVisibleReviews.isEmpty ? 0 :
      _allVisibleReviews.fold<int>(0, (sum, r) => sum + r.rating) / _allVisibleReviews.length;

  final ReviewRepository _repository = ReviewRepository();
  final ReviewModerationService _moderationService =
      ReviewModerationService.instance;

  Future<void> loadReviewsForDestination(
    int destinationId, {
    String? filter,
  }) async {
    final request = ++_loadRequest;
    if (_loadedDestinationId != destinationId) {
      _reviews = [];
      _allVisibleReviews = [];
      _loadedDestinationId = destinationId;
      _selectedFilter = 'Tất cả';
    }
    if (filter != null) _selectedFilter = filter;
    final selectedFilter = _selectedFilter;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await _watchSubscription?.cancel();
    if (request != _loadRequest) return;
    _watchSubscription = _repository.watchVisibleReviews(destinationId).listen(
      (all) {
        if (request != _loadRequest) return;
        _allVisibleReviews = all;
        _reviews = _applyFilter(all, selectedFilter);
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (request != _loadRequest) return;
        _isLoading = false;
        _errorMessage = error is FirebaseException
            ? 'Không thể tải đánh giá (${error.code}).'
            : 'Không thể theo dõi đánh giá.';
        notifyListeners();
      },
    );
  }

  List<ReviewModel> _applyFilter(
    List<ReviewModel> all,
    String selectedFilter,
  ) {
    if (selectedFilter == 'Tất cả') return all;
    if (selectedFilter == 'Có ảnh') {
      return all.where((review) => review.imageList.isNotEmpty).toList();
    }
    return all.where((review) => review.tripType == selectedFilter).toList();
  }

  Stream<bool> watchHelpful(String reviewId, String uid) => _repository.watchHelpful(reviewId, uid);

  Future<void> toggleHelpful(String reviewId) async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) throw StateError('Vui lòng đăng nhập.');
    await _repository.toggleHelpful(reviewId, uid);
  }

  String _draftKey(int orderId) {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) throw StateError('Vui lòng đăng nhập.');
    return '${AppConstants.prefReviewDraft}_${uid}_$orderId';
  }

  Future<String> loadSavedDraft(int orderId) async {
    final key = _draftKey(orderId);
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key) ?? '';
  }

  Future<void> saveDraft(int orderId, String content) async {
    final key = _draftKey(orderId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, content);
  }

  Future<void> clearDraft(int orderId) async {
    final key = _draftKey(orderId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  Future<ModerationResult> submitReview({
    required int destinationId,
    required int orderId,
    required int overallRating,
    required double sceneryRating,
    required double serviceRating,
    required double foodRating,
    required double safetyRating,
    required String comment,
    required List<String> imagePaths,
    required String tripType,
    ReviewModel? existing,
    String? destinationName,
  }) async {
    final user = AuthController.instance.currentUser;
    if (user == null || user.firebaseUid == null) {
      throw StateError('Vui lòng đăng nhập.');
    }
    final uid = user.firebaseUid!;

    final moderation = await _moderationService.checkReview(comment);
    if (moderation.status == 'REJECTED') {
      throw ReviewModerationException(moderation);
    }

    final now = DateTime.now().toIso8601String();
    final review = ReviewModel(
      destinationId: destinationId,
      userId: 0,
      firebaseUid: uid,
      orderId: orderId,
      rating: overallRating,
      comment: comment.trim(),
      imagePath: imagePaths.join(','),
      visitDate: now.split('T').first,
      status: 'PENDING',
      moderationNote: null,
      aiNote: moderation.toAdminModerationNote(),
      createdAt: now,
      updatedAt: now,
      sceneryRating: sceneryRating,
      serviceRating: serviceRating,
      foodRating: foodRating,
      safetyRating: safetyRating,
      tripType: tripType,
      reviewerLocation: 'Lữ khách Việt Du Ký',
      badgeTag: 'Hành trình đã xác thực',
      userFullName: user.fullName,
      userAvatar: user.avatarPath,
      destinationName: destinationName,
    );

    await _repository.submitReview(review, existing: existing);
    try {
      await clearDraft(orderId);
    } catch (error) {
      debugPrint('Không thể xóa nháp: $error');
    }
    return moderation;
  }

  Future<void> cancelRealtime() async {
    ++_loadRequest;
    final old = _watchSubscription;
    _watchSubscription = null;
    _loadedDestinationId = null;
    _reviews = [];
    _allVisibleReviews = [];
    _isLoading = false;
    _errorMessage = null;
    await old?.cancel();
    notifyListeners();
  }
}
