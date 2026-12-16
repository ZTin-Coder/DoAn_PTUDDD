import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/services/activity_log_builder.dart';
import 'package:viet_du_ky/services/dashboard_stats.dart';

OrderModel _order({
  required String status,
  required DateTime created,
  double total = 1000000,
  int adults = 2,
  int children = 0,
  String subStatus = 'NONE',
  String name = 'Khách A',
}) =>
    OrderModel(
      userId: 0,
      totalAmount: total,
      bookingDate: '',
      status: status,
      subStatus: subStatus,
      createdAt: created.toIso8601String(),
      updatedAt: created.toIso8601String(),
      orderCode: '#BK-${created.millisecondsSinceEpoch % 9000}',
      destinationId: 1,
      adultCount: adults,
      childCount: children,
      contactName: name,
      contactPhone: '0',
      contactEmail: 'a@a.a',
    );

ReviewModel _review(String status, int rating, {String? at}) => ReviewModel(
      destinationId: 1,
      userId: 0,
      rating: rating,
      comment: 'Rất đáng nhớ chuyến đi này',
      status: status,
      createdAt: at ?? '2026-12-10T08:00:00.000',
      updatedAt: at ?? '2026-12-10T08:00:00.000',
    );

void main() {
  // Thứ Tư 16/12/2026 10:00.
  final now = DateTime(2026, 12, 16, 10);

  group('DashboardCalculator.periodStart', () {
    test('mỗi kỳ bắt đầu đúng mốc', () {
      expect(DashboardCalculator.periodStart(DashboardPeriod.today, now),
          DateTime(2026, 12, 16));
      // Tuần bắt đầu thứ Hai 14/12/2026.
      expect(DashboardCalculator.periodStart(DashboardPeriod.week, now),
          DateTime(2026, 12, 14));
      expect(DashboardCalculator.periodStart(DashboardPeriod.month, now),
          DateTime(2026, 12, 1));
      expect(DashboardCalculator.periodStart(DashboardPeriod.quarter, now),
          DateTime(2026, 10, 1));
    });
  });

  group('DashboardCalculator.compute', () {
    final orders = [
      _order(status: 'PAID', created: DateTime(2026, 12, 16, 8), total: 2000000),
      _order(
          status: 'COMPLETED',
          created: DateTime(2026, 12, 15, 9),
          total: 3000000,
          adults: 2,
          children: 1),
      _order(status: 'CANCELLED', created: DateTime(2026, 12, 15, 9)),
      _order(status: 'PENDING', created: DateTime(2026, 12, 2, 9)),
      _order(status: 'PAID', created: DateTime(2026, 11, 20, 9), total: 500000),
    ];

    test('lọc theo kỳ và chỉ tính doanh thu đơn PAID/COMPLETED', () {
      final today = DashboardCalculator.compute(
        orders: orders,
        reviews: const [],
        period: DashboardPeriod.today,
        now: now,
      );
      expect(today.revenue, 2000000);
      expect(today.totalOrders, 1);

      final month = DashboardCalculator.compute(
        orders: orders,
        reviews: const [],
        period: DashboardPeriod.month,
        now: now,
      );
      expect(month.revenue, 5000000);
      expect(month.totalOrders, 4);
      expect(month.totalGuests, 5); // 2 + (2 + 1)
      expect(month.cancelledCount, 1);
      expect(month.completedCount, 1);
      expect(month.paidCount, 1);
      expect(month.completionRate, closeTo(0.5, 1e-9));

      final quarter = DashboardCalculator.compute(
        orders: orders,
        reviews: const [],
        period: DashboardPeriod.quarter,
        now: now,
      );
      // Đơn tháng 11 nằm trong quý IV (từ 1/10).
      expect(quarter.revenue, 5500000);
    });

    test('đơn chờ duyệt đếm toàn bộ, không phụ thuộc kỳ', () {
      final today = DashboardCalculator.compute(
        orders: orders,
        reviews: const [],
        period: DashboardPeriod.today,
        now: now,
      );
      expect(today.pendingCount, 1);
    });

    test('biểu đồ 7 ngày dùng doanh thu thật theo ngày', () {
      final stats = DashboardCalculator.compute(
        orders: orders,
        reviews: const [],
        period: DashboardPeriod.month,
        now: now,
      );
      expect(stats.dailyDates, hasLength(7));
      expect(stats.dailyDates.last, DateTime(2026, 12, 16));
      expect(stats.dailyRevenue.last, 2000000);
      expect(stats.dailyRevenue[5], 3000000); // 15/12
      expect(stats.dailyRevenue.first, 0);
      expect(DashboardCalculator.weekdayLabel(DateTime(2026, 12, 14)), 'T2');
      expect(DashboardCalculator.weekdayLabel(DateTime(2026, 12, 20)), 'CN');
    });

    test('điểm đánh giá trung bình chỉ tính đánh giá VISIBLE', () {
      final stats = DashboardCalculator.compute(
        orders: const [],
        reviews: [
          _review('VISIBLE', 5),
          _review('VISIBLE', 4),
          _review('HIDDEN', 1),
          _review('PENDING', 1),
        ],
        period: DashboardPeriod.month,
        now: now,
      );
      expect(stats.avgRating, closeTo(4.5, 1e-9));
      expect(stats.ratingCount, 2);
    });

    test('không có đánh giá thì avgRating là null (không bịa 4.9)', () {
      final stats = DashboardCalculator.compute(
        orders: const [],
        reviews: const [],
        period: DashboardPeriod.month,
        now: now,
      );
      expect(stats.avgRating, isNull);
      expect(stats.completionRate, 0);
      expect(stats.revenue, 0);
    });
  });

  group('ActivityLogBuilder', () {
    test('trộn đơn và đánh giá, mới nhất trước, giới hạn số dòng', () {
      final logs = ActivityLogBuilder.build(
        orders: [
          _order(status: 'COMPLETED', created: DateTime(2026, 12, 15, 9)),
          _order(
              status: 'PAID',
              created: DateTime(2026, 12, 10, 9),
              subStatus: 'CANCEL_REQUESTED'),
        ],
        reviews: [
          _review('HIDDEN', 2, at: '2026-12-16T07:00:00.000'),
        ],
        limit: 2,
      );
      expect(logs, hasLength(2));
      expect(logs.first['Action'], contains('Đánh giá'));
      expect(logs.first['Action'], contains('Đã ẩn'));
      expect(logs.last['Action'], contains('Đã hoàn thành'));
    });

    test('đơn yêu cầu hủy được gắn nhãn riêng', () {
      final logs = ActivityLogBuilder.build(
        orders: [
          _order(
              status: 'PAID',
              created: DateTime(2026, 12, 10),
              subStatus: 'CANCEL_REQUESTED'),
        ],
        reviews: const [],
      );
      expect(logs.single['Action'], contains('Yêu cầu hủy'));
    });

    test('bỏ qua bản ghi chưa có thời gian hợp lệ', () {
      final logs = ActivityLogBuilder.build(
        orders: [
          OrderModel(
            userId: 0,
            totalAmount: 1,
            bookingDate: '',
            createdAt: '',
            updatedAt: '',
            orderCode: '#X',
            destinationId: 1,
            contactName: '',
            contactPhone: '',
            contactEmail: '',
          ),
        ],
        reviews: const [],
      );
      expect(logs, isEmpty);
    });
  });
}
