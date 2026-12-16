import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/services/booking_schedule.dart';

class CancellationRefundEstimate {
  final int refundPercent;
  final int refundAmount;
  final String tierTitle;
  final String tierDescription;
  final bool isCashUncollected;

  const CancellationRefundEstimate({
    required this.refundPercent,
    required this.refundAmount,
    required this.tierTitle,
    required this.tierDescription,
    this.isCashUncollected = false,
  });
}

class CancellationPolicy {
  CancellationPolicy._();

  static DateTime? parseDepartureDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    return BookingSchedule.tryParse(raw) ?? DateTime.tryParse(raw);
  }

  /// Tính phần trăm hoàn tiền về Ví Du Ký Pay theo trạng thái đơn và khoảng
  /// thời gian trước giờ khởi hành:
  /// - Chưa duyệt (`PENDING`): hoàn 100%
  /// - Đã duyệt (`PAID`) trước khởi hành > 3 ngày (> 72h): hoàn 75%
  /// - Đã duyệt (`PAID`) trước khởi hành 2–3 ngày (48h–72h): hoàn 50%
  /// - Đã duyệt (`PAID`) trước khởi hành > 1 ngày đến < 2 ngày (> 24h & < 48h): hoàn 25%
  /// - Đã duyệt (`PAID`) trong vòng 24 giờ trước khởi hành (<= 24h): 0%
  static int refundPercentFor({
    required String orderStatus,
    required DateTime? departureDate,
    DateTime? now,
  }) {
    final normalizedStatus = orderStatus.trim().toUpperCase();
    if (normalizedStatus == 'PENDING') return 100;
    if (normalizedStatus != 'PAID') return 0;
    if (departureDate == null) return 0;

    final current = now ?? DateTime.now();
    final remaining = departureDate.difference(current);
    if (remaining > const Duration(hours: 72)) return 75;
    if (remaining >= const Duration(hours: 48)) return 50;
    if (remaining > const Duration(hours: 24)) return 25;
    return 0;
  }

  static CancellationRefundEstimate evaluate({
    required String orderStatus,
    required num totalAmount,
    required Object? departureDate,
    bool isCashUncollected = false,
    DateTime? now,
  }) {
    if (isCashUncollected) {
      return const CancellationRefundEstimate(
        refundPercent: 0,
        refundAmount: 0,
        isCashUncollected: true,
        tierTitle: 'Thanh toán tiền mặt chưa thu',
        tierDescription: 'Đơn sẽ bị hủy và không phát sinh hoàn tiền ví.',
      );
    }

    final parsedDeparture = parseDepartureDate(departureDate);
    final percent = refundPercentFor(
      orderStatus: orderStatus,
      departureDate: parsedDeparture,
      now: now,
    );
    final amount = (totalAmount <= 0 || percent <= 0)
        ? 0
        : (totalAmount * percent / 100).round();

    if (percent == 100) {
      return CancellationRefundEstimate(
        refundPercent: 100,
        refundAmount: amount,
        tierTitle: 'Đơn chưa được duyệt (Chờ duyệt)',
        tierDescription: 'Hoàn 100% số tiền đã thanh toán về Ví Du Ký Pay.',
      );
    }
    if (percent == 75) {
      return CancellationRefundEstimate(
        refundPercent: 75,
        refundAmount: amount,
        tierTitle: 'Hủy trước khởi hành > 3 ngày',
        tierDescription: 'Hoàn 75% số tiền đã thanh toán về Ví Du Ký Pay.',
      );
    }
    if (percent == 50) {
      return CancellationRefundEstimate(
        refundPercent: 50,
        refundAmount: amount,
        tierTitle: 'Hủy trước khởi hành 2 – 3 ngày',
        tierDescription: 'Hoàn 50% số tiền đã thanh toán về Ví Du Ký Pay.',
      );
    }
    if (percent == 25) {
      return CancellationRefundEstimate(
        refundPercent: 25,
        refundAmount: amount,
        tierTitle: 'Hủy trước khởi hành > 1 ngày đến < 2 ngày',
        tierDescription: 'Hoàn 25% số tiền đã thanh toán về Ví Du Ký Pay.',
      );
    }
    return const CancellationRefundEstimate(
      refundPercent: 0,
      refundAmount: 0,
      tierTitle: 'Hủy trong vòng 24 tiếng trước khởi hành',
      tierDescription: 'Không được hoàn tiền theo chính sách của ứng dụng.',
    );
  }
}
