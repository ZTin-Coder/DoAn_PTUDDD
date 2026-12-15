import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:viet_du_ky/data/repositories/wallet_repository.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';

class WalletController extends ChangeNotifier {
  static final WalletController instance = WalletController._internal();
  WalletController._internal();

  final WalletRepository _repository = WalletRepository();

  List<WalletTransactionModel> _transactions = [];
  String _selectedFilter = 'all';
  String? _loadedUid;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  StreamSubscription<List<WalletTransactionModel>>? _txSubscription;
  StreamSubscription<double?>? _balanceSubscription;

  List<WalletTransactionModel> get allTransactions =>
      _loadedUid == AuthController.instance.currentUser?.firebaseUid
          ? _transactions
          : const [];

  List<WalletTransactionModel> get transactions {
    final items = allTransactions;
    if (_selectedFilter == 'all') return items;
    return items
        .where((item) => item.status == _selectedFilter)
        .toList(growable: false);
  }

  String get selectedFilter => _selectedFilter;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  void setFilter(String filter) {
    if (_selectedFilter == filter) return;
    _selectedFilter = filter;
    notifyListeners();
  }

  Future<void> watchWalletData() async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) {
      _transactions = [];
      _loadedUid = null;
      _selectedFilter = 'all';
      await cancelRealtime();
      _isLoading = false;
      notifyListeners();
      return;
    }

    if (_loadedUid == uid &&
        _txSubscription != null &&
        _balanceSubscription != null) {
      return;
    }

    if (_loadedUid != uid) {
      _transactions = [];
      _selectedFilter = 'all';
      _loadedUid = uid;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await cancelRealtime();

    _txSubscription = _repository.watchTransactions(uid).listen(
      (items) {
        if (AuthController.instance.currentUser?.firebaseUid != uid) return;
        _transactions = items;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = error is FirebaseException
            ? 'Không thể tải lịch sử ví (${error.code}).'
            : 'Không thể tải lịch sử giao dịch ví.';
        notifyListeners();
      },
    );

    _balanceSubscription = _repository.watchWalletBalance(uid).listen(
      (balance) {
        if (balance == null) return;
        if (AuthController.instance.currentUser?.firebaseUid != uid) return;
        AuthController.instance.updateLocalWalletBalance(balance);
      },
      onError: (_) {},
    );
  }

  Future<WalletTransactionModel> createPendingTopUp({
    required int amount,
    required String paymentMethod,
  }) async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) {
      throw StateError('Vui lòng đăng nhập để nạp tiền vào Ví Du Ký Pay.');
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await watchWalletData();
      return await _repository.createPendingTopUp(
        uid: uid,
        amount: amount,
        paymentMethod: paymentMethod,
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<double> confirmTopUp({
    required String transactionId,
    String? sourceAccount,
  }) async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) {
      throw StateError('Vui lòng đăng nhập để xác nhận giao dịch.');
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newBalance = await _repository.confirmTopUp(
        uid: uid,
        transactionId: transactionId,
        sourceAccount: sourceAccount,
      );
      AuthController.instance.updateLocalWalletBalance(newBalance);
      return newBalance;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> cancelTopUp(String transactionId) async {
    final uid = AuthController.instance.currentUser?.firebaseUid;
    if (uid == null) {
      throw StateError('Vui lòng đăng nhập để hủy giao dịch.');
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.cancelTopUp(
        uid: uid,
        transactionId: transactionId,
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> cancelRealtime() async {
    await _txSubscription?.cancel();
    _txSubscription = null;
    await _balanceSubscription?.cancel();
    _balanceSubscription = null;
  }
}
