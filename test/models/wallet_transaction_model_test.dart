import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/data/repositories/wallet_repository.dart';
import 'package:viet_du_ky/models/notification_model.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/screens/wallet/wallet_payment_simulation_view.dart';
import 'package:viet_du_ky/screens/wallet/wallet_top_up_sheet.dart';

void main() {
  test('maps Firestore wallet transaction fields for BANK_QR and BANK_CARD',
      () {
    final created = Timestamp.fromDate(DateTime.utc(2026, 12, 15, 10, 30));
    final qrTx = WalletTransactionModel.fromFirestore('DKPQR1765794600000', {
      'transactionCode': 'DKPQR1765794600000',
      'userId': 'uid-1',
      'type': 'DEPOSIT',
      'status': 'PENDING',
      'mode': 'DEMO',
      'amount': 500000,
      'fee': 0,
      'paymentMethod': 'BANK_QR',
      'beneficiary': 'Việt Du Ký Travel',
      'note': 'Nạp tiền vào Ví Du Ký Pay',
      'createdAt': created,
    });

    expect(qrTx.id, 'DKPQR1765794600000');
    expect(qrTx.mode, 'DEMO');
    expect(qrTx.isBankQr, isTrue);
    expect(qrTx.paymentMethodLabel, 'Chuyển khoản / Quét mã QR');
    expect(qrTx.isPending, isTrue);
    expect(qrTx.statusLabel, 'Đang xử lý');
    expect(
      qrTx.copyWith(status: WalletTransactionModel.statusSuccess).statusLabel,
      'Thành công',
    );
    expect(
      qrTx.copyWith(status: WalletTransactionModel.statusCancelled).statusLabel,
      'Đã hủy',
    );

    final cardTx = WalletTransactionModel(
      id: 'DKPCARD1',
      transactionCode: 'DKPCARD1',
      userId: 'uid-1',
      amount: 1000000,
      paymentMethod: WalletTransactionModel.methodBankCard,
    );
    expect(cardTx.isBankCard, isTrue);
    expect(cardTx.paymentMethodLabel, 'Thẻ ngân hàng / Thẻ quốc tế');
    expect(cardTx.toFirestore()['mode'], 'DEMO');
  });

  test('generates BANK_QR and BANK_CARD transaction codes', () {
    final dt = DateTime.utc(2026, 12, 15, 10, 30);
    expect(
      WalletRepository.generateTransactionCode(
        WalletTransactionModel.methodBankQr,
        dt,
      ),
      'DKPQR${dt.millisecondsSinceEpoch}',
    );
    expect(
      WalletRepository.generateTransactionCode(
        WalletTransactionModel.methodBankCard,
        dt,
      ),
      'DKPCARD${dt.millisecondsSinceEpoch}',
    );
  });

  test('validates and formats top-up amounts and card inputs', () {
    expect(WalletTopUpSheet.parseFormattedAmount('1.500.000'), 1500000);
    expect(WalletTopUpSheet.validateAmount(0), isNotNull);
    expect(WalletTopUpSheet.validateAmount(49000), isNotNull);
    expect(WalletTopUpSheet.validateAmount(50000), isNull);

    final amountFormatter = ThousandsSeparatorInputFormatter();
    final formattedAmount = amountFormatter.formatEditUpdate(
      const TextEditingValue(text: '10000'),
      const TextEditingValue(
        text: '1500000',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    expect(formattedAmount.text, '1.500.000');

    final cardFormatter = CardNumberInputFormatter();
    final formattedCard = cardFormatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '9704366812345678'),
    );
    expect(formattedCard.text, '9704 3668 1234 5678');

    final expiryFormatter = ExpiryDateInputFormatter();
    final formattedExpiry = expiryFormatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '1228'),
    );
    expect(formattedExpiry.text, '12/28');
  });

  test('maps PaymentModel labels and wallet notification fields', () {
    const qrPayment = PaymentModel(
      orderId: 1,
      paymentMethod: 'BANK_QR',
      amount: 500000,
    );
    const cardPayment = PaymentModel(
      orderId: 2,
      paymentMethod: 'BANK_CARD',
      amount: 500000,
    );
    expect(qrPayment.displayMethodName, 'Chuyển khoản / Quét mã QR');
    expect(cardPayment.displayMethodName, 'Thẻ ngân hàng / Thẻ quốc tế');

    final notif = NotificationModel.fromFirestore('999', {
      'userId': 'uid-1',
      'relatedWalletTxId': 'DKPQR1765794600000',
      'type': 'system',
      'labelTag': 'Ví Du Ký Pay',
      'title': 'Nạp Ví Du Ký Pay thành công',
      'content': 'Bạn đã nạp +500.000đ.',
      'isRead': false,
    });
    expect(notif.relatedWalletTxId, 'DKPQR1765794600000');
    expect(notif.labelTag, 'Ví Du Ký Pay');
    expect(notif.toFirestore()['relatedWalletTxId'], 'DKPQR1765794600000');
  });
}
