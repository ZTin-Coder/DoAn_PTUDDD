# Migration Matrix - Việt Du Ký Firebase

| Màn hình / chức năng | File hiện tại | Dữ liệu nguồn hiện tại | Đích Firebase | Ưu tiên | Trạng thái |
|---|---|---|---|---|---|
| Đăng ký / đăng nhập / logout | `lib/services/auth_service.dart`, `auth_controller.dart` | Firebase Auth | Firebase Auth + `users/{uid}` | P0 | DONE (Emulator) |
| Hồ sơ | `profile_controller.dart`, `profile_repository.dart`, `profile_view.dart` | Firestore | `users/{uid}`, orders/reviews/destinations | P0 | DONE (Emulator) |
| Home / địa danh / tìm kiếm | `home_controller.dart`, `destination_controller.dart`, `destination_repository.dart` | Firestore | `destinations`, `provinces`, `categories` | P0 | DONE (Emulator) |
| Yêu thích | `favorite_controller.dart`, `favorite_repository.dart` | Firestore | `favorites/{uid_destinationId}` | P0 | DONE (Emulator) |
| Đánh giá / kiểm duyệt | `review_controller.dart`, `review_repository.dart` | Firestore | `reviews`, aggregate A | P0 | DONE (Emulator) |
| Đặt vé / thanh toán / hủy | `booking_controller.dart`, `booking_service.dart`, `booking_repository.dart` | Firestore DEMO | `orders`, `payments`, `tickets` transaction | P0 | DONE (Emulator) |
| Thông báo | `notification_controller.dart`, `notification_repository.dart` | Firestore | `notifications/{id}` | P1 | DONE (Emulator) |
| Admin địa danh / đơn / review / user | `admin_controller.dart`, `admin_repository.dart` | Firestore | Firestore + Rules | P0 | DONE (Emulator) |
| Firebase bootstrap | `main.dart`, `firebase_options.dart` | — | Firebase Core | P0 | DONE |
| G7 app bootstrap | `main.dart` | SQLite/API startup đã loại khỏi app | Firebase-only startup | P0 | DONE |
| Security Rules | `firestore.rules` | — | Deny-by-default | P0 | DONE (core) |
| Indexes | `firestore.indexes.json` | — | Query indexes | P1 | DONE (khung) |
| Seed địa danh | `tools/seed_firestore.js` | Local demo data | Script quản trị idempotent | P1 | EMULATOR PASS |
| G10 Cloud deployment prep | `firebase.json`, `.firebaserc`, `firestore.rules`, `firestore.indexes.json`, `tools/seed_firestore.js` | Firebase Cloud chuẩn bị | Deploy/seed/demo accounts cần xác nhận | P0 | PREPARING |
| G10.2 schema completion | `destinationImages`, `orders/{id}/orderDetails`, `vouchers` | Embedded legacy + hardcode voucher | Firestore collections/subcollection | P0 | LOCAL PASS |
| G10 final fix | Voucher, OrderDetails, stock, Admin P1 | Firebase dynamic schema | Rules/Repository/UI local | P0/P1 | LOCAL PASS |

## Quyết định kỹ thuật

- Project Firebase: `vietdukyproject`.
- Android applicationId: `com.example.viet_du_ky`.
- Auth: Email/Password; đăng ký mới luôn tạo role `TRAVELER`.
- Admin đầu tiên phải được chủ dự án cấp role `ADMIN` trong Firestore Console.
- Không dùng Storage trong đợt này.
- Aggregate review chọn phương án A: tính `ratingSum/reviewCount` từ review
  `VISIBLE`, không lưu aggregate thứ hai.
- Booking dùng direct Firestore transaction DEMO; `orders`, `payments`,
  `tickets` được ràng buộc bằng cross-document Rules.
- Voucher không giới hạn lượt sử dụng. Booking chỉ đọc voucher để kiểm tra
  tồn tại, `ACTIVE`, thời hạn, discount và tổng tiền; không cập nhật voucher.
  Rules bỏ qua `usageLimit`/`usedCount` nếu còn trong document cũ và Traveler
  không được sửa voucher.
- G3 đã chuyển Home/Search/Detail/Admin địa danh sang repository Firestore.
  Provider vẫn giữ giao diện và filter cũ; Firestore là nguồn dữ liệu chính
  cho module địa danh.
- Seed địa danh chạy idempotent trên Firestore Emulator. Chưa seed cloud.
- G4 đã chuyển Favorite sang repository Firestore với ID ổn định
  `uid_destinationId`, transaction toggle và realtime stream theo UID.
- G4 đã chuyển Review provider/repository sang Firestore; review mới tạo
  `PENDING`, stream chỉ `VISIBLE`, aggregate A tính từ review visible.
- G4 đã chuyển Notification provider/repository sang Firestore; realtime
  theo UID, mark read và mark all read.
- G5 đã chuyển Booking/Payment/Cancel sang direct Firestore transaction
  DEMO; kiểm tra profile ACTIVE, destination PUBLISHED, ticket AVAILABLE,
  giá hiện tại, tồn kho, idempotency orderId và hoàn tồn kho.
- Booking rules cross-document đã được G9.6 xác nhận PASS trên Emulator.
- G6 đã chuyển AdminController dashboard, orders, users, review moderation
  sang Firestore; backup SQLite/nhân viên hardcode đã bị chặn.
- G6 đã chuyển Profile statistics sang Firestore và chặn nạp ví giả/local.
- G7 đã loại SQLite/API khỏi `main.dart`; app startup không còn khởi tạo
  DatabaseHelper hoặc ApiService/LandmarkProvider.
- DatabaseHelper, ApiService và backend vẫn còn trong source để bảo toàn
  dữ liệu/cũ; chưa được xóa theo yêu cầu của chủ dự án.
- Admin rules test và Android build PASS.
- Profile cloud integration chưa chạy.
- Chưa chạy cloud integration Admin trên Android thật.
- Chưa chạy integration test Firebase toàn app trên Android thật.
- G8 final validation đã được G9.4 thay thế: full test 17/17 PASS,
  full analyze 140 info/0 warning/0 error, Android debug build PASS.
- G9.1 Booking transaction: repository đã kiểm tra requestId idempotent,
  số lượng vé người lớn/trẻ em, tồn kho, giá hiện tại, tax/voucher/points
  và transaction hủy traveler/admin. Rules đã bổ sung một/two ticket total,
  round tax bounds và chặn repeat stock mutation.
- G9.1 Emulator Booking Rules test đã được G9.6 xác nhận PASS:
  `Booking_G96.js` 14/14 và test mở rộng 19/19.
- Chưa chạy cloud integration / concurrency test hai thiết bị.
- Notification rules test và Android build đã PASS; cloud integration
  trên Android thật chưa chạy.
- Admin moderation Review đã nối Firestore nhưng chưa cloud integration.
- Chưa chạy integration test Favorite trên Android thật hoặc cloud.
- Chưa chạy integration test Review trên Android thật hoặc cloud.
- Chưa chạy integration test Booking trên Android thật hoặc cloud.
- Chưa chạy seed Cloud hoặc tạo Admin demo Cloud; chỉ chuẩn bị hướng dẫn.
- G9.1 focused Flutter booking model test PASS và targeted analyze 3 file
  booking PASS; G9.6 đã xác nhận Emulator Booking Rules PASS.
- G9.2 Favorite/Review/Notification: Emulator tests mở rộng PASS cho
  favorite missing-document toggle/create/delete, review owner/rating/comment/
  moderation status, và notification Admin/Traveler/BLOCKED.
- G9.2 Booking regression đã được G9.6 xác nhận PASS; không có thay đổi
  Rules G9.2 ảnh hưởng booking.
- G9.3 Seed Emulator: provinces/categories/destinations/tickets tạo 21
  document lần đầu; chạy lại tạo 0, không ghi đè.
- G9.3 Admin: destination/ticket create, order/review/user permissions,
  dashboard read và admin cancel rules đã được kiểm thử trên Emulator.
- G9.3 Auth/Profile: Auth Emulator signUp/signIn/delete account,
  Firestore profile create/update/UID deny và ProfileRepository stats UID
  mapping đã được kiểm thử.
- G9.3 old features: nạp ví không phát sinh giao dịch; backup Firestore chưa
  triển khai. Hệ thống chỉ dùng role `ADMIN` và `TRAVELER`.
- G9.3 Spark replacement proposals: tài khoản Traveler hiện có được Admin
  cấp role `ADMIN` tại `users/{uid}`; nạp ví giữ read-only/chặn giao dịch thật vì không có payment
  provider; sao lưu dùng script Admin SDK export JSON local trên trusted host,
  không dùng Cloud Function/Storage và không nâng Blaze.
- Trước khi deploy Rules mới, cần rà soát thủ công các profile hiện có có
  role ngoài `ADMIN`/`TRAVELER`; phiên này không ghi dữ liệu Cloud.
- G9.4 QA: full Flutter test 17/17 PASS; full analyze 140 info/0 warning/
  0 error; Android debug build PASS sau disable Kotlin incremental.
- G9.4 Emulator regression: Favorite, Review, Notification, Admin,
  Auth/Profile PASS. Booking Rules đã được G9.6 xác nhận PASS.
- G9.5 architecture review: UI không gọi Firestore trực tiếp; transaction
  phức tạp nằm trong Repository; Provider/ChangeNotifier được giữ.
  Không refactor folder diện rộng vì chưa cần thiết.
- G9.5 legacy classification: DatabaseHelper/ApiService/LandmarkProvider
  chỉ còn test hoặc source legacy; không còn bootstrap app.
- G9.5 chưa chạy Android build mới; tận dụng build G9.4 PASS sau
  `-Pkotlin.incremental=false`.
- G9.6 Booking Rules DONE: `Booking_G96.js` 14/14 PASS,
  `test_booking_rules.js` 19/19 PASS và `test_admin_rules.js` PASS.
  Bổ sung xác nhận Admin cancel/hoàn kho/refund, cancel thiếu hoàn kho,
  booking thiếu payment, payment trùng orderId và notification giả.
  Payload `BookingRepository`/`AdminRepository` tương thích Rules;
  targeted analyze No issues found. Android debug build PASS với
  `-Pkotlin.incremental=false`. Seed Emulator lần 1 created=144,
  lần 2 created=0. Không deploy Cloud.
- G10 configuration prep: `firebase.json`, `.firebaserc`,
  `firebase_options.dart` và `google-services.json` cùng trỏ
  `vietdukyproject`; `firebase use` xác nhận project; `firestore.indexes.json`
  có 6 indexes. `seed_firestore.js` đã kiểm tra tĩnh và syntax; chưa chạy
  Cloud dry-run/seed. Deploy Rules/indexes, seed Cloud và tạo demo accounts
  đang chờ chủ dự án xác nhận.
- G10.2 schema local: thêm `destinationImages` top-level,
  `orders/{orderId}/orderDetails/{ticketId}` và `vouchers/{code}`.
  `BookingRepository` ghi orderDetails cùng transaction; Rules chặn update/
  delete detail; destinationImages có fallback embedded legacy;
  vouchers dùng collection thay hardcode. G10 schema Rules test PASS,
  Booking 19/19 PASS. Chưa deploy Cloud.
- G10 final fix: loại voucher hardcode khỏi BookingPricing/BookingService;
  checkout/service/repository dùng voucher Firebase động, không giới hạn lượt
  và không cập nhật voucher khi đặt vé. Rules vẫn xác thực voucher và discount;
  `usageLimit`/`usedCount` cũ được bỏ qua. OrderDetails dùng `ticketId` string,
  được tạo từ `orders.items` đã xác thực, owner read qua orders cha,
  Admin read và wrong owner deny. Reward points tạm vô hiệu hóa.
  Ticket stock được chọn làm nguồn tồn kho chính, bỏ fallback Hạ Long.
  Admin P1 bổ sung voucher, metadata, ảnh, giá/tồn kho, chi tiết đơn/
  payment; chỉ Admin được truy cập chức năng quản trị. Local tests PASS;
  chưa deploy/seed Cloud.
- Emulator concurrency test hai client trên stock đã PASS; cloud/device
  integration chưa chạy.
- Backend ASP.NET và SQLite cũ được giữ lại vì migration chưa hoàn tất.
- Không nâng Firebase lên Blaze; Storage chưa bật.

## Final regression - 2026-12-14

- Flutter test: 22/22 PASS theo xác nhận của chủ dự án; không chạy lại vì source không đổi.
- `flutter analyze --no-fatal-infos`: exit 0; 132 info được chấp nhận,
  0 warning, 0 error.
- Admin/Auth-Profile/Favorite/Review/Notification Rules Emulator tests: PASS.
- Seed Emulator: lần 1 `created=144`, lần 2 `created=0`.
- Chưa deploy Rules/indexes, chưa seed Cloud, chưa build Android và chưa xóa legacy.

## Ngoại lệ hiện tại

- `DatabaseHelper`, `ApiService`, `LandmarkProvider`, SQLite, ASP.NET và
  SHA-256 legacy chỉ còn source/test bảo toàn; không còn bootstrap app.
- `review_moderation_test.dart` vẫn kiểm thử legacy SQLite lifecycle.
- Không xóa legacy ở G9.5; việc xóa chỉ thực hiện ở G12 sau nghiệm thu.
- Chưa chạy integration test cloud/Android thật cho Home/Search/Detail.
- Profile Firebase có thể đăng ký/đăng nhập; profile update đang được chuyển
  dần và các provider local vẫn cần mapping UID.
- Chưa có bằng chứng seed Cloud, tài khoản demo Cloud hoặc integration
  Cloud/Android; G10 chỉ chuẩn bị, chưa ghi dữ liệu.

## Phân loại legacy G12

| Tham chiếu | Trạng thái hiện tại | Phân loại G12 |
|---|---|---|
| `DatabaseHelper` | Chỉ còn `test/review_moderation_test.dart`; không còn app bootstrap | Có thể loại bỏ sau khi test legacy được chuyển hoặc nghiệm thu |
| SQLite / `sqflite` | `database_helper.dart`, test và `backend/viet_du_ky.db` | Cần giữ để bảo toàn dữ liệu; xóa sau export/backup được xác nhận |
| `ApiService` | Được `DatabaseHelper` dùng; test riêng còn kiểm thử | Không còn app; có thể loại bỏ ở G12 sau khi legacy API được nghiệm thu |
| REST API / ASP.NET Core | `backend/VietDuKy.Api`, `ApiService`, `DatabaseHelper` | Cần giữ để bảo toàn backend và dữ liệu cũ |
| `LandmarkProvider` | Chỉ test provider; không đăng ký trong `main.dart` | Có thể loại bỏ ở G12 sau khi test legacy không còn cần |
| localhost / `10.0.2.2` | Chỉ tài liệu backend | Có thể loại bỏ khỏi tài liệu Flutter sau G12 |
| SHA-256 auth cũ | Chỉ `DatabaseHelper` legacy | Cần giữ đến khi xác nhận không còn dữ liệu local cần migrate |
| Hardcode demo/SQLite UI | Đã đổi hint login, booking, add destination và backup sang Firebase | Không còn là nguồn nghiệp vụ; dữ liệu fallback profile/avatar vẫn cần kiểm tra |

G12 chỉ thực hiện sau nghiệm thu. Không xóa backend, SQLite hoặc file legacy
trong G9.5.
