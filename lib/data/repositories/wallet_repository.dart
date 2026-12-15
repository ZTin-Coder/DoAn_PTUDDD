import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';

class WalletRepository {
  WalletRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  static const int minTopUpAmount = 50000;

  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  static String generateTransactionCode(
    String paymentMethod, [
    DateTime? now,
  ]) {
    final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final prefix = paymentMethod == WalletTransactionModel.methodBankCard
        ? 'DKPCARD'
        : 'DKPQR';
    return '$prefix$timestamp';
  }

  Stream<List<WalletTransactionModel>> watchTransactions(String uid) {
    return _firestore
        .collection('walletTransactions')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs
          .map(
            (doc) => WalletTransactionModel.fromFirestore(doc.id, doc.data()),
          )
          .toList(growable: false);
      items.sort((a, b) {
        final aTime = a.createdAt;
        final bTime = b.createdAt;
        if (aTime != null && bTime != null) {
          return bTime.compareTo(aTime);
        }
        if (aTime == null && bTime != null) return -1;
        if (aTime != null && bTime == null) return 1;
        return b.transactionCode.compareTo(a.transactionCode);
      });
      return items;
    });
  }

  Stream<double?> watchWalletBalance(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return (data['walletBalance'] as num?)?.toDouble() ?? 0.0;
    });
  }

  Future<WalletTransactionModel> createPendingTopUp({
    required String uid,
    required int amount,
    required String paymentMethod,
  }) async {
    if (amount < minTopUpAmount) {
      throw ArgumentError('Số tiền nạp tối thiểu là 50.000đ.');
    }
    if (paymentMethod != WalletTransactionModel.methodBankQr &&
        paymentMethod != WalletTransactionModel.methodBankCard) {
      throw ArgumentError('Phương thức nạp ví không hợp lệ.');
    }

    final txCode = generateTransactionCode(paymentMethod);
    final txRef = _firestore.collection('walletTransactions').doc(txCode);
    final txModel = WalletTransactionModel(
      id: txCode,
      transactionCode: txCode,
      userId: uid,
      type: WalletTransactionModel.typeDeposit,
      status: WalletTransactionModel.statusPending,
      mode: WalletTransactionModel.modeDemo,
      amount: amount,
      paymentMethod: paymentMethod,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await txRef.set({
      ...txModel.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return txModel;
  }

  Future<double> confirmTopUp({
    required String uid,
    required String transactionId,
    String? sourceAccount,
  }) async {
    final txRef =
        _firestore.collection('walletTransactions').doc(transactionId);
    final userRef = _firestore.collection('users').doc(uid);
    final notificationId = DateTime.now().microsecondsSinceEpoch;
    final notificationRef =
        _firestore.collection('notifications').doc('$notificationId');

    return _firestore.runTransaction<double>((transaction) async {
      final txSnapshot = await transaction.get(txRef);
      final userSnapshot = await transaction.get(userRef);
      final txData = txSnapshot.data();
      final userData = userSnapshot.data();

      if (!txSnapshot.exists || txData == null) {
        throw StateError('Không tìm thấy giao dịch nạp ví.');
      }
      if (txData['userId'] != uid) {
        throw StateError('Giao dịch không thuộc tài khoản hiện tại.');
      }
      if (txData['type'] != WalletTransactionModel.typeDeposit ||
          txData['mode'] != WalletTransactionModel.modeDemo ||
          txData['status'] != WalletTransactionModel.statusPending) {
        throw StateError('Giao dịch đã được xử lý hoặc không còn hợp lệ.');
      }

      final amount = (txData['amount'] as num?)?.toInt() ?? 0;
      if (amount < minTopUpAmount) {
        throw StateError('Số tiền giao dịch không hợp lệ.');
      }

      if (!userSnapshot.exists || userData == null) {
        throw StateError('Không tìm thấy hồ sơ ví người dùng.');
      }

      final currentBalance = (userData['walletBalance'] as num?)?.round() ?? 0;
      final newBalance = currentBalance + amount;
      final method = (txData['paymentMethod'] ??
          WalletTransactionModel.methodBankQr) as String;
      final methodLabel = (txData['paymentMethodLabel'] ??
          WalletTransactionModel.methodLabelFor(method)) as String;
      final txCode = (txData['transactionCode'] ?? transactionId) as String;
      final resolvedSource =
          sourceAccount != null && sourceAccount.trim().isNotEmpty
              ? sourceAccount.trim()
              : (txData['sourceAccount'] ?? methodLabel) as String;

      transaction.update(txRef, {
        'status': WalletTransactionModel.statusSuccess,
        'sourceAccount': resolvedSource,
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(userRef, {
        'walletBalance': newBalance,
        'lastWalletTxId': transactionId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(notificationRef, {
        'legacyId': notificationId,
        'userId': uid,
        'relatedWalletTxId': transactionId,
        'type': 'system',
        'labelTag': 'Ví Du Ký Pay',
        'title': 'Nạp Ví Du Ký Pay thành công',
        'content':
            'Bạn đã nạp +${AppFormatters.formatCurrency(amount)} qua $methodLabel (DEMO). Mã GD: $txCode.',
        'isRead': false,
        'timeGroup': 'today',
        'createdAt': FieldValue.serverTimestamp(),
      });

      return newBalance.toDouble();
    });
  }

  Future<void> cancelTopUp({
    required String uid,
    required String transactionId,
  }) async {
    final txRef =
        _firestore.collection('walletTransactions').doc(transactionId);

    await _firestore.runTransaction((transaction) async {
      final txSnapshot = await transaction.get(txRef);
      final txData = txSnapshot.data();

      if (!txSnapshot.exists || txData == null) {
        throw StateError('Không tìm thấy giao dịch nạp ví.');
      }
      if (txData['userId'] != uid) {
        throw StateError('Giao dịch không thuộc tài khoản hiện tại.');
      }
      if (txData['status'] != WalletTransactionModel.statusPending) {
        throw StateError('Chỉ có thể hủy giao dịch đang xử lý.');
      }

      transaction.update(txRef, {
        'status': WalletTransactionModel.statusCancelled,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
