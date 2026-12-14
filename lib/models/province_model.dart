class ProvinceModel {
  final int? provinceId;
  final String name;
  final String region; // 'BAC' | 'TRUNG' | 'NAM'
  final String? description;
  final String? thumbnailPath;
  final String status; // 'ACTIVE' | 'INACTIVE'

  const ProvinceModel({
    this.provinceId,
    required this.name,
    required this.region,
    this.description,
    this.thumbnailPath,
    this.status = 'ACTIVE',
  });

  String get regionDisplayName {
    switch (region.toUpperCase()) {
      case 'BAC':
        return 'Bắc Bộ';
      case 'TRUNG':
        return 'Trung Bộ';
      case 'NAM':
        return 'Nam Bộ';
      default:
        return region;
    }
  }

  factory ProvinceModel.fromMap(Map<String, dynamic> map) {
    return ProvinceModel(
      provinceId: map['ProvinceID'] as int?,
      name: (map['Name'] ?? '') as String,
      region: (map['Region'] ?? 'BAC') as String,
      description: map['Description'] as String?,
      thumbnailPath: map['ThumbnailPath'] as String?,
      status: (map['Status'] ?? 'ACTIVE') as String,
    );
  }

  factory ProvinceModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    return ProvinceModel(
      provinceId:
          (data['legacyId'] as num?)?.toInt() ?? int.tryParse(documentId),
      name: (data['name'] ?? '') as String,
      region: (data['region'] ?? 'BAC') as String,
      description: data['description'] as String?,
      thumbnailPath: data['thumbnailUrl'] as String?,
      status: (data['status'] ?? 'ACTIVE') as String,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'legacyId': provinceId,
      'name': name,
      'region': region,
      'description': description,
      'thumbnailUrl': thumbnailPath,
      'status': status,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      if (provinceId != null) 'ProvinceID': provinceId,
      'Name': name,
      'Region': region,
      'Description': description,
      'ThumbnailPath': thumbnailPath,
      'Status': status,
    };
  }
}
