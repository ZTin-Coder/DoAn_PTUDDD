import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/models/order_detail_model.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/models/voucher_model.dart';
import 'package:viet_du_ky/models/wallet_transaction_model.dart';
import 'package:viet_du_ky/data/repositories/order_settlement.dart';
import 'package:viet_du_ky/services/booking_pricing.dart';
import 'package:viet_du_ky/services/booking_schedule.dart';
import 'package:viet_du_ky/services/loyalty_service.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';

class BookingRepository {
  BookingRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<List<OrderModel>> getOrdersByUid(String uid) async {
    final snapshot = await _firestore
        .collection('orders')
        .where('userId', isEqualTo: uid)
        .get();
    return OrderModel.sortNewestFirst(
      snapshot.docs.map((doc) => OrderModel.fromFirestore(doc.id, doc.data())),
    );
  }

  Future<OrderModel?> getOrderById({
    required String uid,
    required int orderId,
  }) async {
    final snapshot =
        await _firestore.collection('orders').doc(orderId.toString()).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null || data['userId'] != uid) {
      return null;
    }
    return OrderModel.fromFirestore(snapshot.id, data);
  }

  Future<List<OrderDetailModel>> getOrderDetails(int orderId) async {
    final snapshot = await _firestore
        .collection('orders')
        .doc(orderId.toString())
        .collection('orderDetails')
        .get();
    return snapshot.docs
        .map(
          (doc) => OrderDetailModel.fromFirestore(doc.id, doc.data()),
        )
        .toList(growable: false);
  }

  Future<PaymentModel?> getPaymentByOrderId(int orderId) async {
    final snapshot =
        await _firestore.collection('payments').doc(orderId.toString()).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return PaymentModel.fromFirestore(snapshot.id, snapshot.data()!);
  }

  Future<OrderModel> submitDemoBooking({
    required int requestId,
    required String uid,
    required OrderModel order,
    required List<OrderDetailModel> details,
    String? sourceAccount,
  }) async {
    final orderRef = _firestore.collection('orders').doc(requestId.toString());
    final paymentRef =
        _firestore.collection('payments').doc(requestId.toString());
    final notificationRef =
        _firestore.collection('notifications').doc(requestId.toString());
    final profileRef = _firestore.collection('users').doc(uid);
    final destinationRef =
        _firestore.collection('destinations').doc('${order.destinationId}');

    final aggregated = <String, OrderDetailModel>{};
    for (final detail in details) {
      if (detail.quantity <= 0) {
        throw StateError('Số lượng vé phải lớn hơn 0.');
      }
      final existing = aggregated[detail.ticketId];
      aggregated[detail.ticketId] = existing == null
          ? detail
          : detail.copyWith(
              quantity: existing.quantity + detail.quantity,
              subTotal: existing.subTotal + detail.subTotal,
            );
    }

    if (aggregated.isEmpty || aggregated.length > 2) {
      throw StateError('Đơn chỉ hỗ trợ tối đa hai loại vé.');
    }

    final itemList = aggregated.values.toList(growable: false);
    final ticketRefs = itemList
        .map(
          (detail) => _firestore.collection('tickets').doc(detail.ticketId),
        )
        .toList(growable: false);

    return _firestore.runTransaction<OrderModel>((transaction) async {
      final existing = await transaction.get(orderRef);
      if (existing.exists && existing.data() != null) {
        if (existing.data()?['userId'] != uid) {
          throw StateError('RequestId đã thuộc tài khoản khác.');
        }
        return OrderModel.fromFirestore(
          existing.id,
          existing.data()!,
        );
      }

      final profile = await transaction.get(profileRef);
      final destination = await transaction.get(destinationRef);
      final normalizedVoucher = order.voucherCode?.trim().toUpperCase();
      final voucherRef = normalizedVoucher == null || normalizedVoucher.isEmpty
          ? null
          : _firestore.collection('vouchers').doc(normalizedVoucher);
      final voucher =
          voucherRef == null ? null : await transaction.get(voucherRef);
      final ticketSnapshots = await Future.wait(
        ticketRefs.map(transaction.get),
      );

      if (!profile.exists || profile.data()?['status'] != 'ACTIVE') {
        throw StateError('Tài khoản không hoạt động.');
      }
      if (!destination.exists || destination.data()?['status'] != 'PUBLISHED') {
        throw StateError('Địa danh không còn mở bán.');
      }

      var expectedTotal = 0;
      final items = <Map<String, dynamic>>[];
      var adultQuantity = 0;
      var childQuantity = 0;
      for (var i = 0; i < itemList.length; i++) {
        final detail = itemList[i];
        final ticket = ticketSnapshots[i];
        final ticketData = ticket.data();
        if (!ticket.exists ||
            ticketData == null ||
            ticketData['status'] != 'AVAILABLE' ||
            ticketData['destinationId'] != order.destinationId) {
          throw StateError('Vé không còn bán.');
        }
        final ticketType = _ticketType(ticketData);
        if (ticketType != 'ADULT' && ticketType != 'CHILD') {
          throw StateError('Loại vé không hợp lệ.');
        }
        final stock = (ticketData['stockQuantity'] as num?)?.toInt() ?? 0;
        if (stock < detail.quantity) {
          throw StateError('Không đủ vé trong kho.');
        }
        final ticketPrice = (ticketData['price'] as num?)?.toInt() ?? -1;
        if (ticketPrice < 0) {
          throw StateError('Giá vé không hợp lệ.');
        }
        final unitPrice = ticketPrice;
        final subTotal = unitPrice * detail.quantity;
        expectedTotal += subTotal;
        if (ticketType == 'ADULT') {
          adultQuantity += detail.quantity;
        } else {
          childQuantity += detail.quantity;
        }
        items.add({
          'ticketId': detail.ticketId.toString(),
          'destinationId': order.destinationId,
          'ticketName': ticketData['ticketName'] ?? '',
          'quantity': detail.quantity,
          'unitPrice': unitPrice,
          'subTotal': subTotal,
        });
      }

      if (adultQuantity != order.adultCount ||
          childQuantity != order.childCount ||
          order.adultCount <= 0 ||
          order.childCount < 0) {
        throw StateError('Số lượng vé không khớp với đơn.');
      }

      final availablePoints =
          (profile.data()?['rewardPoints'] as num?)?.toInt() ?? 0;
      final cabinSurcharge = BookingPricing.cabinSurcharge(order.cabinClass);
      final tax = BookingPricing.taxAmount(expectedTotal + cabinSurcharge);
      final grossTotalWithTax = expectedTotal + cabinSurcharge + tax;
      final voucherDiscount = voucher == null
          ? 0
          : _voucherDiscount(voucher, grossTotalWithTax: grossTotalWithTax);
      if (order.pointsUsed != 0 &&
          order.pointsUsed != LoyaltyService.redeemPoints) {
        throw StateError('Điểm thưởng không hợp lệ.');
      }
      if (order.pointsUsed == LoyaltyService.redeemPoints &&
          availablePoints < LoyaltyService.redeemPoints) {
        throw StateError('Không đủ điểm thưởng để đổi.');
      }
      const allowedMethods = {'DEMO', 'BANK_QR', 'BANK_CARD', 'WALLET', 'CASH'};
      final normalizedMethod =
          (order.paymentMethod ?? 'DEMO').trim().toUpperCase();
      if (!allowedMethods.contains(normalizedMethod)) {
        throw StateError('Phương thức thanh toán không được hỗ trợ.');
      }
      final isWallet = normalizedMethod == WalletTransactionModel.methodWallet;
      final isCash = normalizedMethod == PaymentModel.methodCash;

      final discount = voucherDiscount +
          BookingPricing.pointsDiscount(
            order.pointsUsed,
            availablePoints,
          );
      final rawTotal = grossTotalWithTax - discount;
      final totalAmount = rawTotal < 0 ? 0 : rawTotal;
      if (totalAmount < 0 ||
          order.taxAmount.round() != tax ||
          order.discountAmount.round() != discount ||
          order.totalAmount.round() != totalAmount) {
        throw StateError('Tổng tiền không khớp với giá vé hiện tại.');
      }
      final walletBalance =
          (profile.data()?['walletBalance'] as num?)?.round() ?? 0;
      if (isWallet && walletBalance < totalAmount) {
        throw StateError(
          'Số dư Ví Du Ký Pay không đủ. Vui lòng nạp thêm tiền.',
        );
      }
      final walletTxId = OrderSettlement.walletPaymentTxId(requestId);
      final walletTxRef =
          _firestore.collection('walletTransactions').doc(walletTxId);

      final destinationData = destination.data()!;
      final destinationName = destinationData['name'] as String?;
      final orderData = order.toFirestore()
        ..['items'] = items
        ..['destinationName'] = destinationName
        ..['destinationImage'] = destinationData['coverImageUrl']
        ..['destinationDuration'] = destinationData['duration']
        ..['provinceName'] = destinationData['provinceName']
        ..['bookingDate'] = _parseVisitDate(order.bookingDate)
        ..['visitDate'] = _parseVisitDate(order.bookingDate)
        ..['paymentMode'] = 'DEMO'
        ..['paymentMethod'] = normalizedMethod
        ..['voucherCode'] = normalizedVoucher
        ..['cabinSurcharge'] = cabinSurcharge
        ..['taxAmount'] = tax
        ..['discountAmount'] = discount
        ..['totalAmount'] = totalAmount
        ..['createdAt'] = FieldValue.serverTimestamp()
        ..['updatedAt'] = FieldValue.serverTimestamp()
        ..['inventoryReleased'] = false;
      final paymentData = PaymentModel(
        orderId: requestId,
        firebaseUid: uid,
        paymentMethod: normalizedMethod,
        amount: totalAmount.toDouble(),
        transactionId: isWallet
            ? walletTxId
            : (isCash ? 'CASH-$requestId' : 'DEMO-$requestId'),
        status: isCash ? 'PENDING' : 'SUCCESS',
      ).toFirestore()
        ..['voucherCode'] = normalizedVoucher
        ..['discountAmount'] = discount
        ..['createdAt'] = FieldValue.serverTimestamp()
        ..['updatedAt'] = FieldValue.serverTimestamp();
      if (!isCash) {
        paymentData['paymentDate'] = FieldValue.serverTimestamp();
      }
      if (sourceAccount != null && sourceAccount.trim().isNotEmpty) {
        paymentData['sourceAccount'] = sourceAccount.trim();
      }
      final methodNote = isWallet
          ? ' bằng Ví Du Ký Pay'
          : (normalizedMethod == WalletTransactionModel.methodBankQr ||
                  normalizedMethod == WalletTransactionModel.methodBankCard)
              ? ' qua ${WalletTransactionModel.methodLabelFor(normalizedMethod)}'
              : '';
      final pointsNote = order.pointsUsed > 0
          ? ' Đã dùng ${order.pointsUsed} điểm Ký Sự (-${AppFormatters.formatCurrency(LoyaltyService.redeemDiscountAmount)}).'
          : '';
      final notificationData = {
        'userId': uid,
        'relatedDestinationId': order.destinationId,
        'destinationImage': destinationData['coverImageUrl'],
        'relatedOrderId': requestId,
        'relatedOrderStatus': 'PENDING',
        'relatedOrderItems': items,
        'type': 'tour',
        'labelTag': 'Hành trình',
        'title': 'Đặt vé ${destinationName ?? 'hành trình'} thành công',
        'content': isCash
            ? 'Đơn ${order.orderCode} đã được ghi nhận, thanh toán tiền mặt khi check-in và đang chờ quản trị viên duyệt.$pointsNote'
            : 'Đơn ${order.orderCode} đã thanh toán mô phỏng$methodNote và đang chờ quản trị viên duyệt, xuất vé E-Ticket.$pointsNote',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      };

      for (var i = 0; i < itemList.length; i++) {
        final detail = itemList[i];
        final ticket = ticketSnapshots[i];
        final stock = (ticket.data()!['stockQuantity'] as num).toInt();
        transaction.update(ticketRefs[i], {
          'stockQuantity': stock - detail.quantity,
          'lastMutationOrderId': requestId.toString(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(orderRef, orderData);
      transaction.set(paymentRef, paymentData);
      transaction.set(notificationRef, notificationData);

      // Trừ điểm đã đổi và số dư ví trong CÙNG transaction với việc tạo đơn.
      final profileUpdates = <String, dynamic>{};
      if (order.pointsUsed > 0) {
        profileUpdates['rewardPoints'] = availablePoints - order.pointsUsed;
      }
      if (isWallet) {
        profileUpdates['walletBalance'] = walletBalance - totalAmount;
        profileUpdates['lastWalletTxId'] = walletTxId;
        transaction.set(walletTxRef, {
          'transactionCode': walletTxId,
          'userId': uid,
          'type': WalletTransactionModel.typePayment,
          'status': WalletTransactionModel.statusSuccess,
          'mode': WalletTransactionModel.modeDemo,
          'amount': totalAmount,
          'fee': 0,
          'paymentMethod': WalletTransactionModel.methodWallet,
          'paymentMethodLabel': 'Ví Du Ký Pay',
          'sourceAccount': 'Ví Du Ký Pay',
          'beneficiary': 'Việt Du Ký Travel',
          'note': 'Thanh toán đơn ${order.orderCode}',
          'orderId': requestId,
          'createdAt': FieldValue.serverTimestamp(),
          'completedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      if (profileUpdates.isNotEmpty) {
        profileUpdates['updatedAt'] = FieldValue.serverTimestamp();
        transaction.update(profileRef, profileUpdates);
      }
      for (final item in items) {
        final detail = OrderDetailModel(
          orderId: requestId,
          destinationId: order.destinationId,
          ticketId: item['ticketId'] as String,
          quantity: item['quantity'] as int,
          unitPrice: (item['unitPrice'] as int).toDouble(),
          subTotal: (item['subTotal'] as int).toDouble(),
          ticketName: item['ticketName'] as String?,
        );
        transaction.set(
          orderRef.collection('orderDetails').doc(detail.ticketId),
          detail.toFirestore(),
        );
      }

      return order.copyWith(
        orderId: requestId,
        firebaseUid: uid,
        status: 'PENDING',
        totalAmount: totalAmount.toDouble(),
        taxAmount: tax.toDouble(),
        discountAmount: discount.toDouble(),
        paymentMethod: normalizedMethod,
      );
    });
  }

  Timestamp _parseVisitDate(String value) {
    final parsed = BookingSchedule.tryParse(value);
    if (parsed == null) {
      throw StateError('Ngày khởi hành không hợp lệ.');
    }
    if (!BookingSchedule.isDepartureAfterToday(parsed)) {
      throw StateError('Ngày khởi hành phải sau ngày hiện tại.');
    }
    return Timestamp.fromDate(parsed);
  }

  int _voucherDiscount(
    DocumentSnapshot<Map<String, dynamic>> voucher, {
    required int grossTotalWithTax,
  }) {
    final data = voucher.data();
    final validFrom = data?['validFrom'];
    final validUntil = data?['validUntil'];
    final now = Timestamp.now();
    if (!voucher.exists ||
        data == null ||
        data['status'] != 'ACTIVE' ||
        validFrom is! Timestamp ||
        validUntil is! Timestamp ||
        validFrom.compareTo(now) > 0 ||
        validUntil.compareTo(now) < 0) {
      throw StateError('Mã giảm giá không hợp lệ hoặc đã hết hạn.');
    }
    final minOrder = (data['minOrderAmount'] as num?)?.toInt() ?? 0;
    if (minOrder > 0 && grossTotalWithTax < minOrder) {
      throw StateError(
        'Đơn tối thiểu ${AppFormatters.formatCurrency(minOrder)} (đã gồm VAT) mới áp dụng được mã giảm giá này.',
      );
    }
    final discount = (data['discountAmount'] as num?)?.toInt();
    final discountType =
        VoucherModel.normalizeDiscountType(data['discountType']);
    final maxDiscount = (data['maxDiscountAmount'] as num?)?.toInt() ?? 0;
    final validPercent = discountType == VoucherModel.typePercent
        ? (discount != null && discount >= 1 && discount <= 100 && maxDiscount >= 0)
        : (discount != null && discount > 0);
    if (!validPercent) {
      throw StateError('Giá trị mã giảm giá không hợp lệ.');
    }
    return VoucherModel(
      code: voucher.id,
      discountAmount: discount,
      discountType: discountType,
      maxDiscountAmount: maxDiscount,
      minOrderAmount: minOrder,
      status: 'ACTIVE',
      description: (data['description'] ?? '') as String,
      validFrom: validFrom,
      validUntil: validUntil,
    ).calculateDiscount(grossTotalWithTax);
  }

  String _ticketType(Map<String, dynamic> ticketData) {
    final type = (ticketData['ticketType'] as String?)?.toUpperCase();
    if (type == 'ADULT' || type == 'CHILD') return type!;
    final name = (ticketData['ticketName'] as String?)?.toLowerCase() ?? '';
    if (name.contains('người lớn') || name.contains('adult')) {
      return 'ADULT';
    }
    if (name.contains('trẻ em') || name.contains('child')) {
      return 'CHILD';
    }
    return '';
  }

  Future<void> cancelDemoOrder({
    required String uid,
    required int orderId,
  }) async {
    final orderRef = _firestore.collection('orders').doc(orderId.toString());
    final paymentRef =
        _firestore.collection('payments').doc(orderId.toString());
    final notificationRef =
        _firestore.collection('notifications').doc('$orderId-cancel');

    await _firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderRef);
      final paymentSnapshot = await transaction.get(paymentRef);
      final orderData = orderSnapshot.data();
      if (!orderSnapshot.exists ||
          orderData == null ||
          orderData['userId'] != uid ||
          !const ['PENDING', 'PAID'].contains(orderData['status']) ||
          orderData['inventoryReleased'] != false) {
        throw StateError('Đơn không hợp lệ để hủy.');
      }
      final paymentData = paymentSnapshot.data();
      final isCashPayment =
          (paymentData?['paymentMethod'] as String?)?.toUpperCase() ==
                  PaymentModel.methodCash &&
              paymentData?['status'] == 'PENDING';
      if (!paymentSnapshot.exists ||
          paymentData?['mode'] != 'DEMO' ||
          paymentData?['userId'] != uid ||
          (paymentData?['status'] != 'SUCCESS' && !isCashPayment)) {
        throw StateError('Thanh toán không hợp lệ để hoàn.');
      }
      final items = orderData['items'];
      if (items is! List || items.isEmpty || items.length > 2) {
        throw StateError('Dữ liệu đơn không hợp lệ.');
      }
      final ticketRefs = items
          .whereType<Map>()
          .map(
            (item) => _firestore
                .collection('tickets')
                .doc(item['ticketId'].toString()),
          )
          .toList(growable: false);
      if (ticketRefs.length != items.length) {
        throw StateError('Dữ liệu vé không hợp lệ.');
      }
      final ticketSnapshots = await Future.wait(
        ticketRefs.map(transaction.get),
      );
      final destinationId = (orderData['destinationId'] as num?)?.toInt();
      var destinationName = orderData['destinationName'] as String?;
      var destinationImage = orderData['destinationImage'] as String?;
      if (destinationId != null &&
          destinationId > 0 &&
          ((destinationName?.trim().isEmpty ?? true) ||
              (destinationImage?.trim().isEmpty ?? true))) {
        final destinationSnapshot = await transaction.get(
          _firestore.collection('destinations').doc(destinationId.toString()),
        );
        final destinationData = destinationSnapshot.data();
        if (destinationData != null) {
          if (destinationName?.trim().isEmpty ?? true) {
            destinationName = destinationData['name'] as String?;
          }
          if (destinationImage?.trim().isEmpty ?? true) {
            destinationImage = destinationData['coverImageUrl'] as String?;
          }
        }
      }

      final refund = await OrderSettlement.loadRefundContext(
        transaction,
        _firestore,
        orderData: orderData,
        orderId: orderId,
        applyCancellationPolicy: true,
      );

      for (var i = 0; i < items.length; i++) {
        final item = items[i] as Map;
        final ticket = ticketSnapshots[i];
        final ticketData = ticket.data();
        final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
        if (!ticket.exists || ticketData == null || quantity <= 0) {
          throw StateError('Không thể hoàn tồn kho vé.');
        }
        final stock = (ticketData['stockQuantity'] as num?)?.toInt() ?? 0;
        transaction.update(ticketRefs[i], {
          'stockQuantity': stock + quantity,
          'lastMutationOrderId': orderId.toString(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      transaction.set(orderRef, {
        ...orderData,
        if (destinationName != null && destinationName.trim().isNotEmpty)
          'destinationName': destinationName.trim(),
        if (destinationImage != null && destinationImage.trim().isNotEmpty)
          'destinationImage': destinationImage.trim(),
        'status': 'CANCELLED',
        'refundPercent': refund.refundPercent,
        'refundAmount': refund.walletRefund,
        'inventoryReleased': true,
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancellationReason': 'Người dùng hủy đơn DEMO',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(paymentRef, {
        'status': isCashPayment
            ? 'CANCELLED'
            : (refund.walletRefund > 0 ? 'REFUNDED' : 'CANCELLED'),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final refundNote = OrderSettlement.applyRefund(transaction, refund);
      transaction.set(notificationRef, {
        'userId': uid,
        'relatedDestinationId': orderData['destinationId'],
        'destinationImage': destinationImage,
        'relatedOrderId': orderId,
        'relatedOrderStatus': 'CANCELLED',
        'relatedOrderItems': items,
        'type': 'tour',
        'labelTag': 'Hành trình',
        'title': destinationName != null && destinationName.trim().isNotEmpty
            ? 'Đặt vé ${destinationName.trim()} đã bị hủy'
            : 'Đặt vé đã bị hủy',
        'content': refundNote.isEmpty
            ? 'Tồn kho đã được hoàn và đơn đã hủy.'
            : 'Tồn kho đã được hoàn. $refundNote',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
