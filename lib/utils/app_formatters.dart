import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _currencyFormat =
      NumberFormat.currency(locale: 'vi_VN', symbol: '', decimalDigits: 0);

  static String formatCurrency(num value) =>
      '${_currencyFormat.format(value).trim()}đ';

  static String formatPriceSymbol(num value) =>
      '${_currencyFormat.format(value).trim()}₫';

  static String formatNumber(num value) =>
      NumberFormat.decimalPattern('vi_VN').format(value);

  static String formatRelativeTime(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;

    final difference = DateTime.now().difference(date);
    if (difference.isNegative || difference.inMinutes < 1) return 'Vừa xong';
    if (difference.inHours < 1) return '${difference.inMinutes} phút trước';
    if (difference.inDays < 1) return '${difference.inHours} giờ trước';
    if (difference.inDays < 30) return '${difference.inDays} ngày trước';
    return DateFormat('dd/MM/yyyy').format(date);
  }
}
