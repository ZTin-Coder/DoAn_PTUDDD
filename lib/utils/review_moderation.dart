/// Local, explainable hints for admins; never decides whether to hide a review.
class ReviewRisk {
  final int score;
  final List<String> reasons;
  const ReviewRisk(this.score, this.reasons);
  String get label => score >= 4 ? 'Cao' : score >= 2 ? 'Trung bình' : 'Thấp';
}

class ReviewModeration {
  static ReviewRisk inspect(String comment) {
    final text = comment.toLowerCase().trim();
    final reasons = <String>[];
    var score = 0;
    void flag(int points, String reason) {
      score += points;
      reasons.add(reason);
    }

    if (RegExp(r'https?://|www\.|t\.me/').hasMatch(text)) {
      flag(2, 'Có liên kết bên ngoài');
    }
    if (RegExp(r'khuyến\s*mãi|mua\s*ngay|inbox|kiếm\s*tiền|đăng\s*ký\s*ngay|casino|quảng\s*cáo|zalo\s*[:0-9]').hasMatch(text)) {
      flag(2, 'Có từ khóa quảng bá / mời chào');
    }
    if (RegExp(r'(.)\1{5,}').hasMatch(text)) {
      flag(1, 'Có ký tự lặp liên tiếp');
    }
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 8 && words.toSet().length / words.length <= 0.35) {
      flag(2, 'Tỷ lệ từ lặp cao');
    }
    if (RegExp(r'(^|[\s.,!?])(?:địt|đụ|đmm|đcm|fuck|cút|ngu)(?=$|[\s.,!?])').hasMatch(text)) {
      flag(3, 'Có từ ngữ cần kiểm tra trong ngữ cảnh');
    }
    return ReviewRisk(score, List.unmodifiable(reasons));
  }
}
