/// Quy tắc điểm Ký Sự & hạng thành viên (thuần logic, không phụ thuộc Firebase
/// để có thể kiểm thử đơn vị).
class LoyaltyService {
  LoyaltyService._();

  /// Điểm thưởng khi đánh giá được duyệt lần đầu.
  static const int reviewRewardPoints = 100;

  /// 1000 điểm đổi được 100.000đ ở bước thanh toán.
  static const int redeemPoints = 1000;
  static const int redeemDiscountAmount = 100000;

  static const String tierBronze = 'ĐỒNG';
  static const String tierSilver = 'BẠC';
  static const String tierGold = 'VÀNG';
  static const String tierPlatinum = 'BẠCH KIM';

  static const List<String> tiers = [
    tierBronze,
    tierSilver,
    tierGold,
    tierPlatinum,
  ];

  /// Ngưỡng điểm tối thiểu của từng hạng, cùng thứ tự với [tiers].
  static const List<int> tierThresholds = [0, 500, 1000, 2000];

  /// Điểm thưởng khi đơn chuyển sang COMPLETED: 0,02% tổng tiền (làm tròn
  /// xuống). Dùng số nguyên để tránh sai số số thực.
  static int completionPoints(num totalAmount) {
    final amount = totalAmount.round();
    if (amount <= 0) return 0;
    return (amount * 2) ~/ 10000;
  }

  static String tierForPoints(int points) {
    var result = tiers.first;
    for (var i = 0; i < tiers.length; i++) {
      if (points >= tierThresholds[i]) result = tiers[i];
    }
    return result;
  }

  static int tierRank(String? tier) {
    final index = tiers.indexOf((tier ?? '').trim().toUpperCase());
    return index < 0 ? 0 : index;
  }

  /// Hạng mới sau khi đổi điểm. Không bao giờ hạ hạng: khách tiêu điểm để giảm
  /// giá không bị mất hạng đã đạt.
  static String resolveTier(String? currentTier, int points) {
    final byPoints = tierForPoints(points);
    return tierRank(byPoints) >= tierRank(currentTier)
        ? byPoints
        : tiers[tierRank(currentTier)];
  }

  /// Số điểm còn thiếu để lên hạng kế tiếp, `null` nếu đã ở hạng cao nhất.
  static int? pointsToNextTier(int points) {
    for (final threshold in tierThresholds) {
      if (points < threshold) return threshold - points;
    }
    return null;
  }

  /// Tiến độ (0..1) trong khoảng của hạng hiện tại.
  static double tierProgress(int points) {
    for (var i = tierThresholds.length - 1; i >= 0; i--) {
      if (points >= tierThresholds[i]) {
        if (i == tierThresholds.length - 1) return 1;
        final low = tierThresholds[i];
        final high = tierThresholds[i + 1];
        return ((points - low) / (high - low)).clamp(0.0, 1.0);
      }
    }
    return 0;
  }

  static bool canRedeem(int availablePoints) => availablePoints >= redeemPoints;
}
