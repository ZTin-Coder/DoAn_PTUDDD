import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/voucher_model.dart';

void main() {
  test('validates Firebase voucher fields', () {
    final from = Timestamp.fromDate(DateTime.utc(2026));
    final until = Timestamp.fromDate(DateTime.utc(2027));

    expect(
      () => VoucherModel.validate(
        code: 'TRAVEL50',
        discountAmount: 50000,
        status: 'ACTIVE',
        validFrom: from,
        validUntil: until,
      ),
      returnsNormally,
    );
    expect(
      () => VoucherModel.validate(
        code: 'TRAVEL50',
        discountAmount: 0,
        status: 'ACTIVE',
        validFrom: from,
        validUntil: until,
      ),
      throwsArgumentError,
    );
    expect(
      () => VoucherModel.validate(
        code: 'TRAVEL50',
        discountAmount: 50000,
        status: 'ACTIVE',
        validFrom: until,
        validUntil: from,
      ),
      throwsArgumentError,
    );
    expect(
      () => VoucherModel.validate(
        code: 'TRAVEL50',
        discountAmount: 50000,
        minOrderAmount: -1,
        status: 'ACTIVE',
        validFrom: from,
        validUntil: until,
      ),
      throwsArgumentError,
    );
  });

  test('checks voucher expiry, usable window, and minOrderAmount', () {
    final from = Timestamp.fromDate(DateTime.utc(2026, 5, 1));
    final until = Timestamp.fromDate(DateTime.utc(2026, 5, 10));
    final voucher = VoucherModel(
      code: 'VIETDUKY20',
      discountAmount: 200000,
      minOrderAmount: 1000000,
      status: 'ACTIVE',
      validFrom: from,
      validUntil: until,
      description: 'Giảm 200k đơn từ 1tr',
    );

    expect(voucher.isNotStarted(DateTime.utc(2026, 4, 30)), isTrue);
    expect(voucher.isUsable(DateTime.utc(2026, 4, 30)), isFalse);

    expect(voucher.isUsable(DateTime.utc(2026, 5, 5)), isTrue);
    expect(voucher.isExpired(DateTime.utc(2026, 5, 5)), isFalse);

    expect(voucher.isExpired(DateTime.utc(2026, 5, 11)), isTrue);
    expect(voucher.isUsable(DateTime.utc(2026, 5, 11)), isFalse);

    expect(voucher.meetsMinOrder(999999), isFalse);
    expect(voucher.meetsMinOrder(1000000), isTrue);
    expect(voucher.meetsMinOrder(1500000), isTrue);
  });

  test('validates and calculates percentage vouchers with optional cap', () {
    final from = Timestamp.fromDate(DateTime.utc(2026, 5, 1));
    final until = Timestamp.fromDate(DateTime.utc(2026, 5, 10));

    expect(
      () => VoucherModel.validate(
        code: 'PCT10',
        discountAmount: 10,
        discountType: VoucherModel.typePercent,
        maxDiscountAmount: 50000,
        status: 'ACTIVE',
        validFrom: from,
        validUntil: until,
      ),
      returnsNormally,
    );
    expect(
      () => VoucherModel.validate(
        code: 'PCT0',
        discountAmount: 0,
        discountType: VoucherModel.typePercent,
        status: 'ACTIVE',
        validFrom: from,
        validUntil: until,
      ),
      throwsArgumentError,
    );
    expect(
      () => VoucherModel.validate(
        code: 'PCT101',
        discountAmount: 101,
        discountType: VoucherModel.typePercent,
        status: 'ACTIVE',
        validFrom: from,
        validUntil: until,
      ),
      throwsArgumentError,
    );
    expect(
      () => VoucherModel.validate(
        code: 'PCT_NEG',
        discountAmount: 10,
        discountType: VoucherModel.typePercent,
        maxDiscountAmount: -1,
        status: 'ACTIVE',
        validFrom: from,
        validUntil: until,
      ),
      throwsArgumentError,
    );

    final capped = VoucherModel(
      code: 'CAP5',
      discountAmount: 10,
      discountType: VoucherModel.typePercent,
      maxDiscountAmount: 5,
      status: 'ACTIVE',
      description: '10% tối đa 5',
      validFrom: from,
      validUntil: until,
    );
    expect(capped.calculateDiscount(100), 5);
    expect(capped.calculateDiscount(30), 3);

    final uncapped = capped.copyWith(maxDiscountAmount: 0);
    expect(uncapped.calculateDiscount(100), 10);
    expect(uncapped.calculateDiscount(250), 25);

    final legacy = VoucherModel.fromFirestore('LEGACY50', {
      'discountAmount': 50000,
      'status': 'ACTIVE',
      'validFrom': from,
      'validUntil': until,
    });
    expect(legacy.discountType, VoucherModel.typeFixed);
    expect(legacy.maxDiscountAmount, 0);
    expect(legacy.calculateDiscount(1000000), 50000);
  });
}
