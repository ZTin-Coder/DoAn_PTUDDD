import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viet_du_ky/data/repositories/destination_repository.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/utils/app_constants.dart';

class SearchDestinationController extends ChangeNotifier {
  static final SearchDestinationController instance =
      SearchDestinationController._internal();
  SearchDestinationController._internal();

  String _keyword = '';
  List<String> _recentSearches = [
    'Vịnh Hạ Long',
    'Tràng An Bái Đính',
    'Đà Lạt săn mây',
    'Đảo Phú Quốc',
  ];
  String _selectedRegion = 'BAC'; // 'BAC' | 'TRUNG' | 'NAM' | 'ALL'
  final Set<String> _selectedStyles = {'Thiên nhiên hoang sơ'};
  double _maxBudget = 4500000;
  String _selectedDuration = '3 ngày 2 đêm';
  List<DestinationModel> _searchResults = [];
  bool _isLoading = false;
  String? _errorMessage;

  String get keyword => _keyword;
  List<String> get recentSearches => _recentSearches;
  String get selectedRegion => _selectedRegion;
  Set<String> get selectedStyles => _selectedStyles;
  double get maxBudget => _maxBudget;
  String get selectedDuration => _selectedDuration;
  List<DestinationModel> get searchResults => _searchResults;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  final DestinationRepository _repository = DestinationRepository();

  Future<void> initSearchScreen() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(AppConstants.prefRecentSearches);
    if (saved != null) {
      _recentSearches = saved;
    }
    await executeSearch();
  }

  void setKeyword(String value) {
    _keyword = value;
    executeSearch();
  }

  Future<void> addRecentSearch(String term) async {
    final clean = term.trim();
    if (clean.isEmpty) return;
    _recentSearches.remove(clean);
    _recentSearches.insert(0, clean);
    if (_recentSearches.length > 8) {
      _recentSearches = _recentSearches.sublist(0, 8);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.prefRecentSearches, _recentSearches);
    notifyListeners();
  }

  Future<void> clearRecentSearches() async {
    _recentSearches = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.prefRecentSearches, []);
    notifyListeners();
  }

  void selectRegion(String regionCode) {
    if (_selectedRegion == regionCode) {
      _selectedRegion = 'ALL';
    } else {
      _selectedRegion = regionCode;
    }
    executeSearch();
  }

  void toggleTravelStyle(String style) {
    if (_selectedStyles.contains(style)) {
      _selectedStyles.remove(style);
    } else {
      _selectedStyles.add(style);
    }
    executeSearch();
  }

  void setMaxBudget(double value) {
    _maxBudget = value;
    executeSearch();
  }

  void selectDuration(String duration) {
    if (_selectedDuration == duration) {
      _selectedDuration = '';
    } else {
      _selectedDuration = duration;
    }
    executeSearch();
  }

  void resetAllFilters() {
    _keyword = '';
    _selectedRegion = 'ALL';
    _selectedStyles.clear();
    _maxBudget = 10000000;
    _selectedDuration = '';
    executeSearch();
  }

  Future<void> executeSearch() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      var list = await _repository.getDestinations(
        keyword: _keyword,
        region: _selectedRegion == 'ALL' ? null : _selectedRegion,
        maxPrice: _maxBudget,
        duration: _selectedDuration.isEmpty ? null : _selectedDuration,
        travelStyles: _selectedStyles.toList(),
      );

      if (list.isEmpty) {
        list = await _repository.getDestinations(
          keyword: _keyword,
          maxPrice: _maxBudget,
        );
      }
      _searchResults = list;
    } on FirebaseException catch (error) {
      _errorMessage = error.code == 'unavailable'
          ? 'Không thể kết nối Firebase. Vui lòng kiểm tra mạng.'
          : 'Không thể tìm kiếm địa danh (${error.code}).';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
