# Việt Du Ký

Ứng dụng Flutter khám phá điểm đến du lịch. Nghiệp vụ chính đang dùng Firebase
Auth/Firestore; source SQLite/ASP.NET legacy được giữ để bảo toàn dữ liệu và
không được kích hoạt trong bootstrap ứng dụng.

## Trạng thái migration

- Firebase Core/Auth/Firestore đã cấu hình cho Android.
- `main.dart` chỉ khởi tạo Firebase; không còn bootstrap SQLite/API.
- Firebase Auth Email/Password đã thay thế luồng xác thực local.
- Profile mới được tạo tại `users/{uid}` với role `TRAVELER`.
- Địa danh, yêu thích, review, booking, notification, admin và profile dùng
  repository Firestore; Provider/ChangeNotifier vẫn giữ state và UI.
- Booking DEMO dùng transaction Firestore; `orders`, `payments` và `tickets`
  được ràng buộc bằng Security Rules.
- Không deploy Rules/seed Cloud tự động; chỉ chạy trên Emulator cho đến khi
  chủ dự án xác nhận.

## Kiến trúc hiện tại

Kiến trúc hiệu lực theo 3 tầng, không refactor thư mục diện rộng:

- Presentation: `lib/screens`, `lib/widgets`, `lib/providers`
- Application: `lib/services` và business logic trong Provider/Service
- Data: `lib/models`, `lib/data/repositories`, Firebase SDK

Các transaction phức tạp của Booking/Admin/Favorite nằm trong Repository,
không nằm trong Screen. UI chỉ gọi Provider/Controller. `BookingRepository`
chịu trách nhiệm transaction order/payment/ticket; `BookingService` chịu
tính giá và tạo dữ liệu đặt vé.

Target folder `core/data/application/presentation` chưa được áp dụng để tránh
di chuyển hàng loạt không cần thiết. Các namespace hiện tại đã tách đủ trách
nhiệm và không phát sinh import vòng.

## Yêu cầu

- Flutter 3.38.8 / Dart 3.10.7
- Kotlin Android plugin 2.4.0
- Android SDK và Java 21
- Firebase CLI 15.39.0
- Project Firebase `vietdukyproject`

## Cài đặt

```powershell
flutter pub get
flutter analyze --no-fatal-infos
flutter test
```

Regression đã xác nhận 132 analyzer info được chấp nhận, 0 warning và
0 error. Dùng `--no-fatal-infos` để analyzer trả exit code thành công với
những info hiện có; không có nghĩa là 0 issue.

Chạy Android:

```powershell
flutter devices
flutter run -d <ANDROID_DEVICE_ID>
```

Build debug (đã PASS G9.4 với Kotlin incremental disabled):

```powershell
Set-Location android
.\gradlew assembleDebug --no-daemon '-Pkotlin.incremental=false'
```

## Firebase

`lib/firebase_options.dart` và `android/app/google-services.json` đã được
FlutterFire CLI sinh cho applicationId `com.example.viet_du_ky`.

G10 xác nhận cấu hình:

- `firebase.json`, `.firebaserc`, `firebase_options.dart` và
  `google-services.json` cùng trỏ project `vietdukyproject`.
- `firestore.indexes.json` có 6 composite indexes phục vụ destinations,
  reviews, orders, notifications, tickets và destinationImages.
- `firebase use` trả về `vietdukyproject`.
- Chưa deploy Rules/indexes hoặc ghi dữ liệu Cloud trong G10.

## Seed dữ liệu trên Emulator

```powershell
cd tools
npm install
cd ..
firebase emulators:exec --only firestore --project demo-viet-du-ky `
  "node tools/seed_firestore.js"
```

Script tạo provinces, categories, destinations và vé người lớn/trẻ em.
Chỉ tạo document thiếu, không ghi đè dữ liệu đã tồn tại. Chạy lại hai lần
phải trả về `created=0` ở lần thứ hai.

## Rules test Favorite

```powershell
firebase emulators:exec --only firestore --project demo-viet-du-ky `
  "node tools/test_favorite_rules.js"
```

## Rules test Review

```powershell
firebase emulators:exec --only firestore --project demo-viet-du-ky `
  "node tools/test_review_rules.js"
```

## Rules test Notification

```powershell
firebase emulators:exec --only firestore --project demo-viet-du-ky `
  "node tools/test_notification_rules.js"
```

## Rules test Booking

```powershell
firebase emulators:exec --only firestore --project demo-viet-du-ky `
  "node tools/test_booking_rules.js"
```

Booking sử dụng transaction Firestore trực tiếp với paymentMode `DEMO`.
Không gọi VNPAY/MOMO/thẻ thật. Tồn kho và đơn chỉ được ghi khi transaction
commit thành công.

G9.6: `Booking_G96.js` 14/14 PASS và `test_booking_rules.js` mở rộng
19/19 PASS. Bao gồm đặt vé, idempotency, tồn kho, traveler/admin cancel,
payment và các case từ chối bắt buộc.

## Rules test Admin

```powershell
firebase emulators:exec --only firestore --project demo-viet-du-ky `
  "node tools/test_admin_rules.js"
```

Trước khi demo:

1. Firebase Console > Authentication > Sign-in method > Email/Password: bật.
2. Tạo tài khoản Traveler bằng màn hình đăng ký.
3. Tạo tài khoản admin đầu tiên bằng Auth, sau đó chủ dự án cập nhật role
   `ADMIN` trong document `users/{uid}` bằng Console hoặc Admin SDK.
4. Không hardcode mật khẩu admin hoặc mã admin-key trong source.

## Chuẩn bị deploy Rules/indexes G10

Chủ dự án xác nhận trước khi chạy lệnh sau:

```powershell
firebase deploy --only firestore:rules,firestore:indexes --project vietdukyproject
```

Không chạy lệnh này cho đến khi chủ dự án xác nhận. G10 chỉ chuẩn bị,
không tự deploy Cloud.

## Chuẩn bị seed Cloud G10 bằng Admin SDK

Không hardcode hoặc commit credentials. Dùng service-account JSON riêng,
đặt ngoài workspace và chỉ cấp quyền Firestore Admin cần thiết.

```powershell
Set-Location D:\DoAn_PTUDDD
$env:GCLOUD_PROJECT = "vietdukyproject"
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\secure\vietdukyproject-admin.json"

# Đọc dữ liệu Cloud nhưng không ghi; xác nhận project và số document thiếu.
node tools\seed_firestore.js --dry-run

# Chỉ chạy sau khi chủ dự án xác nhận:
node tools\seed_firestore.js

# Chạy lại để xác nhận idempotency: created=0.
node tools\seed_firestore.js

Remove-Item Env:GOOGLE_APPLICATION_CREDENTIALS
```

`seed_firestore.js` chỉ tạo `provinces`, `categories`, `destinations`,
`destinationImages`, `tickets`, `vouchers` thiếu; không ghi đè document
hiện có và không tạo `orders`, `payments` hoặc đơn hàng giả. Seed có
12 tỉnh, 7 danh mục, 20 địa danh, 60 ảnh, 40 vé ADULT/CHILD và 5 voucher.

Để tạo tài khoản demo Cloud, truyền email/password bằng biến môi trường
và dùng `--create-demo-users`; không hardcode mật khẩu trong source.

Kiểm tra tĩnh G11:

- `destinations`: `status` + `provinceId/categoryId` có composite index.
- `reviews`: `destinationId` + `status` + `createdAt`.
- `orders`: `userId` + `createdAt`.
- `notifications`: `userId` + `createdAt`.
- `tickets`: `status` + `destinationId`.

Cloud query verification vẫn phải chạy sau khi deploy và seed Cloud.

## Chuẩn bị tài khoản demo G10

Chủ dự án tạo trong Firebase Console > Authentication:

1. 1 tài khoản Admin demo.
2. 2 tài khoản Traveler demo.

Sau đó tạo `users/{uid}` trong Firestore Console bằng đúng UID của từng
tài khoản:

- Admin: `role: "ADMIN"`, `status: "ACTIVE"`, `email` trùng Auth,
  `fullName` không rỗng, `phone` tối đa 20 ký tự, `rewardPoints: 0`.
- Traveler: `role: "TRAVELER"`, `status: "ACTIVE"`, `email` trùng Auth,
  `fullName` không rỗng, `phone` tối đa 20 ký tự, `rewardPoints: 0`.

Không đặt role Admin bằng luồng đăng ký Traveler. Không commit mật khẩu
hoặc credentials vào Git.

## Backup Firestore JSON trên trusted host

```powershell
$env:GCLOUD_PROJECT = "vietdukyproject"
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\secure\vietdukyproject-admin.json"
node tools\backup_firestore.js --output=C:\secure\vietduky-backup.json
Remove-Item Env:GOOGLE_APPLICATION_CREDENTIALS
```

Script chỉ đọc dữ liệu và ghi JSON local. Không dùng Storage hoặc
Cloud Functions.

Emulator:

```powershell
firebase emulators:start --only auth,firestore --project demo-viet-du-ky
```

## Giới hạn hiện tại

- Không dùng Storage trong đợt này.
- Không nâng lên Blaze; seed cloud cần chủ dự án xác nhận và credentials
  Admin SDK riêng, không đưa credentials vào Git.
- Booking sử dụng thanh toán mô phỏng DEMO; không gọi VNPAY/MOMO/thẻ thật.
- Booking direct transaction chưa được integration-test trên cloud/device.
- Booking Rules Emulator G9.6 đã PASS; không deploy Cloud.
- Ví Du Ký Pay chưa triển khai nạp thật; UI không giả lập số dư.
- Không cam kết offline toàn bộ.
- Không bịa dữ liệu cloud hoặc kết quả test.

## Trạng thái G10

G10.2 đã hoàn thiện schema local: `orderDetails` subcollection,
`destinationImages` collection và `vouchers` collection. Rules mới đã
PASS trên Emulator; Booking 19/19 vẫn PASS. Seed Emulator chạy hai lần:
lần 1 created=144, lần 2 created=0. G10 vẫn chưa deploy Rules, seed Cloud
hoặc tạo tài khoản demo Cloud. Các bước Cloud cần chủ dự án xác nhận.
Không chuyển sang G11 cho đến khi xác nhận được hoàn tất.

G10 final fix đã loại voucher hardcode khỏi BookingPricing/BookingService;
checkout, service và repository dùng voucher Firebase động. Voucher không
giới hạn lượt sử dụng; Booking chỉ đọc voucher để xác thực trạng thái,
thời hạn, discount và tổng tiền, không cập nhật voucher. Rules bỏ qua
`usageLimit`/`usedCount` trong document cũ và chặn Traveler sửa voucher.
OrderDetails
dùng `ticketId` string, được tạo từ `orders.items` đã xác thực; owner read
qua orders cha và Admin read. Reward points tạm vô hiệu hóa. Ticket stock
được chọn làm nguồn tồn kho chính và không còn fallback Hạ Long.

Admin P1 bổ sung quản lý voucher, tỉnh/danh mục, ảnh, giá/tồn kho,
chi tiết đơn/payment; hệ thống chỉ có quyền ADMIN/TRAVELER. Backup Firestore
JSON chạy trên trusted host bằng Admin SDK credentials ngoài workspace.

Không nâng Blaze, không thanh toán thật, không dùng Storage/Cloud Functions,
không mở Rules công khai.

Final local regression ngày 2026-12-14: Flutter test 22/22 PASS theo xác
nhận của chủ dự án; `flutter analyze --no-fatal-infos` có 132 info được chấp
nhận, 0 warning, 0 error. Năm Rules suites (Admin, Auth/Profile, Favorite,
Review, Notification) PASS. Seed Emulator lần 1 created=144, lần 2 created=0.
Chưa deploy hoặc seed Cloud; chờ xác nhận chủ dự án.

Xem `TEST_REPORT.md`, `CHANGELOG.md` và `MIGRATION_MATRIX.md` để biết
chi tiết PASS/FAIL/NOT RUN và phần còn phải hoàn thiện.
