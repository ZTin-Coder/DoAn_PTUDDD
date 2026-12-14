import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/models/voucher_model.dart';

class VoucherRepository {
  VoucherRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<List<VoucherModel>> getActiveVouchers() async {
    final snapshot = await _firestore
        .collection('vouchers')
        .where('status', isEqualTo: 'ACTIVE')
        .get();
    return snapshot.docs
        .map((doc) => VoucherModel.fromFirestore(doc.id, doc.data()))
        .where((voucher) => voucher.isUsable())
        .toList(growable: false);
  }

  Future<List<VoucherModel>> getAllVouchers() async {
    final snapshot = await _firestore.collection('vouchers').get();
    return snapshot.docs
        .map((doc) => VoucherModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }

  Future<VoucherModel?> getVoucherByCode(String code) async {
    final snapshot =
        await _firestore.collection('vouchers').doc(code.toUpperCase()).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return VoucherModel.fromFirestore(snapshot.id, snapshot.data()!);
  }

  String _validatedCode(VoucherModel voucher) {
    final code = voucher.code.trim().toUpperCase();
    VoucherModel.validate(
      code: code,
      discountAmount: voucher.discountAmount,
      status: voucher.status,
      validFrom: voucher.validFrom,
      validUntil: voucher.validUntil,
    );
    return code;
  }

  Future<void> createVoucher(VoucherModel voucher) async {
    final code = _validatedCode(voucher);
    final ref = _firestore.collection('vouchers').doc(code);
    final data = voucher.toFirestore()
      ..['code'] = code
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (snapshot.exists) throw StateError('Voucher đã tồn tại: $code');
      transaction.set(ref, data);
    });
  }

  Future<void> updateVoucher(VoucherModel voucher) async {
    final code = _validatedCode(voucher);
    final ref = _firestore.collection('vouchers').doc(code);
    final data = voucher.toFirestore()
      ..['code'] = code
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) throw StateError('Không tìm thấy voucher: $code');
      transaction.update(ref, data);
    });
  }
}
