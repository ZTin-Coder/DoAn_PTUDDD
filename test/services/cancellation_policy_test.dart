import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/services/cancellation_policy.dart';
import 'package:viet_du_ky/services/tour_capacity_guard.dart';

void main() {
  group('CancellationPolicy', () {
    final departure = DateTime(2026, 12, 20, 0, 0);

    test('hoàn 100% khi đơn chưa duyệt (PENDING)', () {
      final result = CancellationPolicy.evaluate(
        orderStatus: 'PENDING',
        totalAmount: 2000000,
        departureDate: departure,
        now: DateTime(2026, 12, 19, 23, 0),
      );
      expect(result.refundPercent, 100);
      expect(result.refundAmount, 2000000);
    });

    test('đơn đã duyệt tính đúng các mốc >3 ngày, 2-3 ngày, >1 ngày, <=24h', () {
      expect(
        CancellationPolicy.evaluate(
          orderStatus: 'PAID',
          totalAmount: 2000000,
          departureDate: departure,
          now: departure.subtract(const Duration(hours: 73)),
        ).refundPercent,
        75,
      );
      expect(
        CancellationPolicy.evaluate(
          orderStatus: 'PAID',
          totalAmount: 2000000,
          departureDate: departure,
          now: departure.subtract(const Duration(hours: 72)),
        ).refundPercent,
        50,
      );
      expect(
        CancellationPolicy.evaluate(
          orderStatus: 'PAID',
          totalAmount: 2000000,
          departureDate: departure,
          now: departure.subtract(const Duration(hours: 48)),
        ).refundPercent,
        50,
      );
      expect(
        CancellationPolicy.evaluate(
          orderStatus: 'PAID',
          totalAmount: 2000000,
          departureDate: departure,
          now: departure.subtract(const Duration(hours: 36)),
        ).refundPercent,
        25,
      );
      expect(
        CancellationPolicy.evaluate(
          orderStatus: 'PAID',
          totalAmount: 2000000,
          departureDate: departure,
          now: departure.subtract(const Duration(hours: 24)),
        ).refundPercent,
        0,
      );
      expect(
        CancellationPolicy.evaluate(
          orderStatus: 'PAID',
          totalAmount: 2000000,
          departureDate: departure,
          now: departure.subtract(const Duration(hours: 5)),
        ).refundPercent,
        0,
      );
    });

    test('tính đúng số tiền hoàn về Ví và xử lý tiền mặt chưa thu', () {
      final seventyFive = CancellationPolicy.evaluate(
        orderStatus: 'PAID',
        totalAmount: 4000000,
        departureDate: departure,
        now: departure.subtract(const Duration(days: 4)),
      );
      expect(seventyFive.refundPercent, 75);
      expect(seventyFive.refundAmount, 3000000);

      final cash = CancellationPolicy.evaluate(
        orderStatus: 'PENDING',
        totalAmount: 4000000,
        departureDate: departure,
        isCashUncollected: true,
        now: departure.subtract(const Duration(days: 4)),
      );
      expect(cash.isCashUncollected, isTrue);
      expect(cash.refundPercent, 0);
      expect(cash.refundAmount, 0);
    });

    test('parseDepartureDate hỗ trợ dd/MM/yyyy, ISO-8601 và Timestamp', () {
      expect(
        CancellationPolicy.parseDepartureDate('19/12/2026'),
        DateTime(2026, 12, 19),
      );
      expect(
        CancellationPolicy.parseDepartureDate('2026-12-19T00:00:00.000'),
        DateTime(2026, 12, 19),
      );
      final ts = Timestamp.fromDate(DateTime(2026, 12, 19));
      expect(
        CancellationPolicy.parseDepartureDate(ts),
        DateTime(2026, 12, 19),
      );
    });
  });

  group('TourCapacityGuard', () {
    test('cho phép giảm xuống bằng đúng số đã đặt và chặn nếu nhỏ hơn', () {
      expect(
        TourCapacityGuard.resolveRemainingStock(
          newTotalCapacity: 5,
          activeBookedCount: 5,
          label: 'Tổng suất ADULT',
        ),
        0,
      );
      expect(
        TourCapacityGuard.resolveRemainingStock(
          newTotalCapacity: 12,
          activeBookedCount: 5,
          label: 'Tổng suất ADULT',
        ),
        7,
      );
      expect(
        () => TourCapacityGuard.resolveRemainingStock(
          newTotalCapacity: 4,
          activeBookedCount: 5,
          label: 'Tổng suất ADULT',
        ),
        throwsStateError,
      );
    });
  });
}
