import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/services/booking_schedule.dart';

void main() {
  test('daysFromDuration đọc số ngày từ chuỗi thời lượng', () {
    expect(BookingSchedule.daysFromDuration('3 ngày 2 đêm'), 3);
    expect(BookingSchedule.daysFromDuration('2 ngày 1 đêm'), 2);
    expect(BookingSchedule.daysFromDuration('Trong ngày'), 1);
    expect(BookingSchedule.daysFromDuration(''), 1);
    expect(BookingSchedule.daysFromDuration(null), 1);
    expect(BookingSchedule.daysFromDuration('0 ngày'), 1);
  });

  test('ngày đi mặc định là hôm nay + 3 ngày (luôn ở tương lai)', () {
    final now = DateTime(2026, 12, 30, 22, 15);
    final departure = BookingSchedule.defaultDeparture(now);
    expect(departure, DateTime(2027, 1, 2));
    expect(BookingSchedule.format(departure), '02/01/2027');
  });

  test('ngày về = ngày đi + (số ngày - 1)', () {
    final departure = DateTime(2026, 12, 30);
    expect(BookingSchedule.returnDate(departure, 1), DateTime(2026, 12, 30));
    expect(BookingSchedule.returnDate(departure, 3), DateTime(2027, 1, 1));
  });

  test('format và tryParse đối xứng', () {
    final date = DateTime(2026, 3, 5);
    expect(BookingSchedule.format(date), '05/03/2026');
    expect(BookingSchedule.tryParse('05/03/2026'), date);
    expect(BookingSchedule.tryParse('sai-dinh-dang'), isNull);
    expect(BookingSchedule.tryParse('aa/bb/cc'), isNull);
  });

  test('điểm đón sinh theo địa danh thay vì cố định Hà Nội/Hạ Long', () {
    final options = BookingSchedule.pickupOptions(
      provinceName: 'Phú Quốc',
      address: 'Bãi Sao, Phú Quốc',
      destinationName: 'Làng chài Hàm Ninh',
    );
    expect(options, hasLength(3));
    expect(options[0], contains('Phú Quốc'));
    expect(options[2], contains('Làng chài Hàm Ninh'));
    expect(options.join(), isNot(contains('Hà Nội')));
    expect(options.join(), isNot(contains('Hạ Long')));
  });

  test('ngày đi hợp lệ phải strictly sau ngày hôm nay', () {
    final now = DateTime(2026, 12, 16, 23, 55);
    final earliest = BookingSchedule.earliestDeparture(now);
    expect(earliest, DateTime(2026, 12, 17));
    expect(BookingSchedule.isDepartureAfterToday(DateTime(2026, 12, 15), now), isFalse);
    expect(BookingSchedule.isDepartureAfterToday(DateTime(2026, 12, 16), now), isFalse);
    expect(BookingSchedule.isDepartureAfterToday(DateTime(2026, 12, 16, 0, 1), now), isFalse);
    expect(BookingSchedule.isDepartureAfterToday(DateTime(2026, 12, 17), now), isTrue);
    expect(BookingSchedule.isDepartureAfterToday(DateTime(2026, 12, 20), now), isTrue);
  });

  test('placeLabel ưu tiên tỉnh, rồi địa chỉ, rồi tên địa danh', () {
    expect(
      BookingSchedule.placeLabel(provinceName: ' Huế ', address: 'x, y'),
      'Huế',
    );
    expect(BookingSchedule.placeLabel(address: '12 Lê Lợi, Đà Nẵng'), 'Đà Nẵng');
    expect(BookingSchedule.placeLabel(destinationName: 'Hội An'), 'Hội An');
    expect(BookingSchedule.placeLabel(), 'điểm đến');
  });
}
