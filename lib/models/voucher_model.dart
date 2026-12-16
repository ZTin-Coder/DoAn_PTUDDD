import 'package:cloud_firestore/cloud_firestore.dart';

class VoucherModel {
  static const String typeFixed = 'VND';
  static const String typePercent = 'PERCENT';

  final String code;
  final int discountAmount;
  final String discountType;
  final int maxDiscountAmount;
  final int minOrderAmount;
  final String status;
  final String description;
  final Timestamp validFrom;
  final Timestamp validUntil;

  const VoucherModel({
    required this.code,
    required this.discountAmount,
    this.discountType = typeFixed,
    this.maxDiscountAmount = 0,
    this.minOrderAmount = 0,
    required this.status,
    required this.description,
    required this.validFrom,
    required this.validUntil,
  });

  bool get isActive => status.toUpperCase() == 'ACTIVE';
  bool get isPercent => discountType.toUpperCase() == typePercent;

  static String normalizeDiscountType(Object? value) {
    return value is String && value.trim().toUpperCase() == typePercent
        ? typePercent
        : typeFixed;
  }

  static void validate({
    required String code,
    required int discountAmount,
    String discountType = typeFixed,
    int maxDiscountAmount = 0,
    int minOrderAmount = 0,
    required String status,
    required Timestamp validFrom,
    required Timestamp validUntil,
  }) {
    final normalizedType = discountType.trim().toUpperCase();
    final validType = normalizedType == typeFixed || normalizedType == typePercent;
    final validDiscount = normalizedType == typePercent
        ? (discountAmount >= 1 && discountAmount <= 100)
        : discountAmount > 0;

    if (code.trim().isEmpty ||
        !validType ||
        !validDiscount ||
        maxDiscountAmount < 0 ||
        minOrderAmount < 0 ||
        (status != 'ACTIVE' && status != 'INACTIVE') ||
        validUntil.toDate().isBefore(validFrom.toDate())) {
      throw ArgumentError('Dữ liệu voucher không hợp lệ.');
    }
  }

  bool isExpired([DateTime? now]) {
    final current = now ?? DateTime.now();
    return !validUntil.toDate().isAfter(current);
  }

  bool isNotStarted([DateTime? now]) {
    final current = now ?? DateTime.now();
    return validFrom.toDate().isAfter(current);
  }

  bool isUsable([DateTime? now]) {
    final current = now ?? DateTime.now();
    return isActive && !isNotStarted(current) && !isExpired(current);
  }

  /// Kiểm tra đơn hàng có đạt mức tối thiểu (tổng đã gồm VAT) hay không.
  bool meetsMinOrder(num grossOrderTotalWithTax) =>
      grossOrderTotalWithTax >= minOrderAmount;

  /// Tính số tiền được giảm thực tế (VNĐ) theo tổng tiền gồm VAT.
  int calculateDiscount(num grossOrderTotalWithTax) {
    if (grossOrderTotalWithTax <= 0) return 0;
    if (!isPercent) return discountAmount;
    final raw = (grossOrderTotalWithTax * discountAmount / 100).round();
    if (maxDiscountAmount > 0 && raw > maxDiscountAmount) {
      return maxDiscountAmount;
    }
    return raw;
  }

  String formatDiscountLabel(String Function(num) formatCurrency) {
    if (!isPercent) {
      return 'Giảm ${formatCurrency(discountAmount)}';
    }
    if (maxDiscountAmount > 0) {
      return 'Giảm $discountAmount% (tối đa ${formatCurrency(maxDiscountAmount)})';
    }
    return 'Giảm $discountAmount%';
  }

  VoucherModel copyWith({
    String? code,
    int? discountAmount,
    String? discountType,
    int? maxDiscountAmount,
    int? minOrderAmount,
    String? status,
    String? description,
    Timestamp? validFrom,
    Timestamp? validUntil,
  }) {
    return VoucherModel(
      code: code ?? this.code,
      discountAmount: discountAmount ?? this.discountAmount,
      discountType: discountType ?? this.discountType,
      maxDiscountAmount: maxDiscountAmount ?? this.maxDiscountAmount,
      minOrderAmount: minOrderAmount ?? this.minOrderAmount,
      status: status ?? this.status,
      description: description ?? this.description,
      validFrom: validFrom ?? this.validFrom,
      validUntil: validUntil ?? this.validUntil,
    );
  }

  factory VoucherModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    return VoucherModel(
      code: (data['code'] ?? documentId) as String,
      discountAmount: (data['discountAmount'] as num?)?.toInt() ?? 0,
      discountType: normalizeDiscountType(data['discountType']),
      maxDiscountAmount: (data['maxDiscountAmount'] as num?)?.toInt() ?? 0,
      minOrderAmount: (data['minOrderAmount'] as num?)?.toInt() ?? 0,
      status: (data['status'] ?? 'INACTIVE') as String,
      description: (data['description'] ?? '') as String,
      validFrom: data['validFrom'] is Timestamp
          ? data['validFrom'] as Timestamp
          : Timestamp.now(),
      validUntil: data['validUntil'] is Timestamp
          ? data['validUntil'] as Timestamp
          : Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    final normalizedType = normalizeDiscountType(discountType);
    return {
      'code': code,
      'discountAmount': discountAmount,
      'discountType': normalizedType,
      'maxDiscountAmount':
          normalizedType == typePercent ? maxDiscountAmount : 0,
      'minOrderAmount': minOrderAmount,
      'status': status,
      'description': description,
      'validFrom': validFrom,
      'validUntil': validUntil,
    };
  }
}
