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
  });
}
