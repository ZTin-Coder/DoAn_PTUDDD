import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:viet_du_ky/data/repositories/destination_repository.dart';
import 'package:viet_du_ky/models/category_model.dart';
import 'package:viet_du_ky/models/destination_image_model.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/province_model.dart';
import 'package:viet_du_ky/models/ticket_model.dart';
import 'package:viet_du_ky/providers/home_controller.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';

class DestinationController extends ChangeNotifier {
  static final DestinationController instance =
      DestinationController._internal();
  DestinationController._internal();

  DestinationModel? _selectedDestination;
  List<DestinationImageModel> _galleryImages = [];
  List<TicketModel> _tickets = [];
  List<ProvinceModel> _provinces = [];
  List<CategoryModel> _categories = [];
  bool _isLoading = false;
  String? _errorMessage;

  DestinationModel? get selectedDestination => _selectedDestination;
  List<DestinationImageModel> get galleryImages => _galleryImages;
  List<TicketModel> get tickets => _tickets;
  List<ProvinceModel> get provinces => _provinces;
  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  final DestinationRepository _repository = DestinationRepository();

  Future<void> openDestinationDetail(int destinationId) async {
    _isLoading = true;
    _errorMessage = null;
    _selectedDestination = null;
    _galleryImages = [];
    _tickets = [];
    notifyListeners();

    try {
      final dest = await _repository.getDestinationByLegacyId(destinationId);
      if (dest != null) {
        _selectedDestination = dest;
        final results = await Future.wait([
          _repository.getDestinationImages(destinationId),
          _repository.getTicketsForDestination(destinationId),
        ]);
        _galleryImages = results[0] as List<DestinationImageModel>;
        _tickets = results[1] as List<TicketModel>;
        final ticketStock = _tickets.fold<int>(
          0,
          (total, ticket) => total + ticket.stockQuantity,
        );
        _selectedDestination = dest.copyWith(ticketStockQuantity: ticketStock);
      }
    } on FirebaseException catch (error) {
      _errorMessage = error.code == 'unavailable'
          ? 'Không thể kết nối Firebase. Vui lòng kiểm tra mạng.'
          : 'Không thể tải chi tiết địa danh (${error.code}).';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> loadDestinationImage(int destinationId) =>
      _repository.getDestinationImageByLegacyId(destinationId);

  Future<String?> loadDestinationName(int destinationId) =>
      _repository.getDestinationNameByLegacyId(destinationId);

  Future<void> loadFormMetadata() async {
    try {
      _provinces = await _repository.getProvinces();
      _categories = await _repository.getCategories();
      _errorMessage = null;
    } on FirebaseException catch (error) {
      _errorMessage = 'Không thể tải danh mục địa danh (${error.code}).';
    }
    notifyListeners();
  }

  Future<int> createNewDestination({
    required String name,
    required String categoryLabel,
    required String provinceName,
    required String regionLabel,
    required double latitude,
    required double longitude,
    required String description,
    required String coverImagePath,
    required List<String> galleryPaths,
    required List<String> selectedBadges,
    required String duration,
    required double basePrice,
    double? childPrice,
    required int maxCapacity,
    int? adultStock,
    int? childStock,
    required List<String> experienceTags,
    required String managerName,
    required String managerEmail,
    required bool isPublished,
    required bool isDraft,
    List<int> thangLyTuong = const <int>[],
    String? nhanMuaDep,
  }) async {
    await loadFormMetadata();

    const regionCodes = {
      'Miền Bắc': 'BAC',
      'Miền Trung': 'TRUNG',
      'Miền Nam': 'NAM',
    };
    final regionCode = regionCodes[regionLabel];
    if (regionCode == null) {
      throw ArgumentError.value(regionLabel, 'regionLabel');
    }

    int provinceId = 1;
    final matchedProv = _provinces.where(
      (p) => p.name.toLowerCase() == provinceName.toLowerCase(),
    );
    if (matchedProv.isNotEmpty && matchedProv.first.provinceId != null) {
      provinceId = matchedProv.first.provinceId!;
    } else {
      provinceId = await _repository.createProvince(
        ProvinceModel(name: provinceName, region: regionCode),
      );
    }

    int categoryId = 1;
    if (categoryLabel.contains('sinh thái')) {
      categoryId = 5;
    } else if (categoryLabel.contains('lịch sử') ||
        categoryLabel.contains('ẩm thực')) {
      categoryId = 4;
    }

    final now = DateTime.now().toIso8601String();
    final codeSuffix = (DateTime.now().millisecondsSinceEpoch % 90 + 10);
    final formattedPrice = 'Từ ${(basePrice / 1000).round()}.000₫';
    final effectiveCapacity = (adultStock != null || childStock != null)
        ? ((adultStock ?? 0) + (childStock ?? 0))
        : maxCapacity;

    final newDest = DestinationModel(
      provinceId: provinceId,
      categoryId: categoryId,
      name: name.trim(),
      summary: '$provinceName • $duration',
      description: description.trim(),
      address: '$provinceName, $regionLabel',
      provinceName: provinceName,
      region: regionCode,
      openingHours: '06:30 - 21:00',
      ticketPriceInfo: formattedPrice,
      latitude: latitude,
      longitude: longitude,
      avgRating: 5.0,
      reviewCount: 1,
      isFeatured: 1,
      status: (isPublished && !isDraft) ? 'PUBLISHED' : 'HIDDEN',
      createdAt: now,
      updatedAt: now,
      tourCode: 'VDK-NEW$codeSuffix',
      basePrice: basePrice,
      duration: duration,
      isUnesco: selectedBadges.contains('Di sản UNESCO') ? 1 : 0,
      badges: selectedBadges.join(','),
      highlights: experienceTags.join(','),
      travelStyles: 'Thiên nhiên hoang sơ,Văn hóa tâm linh',
      maxCapacity: effectiveCapacity,
      bookedCount: 0,
      guideName: 'Quân HDV',
      managerName: managerName,
      managerEmail: managerEmail,
      isDraft: isDraft ? 1 : 0,
      coverImagePath: coverImagePath,
      thangLyTuong: thangLyTuong,
      nhanMuaDep: nhanMuaDep,
    );

    final allMedia = <String>[coverImagePath, ...galleryPaths];
    final id = await _repository.createDestination(
      destination: newDest,
      galleryPaths: allMedia,
      childPrice: childPrice,
      adultStock: adultStock,
      childStock: childStock,
      includeAdminMetadata: AuthController.instance.isAdmin,
    );

    // Đồng bộ ngay lập tức với màn hình Khám phá (UI3)
    await HomeController.instance.loadHomeData();
    notifyListeners();
    return id;
  }
}
