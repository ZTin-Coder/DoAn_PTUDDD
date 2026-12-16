import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viet_du_ky/data/repositories/admin_repository.dart';
import 'package:viet_du_ky/data/repositories/destination_repository.dart';
import 'package:viet_du_ky/data/repositories/voucher_repository.dart';
import 'package:viet_du_ky/data/repositories/booking_repository.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/models/voucher_model.dart';
import 'package:viet_du_ky/services/dashboard_stats.dart';
import 'package:viet_du_ky/services/activity_log_builder.dart';
import 'package:viet_du_ky/services/tour_capacity_guard.dart';
import 'package:intl/intl.dart';
import 'package:viet_du_ky/models/order_detail_model.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/models/province_model.dart';
import 'package:viet_du_ky/models/category_model.dart';
import 'package:viet_du_ky/models/ticket_model.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/providers/home_controller.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';

class AdminController extends ChangeNotifier {
  static final AdminController instance = AdminController._internal();
  AdminController._internal();

  List<OrderModel> _dashboardOrders = [];
  DashboardPeriod _dashboardPeriod = DashboardPeriod.month;
  StreamSubscription<List<OrderModel>>? _ordersWatchSubscription;

  // UI12 Tour Management State
  List<DestinationModel> _allTours = [];
  String _tourSearchQuery = '';
  String _tourRegionFilter = 'ALL';
  bool _isTableViewMode = false;

  // UI13 Booking Management State
  List<OrderModel> _adminOrders = [];
  String _orderStatusFilter = 'all';
  String _orderSearchQuery = '';
  final Set<int> _selectedOrderIds = {};

  // UI14 System & RBAC Management State
  List<UserModel> _users = [];
  List<ReviewModel> _moderationReviews = [];
  List<VoucherModel> _vouchers = [];
  List<ProvinceModel> _provinces = [];
  List<CategoryModel> _categories = [];
  List<Map<String, dynamic>> _activityLogs = [];
  bool _twoFactorMandatory = true;
  String _lastBackupInfo = 'Chưa xuất bản sao nào';

  bool _isLoading = false;
  final DestinationRepository _destinationRepository = DestinationRepository();
  final AdminRepository _adminRepository = AdminRepository();
  final VoucherRepository _voucherRepository = VoucherRepository();
  final BookingRepository _bookingRepository = BookingRepository();

  /// Số liệu Dashboard tính từ dữ liệu thật theo kỳ đang chọn.
  DashboardStats get dashboard => DashboardCalculator.compute(
        orders: _dashboardOrders,
        reviews: _moderationReviews,
        period: _dashboardPeriod,
        now: DateTime.now(),
      );
  DashboardPeriod get dashboardPeriod => _dashboardPeriod;
  List<OrderModel> get recentOrders =>
      _dashboardOrders.take(5).toList(growable: false);
  List<DestinationModel> get allTours => _allTours;
  String get tourSearchQuery => _tourSearchQuery;
  String get tourRegionFilter => _tourRegionFilter;
  bool get isTableViewMode => _isTableViewMode;

  List<OrderModel> get adminOrders => _adminOrders;
  String get orderStatusFilter => _orderStatusFilter;
  String get orderSearchQuery => _orderSearchQuery;
  Set<int> get selectedOrderIds => _selectedOrderIds;

  List<UserModel> get users => _users;
  List<ReviewModel> get moderationReviews => _moderationReviews;
  List<VoucherModel> get vouchers => _vouchers;
  List<ProvinceModel> get provinces => _provinces;
  List<CategoryModel> get categories => _categories;
  List<Map<String, dynamic>> get activityLogs => _activityLogs;
  bool get twoFactorMandatory => _twoFactorMandatory;
  String get lastBackupInfo => _lastBackupInfo;
  bool get isLoading => _isLoading;

  Future<void> loadAdminData() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _twoFactorMandatory =
          prefs.getBool(AppConstants.prefTwoFactorEnabled) ?? true;
      final savedBackup = prefs.getString(AppConstants.prefLastBackupTime);
      if (savedBackup != null) {
        _lastBackupInfo = savedBackup;
      }

      _dashboardOrders = await _adminRepository.getAllOrdersForStats();
      await _startWatchingDashboardOrders();
      await loadManagedTours();
      await loadManagedOrders();
      _users = await _adminRepository.getAllUsers();
      _moderationReviews = await _adminRepository.getReviewsForModeration();
      await loadVouchers();
      await loadMetadata();
      _activityLogs = ActivityLogBuilder.build(
        orders: _dashboardOrders,
        reviews: _moderationReviews,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _startWatchingDashboardOrders() async {
    await _ordersWatchSubscription?.cancel();
    _ordersWatchSubscription =
        _adminRepository.watchAllOrdersForStats().listen(
      (orders) {
        _dashboardOrders = orders;
        _activityLogs = ActivityLogBuilder.build(
          orders: _dashboardOrders,
          reviews: _moderationReviews,
        );
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Không thể theo dõi đơn hàng realtime: $error');
      },
    );
  }

  Future<void> cancelRealtime() async {
    await _ordersWatchSubscription?.cancel();
    _ordersWatchSubscription = null;
  }

  void setDashboardPeriod(DashboardPeriod period) {
    _dashboardPeriod = period;
    notifyListeners();
  }

  // --- UI12: QUẢN LÝ TOUR & DI SẢN ---
  Future<void> loadManagedTours() async {
    _allTours = await _destinationRepository.getDestinations(
      includeHidden: true,
      keyword: _tourSearchQuery,
      region: _tourRegionFilter == 'UNESCO' ? null : _tourRegionFilter,
      onlyUnesco: _tourRegionFilter == 'UNESCO',
    );
    notifyListeners();
  }

  void setTourSearchQuery(String query) {
    _tourSearchQuery = query;
    loadManagedTours();
  }

  void setTourRegionFilter(String regionCode) {
    _tourRegionFilter = regionCode;
    loadManagedTours();
  }

  void toggleTourViewMode(bool isTable) {
    _isTableViewMode = isTable;
    notifyListeners();
  }

  Future<void> toggleTourPublishStatus(DestinationModel tour) async {
    final nextStatus = tour.status == 'PUBLISHED' ? 'HIDDEN' : 'PUBLISHED';
    await _destinationRepository.updateDestination(
      tour.copyWith(
        status: nextStatus,
        updatedAt: DateTime.now().toIso8601String(),
      ),
      includeAdminMetadata: AuthController.instance.isAdmin,
    );
    await loadManagedTours();
    await HomeController.instance.loadHomeData();
  }

  Future<void> addMoreTourCapacity(
    DestinationModel tour,
    int additionalSlots,
  ) async {
    await _destinationRepository.updateDestination(
      tour.copyWith(
        maxCapacity: tour.maxCapacity + additionalSlots,
        status: 'PUBLISHED',
        updatedAt: DateTime.now().toIso8601String(),
      ),
      includeAdminMetadata: AuthController.instance.isAdmin,
    );
    await loadManagedTours();
    await HomeController.instance.loadHomeData();
  }

  Future<void> approveTourDiscountPrice(DestinationModel tour) async {
    await _destinationRepository.updateDestination(
      tour.copyWith(
        discountProposal: null,
        status: 'PUBLISHED',
        updatedAt: DateTime.now().toIso8601String(),
      ),
      includeAdminMetadata: AuthController.instance.isAdmin,
    );
    await loadManagedTours();
    await HomeController.instance.loadHomeData();
  }

  Future<void> updateTourDetails({
    required DestinationModel tour,
    required String newName,
    required double newPrice,
    required int newMaxCapacity,
    int? newBookedCount,
    required String newGuideName,
  }) async {
    await _destinationRepository.updateDestination(
      tour.copyWith(
        name: newName,
        basePrice: newPrice,
        maxCapacity: newMaxCapacity,
        bookedCount: newBookedCount ?? tour.bookedCount,
        guideName: newGuideName,
        updatedAt: DateTime.now().toIso8601String(),
      ),
      includeAdminMetadata: AuthController.instance.isAdmin,
    );
    await loadManagedTours();
    await HomeController.instance.loadHomeData();
  }

  Future<List<TicketModel>> loadTicketsForDestination(int destinationId) =>
      _destinationRepository.getTicketsForDestination(destinationId);

  Future<({int adultBooked, int childBooked})> loadActiveBookedCounts(
    int destinationId,
  ) =>
      _adminRepository.getActiveBookedCounts(destinationId);

  Future<void> updateTicketPriceStock({
    required int destinationId,
    required double adultPrice,
    required double childPrice,
    required int adultStock,
    required int childStock,
    bool treatInputsAsTotalCapacity = false,
  }) async {
    var effectiveAdultStock = adultStock;
    var effectiveChildStock = childStock;
    if (treatInputsAsTotalCapacity) {
      final booked =
          await _adminRepository.getActiveBookedCounts(destinationId);
      effectiveAdultStock = TourCapacityGuard.resolveRemainingStock(
        newTotalCapacity: adultStock,
        activeBookedCount: booked.adultBooked,
        label: 'Tổng suất Người lớn',
      );
      effectiveChildStock = TourCapacityGuard.resolveRemainingStock(
        newTotalCapacity: childStock,
        activeBookedCount: booked.childBooked,
        label: 'Tổng suất Trẻ em',
      );
    }

    final tickets =
        await _destinationRepository.getTicketsForDestination(destinationId);
    for (final ticket in tickets) {
      final type = ticket.ticketType?.toUpperCase();
      if (type == 'ADULT') {
        await _destinationRepository.updateTicket(
          ticket.copyWith(
            price: adultPrice,
            stockQuantity: effectiveAdultStock,
          ),
        );
      } else if (type == 'CHILD') {
        await _destinationRepository.updateTicket(
          ticket.copyWith(
            price: childPrice,
            stockQuantity: effectiveChildStock,
          ),
        );
      }
    }
  }

  Future<void> updateDestinationImages({
    required int destinationId,
    required List<String> imageUrls,
  }) async {
    await _destinationRepository.replaceDestinationImages(
      destinationId,
      imageUrls,
    );
  }

  Future<List<OrderDetailModel>> loadOrderDetails(int orderId) =>
      _bookingRepository.getOrderDetails(orderId);

  Future<PaymentModel?> loadPayment(int orderId) =>
      _bookingRepository.getPaymentByOrderId(orderId);

  Future<void> deleteTour(DestinationModel tour) async {
    final id = tour.destinationId;
    if (id == null) throw ArgumentError('Tour must have an ID.');
    await _destinationRepository.softHideDestination(id);
    await loadManagedTours();
    await HomeController.instance.loadHomeData();
  }

  // --- UI13: QUẢN LÝ ĐƠN ĐẶT CHỖ ---
  Future<void> loadManagedOrders() async {
    _adminOrders = await _adminRepository.getAllOrders(
      statusFilter: _orderStatusFilter,
      searchQuery: _orderSearchQuery,
    );
    _selectedOrderIds
        .removeWhere((id) => !_adminOrders.any((o) => o.orderId == id));
    notifyListeners();
  }

  void setOrderStatusFilter(String filter) {
    _orderStatusFilter = filter;
    loadManagedOrders();
  }

  void setOrderSearchQuery(String query) {
    _orderSearchQuery = query;
    loadManagedOrders();
  }

  void toggleSelectOrder(int orderId) {
    if (_selectedOrderIds.contains(orderId)) {
      _selectedOrderIds.remove(orderId);
    } else {
      _selectedOrderIds.add(orderId);
    }
    notifyListeners();
  }

  void toggleSelectAllOrders(bool selectAll) {
    if (selectAll) {
      _selectedOrderIds
        ..clear()
        ..addAll(
          _adminOrders.where((o) => o.orderId != null).map((o) => o.orderId!),
        );
    } else {
      _selectedOrderIds.clear();
    }
    notifyListeners();
  }

  Future<void> approveSingleOrder(int orderId) async {
    await _adminRepository.updateOrderStatus(
      orderId: orderId,
      status: 'PAID',
      subStatus: 'NONE',
    );
    _selectedOrderIds.remove(orderId);
    await loadAdminData();
  }

  Future<int> bulkApproveSelectedOrders() async {
    int count = 0;
    final targets = List<int>.from(_selectedOrderIds);
    for (final orderId in targets) {
      final order = _adminOrders.where((o) => o.orderId == orderId);
      if (order.isNotEmpty && order.first.status == 'PENDING') {
        await _adminRepository.updateOrderStatus(
          orderId: orderId,
          status: 'PAID',
          subStatus: 'NONE',
        );
        count++;
      }
    }
    _selectedOrderIds.clear();
    await loadAdminData();
    return count;
  }

  Future<void> rejectOrCancelOrder(int orderId, {String? note}) async {
    await _adminRepository.cancelOrderAsAdmin(
      orderId: orderId,
      subStatus: 'NONE',
      reason: note ?? 'Admin hủy đơn DEMO',
    );
    _selectedOrderIds.remove(orderId);
    await loadAdminData();
  }

  Future<void> approveDepositReserve(int orderId) async {
    await _adminRepository.cancelOrderAsAdmin(
      orderId: orderId,
      subStatus: 'RESERVE_APPROVED',
      reason:
          'Đã cấp Phiếu bảo lưu cọc thời hạn 90 ngày cho hành trình tiếp theo.',
    );
    await loadAdminData();
  }

  Future<void> markOrderCompleted(int orderId) async {
    await _adminRepository.completeOrder(orderId);
    await loadAdminData();
  }

  // --- UI14: PHÂN QUYỀN, KIỂM DUYỆT & HỆ THỐNG ---
  Future<void> toggleTwoFactorMandatory(bool value) async {
    _twoFactorMandatory = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefTwoFactorEnabled, value);
    notifyListeners();
  }

  /// Tóm tắt dữ liệu hiện có dưới dạng JSON. Bản sao lưu đầy đủ chạy bằng
  /// `tools/backup_firestore.js` (cần quyền Admin SDK, không chạy trong app).
  String buildBackupSummaryJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'generatedAt': DateTime.now().toIso8601String(),
      'project': 'vietdukyproject',
      'counts': {
        'users': _users.length,
        'destinations': _allTours.length,
        'orders': _dashboardOrders.length,
        'reviews': _moderationReviews.length,
        'vouchers': _vouchers.length,
        'provinces': _provinces.length,
        'categories': _categories.length,
      },
      'note': 'Tóm tắt số lượng bản ghi, không chứa dữ liệu cá nhân.',
    });
  }

  Future<void> markBackupSummaryExported() async {
    final now = DateTime.now();
    final stamp = '${DateFormat('HH:mm dd/MM/yyyy').format(now)} (JSON tóm tắt)';
    _lastBackupInfo = stamp;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefLastBackupTime, stamp);
    notifyListeners();
  }

  Future<void> updateUserRoleStatus({
    required String uid,
    required String role,
    required String status,
  }) async {
    await _adminRepository.updateUserRoleStatus(
      uid: uid,
      role: role,
      status: status,
    );
    _users = await _adminRepository.getAllUsers();
    notifyListeners();
  }

  Future<void> refreshModerationReviews() async {
    final admin = AuthController.instance.currentUser;
    if (admin == null || !admin.isActive || !AuthController.instance.isAdmin) {
      throw StateError('Bạn không có quyền kiểm duyệt.');
    }
    _moderationReviews = await _adminRepository.getReviewsForModeration();
    notifyListeners();
  }

  Future<void> moderateReview(
    ReviewModel review,
    String nextStatus, {
    String? reason,
  }) async {
    final admin = AuthController.instance.currentUser;
    if (admin == null ||
        admin.firebaseUid == null ||
        !admin.isAdmin ||
        !admin.isActive) {
      throw StateError('Bạn không có quyền kiểm duyệt đánh giá.');
    }
    await _adminRepository.moderateReview(
      review: review,
      adminUid: admin.firebaseUid!,
      status: nextStatus,
      reason: reason,
    );
    _moderationReviews = await _adminRepository.getReviewsForModeration();
    await loadManagedTours();
    await HomeController.instance.loadHomeData();
    _activityLogs = ActivityLogBuilder.build(
      orders: _dashboardOrders,
      reviews: _moderationReviews,
    );
    notifyListeners();
  }

  Future<void> loadVouchers() async {
    try {
      await _voucherRepository.deactivateExpiredVouchers();
    } catch (error) {
      debugPrint('Không thể tự tắt voucher hết hạn: $error');
    }
    _vouchers = await _voucherRepository.getAllVouchers();
    notifyListeners();
  }

  Future<void> loadMetadata() async {
    _provinces =
        await _destinationRepository.getProvinces(includeInactive: true);
    _categories =
        await _destinationRepository.getCategories(includeInactive: true);
    notifyListeners();
  }

  Future<void> saveProvince(
    ProvinceModel province, {
    required bool isCreate,
  }) async {
    if (isCreate) {
      await _destinationRepository.createProvince(province);
    } else {
      await _destinationRepository.updateProvince(province);
    }
    await loadMetadata();
  }

  Future<void> toggleProvinceStatus(ProvinceModel province) async {
    final id = province.provinceId;
    if (id == null) return;
    final nextStatus =
        province.status.toUpperCase() == 'ACTIVE' ? 'INACTIVE' : 'ACTIVE';
    await _destinationRepository.setProvinceStatus(id, nextStatus);
    await loadMetadata();
    await HomeController.instance.loadHomeData();
  }

  Future<void> saveCategory(
    CategoryModel category, {
    required bool isCreate,
  }) async {
    if (isCreate) {
      await _destinationRepository.createCategory(category);
    } else {
      await _destinationRepository.updateCategory(category);
    }
    await loadMetadata();
  }

  Future<void> toggleCategoryStatus(CategoryModel category) async {
    final id = category.categoryId;
    if (id == null) return;
    final nextStatus =
        category.status.toUpperCase() == 'ACTIVE' ? 'INACTIVE' : 'ACTIVE';
    await _destinationRepository.setCategoryStatus(id, nextStatus);
    await loadMetadata();
    await HomeController.instance.loadHomeData();
  }

  /// Lưu voucher và tự gửi thông báo ưu đãi nếu là voucher ACTIVE mới tạo
  /// hoặc vừa chuyển từ INACTIVE -> ACTIVE (còn hạn sử dụng).
  /// Trả về số lượng traveler đã được gửi thông báo.
  Future<int> saveVoucher(
    VoucherModel voucher, {
    required bool isCreate,
  }) async {
    final normalizedCode = voucher.code.trim().toUpperCase();
    final wasActive = !isCreate &&
        _vouchers.any(
          (v) => v.code.toUpperCase() == normalizedCode && v.isActive,
        );
    final effectiveVoucher = voucher.isExpired()
        ? voucher.copyWith(code: normalizedCode, status: 'INACTIVE')
        : voucher.copyWith(code: normalizedCode);

    if (isCreate) {
      await _voucherRepository.createVoucher(effectiveVoucher);
    } else {
      await _voucherRepository.updateVoucher(effectiveVoucher);
    }

    var notifiedCount = 0;
    final shouldBroadcast = effectiveVoucher.isActive &&
        !effectiveVoucher.isExpired() &&
        (isCreate || !wasActive);
    if (shouldBroadcast) {
      try {
        notifiedCount = await _adminRepository.broadcastVoucherNotification(
          effectiveVoucher,
        );
      } catch (error) {
        debugPrint('Không thể gửi thông báo voucher: $error');
      }
    }

    await loadVouchers();
    return notifiedCount;
  }

  Future<void> deleteVoucher(String code) async {
    await _voucherRepository.deleteVoucher(code);
    await loadVouchers();
  }
}
