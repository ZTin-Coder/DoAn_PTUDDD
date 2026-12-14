import 'package:cloud_firestore/cloud_firestore.dart';

class VoucherModel {
  final String code;
  final int discountAmount;
  final String status;
  final String description;
  final Timestamp validFrom;
  final Timestamp validUntil;

  const VoucherModel({
    required this.code,
    required this.discountAmount,
    required this.status,
    required this.description,
    required this.validFrom,
    required this.validUntil,
  });

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  static void validate({
    required String code,
    required int discountAmount,
    required String status,
    required Timestamp validFrom,
    required Timestamp validUntil,
  }) {
    if (code.trim().isEmpty ||
        discountAmount <= 0 ||
        (status != 'ACTIVE' && status != 'INACTIVE') ||
        validUntil.toDate().isBefore(validFrom.toDate())) {
      throw ArgumentError('Dữ liệu voucher không hợp lệ.');
    }
  }

  bool isUsable([DateTime? now]) {
    final current = now ?? DateTime.now();
    return isActive &&
        validFrom.toDate().isBefore(current) &&
        validUntil.toDate().isAfter(current);
  }

  factory VoucherModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    return VoucherModel(
      code: (data['code'] ?? documentId) as String,
      discountAmount: (data['discountAmount'] as num?)?.toInt() ?? 0,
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
    return {
      'code': code,
      'discountAmount': discountAmount,
      'status': status,
      'description': description,
      'validFrom': validFrom,
      'validUntil': validUntil,
    };
  }
}
