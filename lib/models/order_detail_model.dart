class OrderDetailModel {
  final int? orderDetailId;
  final int orderId;
  final int destinationId;
  final String ticketId;
  final int quantity;
  final double unitPrice;
  final double subTotal;
  final String? ticketName;

  const OrderDetailModel({
    this.orderDetailId,
    required this.orderId,
    this.destinationId = 0,
    required this.ticketId,
    required this.quantity,
    required this.unitPrice,
    required this.subTotal,
    this.ticketName,
  });

  factory OrderDetailModel.fromMap(Map<String, dynamic> map) {
    return OrderDetailModel(
      orderDetailId: map['OrderDetailID'] as int?,
      orderId: (map['OrderID'] as num).toInt(),
      destinationId: (map['DestinationID'] as num?)?.toInt() ?? 0,
      ticketId: map['TicketID'].toString(),
      quantity: (map['Quantity'] as num).toInt(),
      unitPrice: (map['UnitPrice'] as num).toDouble(),
      subTotal: (map['SubTotal'] as num).toDouble(),
      ticketName: map['TicketName'] as String?,
    );
  }

  factory OrderDetailModel.fromFirestore(
    String detailId,
    Map<String, dynamic> data,
  ) {
    return OrderDetailModel(
      orderDetailId: int.tryParse(detailId),
      orderId: (data['orderId'] as num?)?.toInt() ?? 0,
      destinationId: (data['destinationId'] as num?)?.toInt() ?? 0,
      ticketId: data['ticketId']?.toString() ?? detailId,
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (data['unitPrice'] as num?)?.toDouble() ?? 0,
      subTotal: (data['subTotal'] as num?)?.toDouble() ?? 0,
      ticketName: data['ticketName'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'orderId': orderId,
      'destinationId': destinationId,
      'ticketId': ticketId,
      'quantity': quantity,
      'unitPrice': unitPrice.round(),
      'subTotal': subTotal.round(),
      'ticketName': ticketName,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      if (orderDetailId != null) 'OrderDetailID': orderDetailId,
      'OrderID': orderId,
      'DestinationID': destinationId,
      'TicketID': int.tryParse(ticketId),
      'Quantity': quantity,
      'UnitPrice': unitPrice,
      'SubTotal': subTotal,
    };
  }

  OrderDetailModel copyWith({
    int? orderId,
    int? destinationId,
    int? quantity,
    double? subTotal,
  }) {
    return OrderDetailModel(
      orderDetailId: orderDetailId,
      orderId: orderId ?? this.orderId,
      destinationId: destinationId ?? this.destinationId,
      ticketId: ticketId,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice,
      subTotal: subTotal ?? this.subTotal,
      ticketName: ticketName,
    );
  }
}
