import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/utils/vietnamese_text.dart';

class DestinationSearchFilter {
  DestinationSearchFilter._();

  static const Map<String, List<String>> _styleSynonyms = {
    'thien nhien hoang so': ['thien nhien', 'hoang so', 'sinh thai'],
    'nghi duong sang trong': ['nghi duong'],
    'van hoa tam linh': ['van hoa', 'tam linh', 'di san'],
    'kham pha am thuc': ['am thuc'],
    'trekking leo nui': ['trekking', 'leo nui', 'nui'],
  };

  static bool matches(
    DestinationModel destination, {
    String? keyword,
    String? region,
    bool onlyUnesco = false,
    double? maxPrice,
    String? duration,
    List<String>? travelStyles,
    int? categoryId,
  }) {
    if (onlyUnesco && destination.isUnesco != 1) return false;

    final normalizedRegion = region?.trim().toUpperCase();
    if (normalizedRegion != null &&
        normalizedRegion.isNotEmpty &&
        normalizedRegion != 'ALL' &&
        destination.region?.toUpperCase() != normalizedRegion) {
      return false;
    }

    if (categoryId != null && destination.categoryId != categoryId) {
      return false;
    }

    if (maxPrice != null && destination.basePrice > maxPrice) {
      return false;
    }

    final normalizedDuration =
        duration == null ? '' : VietnameseText.normalize(duration);
    if (normalizedDuration.isNotEmpty) {
      final destDuration = VietnameseText.normalize(destination.duration);
      final matchesOneDay = normalizedDuration == 'trong ngay' &&
          (destDuration.contains('1 ngay') ||
              destDuration.contains('trong ngay'));
      if (!matchesOneDay && !destDuration.contains(normalizedDuration)) {
        return false;
      }
    }

    if (travelStyles != null && travelStyles.isNotEmpty) {
      final styleCorpus = VietnameseText.normalize(
        '${destination.travelStyles} ${destination.highlights} '
        '${destination.badges} ${destination.categoryName ?? ''} '
        '${destination.summary} ${destination.description}',
      );
      for (final style in travelStyles) {
        final normalizedStyle = VietnameseText.normalize(style);
        if (normalizedStyle.isEmpty) continue;
        final candidates = _styleSynonyms[normalizedStyle] ?? [normalizedStyle];
        if (!candidates.any(styleCorpus.contains)) {
          return false;
        }
      }
    }

    if (keyword != null && keyword.trim().isNotEmpty) {
      final haystack = '${destination.name} ${destination.summary} '
          '${destination.address} ${destination.provinceName ?? ''} '
          '${destination.categoryName ?? ''} ${destination.tourCode}';
      if (!VietnameseText.matchesSearch(haystack, keyword)) {
        return false;
      }
    }

    return true;
  }

  static List<DestinationModel> filter(
    Iterable<DestinationModel> items, {
    String? keyword,
    String? region,
    bool onlyUnesco = false,
    double? maxPrice,
    String? duration,
    List<String>? travelStyles,
    int? categoryId,
  }) {
    return items
        .where(
          (destination) => matches(
            destination,
            keyword: keyword,
            region: region,
            onlyUnesco: onlyUnesco,
            maxPrice: maxPrice,
            duration: duration,
            travelStyles: travelStyles,
            categoryId: categoryId,
          ),
        )
        .toList(growable: false);
  }
}
