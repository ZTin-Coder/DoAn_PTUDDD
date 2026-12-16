import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:viet_du_ky/data/repositories/destination_repository.dart';
import 'package:viet_du_ky/data/repositories/voucher_repository.dart';
import 'package:viet_du_ky/models/category_model.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/voucher_model.dart';

class HomeController extends ChangeNotifier {
  static final HomeController instance = HomeController._internal();
  HomeController._internal();

  List<CategoryModel> _categories = [];
  List<DestinationModel> _popularDestinations = [];
  String _selectedCategoryName = 'Tất cả';
  String _selectedLocationLabel = 'Việt Nam';
  bool _isLoading = false;
  String? _errorMessage;
  List<DestinationModel> _allDestinations = [];
  List<VoucherModel> _activeVouchers = [];
  StreamSubscription<List<DestinationModel>>? _watchSubscription;
  StreamSubscription<List<VoucherModel>>? _voucherSubscription;

  List<CategoryModel> get categories => _categories;
  List<DestinationModel> get popularDestinations => _popularDestinations;
  List<VoucherModel> get activeVouchers =>
      _activeVouchers.where((v) => v.isUsable()).toList(growable: false);
  String get selectedCategoryName => _selectedCategoryName;
  String get selectedLocationLabel => _selectedLocationLabel;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  final DestinationRepository _repository = DestinationRepository();
  final VoucherRepository _voucherRepository = VoucherRepository();

  Future<void> loadHomeData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _categories = await _repository.getCategories();
      _allDestinations = await _repository.getDestinations();
      try {
        _activeVouchers = await _voucherRepository.getActiveVouchers();
      } catch (_) {
        // Không chặn tải địa danh nếu chưa đọc được danh sách voucher.
      }
      _applyFilters();
      await _startWatching();
    } on FirebaseException catch (error) {
      _errorMessage = _firebaseError(error);
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> filterByCategory(String categoryName) async {
    _selectedCategoryName = categoryName;
    _applyFilters();
  }

  void _applyFilters() {
    String? regionFilter;
    if (_selectedLocationLabel == 'Miền Bắc') regionFilter = 'BAC';
    if (_selectedLocationLabel == 'Miền Trung') regionFilter = 'TRUNG';
    if (_selectedLocationLabel == 'Miền Nam') regionFilter = 'NAM';

    var destinations = _allDestinations.where((destination) {
      if (regionFilter != null &&
          destination.region?.toUpperCase() != regionFilter) {
        return false;
      }
      return true;
    }).toList();

    if (_selectedCategoryName == 'Di sản UNESCO') {
      destinations = destinations
          .where((destination) => destination.isUnesco == 1)
          .toList();
    } else if (_selectedCategoryName != 'Tất cả') {
      final matched = _categories.where(
        (c) => c.name.toLowerCase() == _selectedCategoryName.toLowerCase(),
      );
      if (matched.isNotEmpty) {
        destinations = destinations
            .where(
              (destination) =>
                  destination.categoryId == matched.first.categoryId,
            )
            .toList();
      } else {
        destinations = destinations
            .where(
              (destination) => destination.name
                  .toLowerCase()
                  .contains(_selectedCategoryName.toLowerCase()),
            )
            .toList();
      }
    }
    _popularDestinations = destinations;
    notifyListeners();
  }

  Future<void> _startWatching() async {
    await _watchSubscription?.cancel();
    _watchSubscription = _repository.watchPublishedDestinations().listen(
      (destinations) {
        _allDestinations = destinations;
        _applyFilters();
      },
      onError: (Object error) {
        if (error is FirebaseException) {
          _errorMessage = _firebaseError(error);
        } else {
          _errorMessage = 'Không thể theo dõi dữ liệu địa danh.';
        }
        notifyListeners();
      },
    );

    await _voucherSubscription?.cancel();
    _voucherSubscription = _voucherRepository.watchActiveVouchers().listen(
      (vouchers) {
        _activeVouchers = vouchers;
        notifyListeners();
      },
      onError: (_) {
        // Giữ nguyên danh sách hiện tại nếu stream voucher gặp lỗi tạm thời.
      },
    );
  }

  Future<void> cancelRealtime() async {
    await _watchSubscription?.cancel();
    _watchSubscription = null;
    await _voucherSubscription?.cancel();
    _voucherSubscription = null;
  }

  String _firebaseError(FirebaseException error) {
    if (error.code == 'permission-denied') {
      return 'Không có quyền đọc dữ liệu địa danh.';
    }
    if (error.code == 'unavailable') {
      return 'Không thể kết nối Firebase. Vui lòng kiểm tra mạng.';
    }
    return 'Không thể tải dữ liệu địa danh (${error.code}).';
  }

  Future<void> setLocationFilter(String locationLabel) async {
    _selectedLocationLabel = locationLabel;
    await filterByCategory(_selectedCategoryName);
  }
}
