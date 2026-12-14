# Final Completion Checklist - Việt Du Ký

## G10.2 - Kiểm kê schema và nghiệp vụ

- [x] Đọc cấu hình Firebase, indexes, seed, rules và repository hiện tại.
- [x] Đối chiếu SQLite legacy, backend ASP.NET và Firestore.
- [x] Xác định schema nhúng hiện tại:
  - `destinations.images`: ảnh hiện được nhúng trong document.
  - `orders.items`: chi tiết vé hiện được nhúng trong document.
  - `vouchers`: collection Firestore là nguồn voucher; voucher không có giới hạn lượt.
- [x] Hoàn thiện schema mới:
  - `destinationImages` top-level hoặc subcollection.
  - `orders/{orderId}/orderDetails/{ticketId}`.
  - `vouchers/{code}`.
- [x] Cập nhật Rules và Emulator tests.
- [x] Cập nhật repository/payload tương thích.

## G10.3 - Seed dữ liệu demo

- [x] Mở rộng 10-15 tỉnh thành (12).
- [x] Mở rộng 5-8 danh mục (7).
- [x] Tạo 20 địa danh Bắc/Trung/Nam.
- [x] Tạo 3-5 ảnh cho mỗi địa danh (3).
- [x] Tạo ADULT/CHILD cho mỗi địa danh.
- [x] Tạo 5 voucher.
- [x] Chuẩn bị 1 Admin, 3 Traveler demo bằng env, không hardcode.
- [x] Giữ create-if-missing và không tạo orders/payments.

## G10.4 - Traveler

- [x] Authentication/Profile Firebase.
- [x] Home/Search/Filter/Detail/Image Slider.
- [x] Favorite/Review/Notification.
- [x] Booking price/voucher/points/tax.
- [x] Checkout DEMO và lịch sử/hủy/hoàn kho.
- [x] Kiểm tra payload thực tế với Rules.

## G10.5 - Admin

- [x] Dashboard và quản lý đơn.
- [x] Quản lý tỉnh/danh mục/địa danh/ảnh/ticket.
- [x] Quản lý voucher.
- [x] Admin cancel/hoàn kho/refund.
- [x] Chỉ có role ADMIN/TRAVELER; chặn khóa/hạ quyền Admin.
- [x] Cấp quyền ADMIN cho Traveler có xác nhận; Rules chặn tự nâng quyền và xóa Admin.
- [x] Backup chỉ qua trusted host/Admin SDK.

## G10.6 - Bảo mật và test

- [x] Giữ 19 Booking Rules tests hiện tại.
- [x] Bổ sung schema tests.
- [x] Chống sửa orderDetails trái phép.
- [x] Rules xác thực voucher/discount/tổng tiền và chặn Traveler sửa voucher;
      không có bộ đếm hoặc giới hạn lượt voucher.
- [x] Chạy Flutter test/analyze.
- [x] Chạy Emulator suites.
- [x] Không build Android lặp lại sau mỗi thay đổi nhỏ (1 build cuối).

## G10.7 - Tài liệu và xác nhận

- [x] Cập nhật README/CHANGELOG/MIGRATION_MATRIX/TEST_REPORT.
- [x] Tạo FIRESTORE_SCHEMA.md.
- [x] Tạo ARCHITECTURE.md.
- [x] Tạo DEMO_GUIDE.md.
- [x] Chuẩn bị deploy/seed Cloud.
- [x] Chờ chủ dự án xác nhận trước deploy/seed/push.

## Dừng tại xác nhận

- Không deploy Cloud nếu chưa xác nhận.
- Không seed Cloud nếu chưa xác nhận.
- Không xóa dữ liệu Cloud/Backend/SQLite.
- Không push GitHub.
- Không chuyển sang G11 trước khi G10 được nghiệm thu.

## Final regression - 2026-12-14

- [x] Flutter test 22/22 PASS (chủ dự án xác nhận; không chạy lại vì source không đổi).
- [x] `flutter analyze --no-fatal-infos`: exit 0; 132 info được chấp nhận,
      0 warning, 0 error.
- [x] Admin, Auth/Profile, Favorite, Review, Notification Rules Emulator tests PASS.
- [x] Seed Emulator idempotency: lần 1 `created=144`, lần 2 `created=0`.
- [x] Cập nhật TEST_REPORT, MIGRATION_MATRIX, CHANGELOG, FIRESTORE_SCHEMA,
      README và checklist này.
- [ ] Deploy Rules/indexes hoặc seed Cloud (chờ xác nhận chủ dự án).

Local regression hoàn tất. Sẵn sàng dừng tại bước xác nhận trước Cloud deploy;
không có deploy hoặc seed Cloud nào được thực hiện.
