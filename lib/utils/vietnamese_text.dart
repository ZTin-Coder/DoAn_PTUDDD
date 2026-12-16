class VietnameseText {
  VietnameseText._();

  static const String _accentGroups =
      'àáạảãâầấậẩẫăằắặẳẵ'
      'èéẹẻẽêềếệểễ'
      'ìíịỉĩ'
      'òóọỏõôồốộổỗơờớợởỡ'
      'ùúụủũưừứựửữ'
      'ỳýỵỷỹ'
      'đ';

  static const String _plainGroups =
      'aaaaaaaaaaaaaaaaa'
      'eeeeeeeeeee'
      'iiiii'
      'ooooooooooooooooo'
      'uuuuuuuuuuu'
      'yyyyy'
      'd';

  static final Map<String, String> _charMap = {
    for (var i = 0; i < _accentGroups.length; i++)
      _accentGroups[i]: _plainGroups[i],
  };

  /// Chuẩn hóa chuỗi tiếng Việt về chữ thường không dấu và gộp khoảng trắng.
  static String normalize(String input) {
    final lower = input.toLowerCase().replaceAll(RegExp(r'[\u0300-\u036f]'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buffer.write(_charMap[ch] ?? ch);
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Kiểm tra [haystack] có chứa toàn bộ các từ khóa trong [query] hay không
  /// (không phân biệt hoa thường và bỏ qua dấu tiếng Việt).
  static bool matchesSearch(String haystack, String query) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return true;
    final normalizedHaystack = normalize(haystack);
    final tokens = normalizedQuery.split(' ');
    return tokens.every(normalizedHaystack.contains);
  }
}
