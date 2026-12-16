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

  Stream<List<VoucherModel>> watchActiveVouchers() {
    return _firestore
        .collection('vouchers')
        .where('status', isEqualTo: 'ACTIVE')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => VoucherModel.fromFirestore(doc.id, doc.data()))
              .where((voucher) => voucher.isUsable())
              .toList(growable: false),
        );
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

  /// Tự động chuyển các voucher đã hết hạn (quá validUntil) về INACTIVE.
  Future<int> deactivateExpiredVouchers([DateTime? now]) async {
    final current = now ?? DateTime.now();
    final snapshot = await _firestore
        .collection('vouchers')
        .where('status', isEqualTo: 'ACTIVE')
        .get();
    final expiredRefs = <DocumentReference<Map<String, dynamic>>>[];
    for (final doc in snapshot.docs) {
      final voucher = VoucherModel.fromFirestore(doc.id, doc.data());
      if (voucher.isExpired(current)) {
        expiredRefs.add(doc.reference);
      }
    }
    if (expiredRefs.isEmpty) return 0;

    for (var i = 0; i < expiredRefs.length; i += 400) {
      final end = (i + 400 > expiredRefs.length) ? expiredRefs.length : i + 400;
      final batch = _firestore.batch();
      for (final ref in expiredRefs.sublist(i, end)) {
        batch.update(ref, {
          'status': 'INACTIVE',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
    return expiredRefs.length;
  }

  String _validatedCode(VoucherModel voucher) {
    final code = voucher.code.trim().toUpperCase();
    VoucherModel.validate(
      code: code,
      discountAmount: voucher.discountAmount,
      discountType: voucher.discountType,
      maxDiscountAmount: voucher.maxDiscountAmount,
      minOrderAmount: voucher.minOrderAmount,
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

  Future<void> deleteVoucher(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) return;
    await _firestore.collection('vouchers').doc(normalized).delete();
  }
}
