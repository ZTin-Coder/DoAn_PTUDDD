class Landmark {
  final int? id;
  final String name;
  final String description;
  final String address;
  final String? imageUrl;
  final double? latitude;
  final double? longitude;

  const Landmark({
    this.id,
    required this.name,
    required this.description,
    required this.address,
    this.imageUrl,
    this.latitude,
    this.longitude,
  });

  factory Landmark.fromJson(Map<String, dynamic> json) {
    dynamic valueFor(Iterable<String> names) {
      for (final entry in json.entries) {
        if (names
            .any((name) => name.toLowerCase() == entry.key.toLowerCase())) {
          return entry.value;
        }
      }
      return null;
    }

    final rawName = valueFor(const ['name', 'landmarkName', 'destinationName']);
    if (rawName is! String || rawName.trim().isEmpty) {
      throw const FormatException(
          'Landmark JSON must contain a non-empty name.');
    }

    final rawId = valueFor(const ['id', 'landmarkId', 'destinationId']);
    final rawLatitude = valueFor(const ['latitude', 'lat']);
    final rawLongitude = valueFor(const ['longitude', 'lng', 'lon']);
    return Landmark(
      id: rawId is num ? rawId.toInt() : int.tryParse('$rawId'),
      name: rawName,
      description:
          (valueFor(const ['description', 'summary']) as String?) ?? '',
      address: (valueFor(const ['address', 'location']) as String?) ?? '',
      imageUrl: valueFor(
        const ['imageUrl', 'image', 'coverImageUrl', 'coverImagePath'],
      ) as String?,
      latitude: rawLatitude is num
          ? rawLatitude.toDouble()
          : double.tryParse('$rawLatitude'),
      longitude: rawLongitude is num
          ? rawLongitude.toDouble()
          : double.tryParse('$rawLongitude'),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'name': name,
        'description': description,
        'address': address,
        'imageUrl': imageUrl,
        'latitude': latitude,
        'longitude': longitude,
      };
}
