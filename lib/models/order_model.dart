import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  /// Sắp xếp đơn mới nhất lên đầu: ưu tiên `createdAt`, nếu thiếu/bằng nhau
  /// thì dùng `orderId` (được sinh theo thời gian nên lớn hơn = mới hơn).
  static int compareNewestFirst(OrderModel a, OrderModel b) {
    final timeA = DateTime.tryParse(a.createdAt);
    final timeB = DateTime.tryParse(b.createdAt);
    if (timeA != null && timeB != null) {
      final byTime = timeB.compareTo(timeA);
      if (byTime != 0) return byTime;
    }
    return (b.orderId ?? 0).compareTo(a.orderId ?? 0);
  }

  static List<OrderModel> sortNewestFirst(Iterable<OrderModel> orders) =>
      orders.toList()..sort(compareNewestFirst);

  /// Thứ tự ưu tiên khi hiển thị danh sách: chưa duyệt (PENDING) → đã duyệt
  /// nhưng chưa check-in (PAID) → hoàn thành (COMPLETED) → hủy/khác.
  static int statusPriority(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return 0;
      case 'PAID':
        return 1;
      case 'COMPLETED':
        return 2;
      default:
        return 3;
    }
  }

  /// Sắp theo nhóm trạng thái, trong mỗi nhóm đơn mới nhất nằm trên cùng.
  static List<OrderModel> sortByStatusPriority(Iterable<OrderModel> orders) =>
      orders.toList()
        ..sort((a, b) {
          final byStatus =
              statusPriority(a.status).compareTo(statusPriority(b.status));
          return byStatus != 0 ? byStatus : compareNewestFirst(a, b);
        });

  final int? orderId;
  final int userId;
  final String? firebaseUid;
  final double totalAmount;
  final String bookingDate;
  final String status; // 'PENDING' | 'PAID' | 'CANCELLED' | 'COMPLETED'
  final String createdAt;
  final String updatedAt;

  // Extended columns
  final String orderCode;
  final int destinationId;
  final int adultCount;
  final int childCount;
  final String cabinClass;
  final double cabinSurcharge;
  final String pickupPoint;
  final String contactName;
  final String contactPhone;
  final String contactEmail;
  final String? specialRequest;
  final String? voucherCode;
  final double discountAmount;
  final int pointsUsed;
  final double taxAmount;
  final String
      subStatus; // 'NONE' | 'CHECKED_IN' | 'CANCEL_REQUESTED' | 'RESERVE_APPROVED'
  final String? cancelReason;

  // Joined fields for UI display
  final String? destinationName;
  final String? destinationImage;
  final String? destinationDuration;
  final String? provinceName;
  final String? paymentMethod;
  final String? transactionId;
  final String? memberTier;
  final String? guideName;
  final int? reviewRating;
  final String? paymentStatus;
  final List<Map<String, dynamic>> items;

  const OrderModel({
    this.orderId,
    required this.userId,
    this.firebaseUid,
    required this.totalAmount,
    required this.bookingDate,
    this.status = 'PENDING',
    required this.createdAt,
    required this.updatedAt,
    required this.orderCode,
    required this.destinationId,
    this.adultCount = 2,
    this.childCount = 0,
    this.cabinClass = 'Deluxe Ocean View',
    this.cabinSurcharge = 0,
    this.pickupPoint = '08:00 Sáng • Đón tại Nhà Hát Lớn Hà Nội',
    required this.contactName,
    required this.contactPhone,
    required this.contactEmail,
    this.specialRequest,
    this.voucherCode,
    this.discountAmount = 0,
    this.pointsUsed = 0,
    this.taxAmount = 0,
    this.subStatus = 'NONE',
    this.cancelReason,
    this.destinationName,
    this.destinationImage,
    this.destinationDuration,
    this.provinceName,
    this.paymentMethod,
    this.transactionId,
    this.memberTier,
    this.guideName,
    this.reviewRating,
    this.paymentStatus,
    this.items = const [],
  });

  int get totalGuests => adultCount + childCount;

  String get guestSummaryText => childCount > 0
      ? '$adultCount Lớn, $childCount Trẻ em'
      : '$adultCount Người lớn';

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    return OrderModel(
      orderId: map['OrderID'] as int?,
      userId: (map['UserID'] as num).toInt(),
      firebaseUid: map['FirebaseUID'] as String?,
      totalAmount: (map['TotalAmount'] as num?)?.toDouble() ?? 0.0,
      bookingDate: (map['BookingDate'] ?? '') as String,
      status: (map['Status'] ?? 'PENDING') as String,
      createdAt: (map['CreatedAt'] ?? '') as String,
      updatedAt: (map['UpdatedAt'] ?? '') as String,
      orderCode: (map['OrderCode'] ?? '#BK-9024') as String,
      destinationId: (map['DestinationID'] as num?)?.toInt() ?? 1,
      adultCount: (map['AdultCount'] as num?)?.toInt() ?? 2,
      childCount: (map['ChildCount'] as num?)?.toInt() ?? 0,
      cabinClass: (map['CabinClass'] ?? 'Deluxe Ocean View') as String,
      cabinSurcharge: (map['CabinSurcharge'] as num?)?.toDouble() ?? 0.0,
      pickupPoint: (map['PickupPoint'] ??
          '08:00 Sáng • Đón tại Nhà Hát Lớn Hà Nội') as String,
      contactName: (map['ContactName'] ?? '') as String,
      contactPhone: (map['ContactPhone'] ?? '') as String,
      contactEmail: (map['ContactEmail'] ?? '') as String,
      specialRequest: map['SpecialRequest'] as String?,
      voucherCode: map['VoucherCode'] as String?,
      discountAmount: (map['DiscountAmount'] as num?)?.toDouble() ?? 0.0,
      pointsUsed: (map['PointsUsed'] as num?)?.toInt() ?? 0,
      taxAmount: (map['TaxAmount'] as num?)?.toDouble() ?? 0.0,
      subStatus: (map['SubStatus'] ?? 'NONE') as String,
      cancelReason: map['CancelReason'] as String?,
      destinationName: map['DestinationName'] as String?,
      destinationImage: map['DestinationImage'] as String?,
      destinationDuration: map['DestinationDuration'] as String?,
      provinceName: map['ProvinceName'] as String?,
      paymentMethod: map['PaymentMethod'] as String?,
      transactionId: map['TransactionID'] as String?,
      memberTier: map['MemberTier'] as String?,
      guideName: map['GuideName'] as String?,
      reviewRating: (map['ReviewRating'] as num?)?.toInt(),
      paymentStatus: map['PaymentStatus'] as String?,
      items: const [],
    );
  }

  factory OrderModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    final bookingDate = data['bookingDate'];
    return OrderModel(
      orderId: (data['legacyId'] as num?)?.toInt() ?? int.tryParse(documentId),
      userId: 0,
      firebaseUid: data['userId'] as String?,
      totalAmount: (data['totalAmount'] as num?)?.toDouble() ?? 0,
      bookingDate: bookingDate is Timestamp
          ? bookingDate.toDate().toIso8601String()
          : '',
      status: (data['status'] ?? 'PENDING') as String,
      createdAt:
          createdAt is Timestamp ? createdAt.toDate().toIso8601String() : '',
      updatedAt:
          updatedAt is Timestamp ? updatedAt.toDate().toIso8601String() : '',
      orderCode: (data['orderCode'] ?? '') as String,
      destinationId: (data['destinationId'] as num?)?.toInt() ?? 0,
      adultCount: (data['adultCount'] as num?)?.toInt() ?? 0,
      childCount: (data['childCount'] as num?)?.toInt() ?? 0,
      cabinClass: (data['cabinClass'] ?? '') as String,
      cabinSurcharge: (data['cabinSurcharge'] as num?)?.toDouble() ?? 0,
      pickupPoint: (data['pickupPoint'] ?? '') as String,
      contactName: (data['contactName'] ?? '') as String,
      contactPhone: (data['contactPhone'] ?? '') as String,
      contactEmail: (data['contactEmail'] ?? '') as String,
      specialRequest: data['specialRequest'] as String?,
      voucherCode: data['voucherCode'] as String?,
      discountAmount: (data['discountAmount'] as num?)?.toDouble() ?? 0,
      pointsUsed: (data['pointsUsed'] as num?)?.toInt() ?? 0,
      taxAmount: (data['taxAmount'] as num?)?.toDouble() ?? 0,
      subStatus: (data['subStatus'] ?? 'NONE') as String,
      cancelReason: data['cancellationReason'] as String?,
      destinationName: data['destinationName'] as String?,
      destinationImage: data['destinationImage'] as String?,
      destinationDuration: data['destinationDuration'] as String?,
      provinceName: data['provinceName'] as String?,
      paymentMethod: (data['paymentMethod'] ?? data['paymentMode']) as String?,
      transactionId: data['transactionId'] as String?,
      memberTier: data['memberTier'] as String?,
      guideName: data['guideName'] as String?,
      paymentStatus: data['paymentStatus'] as String?,
      items: (data['items'] as List?)
              ?.whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList(growable: false) ??
          const [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'legacyId': orderId,
      'userId': firebaseUid,
      'totalAmount': totalAmount.round(),
      'bookingDate': bookingDate,
      'status': status,
      'orderCode': orderCode,
      'destinationId': destinationId,
      'adultCount': adultCount,
      'childCount': childCount,
      'cabinClass': cabinClass,
      'cabinSurcharge': cabinSurcharge.round(),
      'pickupPoint': pickupPoint,
      'contactName': contactName,
      'contactPhone': contactPhone,
      'contactEmail': contactEmail,
      'specialRequest': specialRequest,
      'voucherCode': voucherCode,
      'discountAmount': discountAmount.round(),
      'pointsUsed': pointsUsed,
      'taxAmount': taxAmount.round(),
      'subStatus': subStatus,
      'cancellationReason': cancelReason,
      'destinationName': destinationName,
      'destinationImage': destinationImage,
      'destinationDuration': destinationDuration,
      'provinceName': provinceName,
      'paymentMode': 'DEMO',
      'paymentMethod': paymentMethod ?? 'DEMO',
      'transactionId': transactionId,
      'memberTier': memberTier,
      'guideName': guideName,
      'inventoryReleased': false,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      if (orderId != null) 'OrderID': orderId,
      'UserID': userId,
      'TotalAmount': totalAmount,
      'BookingDate': bookingDate,
      'Status': status,
      'CreatedAt': createdAt,
      'UpdatedAt': updatedAt,
      'OrderCode': orderCode,
      'DestinationID': destinationId,
      'AdultCount': adultCount,
      'ChildCount': childCount,
      'CabinClass': cabinClass,
      'CabinSurcharge': cabinSurcharge,
      'PickupPoint': pickupPoint,
      'ContactName': contactName,
      'ContactPhone': contactPhone,
      'ContactEmail': contactEmail,
      'SpecialRequest': specialRequest,
      'VoucherCode': voucherCode,
      'DiscountAmount': discountAmount,
      'PointsUsed': pointsUsed,
      'TaxAmount': taxAmount,
      'SubStatus': subStatus,
      'CancelReason': cancelReason,
      'DestinationName': destinationName,
      'DestinationImage': destinationImage,
      'DestinationDuration': destinationDuration,
      'ProvinceName': provinceName,
      'PaymentMethod': paymentMethod,
      'TransactionID': transactionId,
      'MemberTier': memberTier,
      'GuideName': guideName,
      'ReviewRating': reviewRating,
      'PaymentStatus': paymentStatus,
      'items': items,
    };
  }

  OrderModel copyWith({
    int? orderId,
    String? firebaseUid,
    String? status,
    double? totalAmount,
    double? taxAmount,
    double? discountAmount,
    String? paymentMethod,
    String? paymentStatus,
    List<Map<String, dynamic>>? items,
  }) {
    return OrderModel(
      orderId: orderId ?? this.orderId,
      userId: userId,
      firebaseUid: firebaseUid ?? this.firebaseUid,
      totalAmount: totalAmount ?? this.totalAmount,
      bookingDate: bookingDate,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
      orderCode: orderCode,
      destinationId: destinationId,
      adultCount: adultCount,
      childCount: childCount,
      cabinClass: cabinClass,
      cabinSurcharge: cabinSurcharge,
      pickupPoint: pickupPoint,
      contactName: contactName,
      contactPhone: contactPhone,
      contactEmail: contactEmail,
      specialRequest: specialRequest,
      voucherCode: voucherCode,
      discountAmount: discountAmount ?? this.discountAmount,
      pointsUsed: pointsUsed,
      taxAmount: taxAmount ?? this.taxAmount,
      subStatus: subStatus,
      cancelReason: cancelReason,
      destinationName: destinationName,
      destinationImage: destinationImage,
      destinationDuration: destinationDuration,
      provinceName: provinceName,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      transactionId: transactionId,
      memberTier: memberTier,
      guideName: guideName,
      reviewRating: reviewRating,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      items: items ?? this.items,
    );
  }
}
