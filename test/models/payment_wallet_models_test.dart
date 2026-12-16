import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';

void main() {
  group('PaymentModel labels', () {
    test('tên phương thức thân thiện cho admin', () {
      expect(PaymentModel.labelForMethod('WALLET'), 'Ví Du Ký Pay');
      expect(PaymentModel.labelForMethod('CASH'), 'Tiền mặt khi khởi hành');
      expect(
          PaymentModel.labelForMethod('BANK_QR'), 'Chuyển khoản / Quét mã QR');
      expect(
        PaymentModel.labelForMethod('BANK_CARD'),
        'Thẻ ngân hàng / Thẻ quốc tế',
      );
      expect(PaymentModel.labelForMethod('DEMO'), 'Thanh toán mô phỏng');
      expect(PaymentModel.labelForMethod(null), 'Chưa xác định');
    });

    test('trạng thái thanh toán tiếng Việt', () {
      expect(PaymentModel.labelForStatus('SUCCESS'), 'Đã thanh toán');
      expect(PaymentModel.labelForStatus('REFUNDED'), 'Đã hoàn tiền');
      expect(PaymentModel.labelForStatus('PENDING'), 'Chờ thanh toán');
      expect(
        PaymentModel.labelForStatus('CANCELLED'),
        'Đã hủy (không thu tiền)',
      );
      expect(PaymentModel.labelForStatus(null), 'Chưa xác định');
    });
  });

  group('WalletTransactionModel cho thanh toán / hoàn tiền', () {
    test('giao dịch thanh toán đơn mang orderId và hiển thị là tiền ra', () {
      final tx = WalletTransactionModel.fromFirestore('PAY123', {
        'userId': 'uid',
        'type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 3850000,
        'paymentMethod': 'WALLET',
        'orderId': 123,
      });
      expect(tx.isPayment, isTrue);
      expect(tx.isWallet, isTrue);
      expect(tx.isIncoming, isFalse);
      expect(tx.orderId, 123);
      expect(tx.paymentMethodLabel, 'Ví Du Ký Pay');
      expect(tx.toFirestore()['orderId'], 123);
    });

    test('giao dịch hoàn tiền là tiền vào', () {
      final tx = WalletTransactionModel.fromFirestore('REFUND123', {
        'userId': 'uid',
        'type': 'REFUND',
        'status': 'SUCCESS',
        'amount': 3850000,
        'paymentMethod': 'WALLET',
        'orderId': 123,
      });
      expect(tx.isRefund, isTrue);
      expect(tx.isIncoming, isTrue);
      expect(tx.typeLabel, 'Hoàn tiền về ví');
    });

    test('nạp ví không có orderId thì không ghi trường này', () {
      final tx = WalletTransactionModel.fromFirestore('DKPQR1', {
        'userId': 'uid',
        'amount': 100000,
      });
      expect(tx.orderId, isNull);
      expect(tx.toFirestore().containsKey('orderId'), isFalse);
    });
  });

  group('ReviewModel.aiNote', () {
    test('ghi chú AI tách riêng khỏi lý do ẩn của admin', () {
      final review = ReviewModel.fromFirestore('order_9', {
        'destinationId': 1,
        'userId': 'uid',
        'rating': 5,
        'comment': 'Chuyến đi rất tuyệt vời',
        'status': 'PENDING',
        'aiNote': '[AI: Hợp lệ • 98%] Nội dung hợp lệ.',
        'moderationNote': null,
      });
      expect(review.aiNote, contains('Hợp lệ'));
      expect(review.moderationNote, isNull);
      final map = review.toFirestore();
      expect(map['aiNote'], review.aiNote);
      expect(map['moderationNote'], isNull);
    });
  });
}
