import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentModel {
  static const String methodCash = 'CASH';

  final int? paymentId;
  final int orderId;
  final String? firebaseUid;
  final String paymentMethod; // 'VNPAY' | 'MOMO' | 'CREDIT_CARD' | 'CASH'
  final double amount;
  final String? transactionId;
  final String status; // 'PENDING' | 'SUCCESS' | 'FAILED' | 'REFUNDED'
  final String? paymentDate;

  const PaymentModel({
    this.paymentId,
    required this.orderId,
    this.firebaseUid,
    required this.paymentMethod,
    required this.amount,
    this.transactionId,
    this.status = 'PENDING',
    this.paymentDate,
  });

  String get displayMethodName => labelForMethod(paymentMethod);

  static String labelForMethod(String? method) {
    final value = (method ?? '').trim();
    switch (value.toUpperCase()) {
      case 'WALLET':
        return 'Ví Du Ký Pay';
      case 'CASH':
        return 'Tiền mặt khi khởi hành';
      case 'DEMO':
        return 'Thanh toán mô phỏng';
      case 'VNPAY':
        return 'VNPAY-QR / Thẻ ATM';
      case 'CREDIT_CARD':
        return 'Thẻ Visa, Master, JCB';
      case 'MOMO':
        return 'Ví MoMo / Apple Pay';
      case 'BANK_QR':
        return 'Chuyển khoản / Quét mã QR';
      case 'BANK_CARD':
        return 'Thẻ ngân hàng / Thẻ quốc tế';
      default:
        return value.isEmpty ? 'Chưa xác định' : value;
    }
  }

  static String labelForStatus(String? status) {
    switch ((status ?? '').toUpperCase()) {
      case 'SUCCESS':
        return 'Đã thanh toán';
      case 'REFUNDED':
        return 'Đã hoàn tiền';
      case 'PENDING':
        return 'Chờ thanh toán';
      case 'CANCELLED':
        return 'Đã hủy (không thu tiền)';
      case 'FAILED':
        return 'Thất bại';
      default:
        return 'Chưa xác định';
    }
  }

  factory PaymentModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    final paymentDate = data['paymentDate'];
    final createdAt = data['createdAt'];
    return PaymentModel(
      paymentId: int.tryParse(documentId),
      orderId: (data['orderId'] as num?)?.toInt() ?? 0,
      firebaseUid: data['userId'] as String?,
      paymentMethod: (data['paymentMethod'] ?? 'DEMO') as String,
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      transactionId: data['transactionId'] as String?,
      status: (data['status'] ?? 'PENDING') as String,
      paymentDate: paymentDate is Timestamp
          ? paymentDate.toDate().toIso8601String()
          : createdAt is Timestamp
              ? createdAt.toDate().toIso8601String()
              : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'orderId': orderId,
      'userId': firebaseUid,
      'paymentMethod': paymentMethod,
      'amount': amount.round(),
      'transactionId': transactionId,
      'mode': 'DEMO',
      'status': status,
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      paymentId: map['PaymentID'] as int?,
      orderId: (map['OrderID'] as num).toInt(),
      paymentMethod: (map['PaymentMethod'] ?? 'CASH') as String,
      amount: (map['Amount'] as num).toDouble(),
      transactionId: map['TransactionID'] as String?,
      status: (map['Status'] ?? 'PENDING') as String,
      paymentDate: map['PaymentDate'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (paymentId != null) 'PaymentID': paymentId,
      'OrderID': orderId,
      'PaymentMethod': paymentMethod,
      'Amount': amount,
      'TransactionID': transactionId,
      'Status': status,
      'PaymentDate': paymentDate,
    };
  }
}
