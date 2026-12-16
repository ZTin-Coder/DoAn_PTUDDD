import 'package:viet_du_ky/models/order_model.dart';

/// Bộ lọc tab ở màn Quản lý đơn của Admin. Mã tab (`code`) là giá trị UI,
/// không trùng với `order.status`, nên cần ánh xạ riêng.
class AdminOrderFilter {
  AdminOrderFilter._();

  static const String all = 'all';
  static const String pending = 'pending';
  static const String paid = 'paid';
  static const String completed = 'checkedin';
  static const String cancelled = 'cancel';

  static bool matches(String code, OrderModel order) {
    final status = order.status.toUpperCase();
    final subStatus = order.subStatus.toUpperCase();
    switch (code.toLowerCase()) {
      case all:
        return true;
      case pending:
        return status == 'PENDING';
      case paid:
        return status == 'PAID' && subStatus != 'CANCEL_REQUESTED';
      case completed:
        return status == 'COMPLETED';
      case cancelled:
        return status == 'CANCELLED' || subStatus == 'CANCEL_REQUESTED';
      default:
        // Tương thích ngược: cho phép truyền thẳng giá trị status.
        return status == code.toUpperCase();
    }
  }
}
