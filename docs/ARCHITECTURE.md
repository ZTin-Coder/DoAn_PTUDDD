# Architecture - Việt Du Ký

## Kiến trúc 3 tầng

- Presentation: `lib/screens`, `lib/widgets`, `lib/providers`
- Application: `lib/services`, controller/service nghiệp vụ
- Data: `lib/models`, `lib/data/repositories`, Firebase SDK

Provider/ChangeNotifier giữ state và UI. UI không trực tiếp thực hiện
transaction phức tạp. Repository chịu truy cập Firestore.

## Booking

`BookingService` tính giá và tạo `OrderModel`/`OrderDetailModel`.
`BookingRepository` thực hiện transaction:

1. Kiểm tra idempotency requestId.
2. Kiểm tra profile, destination, ticket, voucher và tồn kho.
3. Cập nhật ticket.
4. Tạo order, payment, notification và orderDetails.

`firestore.rules` kiểm tra cross-document và chặn client sửa chi tiết.

## Admin

`AdminController` gọi `AdminRepository`, `DestinationRepository` và
`VoucherRepository`. Admin cancel thực hiện transaction hoàn kho, hoàn tiền
và cập nhật order/notification.

## Schema compatibility

- `destinations.images` là fallback legacy.
- `destinationImages` là collection chuẩn mới.
- `orders.items` là payload Rules hiện hành.
- `orders/{id}/orderDetails` là mirror atomic.
- `vouchers` là nguồn discount thực tế.

## Legacy

`DatabaseHelper`, `ApiService`, `LandmarkProvider`, SQLite và ASP.NET được
giữ để bảo toàn dữ liệu. Chưa được xóa trước nghiệm thu.
