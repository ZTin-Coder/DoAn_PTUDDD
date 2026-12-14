# Changelog

## Firebase migration - partial

- Thêm `firebase_core`, `firebase_auth`, `cloud_firestore`.
- Sinh `lib/firebase_options.dart` và `android/app/google-services.json` cho
  project `vietdukyproject`.
- Khởi tạo Firebase trước khi chạy app.
- Thay Auth local/SHA-256 bằng Firebase Auth email/password.
- Tạo profile `users/{uid}` với role `TRAVELER` và status `ACTIVE`.
- Chặn đăng ký tự cấp role admin; role admin phải được chủ dự án cấp.
- Thêm Firestore Rules deny-by-default và index khung.
- Deploy Rules/indexes lên `vietdukyproject`.
- Cập nhật Kotlin Android plugin 2.4.0 để tương thích Firebase Auth.
- Chuyển `kotlinOptions` sang compilerOptions DSL.
- Nối Home/Search/Detail/Admin địa danh với `DestinationRepository`.
- Thêm Firestore mapping cho destination, province, category, image và ticket.
- Thêm seed idempotent `tools/seed_firestore.js`.
- Deploy Rules/indexes bổ sung `adminDestinationMetadata` và index tickets.
- Thêm `FavoriteRepository` với ID ổn định `uid_destinationId`.
- Nối FavoriteController với Firebase UID, transaction toggle và realtime stream.
- Thêm rules test Favorite trên Firestore Emulator.
- Thêm `ReviewRepository` với stream review `VISIBLE` và submit `PENDING`.
- Chọn aggregate A: không lưu aggregate review thứ hai.
- Thêm rules test Review cho rating, owner, blocked và helpful count.
- Thêm `NotificationRepository` với realtime theo UID và mark read.
- Notification rules test và Android build sau migration đều PASS.
- Thêm `BookingRepository` direct transaction DEMO, idempotent requestId,
  stock decrement và cancel/stock release.
- Nối BookingController, PaymentController và MyToursView sang Firestore.
- Đổi checkout sang một phương thức “Thanh toán mô phỏng”.
- Thêm rules test booking create/cancel/payment/stock.
- Thêm `AdminRepository` cho dashboard, orders, users và review moderation.
- Nối AdminController sang Firestore; chặn backup SQLite giả và tạo nhân viên
  bằng password hardcode.
- Thêm rules test Admin allow/deny.
- Thêm `ProfileRepository` tính thống kê từ orders/reviews/destinations.
- Chặn nạp ví giả/local; profile update tiếp tục dùng Firebase Auth/Firestore.
- Loại SQLite/API startup khỏi `main.dart`; giữ source legacy để không xóa
  backend/SQLite cũ trước khi migration hoàn tất.
- G8 final validation: Android debug build PASS, rules tests PASS,
  focused Firebase tests PASS, full test còn 5 fail baseline.
- G9.1 Booking transaction (partial): chuẩn hóa tax/voucher/points,
  ticketType adult/child, idempotent requestId, strict inventoryReleased,
  DEMO payment mode, traveler/admin cancel transaction.
- G9.1 focused booking model test PASS và targeted analyze 3 file PASS.
- G9.1 Emulator Booking Rules test đã được G9.6 xác nhận PASS:
  `Booking_G96.js` 14/14 và test mở rộng 19/19.
- G9.2 Favorite rules test xác nhận missing-document read/create và toggle
  delete đúng chủ sở hữu.
- G9.2 Review rules test xác nhận owner/rating/comment/UID và Traveler
  không tự chuyển review thành VISIBLE.
- G9.2 Notification rules test xác nhận Admin create, Traveler own create/
  read và BLOCKED deny.
- G9.2 Booking regression đã được G9.6 xác nhận PASS; không deploy Cloud.
- G9.3 Seed Emulator xác nhận idempotency: lần 1 tạo 21, lần 2 tạo 0.
- G9.3 Admin Rules xác nhận destination/ticket create và quyền
  Admin/Traveler/BLOCKED.
- G9.3 Auth/Profile Emulator xác nhận signUp/signIn, profile create/update,
  UID ownership và account delete.
- G9.3 ProfileRepository focused test xác nhận mapping UID và thống kê.
- G9.3 giữ nguyên quản lý nhân viên, nạp ví và sao lưu; đề xuất thay thế
  Firebase Spark nhưng chưa thay đổi nghiệp vụ hoặc phạm vi.
- G9.4 Full Flutter test 17/17 PASS.
- G9.4 Full analyze: 140 info, 0 warning, 0 error.
- G9.4 Android debug build PASS với `-Pkotlin.incremental=false`.
- G9.4 Emulator regression Favorite/Review/Notification/Admin/Auth/Profile
  PASS; Booking Rules đã được G9.6 xác nhận PASS.
- G9.5 Architecture review xác nhận Presentation/Application/Data hiện có,
  UI không trực tiếp transaction Firestore, Provider/ChangeNotifier được giữ.
- G9.5 không refactor folder diện rộng; target folder mới chưa được tạo
  để tránh thay đổi không cần thiết.
- G9.5 phân loại legacy DatabaseHelper/SQLite/ApiService/LandmarkProvider/
  ASP.NET/SHA-256; giữ lại để bảo toàn dữ liệu và chờ G12.
- G9.5 cập nhật README/pubspec/migration/test/changelog, chuẩn bị G10
  nhưng không deploy hoặc seed Cloud.
- G9.5 thay text legacy SQLite trong login, checkout, add destination và
  system management bằng mô tả Firebase tương ứng; giữ layout/UI.
- G9.5 targeted UI analyze không có error/warning; widget smoke test PASS.
- G9.6 Booking Rules DONE: đồng bộ `test_booking_rules.js` với
  `Booking_G96.js`, giữ 14 case G96 và bổ sung 5 case bắt buộc.
  `Booking_G96.js` 14/14 PASS, `test_booking_rules.js` 19/19 PASS,
  `test_admin_rules.js` PASS. Xác nhận Admin cancel/hoàn kho/refund,
  cancel thiếu hoàn kho, booking thiếu payment, payment trùng orderId và
  notification giả. Payload Booking/Admin Repository tương thích Rules;
  targeted analyze No issues found. Không deploy Cloud hoặc thay đổi
  Backend/SQLite. Flutter test 17/17, full analyze 132 info/0 warning/0 error,
  Android debug build PASS với `-Pkotlin.incremental=false`.
  Seed Emulator lần 1 created=144, lần 2 created=0.
- G10 final fix: loại danh sách voucher hardcode khỏi BookingPricing/
  BookingService; checkout, service và repository dùng voucher Firebase
  động. Voucher không giới hạn lượt; booking chỉ đọc và xác thực voucher,
  không cập nhật voucher. `usageLimit`/`usedCount` cũ được bỏ qua.
  OrderDetailModel dùng ticketId string, Repository tạo detail từ items
  đã xác thực, Rules đọc owner qua orders cha và chặn thiếu/sai detail.
  Reward points tạm vô hiệu hóa; ticket stock là nguồn tồn kho chính,
  bỏ fallback Hạ Long. Admin P1 bổ sung voucher, metadata, ảnh,
  giá/tồn kho, chi tiết đơn/payment; chỉ có role ADMIN/TRAVELER, cấp quyền có
  xác nhận và khóa/hạ quyền Admin bị chặn. Flutter test
  21/21, analyze 132 info/0 warning/0 error, Emulator suites và Android
  debug build PASS. Chưa deploy/seed Cloud.
- G10 preparation: thêm `.firebaserc` mặc định `vietdukyproject`,
  xác nhận `firebase.json`, `firebase_options.dart`,
  `google-services.json` và 5 Firestore indexes cùng trỏ project.
  Kiểm tra tĩnh `seed_firestore.js`; chuẩn bị dry-run/seed bằng Admin SDK,
  deploy Rules/indexes và hướng dẫn tạo 1 Admin + 2 Traveler demo.
  Chưa deploy, chưa seed Cloud, chưa tạo tài khoản Cloud; không chuyển G11.
- G10.2 schema completion: thêm `destinationImages`,
  `orders/{orderId}/orderDetails/{ticketId}` và `vouchers/{code}`.
  BookingRepository ghi orderDetails atomic; VoucherRepository/PaymentController
  dùng vouchers collection; destinationImages repository ưu tiên collection
  mới và fallback embedded legacy. Seed mở rộng 12 tỉnh, 7 danh mục,
  20 địa danh, 60 ảnh, 40 vé và 5 voucher. Rules schema test PASS;
  Booking 19/19 vẫn PASS. Chưa deploy/seed Cloud.
- Giữ nguyên các module local/REST chưa được chuyển; ghi rõ trong
  `MIGRATION_MATRIX.md`.

## 2026-12-14 - Final local regression

- Flutter test 22/22 PASS theo xác nhận của chủ dự án; không chạy lại vì source
  không thay đổi.
- `flutter analyze --no-fatal-infos` exit 0: 132 info được chấp nhận,
  0 warning, 0 error.
- Admin, Auth/Profile, Favorite, Review và Notification Rules suites PASS
  trên Firebase Emulator.
- Seed Emulator lần 1 `created=144`, lần 2 `created=0`.
- Không deploy/seed Cloud, không build Android, không xóa legacy, không push.
