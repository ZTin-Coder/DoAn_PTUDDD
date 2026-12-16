import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/order_model.dart';
import 'package:viet_du_ky/services/admin_order_filter.dart';

OrderModel _order(String status, {String subStatus = 'NONE'}) => OrderModel(
      userId: 0,
      totalAmount: 1000000,
      bookingDate: '',
      status: status,
      subStatus: subStatus,
      createdAt: '',
      updatedAt: '',
      orderCode: '#BK-1',
      destinationId: 1,
      contactName: 'A',
      contactPhone: '0',
      contactEmail: 'a@a.a',
    );

void main() {
  test('tab Hoàn thành khớp đơn COMPLETED', () {
    expect(AdminOrderFilter.matches('checkedin', _order('COMPLETED')), isTrue);
    expect(AdminOrderFilter.matches('checkedin', _order('PAID')), isFalse);
  });

  test('tab Hoãn / Hủy khớp CANCELLED và yêu cầu hủy', () {
    expect(AdminOrderFilter.matches('cancel', _order('CANCELLED')), isTrue);
    expect(
      AdminOrderFilter.matches(
        'cancel',
        _order('PAID', subStatus: 'CANCEL_REQUESTED'),
      ),
      isTrue,
    );
    expect(AdminOrderFilter.matches('cancel', _order('PAID')), isFalse);
  });

  test('tab Đã duyệt vé không lẫn đơn đang yêu cầu hủy', () {
    expect(AdminOrderFilter.matches('paid', _order('PAID')), isTrue);
    expect(
      AdminOrderFilter.matches(
        'paid',
        _order('PAID', subStatus: 'CANCEL_REQUESTED'),
      ),
      isFalse,
    );
  });

  test('tab Tất cả và Chờ duyệt', () {
    for (final status in ['PENDING', 'PAID', 'COMPLETED', 'CANCELLED']) {
      expect(AdminOrderFilter.matches('all', _order(status)), isTrue);
    }
    expect(AdminOrderFilter.matches('pending', _order('PENDING')), isTrue);
    expect(AdminOrderFilter.matches('pending', _order('PAID')), isFalse);
  });

  test('mã status trực tiếp vẫn hoạt động (tương thích ngược)', () {
    expect(AdminOrderFilter.matches('COMPLETED', _order('COMPLETED')), isTrue);
  });
}
