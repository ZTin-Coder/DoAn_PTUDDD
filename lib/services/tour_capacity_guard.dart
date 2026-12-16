class TourCapacityGuard {
  TourCapacityGuard._();

  /// Kiểm tra [newTotalCapacity] không được nhỏ hơn [activeBookedCount],
  /// trả về số suất còn trống mới (`>= 0`) để lưu vào tồn kho vé.
  static int resolveRemainingStock({
    required int newTotalCapacity,
    required int activeBookedCount,
    required String label,
  }) {
    if (newTotalCapacity < 0) {
      throw StateError('$label không được âm.');
    }
    if (newTotalCapacity < activeBookedCount) {
      throw StateError(
        '$label ($newTotalCapacity) không thể nhỏ hơn số khách đang đặt ($activeBookedCount).',
      );
    }
    return newTotalCapacity - activeBookedCount;
  }
}
