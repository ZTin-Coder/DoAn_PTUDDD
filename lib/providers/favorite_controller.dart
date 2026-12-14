import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:viet_du_ky/data/repositories/favorite_repository.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';

class FavoriteController extends ChangeNotifier {
  static final FavoriteController instance = FavoriteController._internal();
  FavoriteController._internal();

  List<DestinationModel> _favoriteDestinations = [];
  final Set<int> _favoriteIds = {};
  StreamSubscription<List<int>>? _watchSubscription;
  String? _errorMessage;

  List<DestinationModel> get favoriteDestinations => _favoriteDestinations;
  Set<int> get favoriteIds => _favoriteIds;
  String? get errorMessage => _errorMessage;

  final FavoriteRepository _repository = FavoriteRepository();

  bool isFavorite(int destinationId) => _favoriteIds.contains(destinationId);

  Future<void> loadFavorites() async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) {
      await cancelRealtime();
      _favoriteDestinations = [];
      _favoriteIds.clear();
      notifyListeners();
      return;
    }

    try {
      _favoriteDestinations = await _repository.getFavoriteDestinations(uid);
      _syncFavoriteIds();
      await _startWatching(uid);
      _errorMessage = null;
    } on FirebaseException catch (error) {
      _errorMessage = error.code == 'unavailable'
          ? 'Không thể kết nối Firebase. Vui lòng kiểm tra mạng.'
          : 'Không thể tải yêu thích (${error.code}).';
    }
    notifyListeners();
  }

  void _syncFavoriteIds() {
    _favoriteIds
      ..clear()
      ..addAll(
        _favoriteDestinations
            .where((d) => d.destinationId != null)
            .map((d) => d.destinationId!),
      );
  }

  Future<bool> toggleFavorite(int destinationId) async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) {
      throw StateError('Cần đăng nhập để thay đổi yêu thích.');
    }
    final isNowFav = await _repository.toggleFavorite(
      uid: uid,
      destinationId: destinationId,
    );
    await loadFavorites();
    return isNowFav;
  }

  Future<void> _startWatching(String uid) async {
    await _watchSubscription?.cancel();
    _watchSubscription = _repository.watchFavoriteIds(uid).listen(
      (ids) async {
        _favoriteDestinations =
            await _repository.getFavoriteDestinationsByIds(ids);
        _syncFavoriteIds();
        notifyListeners();
      },
      onError: (Object error) {
        if (error is FirebaseException) {
          _errorMessage = error.code == 'unavailable'
              ? 'Không thể kết nối Firebase. Vui lòng kiểm tra mạng.'
              : 'Không thể theo dõi yêu thích (${error.code}).';
        } else {
          _errorMessage = 'Không thể theo dõi yêu thích.';
        }
        notifyListeners();
      },
    );
  }

  Future<void> cancelRealtime() async {
    await _watchSubscription?.cancel();
    _watchSubscription = null;
  }
}
