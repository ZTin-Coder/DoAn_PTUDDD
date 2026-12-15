import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/models/payment_model.dart';
import 'package:viet_du_ky/models/review_model.dart';
import 'package:viet_du_ky/models/user_model.dart';

class AdminRepository {
  AdminRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<Map<String, dynamic>> getDashboardStats() async {
    final ordersSnapshot = await _firestore.collection('orders').get();
    final orders = ordersSnapshot.docs
        .map((doc) => OrderModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
    final revenue = orders
        .where(
          (order) => order.status == 'PAID' || order.status == 'COMPLETED',
        )
        .fold<double>(
          0,
          (total, order) => total + order.totalAmount,
        );
    return {
      'totalRevenue': revenue,
      'totalOrders': orders.length,
      'totalGuests': orders.fold<int>(
        0,
        (total, order) => total + order.totalGuests,
      ),
      'pendingCount': orders.where((order) => order.status == 'PENDING').length,
    };
  }

  Future<List<OrderModel>> getAllOrders({
    required String statusFilter,
    required String searchQuery,
  }) async {
    final snapshot = await _firestore.collection('orders').get();
    final normalizedSearch = searchQuery.trim().toLowerCase();
    final orders = await Future.wait(
      snapshot.docs.map((doc) async {
        final order = OrderModel.fromFirestore(doc.id, doc.data());
        final payment = await getPaymentByOrderId(order.orderId ?? 0);
        return order.copyWith(paymentStatus: payment?.status);
      }),
    );
    return orders.where((order) {
      if (statusFilter != 'all' &&
          order.status.toUpperCase() != statusFilter.toUpperCase()) {
        return false;
      }
      if (normalizedSearch.isEmpty) return true;
      final searchText =
          '${order.orderCode} ${order.contactName} ${order.contactPhone} '
                  '${order.contactEmail}'
              .toLowerCase();
      return searchText.contains(normalizedSearch);
    }).toList(growable: false);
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

      final currentRole = (data['role'] as String? ?? 'TRAVELER').toUpperCase();
      if (currentRole == 'ADMIN' && (role != 'ADMIN' || status != 'ACTIVE')) {
        throw StateError('Không thể hạ quyền hoặc khóa tài khoản ADMIN.');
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
    final data = <String, dynamic>{
      'status': status,
      'subStatus': subStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (reason != null) {
      data['cancellationReason'] = reason;
    }
    await _firestore.collection('orders').doc(orderId.toString()).update(data);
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
          orderData['status'] != 'PAID' ||
          orderData['inventoryReleased'] != false) {
        throw StateError('Đơn không hợp lệ để admin hủy.');
      }
      if (!paymentSnapshot.exists ||
          paymentSnapshot.data()?['mode'] != 'DEMO' ||
          paymentSnapshot.data()?['status'] != 'SUCCESS') {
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
        'status': 'REFUNDED',
        'updatedAt': FieldValue.serverTimestamp(),
      });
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
        'content': reason,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> moderateReview({
    required int reviewId,
    required String status,
    String? reason,
  }) async {
    await _firestore.collection('reviews').doc(reviewId.toString()).update({
      'status': status,
      'moderationNote': reason,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
