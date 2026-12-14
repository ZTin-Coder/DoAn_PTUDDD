class TicketModel {
  final int? ticketId;
  final int destinationId;
  final String ticketName;
  final String? ticketType;
  final String? description;
  final double price;
  final int stockQuantity;
  final String status; // 'AVAILABLE' | 'UNAVAILABLE'

  const TicketModel({
    this.ticketId,
    required this.destinationId,
    required this.ticketName,
    this.ticketType,
    this.description,
    required this.price,
    this.stockQuantity = 1000,
    this.status = 'AVAILABLE',
  });

  bool get isAvailable =>
      status.toUpperCase() == 'AVAILABLE' && stockQuantity > 0;

  factory TicketModel.fromMap(Map<String, dynamic> map) {
    return TicketModel(
      ticketId: map['TicketID'] as int?,
      destinationId: (map['DestinationID'] as num).toInt(),
      ticketName: (map['TicketName'] ?? '') as String,
      ticketType: map['TicketType'] as String?,
      description: map['Description'] as String?,
      price: (map['Price'] as num?)?.toDouble() ?? 0.0,
      stockQuantity: (map['StockQuantity'] as num?)?.toInt() ?? 0,
      status: (map['Status'] ?? 'AVAILABLE') as String,
    );
  }

  factory TicketModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    return TicketModel(
      ticketId: (data['legacyId'] as num?)?.toInt() ?? int.tryParse(documentId),
      destinationId: (data['destinationId'] as num?)?.toInt() ?? 0,
      ticketName: (data['ticketName'] ?? '') as String,
      ticketType: data['ticketType'] as String?,
      description: data['description'] as String?,
      price: (data['price'] as num?)?.toDouble() ?? 0,
      stockQuantity: (data['stockQuantity'] as num?)?.toInt() ?? 0,
      status: (data['status'] ?? 'UNAVAILABLE') as String,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'legacyId': ticketId,
      'destinationId': destinationId,
      'ticketName': ticketName,
      'ticketType': ticketType,
      'description': description,
      'price': price.round(),
      'stockQuantity': stockQuantity,
      'status': status,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      if (ticketId != null) 'TicketID': ticketId,
      'DestinationID': destinationId,
      'TicketName': ticketName,
      'TicketType': ticketType,
      'Description': description,
      'Price': price,
      'StockQuantity': stockQuantity,
      'Status': status,
    };
  }

  TicketModel copyWith({
    int? ticketId,
    int? destinationId,
    String? ticketName,
    String? ticketType,
    String? description,
    double? price,
    int? stockQuantity,
    String? status,
  }) {
    return TicketModel(
      ticketId: ticketId ?? this.ticketId,
      destinationId: destinationId ?? this.destinationId,
      ticketName: ticketName ?? this.ticketName,
      ticketType: ticketType ?? this.ticketType,
      description: description ?? this.description,
      price: price ?? this.price,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      status: status ?? this.status,
    );
  }
}
