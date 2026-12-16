import 'package:cloud_firestore/cloud_firestore.dart';

class WalletTransactionModel {
  static const String typeDeposit = 'DEPOSIT';
  static const String typePayment = 'PAYMENT';
  static const String typeRefund = 'REFUND';

  static const String statusPending = 'PENDING';
  static const String statusSuccess = 'SUCCESS';
  static const String statusCancelled = 'CANCELLED';

  static const String methodBankQr = 'BANK_QR';
  static const String methodBankCard = 'BANK_CARD';
  static const String methodWallet = 'WALLET';
  static const String modeDemo = 'DEMO';

  final String id;
  final String transactionCode;
  final String userId;
  final String type; // 'DEPOSIT' | 'PAYMENT' | 'REFUND'
  final String status; // 'PENDING' | 'SUCCESS' | 'CANCELLED'
  final String mode; // 'DEMO'
  final int amount;
  final int fee;
  final String paymentMethod; // 'BANK_QR' | 'BANK_CARD'
  final String paymentMethodLabel;
  final String sourceAccount;
  final String beneficiary;
  final String note;
  final int? orderId; // Đơn liên quan (PAYMENT / REFUND)
  final DateTime? createdAt;
  final DateTime? completedAt;
  final DateTime? updatedAt;

  const WalletTransactionModel({
    required this.id,
    required this.transactionCode,
    required this.userId,
    this.type = typeDeposit,
    this.status = statusPending,
    this.mode = modeDemo,
    required this.amount,
    this.fee = 0,
    this.paymentMethod = methodBankQr,
    String? paymentMethodLabel,
    String? sourceAccount,
    this.beneficiary = 'Việt Du Ký Travel',
    this.note = 'Nạp tiền vào Ví Du Ký Pay',
    this.orderId,
    this.createdAt,
    this.completedAt,
    this.updatedAt,
  })  : paymentMethodLabel = paymentMethodLabel ??
            (paymentMethod == methodBankCard
                ? 'Thẻ ngân hàng / Thẻ quốc tế'
                : 'Chuyển khoản / Quét mã QR'),
        sourceAccount = sourceAccount ??
            (paymentMethod == methodBankCard
                ? 'Thẻ ngân hàng / Thẻ quốc tế'
                : 'Vietcombank • 1029 8888 6868');

  bool get isDeposit => type == typeDeposit;
  bool get isIncoming => type == typeDeposit || type == typeRefund;
  bool get isPending => status == statusPending;
  bool get isSuccess => status == statusSuccess;
  bool get isCancelled => status == statusCancelled;
  bool get isBankQr => paymentMethod == methodBankQr;
  bool get isBankCard => paymentMethod == methodBankCard;
  bool get isWallet => paymentMethod == methodWallet;
  bool get isPayment => type == typePayment;
  bool get isRefund => type == typeRefund;

  static String methodLabelFor(String method) {
    switch (method.toUpperCase()) {
      case methodWallet:
        return 'Ví Du Ký Pay';
      case methodBankCard:
        return 'Thẻ ngân hàng / Thẻ quốc tế';
      case methodBankQr:
        return 'Chuyển khoản / Quét mã QR';
      case 'CASH':
        return 'Tiền mặt khi khởi hành';
      default:
        return method;
    }
  }

  String get statusLabel {
    switch (status) {
      case statusSuccess:
        return 'Thành công';
      case statusCancelled:
        return 'Đã hủy';
      default:
        return 'Đang xử lý';
    }
  }

  String get typeLabel {
    switch (type) {
      case typePayment:
        return 'Thanh toán tour';
      case typeRefund:
        return 'Hoàn tiền về ví';
      default:
        return 'Nạp tiền vào ví';
    }
  }

  static DateTime? _parseTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  factory WalletTransactionModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    final method = (data['paymentMethod'] ?? methodBankQr) as String;
    return WalletTransactionModel(
      id: documentId,
      transactionCode: (data['transactionCode'] ?? documentId) as String,
      userId: (data['userId'] ?? '') as String,
      type: (data['type'] ?? typeDeposit) as String,
      status: (data['status'] ?? statusPending) as String,
      mode: (data['mode'] ?? modeDemo) as String,
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      fee: (data['fee'] as num?)?.toInt() ?? 0,
      paymentMethod: method,
      paymentMethodLabel:
          (data['paymentMethodLabel'] ?? methodLabelFor(method)) as String,
      sourceAccount: data['sourceAccount'] as String?,
      beneficiary: (data['beneficiary'] ?? 'Việt Du Ký Travel') as String,
      note: (data['note'] ?? 'Nạp tiền vào Ví Du Ký Pay') as String,
      orderId: (data['orderId'] as num?)?.toInt(),
      createdAt: _parseTimestamp(data['createdAt']),
      completedAt: _parseTimestamp(data['completedAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'transactionCode': transactionCode,
      'userId': userId,
      'type': type,
      'status': status,
      'mode': mode,
      'amount': amount,
      'fee': fee,
      'paymentMethod': paymentMethod,
      'paymentMethodLabel': paymentMethodLabel,
      'sourceAccount': sourceAccount,
      'beneficiary': beneficiary,
      'note': note,
      if (orderId != null) 'orderId': orderId,
    };
  }

  WalletTransactionModel copyWith({
    String? id,
    String? transactionCode,
    String? userId,
    String? type,
    String? status,
    String? mode,
    int? amount,
    int? fee,
    String? paymentMethod,
    String? paymentMethodLabel,
    String? sourceAccount,
    String? beneficiary,
    String? note,
    int? orderId,
    DateTime? createdAt,
    DateTime? completedAt,
    DateTime? updatedAt,
  }) {
    return WalletTransactionModel(
      id: id ?? this.id,
      transactionCode: transactionCode ?? this.transactionCode,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      status: status ?? this.status,
      mode: mode ?? this.mode,
      amount: amount ?? this.amount,
      fee: fee ?? this.fee,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentMethodLabel: paymentMethodLabel ?? this.paymentMethodLabel,
      sourceAccount: sourceAccount ?? this.sourceAccount,
      beneficiary: beneficiary ?? this.beneficiary,
      note: note ?? this.note,
      orderId: orderId ?? this.orderId,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
