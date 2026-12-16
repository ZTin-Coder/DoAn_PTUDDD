import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:viet_du_ky/data/repositories/order_settlement.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:viet_du_ky/models/voucher_model.dart';
import 'package:viet_du_ky/services/admin_order_filter.dart';
import 'package:viet_du_ky/services/loyalty_service.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/vietnamese_text.dart';

class AdminRepository {
  AdminRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<List<OrderModel>> getAllOrdersForStats() async {
    final snapshot = await _firestore.collection('orders').get();
    return OrderModel.sortNewestFirst(
      snapshot.docs.map((doc) => OrderModel.fromFirestore(doc.id, doc.data())),
    );
  }

  Stream<List<OrderModel>> watchAllOrdersForStats() {
    return _firestore.collection('orders').snapshots().map(
          (snapshot) => OrderModel.sortNewestFirst(
            snapshot.docs
                .map((doc) => OrderModel.fromFirestore(doc.id, doc.data())),
          ),
        );
  }

  /// Đếm tổng số vé ADULT và CHILD đang được giữ chỗ (`PENDING` / `PAID` và
  /// chưa hoàn tồn kho) cho một địa danh.
  Future<({int adultBooked, int childBooked})> getActiveBookedCounts(
    int destinationId,
  ) async {
    final snapshot = await _firestore
        .collection('orders')
        .where('destinationId', isEqualTo: destinationId)
        .get();
    var adultBooked = 0;
    var childBooked = 0;
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final status = (data['status'] as String? ?? '').toUpperCase();
      final released = data['inventoryReleased'] == true;
      if ((status == 'PENDING' || status == 'PAID') && !released) {
        adultBooked += (data['adultCount'] as num?)?.toInt() ?? 0;
        childBooked += (data['childCount'] as num?)?.toInt() ?? 0;
      }
    }
    return (adultBooked: adultBooked, childBooked: childBooked);
  }

  Future<List<OrderModel>> getAllOrders({
    required String statusFilter,
    required String searchQuery,
  }) async {
    final snapshot = await _firestore.collection('orders').get();
    final normalizedSearch = searchQuery.trim();
    final orders = await Future.wait(
      snapshot.docs.map((doc) async {
        final order = OrderModel.fromFirestore(doc.id, doc.data());
        final payment = await getPaymentByOrderId(order.orderId ?? 0);
        return order.copyWith(paymentStatus: payment?.status);
      }),
    );
    return OrderModel.sortNewestFirst(orders.where((order) {
      if (!AdminOrderFilter.matches(statusFilter, order)) return false;
      if (normalizedSearch.isEmpty) return true;
      final searchText =
          '${order.orderCode} ${order.contactName} ${order.contactPhone} '
          '${order.contactEmail} ${order.destinationName ?? ''}';
      return VietnameseText.matchesSearch(searchText, normalizedSearch);
    }));
  }

  Future<List<UserModel>> getAllUsers() async {
    final snapshot = await _firestore.collection('users').get();
    return snapshot.docs
        .map((doc) => UserModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }

  Future<PaymentModel?> getPaymentByOrderId(int orderId) async {
    final snapshot =
        await _firestore.collection('payments').doc(orderId.toString()).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return PaymentModel.fromFirestore(snapshot.id, snapshot.data()!);
  }

  Future<void> updateUserRoleStatus({
    required String uid,
    required String role,
    required String status,
  }) async {
    if (role != 'ADMIN' && role != 'TRAVELER') {
      throw ArgumentError('Vai trò không hợp lệ.');
    }
    if (status != 'ACTIVE' && status != 'BLOCKED') {
      throw ArgumentError('Trạng thái không hợp lệ.');
    }
    if (role == 'ADMIN' && status != 'ACTIVE') {
      throw ArgumentError('Tài khoản ADMIN phải ở trạng thái ACTIVE.');
    }

    final userRef = _firestore.collection('users').doc(uid);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(userRef);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('Không tìm thấy tài khoản.');
      }

      final isPrimaryAdmin = UserModel.resolvePrimaryAdmin(
        email: (data['email'] as String? ?? ''),
        flag: data['isPrimaryAdmin'],
      );
      if (isPrimaryAdmin && (role != 'ADMIN' || status != 'ACTIVE')) {
        throw StateError(
          'Không thể thu hồi quyền hoặc khóa tài khoản Admin chính mặc định.',
        );
      }

      transaction.update(userRef, {
        'role': role,
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<List<ReviewModel>> getReviewsForModeration() async {
    final snapshot = await _firestore.collection('reviews').get();
    return snapshot.docs
        .map((doc) => ReviewModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }

  Future<void> updateOrderStatus({
    required int orderId,
    required String status,
    required String subStatus,
    String? reason,
  }) async {
    final orderRef = _firestore.collection('orders').doc(orderId.toString());
    final data = <String, dynamic>{
      'status': status,
      'subStatus': subStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (reason != null) {
      data['cancellationReason'] = reason;
    }
    if (status != 'PAID') {
      await orderRef.update(data);
      return;
    }
    // Duyệt & xuất vé: chỉ đơn PENDING mới được chuyển PAID, kèm thông báo cho khách.
    await _firestore.runTransaction((tx) async {
      final order = (await tx.get(orderRef)).data();
      if (order == null || order['status'] != 'PENDING') {
        throw StateError('Chỉ đơn đang chờ duyệt mới được xuất vé.');
      }
      final uid = order['userId'];
      tx.update(orderRef, data);
      if (uid is String && uid.isNotEmpty) {
        final name = (order['destinationName'] ?? 'hành trình').toString();
        tx.set(
          _firestore.collection('notifications').doc('$orderId-approved'),
          {
            'userId': uid,
            'relatedDestinationId': order['destinationId'],
            'destinationImage': order['destinationImage'],
            'relatedOrderId': orderId,
            'relatedOrderStatus': 'PAID',
            'type': 'tour',
            'labelTag': 'Hành trình',
            'title': 'Vé $name đã được xuất',
            'content':
                'Đơn ${order['orderCode'] ?? orderId} đã được duyệt. Bạn có thể xem vé E-Ticket trong Tour của tôi.',
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
          },
        );
      }
    });
  }

  Future<void> completeOrder(int orderId) async {
    final orderRef = _firestore.collection('orders').doc(orderId.toString());
    final paymentRef =
        _firestore.collection('payments').doc(orderId.toString());
    final noticeRef =
        _firestore.collection('notifications').doc('$orderId-completed');

    await _firestore.runTransaction((tx) async {
      final order = (await tx.get(orderRef)).data();
      if (order == null || order['status'] != 'PAID') {
        throw StateError('Chỉ đơn đã thanh toán mới được check-in hoàn tất.');
      }
      final uid = order['userId'] as String?;
      if (uid == null || uid.isEmpty) {
        throw StateError('Đơn không có tài khoản khách hàng.');
      }
      final userRef = _firestore.collection('users').doc(uid);
      final userData = (await tx.get(userRef)).data();
      final paymentSnapshot = await tx.get(paymentRef);
      final paymentData = paymentSnapshot.data();
      final isPendingCash = paymentSnapshot.exists &&
          paymentData != null &&
          (paymentData['paymentMethod'] as String?)?.toUpperCase() ==
              PaymentModel.methodCash &&
          paymentData['status'] == 'PENDING';

      // Cộng 0,02% tổng tiền đơn, đúng một lần vì đơn chỉ đi qua PAID -> COMPLETED một lần.
      final points = LoyaltyService.completionPoints(
        (order['totalAmount'] as num?) ?? 0,
      );
      if (userData != null && points > 0) {
        final total =
            ((userData['rewardPoints'] as num?)?.toInt() ?? 0) + points;
        tx.update(userRef, {
          'rewardPoints': total,
          'memberTier': LoyaltyService.resolveTier(
            userData['memberTier'] as String?,
            total,
          ),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      tx.update(orderRef, {
        'status': 'COMPLETED',
        'subStatus': 'CHECKED_IN',
        'completionPoints': userData != null ? points : 0,
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (isPendingCash) {
        tx.update(paymentRef, {
          'status': 'SUCCESS',
          'paymentDate': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      final name = (order['destinationName'] ?? 'hành trình').toString();
      tx.set(noticeRef, {
        'userId': uid,
        'relatedDestinationId': order['destinationId'],
        'destinationImage': order['destinationImage'],
        'relatedOrderId': orderId,
        'relatedOrderStatus': 'COMPLETED',
        'type': 'tour',
        'labelTag': 'Hành trình',
        'title': 'Hoàn tất $name',
        'content': 'Cảm ơn bạn đã đồng hành cùng Việt Du Ký!'
            '${isPendingCash ? ' Đã thu tiền mặt khi check-in.' : ''}'
            '${points > 0 ? ' Bạn nhận +$points điểm Ký Sự.' : ''}'
            ' Vào Lịch sử chuyến đi để viết đánh giá (+${LoyaltyService.reviewRewardPoints} điểm khi được duyệt).',
        'rewardPoints': userData != null ? points : 0,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> cancelOrderAsAdmin({
    required int orderId,
    required String subStatus,
    required String reason,
  }) async {
    final orderRef = _firestore.collection('orders').doc(orderId.toString());
    final paymentRef =
        _firestore.collection('payments').doc(orderId.toString());
    final notificationRef =
        _firestore.collection('notifications').doc('$orderId-admin-cancel');

    await _firestore.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderRef);
      final paymentSnapshot = await transaction.get(paymentRef);
      final orderData = orderSnapshot.data();
      if (!orderSnapshot.exists ||
          orderData == null ||
          !const ['PENDING', 'PAID'].contains(orderData['status']) ||
          orderData['inventoryReleased'] != false) {
        throw StateError('Đơn không hợp lệ để admin hủy.');
      }
      final paymentData = paymentSnapshot.data();
      final isCashPayment =
          (paymentData?['paymentMethod'] as String?)?.toUpperCase() ==
                  PaymentModel.methodCash &&
              paymentData?['status'] == 'PENDING';
      if (!paymentSnapshot.exists ||
          paymentData?['mode'] != 'DEMO' ||
          (paymentData?['status'] != 'SUCCESS' && !isCashPayment)) {
        throw StateError('Thanh toán DEMO không hợp lệ để hoàn.');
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
        refundMoney: subStatus != 'RESERVE_APPROVED',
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
        'subStatus': subStatus,
        'inventoryReleased': true,
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancellationReason': reason,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(paymentRef, {
        'status': isCashPayment ? 'CANCELLED' : 'REFUNDED',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final refundNote = OrderSettlement.applyRefund(transaction, refund);
      transaction.set(notificationRef, {
        'userId': orderData['userId'],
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
        'content': refundNote.isEmpty ? reason : '$reason $refundNote',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> moderateReview({
    required ReviewModel review,
    required String adminUid,
    required String status,
    String? reason,
  }) async {
    final id = review.documentId;
    final note = reason?.trim();
    if (id == null ||
        !['VISIBLE', 'HIDDEN'].contains(status) ||
        (status == 'HIDDEN' &&
            (note == null || note.isEmpty || note.length > 500))) {
      throw StateError('Trạng thái hoặc lý do kiểm duyệt không hợp lệ.');
    }
    final ref = _firestore.collection('reviews').doc(id);
    int? destinationId;
    var statusChanged = false;
    await _firestore.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data == null ||
          data['status'] != review.status ||
          (data['revision'] ?? 0) != review.revision ||
          (data['moderationVersion'] ?? 0) != review.moderationVersion) {
        throw StateError('Đánh giá đã thay đổi. Hãy tải lại danh sách.');
      }
      if (data['status'] == status) return;
      final uid = data['userId'];
      if (uid is! String || uid.isEmpty) {
        throw StateError('Đánh giá không có tài khoản nhận thông báo.');
      }
      destinationId = (data['destinationId'] as num?)?.toInt();
      statusChanged = true;
      final version = review.moderationVersion + 1;
      final noticeId = 'review_${id}_$version';
      final hidden = status == 'HIDDEN';

      // Cộng +100 điểm Ký Sự đúng một lần cho mỗi đánh giá (cờ isRewarded).
      // Mọi thao tác đọc phải thực hiện trước khi ghi trong transaction.
      final userRef = _firestore.collection('users').doc(uid);
      final shouldReward = !hidden && data['isRewarded'] != true;
      final userData = shouldReward ? (await tx.get(userRef)).data() : null;
      var rewarded = 0;
      if (userData != null) {
        final points = ((userData['rewardPoints'] as num?)?.toInt() ?? 0) +
            LoyaltyService.reviewRewardPoints;
        tx.update(userRef, {
          'rewardPoints': points,
          'memberTier': LoyaltyService.resolveTier(
            userData['memberTier'] as String?,
            points,
          ),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        rewarded = LoyaltyService.reviewRewardPoints;
      }

      tx.update(ref, {
        'status': status,
        'moderationNote': hidden ? note : null,
        'moderationVersion': version,
        if (rewarded > 0) 'isRewarded': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.set(_firestore.collection('notifications').doc(noticeId), {
        'userId': uid,
        'relatedDestinationId': data['destinationId'],
        'relatedOrderId': data['orderId'],
        'relatedReviewId': id,
        'moderationVersion': version,
        'moderatedBy': adminUid,
        'reviewStatus': status,
        'type': 'system',
        'labelTag': 'Kiểm duyệt',
        'title': hidden ? 'Đánh giá đã bị ẩn' : 'Đánh giá đã được duyệt',
        'content': hidden
            ? 'Lý do: $note. Bạn có thể vào Lịch sử chuyến đi để đánh giá lại.'
            : rewarded > 0
                ? 'Đánh giá của bạn đã được công khai. Bạn nhận +$rewarded điểm Ký Sự!'
                : 'Đánh giá của bạn đã được công khai.',
        'rewardPoints': rewarded,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    if (statusChanged && destinationId != null && destinationId! > 0) {
      try {
        final visibleReviews = await _firestore
            .collection('reviews')
            .where('destinationId', isEqualTo: destinationId)
            .where('status', isEqualTo: 'VISIBLE')
            .get();
        final reviewCount = visibleReviews.docs.length;
        final ratingSum = visibleReviews.docs.fold<int>(
          0,
          (total, doc) =>
              total + ((doc.data()['rating'] as num?)?.toInt() ?? 0),
        );
        final avgRating = reviewCount == 0 ? 0.0 : ratingSum / reviewCount;
        await _firestore
            .collection('destinations')
            .doc(destinationId.toString())
            .update({
          'avgRating': avgRating,
          'ratingSum': ratingSum,
          'reviewCount': reviewCount,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (error) {
        debugPrint('Không thể đồng bộ điểm trung bình điểm đến: $error');
      }
    }
  }

  /// Gửi thông báo ưu đãi (`type: 'promo'`) tới tất cả tài khoản TRAVELER đang
  /// hoạt động khi Admin tạo mới hoặc kích hoạt một voucher.
  Future<int> broadcastVoucherNotification(VoucherModel voucher) async {
    final usersSnapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'TRAVELER')
        .where('status', isEqualTo: 'ACTIVE')
        .get();
    final uids = usersSnapshot.docs.map((d) => d.id).toList(growable: false);
    if (uids.isEmpty) return 0;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final expiry = voucher.validUntil.toDate();
    final expiryStr =
        '${expiry.day.toString().padLeft(2, '0')}/${expiry.month.toString().padLeft(2, '0')}/${expiry.year}';
    final minNote = voucher.minOrderAmount > 0
        ? ' Đơn tối thiểu ${AppFormatters.formatCurrency(voucher.minOrderAmount)}.'
        : '';
    final discountText =
        voucher.formatDiscountLabel(AppFormatters.formatCurrency);
    final descNote =
        voucher.description.trim().isNotEmpty ? '${voucher.description.trim()}. ' : '';
    final content =
        '${descNote}Nhập mã ${voucher.code} để ${discountText.toLowerCase()}.'
        '$minNote HSD: $expiryStr.';

    for (var i = 0; i < uids.length; i += 400) {
      final end = (i + 400 > uids.length) ? uids.length : i + 400;
      final batch = _firestore.batch();
      for (final uid in uids.sublist(i, end)) {
        final ref = _firestore
            .collection('notifications')
            .doc('promo_${voucher.code}_${nowMs}_$uid');
        batch.set(ref, {
          'userId': uid,
          'type': 'promo',
          'labelTag': 'Ưu đãi',
          'voucherCode': voucher.code,
          'title': 'Ưu đãi mới ${voucher.code}: $discountText',
          'content': content,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
    return uids.length;
  }
}
