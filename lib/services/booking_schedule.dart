/// Giá trị mặc định cho lịch trình đặt tour: ngày đi/về theo thời lượng thật
/// của tour và điểm đón theo địa danh (thuần logic để kiểm thử).
class BookingSchedule {
  BookingSchedule._();

  /// Khởi hành mặc định: 3 ngày kể từ hôm nay.
  static const int defaultLeadDays = 3;

  /// Ngày khởi hành sớm nhất hợp lệ: sau ngày hiện tại (tức từ ngày mai).
  static DateTime earliestDeparture([DateTime? now]) {
    final base = now ?? DateTime.now();
    return DateTime(base.year, base.month, base.day)
        .add(const Duration(days: 1));
  }

  /// Trả về true nếu [date] là ngày sau ngày hiện tại (> hôm nay).
  static bool isDepartureAfterToday(DateTime date, [DateTime? now]) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(earliestDeparture(now));
  }

  /// Số ngày của tour từ chuỗi như "3 ngày 2 đêm". "Trong ngày"/không có số
  /// được tính là 1 ngày.
  static int daysFromDuration(String? duration) {
    final match = RegExp(r'\d+').firstMatch(duration ?? '');
    final value = match == null ? 1 : int.parse(match.group(0)!);
    return value < 1 ? 1 : value;
  }

  static DateTime defaultDeparture([DateTime? now]) {
    final base = now ?? DateTime.now();
    return DateTime(base.year, base.month, base.day)
        .add(const Duration(days: defaultLeadDays));
  }

  /// Ngày về = ngày đi + (số ngày - 1). Tour 1 ngày về cùng ngày.
  static DateTime returnDate(DateTime departure, int days) {
    final span = (days < 1 ? 1 : days) - 1;
    return DateTime(departure.year, departure.month, departure.day)
        .add(Duration(days: span));
  }

  static String format(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  static DateTime? tryParse(String value) {
    final parts = value.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  /// Tên tỉnh/thành để hiển thị: ưu tiên `provinceName`, sau đó phần cuối của
  /// địa chỉ, cuối cùng dùng tên địa danh.
  static String placeLabel({
    String? provinceName,
    String? address,
    String? destinationName,
  }) {
    final province = provinceName?.trim() ?? '';
    if (province.isNotEmpty) return province;
    final parts = (address ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) return parts.last;
    final name = destinationName?.trim() ?? '';
    return name.isNotEmpty ? name : 'điểm đến';
  }

  static List<String> pickupOptions({
    String? provinceName,
    String? address,
    String? destinationName,
  }) {
    final place = placeLabel(
      provinceName: provinceName,
      address: address,
      destinationName: destinationName,
    );
    final meeting = (destinationName?.trim().isNotEmpty ?? false)
        ? destinationName!.trim()
        : place;
    return [
      '08:00 Sáng • Đón tại trung tâm $place',
      '06:30 Sáng • Đón tại khách sạn nội thành $place (Limousine VIP)',
      '11:30 Trưa • Tự túc có mặt tại điểm tập trung $meeting',
    ];
  }
}
