import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/services/cancellation_policy.dart';
import 'package:viet_du_ky/services/loyalty_service.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';

/// Dữ liệu cần đọc (trong transaction) trước khi hoàn tiền / hoàn điểm cho
/// một đơn bị hủy. Mọi thao tác đọc phải xong trước khi ghi.
class RefundContext {
  final String uid;
  final int orderId;
  final String orderCode;
  final DocumentReference<Map<String, dynamic>> userRef;
  final Map<String, dynamic>? userData;
  final DocumentReference<Map<String, dynamic>> walletTxRef;
  final bool walletTxExists;
  final int walletRefund;
  final int pointsRefund;
  final int sourceRefund;
  final int refundPercent;
  final bool policyZeroRefund;
  final bool cashUncollected;

  const RefundContext({
    required this.uid,
    required this.orderId,
    required this.orderCode,
    required this.userRef,
    required this.userData,
    required this.walletTxRef,
    required this.walletTxExists,
    required this.walletRefund,
    required this.pointsRefund,
    this.sourceRefund = 0,
    this.refundPercent = 100,
    this.policyZeroRefund = false,
    this.cashUncollected = false,
  });

  bool get hasWalletRefund => walletRefund > 0 && !walletTxExists;
  bool get hasPointsRefund => pointsRefund > 0;
}

/// Quy tắc thanh toán bằng Ví Du Ký Pay, đổi điểm và hoàn tiền dùng chung cho
/// luồng Traveler tự hủy và Admin hủy.
class OrderSettlement {
  OrderSettlement._();

  static String walletPaymentTxId(int orderId) => 'PAY$orderId';
  static String walletRefundTxId(int orderId) => 'REFUND$orderId';

  static bool isWalletOrder(Map<String, dynamic> orderData) {
    final method =
        (orderData['paymentMethod'] ?? orderData['paymentMode'] ?? '')
            .toString()
            .toUpperCase();
    return method == WalletTransactionModel.methodWallet;
  }

  static bool isCashOrder(Map<String, dynamic> orderData) {
    final method =
        (orderData['paymentMethod'] ?? orderData['paymentMode'] ?? '')
            .toString()
            .toUpperCase();
    return method == 'CASH';
  }

  /// Bước ĐỌC. [refundMoney] = false khi đơn chuyển thành phiếu bảo lưu cọc
  /// (tiền được giữ lại, chỉ hoàn điểm đã dùng).
  /// Khi [applyCancellationPolicy] = true (Traveler tự hủy), áp dụng % hoàn tiền
  /// theo mốc thời gian trước giờ khởi hành và hoàn về Ví Du Ký Pay.
  static Future<RefundContext> loadRefundContext(
    Transaction tx,
    FirebaseFirestore firestore, {
    required Map<String, dynamic> orderData,
    required int orderId,
    bool refundMoney = true,
    bool applyCancellationPolicy = false,
    DateTime? now,
  }) async {
    final uid = orderData['userId'] as String;
    final userRef = firestore.collection('users').doc(uid);
    final walletTxRef = firestore
        .collection('walletTransactions')
        .doc(walletRefundTxId(orderId));
    final isCash = isCashOrder(orderData);
    final rawTotal = (orderData['totalAmount'] as num?)?.round() ?? 0;
    final rawPoints = (orderData['pointsUsed'] as num?)?.toInt() ?? 0;

    late final int walletRefund;
    late final int pointsRefund;
    late final int sourceRefund;
    late final int refundPercent;
    late final bool policyZeroRefund;

    if (applyCancellationPolicy && refundMoney && !isCash) {
      final estimate = CancellationPolicy.evaluate(
        orderStatus: (orderData['status'] ?? '').toString(),
        totalAmount: rawTotal,
        departureDate: orderData['visitDate'] ?? orderData['bookingDate'],
        now: now,
      );
      walletRefund = estimate.refundAmount;
      sourceRefund = 0;
      refundPercent = estimate.refundPercent;
      pointsRefund = estimate.refundPercent > 0 ? rawPoints : 0;
      policyZeroRefund = estimate.refundPercent == 0;
    } else {
      walletRefund =
          refundMoney && isWalletOrder(orderData) ? rawTotal : 0;
      pointsRefund = rawPoints;
      // Thanh toán bằng QR/thẻ mô phỏng: không có số dư ví để cộng, tiền được
      // hoàn về phương thức ban đầu (payments.status = REFUNDED).
      sourceRefund = refundMoney && !isWalletOrder(orderData) && !isCash
          ? rawTotal
          : 0;
      refundPercent = refundMoney ? 100 : 0;
      policyZeroRefund = false;
    }

    Map<String, dynamic>? userData;
    var walletTxExists = false;
    if (walletRefund > 0 || pointsRefund > 0) {
      userData = (await tx.get(userRef)).data();
      if (walletRefund > 0) {
        walletTxExists = (await tx.get(walletTxRef)).exists;
      }
    }
    return RefundContext(
      uid: uid,
      orderId: orderId,
      orderCode: (orderData['orderCode'] ?? '#$orderId').toString(),
      userRef: userRef,
      userData: userData,
      walletTxRef: walletTxRef,
      walletTxExists: walletTxExists,
      walletRefund: walletRefund,
      pointsRefund: pointsRefund,
      sourceRefund: sourceRefund,
      refundPercent: refundPercent,
      policyZeroRefund: policyZeroRefund,
      cashUncollected: isCash,
    );
  }

  /// Bước GHI. Trả về đoạn mô tả để ghép vào nội dung thông báo cho khách.
  static String applyRefund(Transaction tx, RefundContext ctx) {
    final baseNote = ctx.cashUncollected
        ? 'Đơn thanh toán tiền mặt chưa thu tiền nên không phát sinh hoàn tiền.'
        : (ctx.policyZeroRefund
            ? 'Hủy trong vòng 24 giờ trước khởi hành nên không được hoàn tiền theo chính sách.'
            : (ctx.sourceRefund > 0
                ? 'Đã hoàn ${AppFormatters.formatCurrency(ctx.sourceRefund)} về phương thức thanh toán ban đầu (mô phỏng).'
                : ''));
    final data = ctx.userData;
    if (data == null) return baseNote;
    final updates = <String, dynamic>{};
    final notes = <String>[if (baseNote.isNotEmpty) baseNote];

    if (ctx.hasWalletRefund) {
      final balance = (data['walletBalance'] as num?)?.round() ?? 0;
      updates['walletBalance'] = balance + ctx.walletRefund;
      updates['lastWalletTxId'] = ctx.walletTxRef.id;
      tx.set(ctx.walletTxRef, {
        'transactionCode': ctx.walletTxRef.id,
        'userId': ctx.uid,
        'type': WalletTransactionModel.typeRefund,
        'status': WalletTransactionModel.statusSuccess,
        'mode': WalletTransactionModel.modeDemo,
        'amount': ctx.walletRefund,
        'fee': 0,
        'paymentMethod': WalletTransactionModel.methodWallet,
        'paymentMethodLabel': 'Ví Du Ký Pay',
        'sourceAccount': 'Ví Du Ký Pay',
        'beneficiary': 'Việt Du Ký Travel',
        'note': ctx.refundPercent < 100
            ? 'Hoàn ${ctx.refundPercent}% đơn ${ctx.orderCode} về Ví Du Ký Pay theo chính sách hủy tour'
            : 'Hoàn tiền đơn ${ctx.orderCode} về Ví Du Ký Pay',
        'orderId': ctx.orderId,
        'createdAt': FieldValue.serverTimestamp(),
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      notes.add(
        ctx.refundPercent < 100
            ? 'Đã hoàn ${ctx.refundPercent}% (${AppFormatters.formatCurrency(ctx.walletRefund)}) về Ví Du Ký Pay theo chính sách hủy tour.'
            : 'Đã hoàn 100% (${AppFormatters.formatCurrency(ctx.walletRefund)}) về Ví Du Ký Pay.',
      );
    }
    if (ctx.hasPointsRefund) {
      final points =
          ((data['rewardPoints'] as num?)?.toInt() ?? 0) + ctx.pointsRefund;
      updates['rewardPoints'] = points;
      updates['memberTier'] = LoyaltyService.resolveTier(
        data['memberTier'] as String?,
        points,
      );
      updates['lastRefundOrderId'] = ctx.orderId;
      notes.add('Đã hoàn ${ctx.pointsRefund} điểm Ký Sự.');
    }
    if (updates.isNotEmpty) {
      updates['updatedAt'] = FieldValue.serverTimestamp();
      tx.update(ctx.userRef, updates);
    }
    return notes.join(' ');
  }
}
