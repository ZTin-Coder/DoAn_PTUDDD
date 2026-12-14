class DestinationImageModel {
  final int? imageId;
  final int destinationId;
  final String imagePath;
  final String? caption;
  final int sortOrder;

  const DestinationImageModel({
    this.imageId,
    required this.destinationId,
    required this.imagePath,
    this.caption,
    this.sortOrder = 0,
  });

  factory DestinationImageModel.fromMap(Map<String, dynamic> map) {
    return DestinationImageModel(
      imageId: map['ImageID'] as int?,
      destinationId: (map['DestinationID'] as num).toInt(),
      imagePath: (map['ImagePath'] ?? '') as String,
      caption: map['Caption'] as String?,
      sortOrder: (map['SortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  factory DestinationImageModel.fromFirestore(
    Map<String, dynamic> data,
    int destinationId,
  ) {
    return DestinationImageModel(
      imageId: (data['legacyId'] as num?)?.toInt(),
      destinationId: destinationId,
      imagePath: (data['imageUrl'] ?? '') as String,
      caption: data['caption'] as String?,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'destinationId': destinationId,
      'imageUrl': imagePath,
      'caption': caption,
      'sortOrder': sortOrder,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      if (imageId != null) 'ImageID': imageId,
      'DestinationID': destinationId,
      'ImagePath': imagePath,
      'Caption': caption,
      'SortOrder': sortOrder,
    };
  }
}
