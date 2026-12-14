class FavoriteModel {
  final int? favoriteId;
  final int? userId;
  final String? firebaseUid;
  final int destinationId;
  final String createdAt;

  const FavoriteModel({
    this.favoriteId,
    this.userId,
    this.firebaseUid,
    required this.destinationId,
    required this.createdAt,
  });

  factory FavoriteModel.fromMap(Map<String, dynamic> map) {
    return FavoriteModel(
      favoriteId: map['FavoriteID'] as int?,
      userId: (map['UserID'] as num?)?.toInt(),
      firebaseUid: map['FirebaseUID'] as String?,
      destinationId: (map['DestinationID'] as num).toInt(),
      createdAt: (map['CreatedAt'] ?? '') as String,
    );
  }

  factory FavoriteModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    return FavoriteModel(
      favoriteId: int.tryParse(documentId),
      firebaseUid: data['userId'] as String?,
      destinationId: (data['destinationId'] as num).toInt(),
      createdAt: '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': firebaseUid,
      'destinationId': destinationId,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      if (favoriteId != null) 'FavoriteID': favoriteId,
      'UserID': userId,
      'DestinationID': destinationId,
      'CreatedAt': createdAt,
    };
  }
}
