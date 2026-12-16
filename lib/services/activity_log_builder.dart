import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';

/// Dựng "Nhật ký hoạt động gần đây" từ dữ liệu thật (đơn hàng, đánh giá).
class ActivityLogBuilder {
  ActivityLogBuilder._();

  static String orderStatusLabel(OrderModel order) {
    if (order.subStatus == 'CANCEL_REQUESTED' && order.status == 'PAID') {
      return 'Yêu cầu hủy / bảo lưu';
    }
    switch (order.status) {
      case 'PENDING':
        return 'Chờ duyệt';
      case 'PAID':
        return 'Đã thanh toán';
      case 'COMPLETED':
        return 'Đã hoàn thành';
      case 'CANCELLED':
        return 'Đã hủy';
      default:
        return order.status;
    }
  }

  static String reviewStatusLabel(String status) {
    switch (status) {
      case 'PENDING':
        return 'Chờ kiểm duyệt';
      case 'VISIBLE':
        return 'Đã duyệt';
      case 'HIDDEN':
        return 'Đã ẩn';
      default:
        return status;
    }
  }

  static DateTime? _time(String updatedAt, String createdAt) =>
      DateTime.tryParse(updatedAt) ?? DateTime.tryParse(createdAt);

  static List<Map<String, dynamic>> build({
    required List<OrderModel> orders,
    required List<ReviewModel> reviews,
    int limit = 10,
  }) {
    final entries = <({DateTime at, Map<String, dynamic> log})>[];

    for (final order in orders) {
      final at = _time(order.updatedAt, order.createdAt);
      if (at == null) continue;
      final who = order.contactName.trim().isEmpty
          ? 'Khách hàng'
          : order.contactName.trim();
      entries.add((
        at: at,
        log: {
          'Action': 'Đơn ${order.orderCode} • ${orderStatusLabel(order)}',
          'Detail': '$who • ${AppFormatters.formatCurrency(order.totalAmount)}',
          'Type': 'order',
        },
      ));
    }

    for (final review in reviews) {
      final at = _time(review.updatedAt, review.createdAt);
      if (at == null) continue;
      final who = (review.userFullName ?? '').trim().isEmpty
          ? 'Lữ khách'
          : review.userFullName!.trim();
      entries.add((
        at: at,
        log: {
          'Action': 'Đánh giá • ${reviewStatusLabel(review.status)}',
          'Detail': '$who • ${review.rating}★ • '
              '${review.destinationName ?? 'Điểm đến #${review.destinationId}'}',
          'Type': 'review',
        },
      ));
    }

    entries.sort((a, b) => b.at.compareTo(a.at));
    return [
      for (final entry in entries.take(limit))
        {...entry.log, 'At': entry.at.toIso8601String()},
    ];
  }
}
