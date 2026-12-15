import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:viet_du_ky/data/repositories/notification_repository.dart';
import 'package:viet_du_ky/models/notification_model.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';

class NotificationController extends ChangeNotifier {
  static final NotificationController instance =
      NotificationController._internal();
  NotificationController._internal();

  List<NotificationModel> _notifications = [];
  String _selectedCategory = 'all'; // 'all' | 'tour' | 'promo' | 'system'
  int _unreadCount = 0;
  String? _loadedUid;
  bool _isLoading = false;
  StreamSubscription<List<NotificationModel>>? _watchSubscription;
  String? _errorMessage;

  List<NotificationModel> get notifications =>
      _loadedUid == AuthController.instance.currentUser?.firebaseUid
          ? _notifications
          : const [];
  String get selectedCategory => _selectedCategory;
  int get unreadCount =>
      _loadedUid == AuthController.instance.currentUser?.firebaseUid
          ? _unreadCount
          : 0;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  final NotificationRepository _repository = NotificationRepository();

  Future<void> loadNotifications({String? category}) async {
    if (category != null) {
      _selectedCategory = category;
    }
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid != _loadedUid || uid == null) {
      _notifications = [];
      _unreadCount = 0;
      _loadedUid = uid;
      if (category == null) _selectedCategory = 'all';
    }

    _isLoading = true;
    notifyListeners();

    if (uid == null) {
      await cancelRealtime();
      _isLoading = false;
      notifyListeners();
      return;
    }

    await _watchSubscription?.cancel();
    _watchSubscription = _repository.watchNotifications(uid).listen(
      (items) {
        if (AuthController.instance.currentUser?.firebaseUid != uid) return;
        _notifications = _selectedCategory == 'all'
            ? items
            : items
                .where((item) => item.category == _selectedCategory)
                .toList();
        _unreadCount = items.where((item) => item.unread).length;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = error is FirebaseException
            ? 'Không thể tải thông báo (${error.code}).'
            : 'Không thể theo dõi thông báo.';
        notifyListeners();
      },
    );
  }

  Future<void> markAsRead(String notificationId) async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) return;
    await _repository.markAsRead(
      notificationId: notificationId,
    );
  }

  Future<void> markAllAsRead() async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) return;
    await _repository.markAllAsRead(uid);
  }

  Future<void> cancelRealtime() async {
    await _watchSubscription?.cancel();
    _watchSubscription = null;
  }
}
