import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/review_model.dart';

enum DashboardPeriod { today, week, month, quarter }

extension DashboardPeriodLabel on DashboardPeriod {
  String get label {
    switch (this) {
      case DashboardPeriod.today:
        return 'Hôm nay';
      case DashboardPeriod.week:
        return 'Tuần này';
      case DashboardPeriod.month:
        return 'Tháng này';
      case DashboardPeriod.quarter:
        return 'Quý này';
    }
  }
}

class DashboardStats {
  final double revenue;
  final int totalOrders;
  final int totalGuests;
  final int pendingCount;
  final int completedCount;
  final int paidCount;
  final int cancelledCount;

  /// `null` khi chưa có đánh giá nào được hiển thị.
  final double? avgRating;
  final int ratingCount;

  /// Doanh thu 7 ngày gần nhất (cũ -> mới), đơn vị đồng.
  final List<double> dailyRevenue;
  final List<DateTime> dailyDates;

  const DashboardStats({
    required this.revenue,
    required this.totalOrders,
    required this.totalGuests,
    required this.pendingCount,
    required this.completedCount,
    required this.paidCount,
    required this.cancelledCount,
    required this.avgRating,
    required this.ratingCount,
    required this.dailyRevenue,
    required this.dailyDates,
  });

  /// Tỷ lệ chuyến đã hoàn thành trên các đơn đã thanh toán (0..1).
  double get completionRate {
    final base = completedCount + paidCount;
    return base == 0 ? 0 : completedCount / base;
  }
}

/// Tính số liệu Dashboard từ dữ liệu thật (thuần logic để kiểm thử).
class DashboardCalculator {
  DashboardCalculator._();

  static DateTime periodStart(DashboardPeriod period, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (period) {
      case DashboardPeriod.today:
        return today;
      case DashboardPeriod.week:
        // Tuần bắt đầu từ thứ Hai.
        return today.subtract(Duration(days: today.weekday - 1));
      case DashboardPeriod.month:
        return DateTime(now.year, now.month, 1);
      case DashboardPeriod.quarter:
        return DateTime(now.year, ((now.month - 1) ~/ 3) * 3 + 1, 1);
    }
  }

  static bool _isRevenue(OrderModel order) =>
      order.status == 'PAID' || order.status == 'COMPLETED';

  static DashboardStats compute({
    required List<OrderModel> orders,
    required List<ReviewModel> reviews,
    required DashboardPeriod period,
    required DateTime now,
  }) {
    final start = periodStart(period, now);
    final today = DateTime(now.year, now.month, now.day);
    final inPeriod = <OrderModel>[];
    final dailyDates = [
      for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
    ];
    final dailyRevenue = List<double>.filled(7, 0);

    for (final order in orders) {
      final created = DateTime.tryParse(order.createdAt)?.toLocal();
      if (created == null) continue;
      if (!created.isBefore(start)) inPeriod.add(order);
      if (_isRevenue(order)) {
        final day = DateTime(created.year, created.month, created.day);
        final index = dailyDates.indexOf(day);
        if (index >= 0) dailyRevenue[index] += order.totalAmount;
      }
    }

    final visible = reviews.where((r) => r.status == 'VISIBLE').toList();
    final ratingSum = visible.fold<int>(0, (sum, r) => sum + r.rating);

    return DashboardStats(
      revenue: inPeriod
          .where(_isRevenue)
          .fold<double>(0, (sum, o) => sum + o.totalAmount),
      totalOrders: inPeriod.length,
      totalGuests: inPeriod
          .where(_isRevenue)
          .fold<int>(0, (sum, o) => sum + o.totalGuests),
      pendingCount: orders.where((o) => o.status == 'PENDING').length,
      completedCount: inPeriod.where((o) => o.status == 'COMPLETED').length,
      paidCount: inPeriod.where((o) => o.status == 'PAID').length,
      cancelledCount: inPeriod.where((o) => o.status == 'CANCELLED').length,
      avgRating: visible.isEmpty ? null : ratingSum / visible.length,
      ratingCount: visible.length,
      dailyRevenue: dailyRevenue,
      dailyDates: dailyDates,
    );
  }

  static String weekdayLabel(DateTime date) {
    const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    return labels[date.weekday - 1];
  }
}
