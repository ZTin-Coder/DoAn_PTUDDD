# Test Report - Firebase Migration

## Booking Rules hardening - 2026-12-14

- `booking_g96.js`: `BOOKING_RULES_PASS`, 14/14, exit code 0.
- `test_booking_rules.js`: `BOOKING_RULES_PASS`, 20/20, exit code 0.
  Atomic booking bị từ chối nếu thiếu Payment hoặc OrderDetails.
- `test_g10_schema_rules.js`: `G10_SCHEMA_RULES_PASS`, exit code 0.
  Các ca voucherCode null/rỗng nhưng discount khác 0, pointsUsed khác 0
  với voucher hợp lệ, và OrderDetail subtotal không khớp phép nhân đều bị từ chối.
- `firestore.rules` yêu cầu Payment/OrderDetails trong transaction và xác thực
  subtotal của OrderDetail; Payment Rules xác thực discount/points.
- Lần chạy G96 đầu tiên chạm giới hạn 1000 biểu thức ở booking hai loại vé.
  Đã bỏ các kiểm tra lặp với Payment/OrderDetail Rules; lần chạy tuần tự cuối
  cùng của cả ba suite đều PASS. Fixture Payment G10 được bổ sung `pointsUsed: 0`.

## Final regression - 2026-12-14

- Flutter test: 22/22 PASS (kết quả chủ dự án xác nhận; không chạy lại theo yêu cầu vì source không đổi).
- `flutter analyze --no-fatal-infos`: exit code 0; 132 info được chấp nhận, 0 warning, 0 error.
- Emulator Rules: `test_admin_rules.js`, `test_auth_profile_rules.js`,
  `test_favorite_rules.js`, `test_review_rules.js` và
  `test_notification_rules.js` đều có PASS marker và exit code 0.
  Các `PERMISSION_DENIED` trong log là kết quả mong đợi của assertion từ chối.
- Seed demo Firestore Emulator: lần 1 `created=144`, lần 2 `created=0`.
- Không deploy hoặc seed Firebase Cloud.

## Tổng trạng thái bảng kiểm thử

- PASS: 80
- FAIL: 0
- PARTIAL: 15
- NOT RUN: 13

G9.6 hiện trạng: Booking_G96.js 14/14 PASS, test_booking_rules.js mở rộng
19/19 PASS, Admin Rules PASS. Các case bổ sung Admin cancel, cancel không
kèm hoàn kho, booking không kèm payment, payment trùng orderId và
notification giả đều PASS. Booking/Admin repository targeted analyze:
No issues found. Kết quả Emulator mới nhất còn xác nhận
FAVORITE_RULES_PASS, REVIEW_RULES_PASS, NOTIFICATION_RULES_PASS và
AUTH_PROFILE_RULES_PASS; tất cả exit code 0.

| ID | Tiền điều kiện | Kết quả mong đợi | Kết quả thực tế | Trạng thái |
|---|---|---|---|---|
| T01 | Flutter 3.38.8 / Dart 3.10.7 | `flutter analyze` không có lỗi compile | 140 info, 0 warning, 0 error; 139 deprecated + 1 unnecessary import | PARTIAL |
| T02 | `flutter test` | Test hiện hành pass | 22/22 pass (chủ dự án xác nhận; không chạy lại vì source không đổi) | PASS |
| T04 | Project `vietdukyproject`, Email/Password enabled | Tạo/xóa account bằng Auth thành công | REST smoke test tạo/xóa account thành công | PASS |
| T06 | Firestore database tồn tại | Rules/indexes deploy thành công | Deploy rules và indexes thành công | PASS |
| T07 | Firebase Emulator Suite | Auth + Firestore emulator khởi động | `emulators:exec` chạy thành công | PASS |
| T08 | Firebase project | Rules compile | `firebase deploy` compiled rules thành công | PASS |
| T09 | Android build | App build có Firebase config | Gradle debug build thành công sau cập nhật Kotlin 2.4.0 | PASS |
| T24 | Destination model | Firestore mapping đúng, không lưu managerEmail công khai | Test focused pass | PASS |
| T25 | Seed destination | Chạy 2 lần không ghi đè | Emulator: lần 1 tạo 17, lần 2 tạo 0 | PASS |
| T26 | Destination Rules/indexes | Deploy compile thành công | Firebase deploy thành công | PASS |
| T27 | Destination files | `flutter analyze` không có issue | 11 file targeted: No issues found | PASS |
| T28 | Android build G3 | App build sau destination migration | Gradle assembleDebug thành công | PASS |
| T29 | Destination cloud integration | Home/Search/Detail trên Android thật | Chưa chạy device/emulator app với cloud seed | NOT RUN |
| T30 | Favorite model | UID và destination ID map đúng | Test focused pass | PASS |
| T31 | Favorite Rules | Chủ sở hữu allow, user khác/blocked deny | Emulator rules test pass | PASS |
| T32 | Favorite files | `flutter analyze` không có issue | 4 file targeted: No issues found | PASS |
| T33 | Android build G4 | App build sau favorite migration | Gradle assembleDebug thành công | PASS |
| T34 | Favorite cloud integration | Toggle/realtime trên Android thật | Chưa chạy device/emulator app | NOT RUN |
| T35 | Review model | UID, PENDING và mapping đúng | Test focused pass | PASS |
| T36 | Review Rules | PENDING allow, VISIBLE/rating 6/owner sai/blocked deny | Emulator rules test pass | PASS |
| T37 | Review files | `flutter analyze` không có issue | 4 file targeted: No issues found | PASS |
| T38 | Android build G4 review | App build sau review migration | Gradle assembleDebug thành công | PASS |
| T39 | Review cloud integration | Submit/stream moderation trên Android thật | Chưa chạy device/emulator app | NOT RUN |
| T40 | Notification model | UID, read state và mapping đúng | Test focused pass | PASS |
| T41 | Notification Rules | Chủ sở hữu allow, user khác/blocked deny | Emulator rules test pass | PASS |
| T42 | Notification files | `flutter analyze` không có issue | 4 file targeted: No issues found | PASS |
| T43 | Android build G4 notification | App build sau notification migration | Gradle assembleDebug thành công | PASS |
| T44 | Notification cloud integration | Realtime/read trên Android thật | Chưa chạy device/emulator app | NOT RUN |
| T45 | Booking model | Order/payment DEMO mapping đúng | Test focused pass | PASS |
| T46 | Booking Rules | Create/stock/payment/cancel/deny wrong owner | Emulator rules test pass | PASS |
| T47 | Booking files | `flutter analyze` không có issue mới | Targeted analysis chỉ còn info deprecated | PARTIAL |
| T48 | Android build G5 | App build sau booking migration | Gradle assembleDebug thành công | PASS |
| T49 | Booking cloud integration | Đặt/hủy/stock trên Android thật | Chưa chạy device/emulator app | NOT RUN |
| T50 | Booking concurrency | Hai client đặt cùng stock | Emulator: một transaction success, một denied | PASS |
| T51 | Admin model | Firestore admin profile mapping đúng | Test focused pass | PASS |
| T52 | Admin Rules | Admin read/update, traveler/blocked deny | Emulator rules test pass | PASS |
| T53 | Admin files | `flutter analyze` không có issue | 3 file targeted: No issues found | PASS |
| T54 | Android build G6 | App build sau admin migration | Gradle assembleDebug thành công | PASS |
| T55 | Admin cloud integration | Dashboard/order/review/user trên Android thật | Chưa chạy device/emulator app | NOT RUN |
| T56 | Profile files | `flutter analyze` không có issue mới | Targeted analysis chỉ còn info deprecated | PARTIAL |
| T57 | Android build G6 profile | App build sau profile migration | Gradle assembleDebug thành công | PASS |
| T58 | Profile cloud integration | Thống kê/user profile trên Android thật | Chưa chạy device/emulator app | NOT RUN |
| T59 | Fake wallet top-up | Không còn local update / fake success | ProfileView chỉ báo tính năng chưa triển khai | PASS |
| T60 | G7 main bootstrap | Không còn DatabaseHelper/API startup | `main.dart` targeted analyze: No issues | PASS |
| T61 | Android build G7 | App build sau main cleanup | Gradle assembleDebug thành công | PASS |
| T62 | Legacy dependencies | Không gỡ SQLite/API dependency khi chưa được chủ dự án cho phép | `sqflite`, `crypto`, `http` được giữ | PASS |
| T63 | Full app cloud integration | Firebase-only startup trên Android thật | Chưa chạy device/emulator app | NOT RUN |
| T10 | Cloud Auth + Firestore | Đăng ký tạo `users/{uid}` | Chưa chạy integration test Flutter | NOT RUN |
| T11 | Booking | Transaction stock/order/payment | Emulator rules test pass; cloud integration chưa chạy | PARTIAL |
| T64 | G9.1 Booking model | Order/payment DEMO mapping | `flutter test test/models/booking_model_test.dart` pass | PASS |
| T65 | G9.1 Booking files | Repository/service/pricing targeted analyze | 3 file: No issues found | PASS |
| T66 | G9.1 Booking Rules | One/two ticket, tax, surcharge, idempotency, repeat stock | Booking_G96.js 14/14 và test_booking_rules.js 20/20 PASS | PASS |
| T67 | G9.1 Traveler cancel | Transaction hoàn stock/payment DEMO | Traveler cancel, repeat cancel và repeat stock release PASS | PASS |
| T68 | G9.1 Admin cancel | Transaction hoàn stock/payment DEMO/notification | Admin cancel hoàn kho/refund và Admin Rules PASS | PASS |
| T69 | G9.2 Favorite Rules | Missing document read/create, second toggle delete, owner deny | Emulator rules test pass | PASS |
| T70 | G9.2 Review Rules | Create/update owner, rating/comment, UID, PENDING/VISIBLE moderation | Emulator rules test pass | PASS |
| T71 | G9.2 Notification Rules | Admin create, Traveler own create/read, BLOCKED deny | Emulator rules test pass | PASS |
| T72 | G9.2 Booking regression | Không ảnh hưởng G9.1 | Booking G9.6 14/14 và test mở rộng 19/19 PASS | PASS |
| T73 | G9.3 Seed idempotency | Chạy seed hai lần trên Emulator | Lần 1 tạo 21, lần 2 tạo 0 | PASS |
| T74 | G9.3 Admin Rules | Destination/ticket create, order/review/user/admin cancel | `test_admin_rules.js` pass | PASS |
| T75 | G9.3 Auth/Profile Rules | Auth signUp/signIn/delete, profile create/update/UID deny | `test_auth_profile_rules.js` pass | PASS |
| T76 | G9.3 Profile stats | UID mapping và provinces/trips/reviews/active counts | Focused Flutter test pass | PASS |
| T77 | G9.3 Admin/Profile files | Targeted analyze repositories | 4 file: No issues found | PASS |
| T78 | G9.3 Legacy disabled features | Wallet/backup replacement | Không loại bỏ; Spark replacement đã ghi trong matrix | PARTIAL |
| T79 | G9.4 Full test | Toàn bộ Flutter test hợp lệ | 17/17 pass | PASS |
| T80 | G9.4 Full analyze | Không có compile error | 140 info, 0 warning, 0 error | PARTIAL |
| T81 | G9.4 Android debug build | APK debug build thành công | Gradle assembleDebug PASS sau disable Kotlin incremental | PASS |
| T82 | G9.4 Emulator regression | Favorite/Review/Notification/Admin/Auth/Profile PASS | G9.4 lịch sử 5 suites PASS; G9.6 xác nhận Booking PASS | PARTIAL |
| T83 | G9.5 Architecture review | UI không trực tiếp transaction; dependency giữa tầng hợp lệ | `rg`/source review PASS; không refactor diện rộng | PASS |
| T84 | G9.5 Legacy classification | Phân loại DatabaseHelper/SQLite/API/Landmark/SHA-256 | Chỉ source/test legacy; không còn app bootstrap | PASS |
| T85 | G9.5 Documentation | README/pubspec/matrix/report/changelog đồng bộ | Tài liệu G9.5 đã cập nhật | PASS |
| T86 | G9.5 UI text targeted analyze | Không có error/warning mới | 30 info deprecated; 0 error/warning | PARTIAL |
| T87 | G9.5 Widget smoke | Login screen render hợp lệ | `test/widget_test.dart` pass | PASS |
| T88 | G10 Firebase config | Mọi config trỏ `vietdukyproject`; `.firebaserc` hợp lệ | `firebase use` và JSON/Dart validation: project match; 6 indexes | PASS |
| T89 | G10 seed static | Seed idempotent, ADULT/CHILD, giá/tồn kho, không tạo order/payment | Syntax check OK; data/flow review; Cloud dry-run chưa chạy | PARTIAL |
| T90 | G10 deploy prep | Lệnh deploy Rules/indexes sẵn sàng, chưa tự deploy | Command prepared; owner confirmation required | PARTIAL |
| T91 | G10 Cloud seed | Dry-run/seed Cloud và idempotency | Chưa chạy; không có bằng chứng Cloud | NOT RUN |
| T92 | G10 demo accounts | 1 Admin + 2 Traveler, UID/role/status/profile hợp lệ | Chưa tạo Cloud; không có bằng chứng Cloud | NOT RUN |
| T93 | G10 G11 query/index check | Query/index phục vụ G11 khớp repository | Static mapping 6 indexes khớp query; Cloud verification chưa chạy | PARTIAL |
| T94 | G10.2 orderDetails schema | Create matching detail, deny mismatch/owner/update | `test_g10_schema_rules.js` PASS | PASS |
| T95 | G10.2 destinationImages/vouchers | Read/create permission, voucher booking | `test_g10_schema_rules.js` PASS | PASS |
| T96 | G10.2 expanded seed static | 12 provinces, 7 categories, 20 destinations, 60 images, 40 tickets, 5 vouchers | Syntax check and static data review PASS | PASS |
| T97 | G10.2 repository analyze | Changed Dart files không có error/warning mới | 5 info deprecated, 0 error/warning | PARTIAL |
| T98 | G10.2 Booking regression | Booking Rules và kiểm tra giao dịch atomic | `test_booking_rules.js` 20/20 PASS | PASS |
| T99 | G10.2 full analyze | Không có compile error/warning | 132 info, 0 warning, 0 error | PARTIAL |
| T100 | G10.2 Android debug build | Build debug sau thay đổi G10.2 | Gradle assembleDebug PASS với `-Pkotlin.incremental=false` | PASS |
| T101 | G10.2 Android runtime | Chạy ứng dụng thực tế trên Android device/emulator | `flutter devices` không thấy Android; chỉ Windows/Chrome/Edge | NOT RUN |
| T102 | G10.2 seed Emulator idempotency | Chạy seed hai lần; lần 2 không ghi đè | Lần 1 created=144, lần 2 created=0 | PASS |
| T103 | G10 final voucher | Voucher động, không giới hạn lượt; kiểm tra status/thời hạn/discount/tổng tiền | Voucher Rules/repository tests PASS; không cập nhật voucher trong booking | PASS |
| T104 | G10 final OrderDetails payload | ticketId string, Dart/Repository payload khớp Rules | `order_detail_model_test.dart` PASS | PASS |
| T105 | G10 final OrderDetails owner read | Owner/Admin read, wrong owner deny | `test_g10_schema_rules.js` PASS | PASS |
| T106 | G10 final OrderDetails integrity | Missing/wrong detail denied; detail khớp orders.items | `test_g10_schema_rules.js` PASS | PASS |
| T107 | G10 final reward points | Không sử dụng điểm unsafe; UI/service/rules vô hiệu hóa | Test/rules PASS | PASS |
| T108 | G10 final stock source | Ticket stock là nguồn chính; không fallback Hạ Long | Model/source review PASS | PASS |
| T109 | G10 final Admin P1 UI | Voucher/meta/image/ticket/order/payment UI | Source analyze 0 error/warning; chưa có widget test | PARTIAL |
| T110 | G10 final backup script | Backup JSON trusted host | Syntax check PASS; chưa chạy Cloud backup | PARTIAL |
| T111 | G10 final seed URLs | URL ảnh hoạt động và phù hợp | 11 URL unique trả HTTP 200 | PASS |
| T113 | G10 final full Flutter test | Toàn bộ Flutter test | 21/21 PASS | PASS |
| T114 | G10 final full analyze | Không có error/warning compile; cho phép info | 132 info được chấp nhận, 0 warning, 0 error; `--no-fatal-infos` exit 0 | PASS |
| T115 | G10 final Android build | Build debug một lần sau code cuối | Gradle assembleDebug PASS với `-Pkotlin.incremental=false` | PASS |
| T116 | G10 final Android runtime | Chạy ứng dụng thực tế | Không có Android device/emulator | NOT RUN |
| T117 | Final analyzer regression | Chạy `flutter analyze --no-fatal-infos` | Exit code 0; 132 info được chấp nhận, 0 warning, 0 error | PASS |
| T118 | Final Admin Rules regression | Chạy `test_admin_rules.js` trên Emulator | `ADMIN_RULES_PASS`, exit code 0 | PASS |
| T119 | Final Auth/Profile Rules regression | Chạy `test_auth_profile_rules.js` trên Emulator | `AUTH_PROFILE_RULES_PASS`, exit code 0 | PASS |
| T120 | Final Favorite Rules regression | Chạy `test_favorite_rules.js` trên Emulator | `FAVORITE_RULES_PASS`, exit code 0 | PASS |
| T121 | Final Review Rules regression | Chạy `test_review_rules.js` trên Emulator | `REVIEW_RULES_PASS`, exit code 0 | PASS |
| T122 | Final Notification Rules regression | Chạy `test_notification_rules.js` trên Emulator | `NOTIFICATION_RULES_PASS`, exit code 0 | PASS |
| T123 | Final Emulator seed idempotency | Seed hai lần vào demo Emulator | Lần 1 `created=144`; lần 2 `created=0` | PASS |

## G9.6 - Booking Rules DONE

- `Booking_G96.js`: 14/14 PASS, `BOOKING_RULES_PASS`, exit code 0.
- `test_booking_rules.js`: 20/20 PASS, `BOOKING_RULES_PASS`, exit code 0.
- `test_admin_rules.js`: `ADMIN_RULES_PASS`, exit code 0.
- `test_favorite_rules.js`, `test_review_rules.js`,
  `test_notification_rules.js`, `test_auth_profile_rules.js`:
  tất cả `*_RULES_PASS`, exit code 0.
- Kiểm tra bổ sung PASS: Admin cancel hoàn kho/refund; hủy không kèm hoàn
  kho bị từ chối; đặt đơn không kèm payment bị từ chối; payment trùng
  orderId bị từ chối; notification giả không thay đổi tồn kho.
- Payload `BookingRepository`/`AdminRepository` tương thích Rules;
  targeted analyze 2 file: `No issues found`.
- Không chạy Android build, không deploy Cloud, không seed Cloud, không thay
  đổi Backend hoặc SQLite.

## G10.2 - Schema local DONE

- `test_g10_schema_rules.js`: PASS.
- `test_booking_rules.js`: 20/20 PASS.
- `test_admin_rules.js`: PASS sau thay đổi Rules.
- `flutter test`: 17/17 PASS.
- `flutter analyze`: 132 info, 0 warning, 0 error.
- Android debug build: Gradle `assembleDebug` PASS với
  `-Pkotlin.incremental=false`.
- Android runtime: không có Android device/emulator; `flutter devices`
  chỉ thấy Windows, Chrome và Edge.
- `node --check tools\seed_firestore.js` và
  `node --check tools\seed_firestore_data.js`: exit code 0.
- `node tools\check_g10_indexes.js`: `G10_INDEX_AND_SEED_CHECK_PASS`.
- Seed local: 12 tỉnh, 7 danh mục, 20 địa danh, 60 ảnh, 40 vé và 5 voucher.
- Seed Emulator idempotency: lần 1 created=144, lần 2 created=0.
- `destinationImages`, `orderDetails` và `vouchers` có Rules/test riêng.
- Changed Dart files: 0 error, 0 warning, 5 info deprecated hiện hữu.
- Chưa deploy Rules/indexes hoặc seed Cloud.

## G10 final fix - Local DONE

- Voucher hardcode đã bị loại khỏi BookingPricing/BookingService;
  checkout, service và repository dùng voucher Firebase động.
- Voucher không có giới hạn lượt sử dụng. Booking chỉ đọc voucher để xác thực
  tồn tại, ACTIVE, thời hạn, discount hợp lệ và tổng tiền chính xác/không âm;
  transaction không cập nhật voucher. `usageLimit`/`usedCount` cũ được bỏ qua.
- Voucher Rules/repository tests PASS với voucher hợp lệ, mới, hết hạn,
  discount/tổng tiền không hợp lệ và quyền sửa voucher bị từ chối.
- OrderDetailModel dùng `ticketId` string; Repository tạo detail từ
  `orders.items` đã xác thực; owner/Admin read và wrong owner deny PASS.
- Missing/wrong orderDetails bị từ chối; 20 Booking Rules tests PASS.
- Reward points tạm vô hiệu hóa ở UI/service/Rules; wallet/reward mới bằng 0.
- Ticket stock là nguồn tồn kho chính; không fallback địa danh Hạ Long.
- Admin P1: voucher, metadata, ảnh, giá/tồn kho, order detail/payment UI
  đã bổ sung; source analyze 0 error/warning nhưng chưa widget test.
- Backup script Admin SDK JSON đã chuẩn bị; chưa chạy Cloud.
- 11 URL ảnh unique trả HTTP 200.
- Flutter test 21/21 PASS; full analyze 132 info/0 warning/0 error.
- Android debug build PASS; không có Android device/emulator để runtime.
- Chưa deploy Rules/indexes mới hoặc seed Cloud.

## Final regression - Local PASS

- `flutter test`: 22/22 PASS theo kết quả chủ dự án xác nhận; không chạy lại.
- `flutter analyze --no-fatal-infos`: 132 info được chấp nhận, 0 warning,
  0 error; exit code 0. Đây không phải là 0 issue.
- Admin, Auth/Profile, Favorite, Review và Notification Rules Emulator suites:
  đều PASS, exit code 0.
- Seed Emulator hai lần: `created=144`, sau đó `created=0`.
- Cloud deploy/seed, Android build và Android/device integration không chạy
  trong regression này.

## Role management regression - 2026-12-14

- `flutter analyze --no-fatal-infos`: 134 info, 0 warning, 0 error; exit 0.
- `flutter test`: 23/23 PASS.
- `test_admin_rules.js`: PASS; cấp ADMIN giữ nguyên hồ sơ, Traveler tự nâng
  quyền bị từ chối, Admin không thể hạ quyền, khóa hoặc xóa.
- `test_auth_profile_rules.js`: PASS; Traveler tự nâng quyền bị từ chối.
- `test_g10_schema_rules.js`: PASS; quyền ghi destinationImages chỉ còn Admin.
- Rules tests chỉ dùng Emulator `demo-viet-du-ky`; không ghi/xóa dữ liệu Cloud
  và không deploy.

## G10 - Chuẩn bị, chờ xác nhận

- `firebase use`: `vietdukyproject`.
- `firebase.json`, `.firebaserc`, `firebase_options.dart`,
  `google-services.json`: project ID match `vietdukyproject`.
- `firestore.indexes.json`: 6 indexes, JSON hợp lệ.
- `node --check tools\seed_firestore.js`: exit code 0.
- Seed review G10.2: 12 tỉnh, 7 danh mục, 20 địa danh, 60 ảnh,
  40 vé ADULT/CHILD, 5 voucher; create-if-missing; không tạo
  orders/payments.
- Chưa deploy Rules/indexes, chưa seed Cloud, chưa tạo demo accounts,
  chưa chạy Cloud query/index verification.
- Không tự đánh dấu Cloud PASS khi chưa có bằng chứng.

## Lệnh đã chạy

- `flutter --version`
- `flutter doctor -v`
- `flutter pub add firebase_core firebase_auth cloud_firestore`
- `flutter analyze`
- `Set-Location android; .\gradlew assembleDebug --no-daemon '-Pkotlin.incremental=false'`
- `flutter test`
- `flutter test test/models/order_detail_model_test.dart test/services/booking_pricing_test.dart test/models/destination_model_test.dart`
- `firebase deploy --only firestore:rules,firestore:indexes --project vietdukyproject`
- `firebase auth:export ... --project vietdukyproject`
- `firebase emulators:exec --only auth,firestore --project demo-viet-du-ky "echo emulator-ready"`
- `flutter test test/models/user_model_test.dart`
- `flutter test`
- `flutter analyze`
- `Set-Location android; .\gradlew assembleDebug --no-daemon '-Pkotlin.incremental=false'`
- `flutter analyze lib/models/destination_model.dart ...`
- `flutter test test/models/destination_model_test.dart test/models/user_model_test.dart`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/seed_firestore.js && node tools/seed_firestore.js"`
- `flutter test test/models/favorite_model_test.dart ...`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_favorite_rules.js"`
- `flutter test test/models/review_model_test.dart ...`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_review_rules.js"`
- `flutter test test/models/notification_model_test.dart ...`
- `flutter test test/models/booking_model_test.dart ...`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_booking_rules.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_favorite_rules.js && node tools/test_review_rules.js && node tools/test_notification_rules.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/seed_firestore.js && node tools/seed_firestore.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_admin_rules.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/Booking_G96.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_booking_rules.js && node tools/test_admin_rules.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_booking_rules.js && node tools/test_admin_rules.js && node tools/test_g10_schema_rules.js"`
- `flutter analyze lib/data/repositories/booking_repository.dart lib/data/repositories/admin_repository.dart`
- `firebase use`
- `node --check tools\seed_firestore.js`
- `node --check tools\seed_firestore_data.js`
- `node --check tools\backup_firestore.js`
- `node tools\check_g10_indexes.js`
- `flutter devices`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/seed_firestore.js && node tools/seed_firestore.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_g10_schema_rules.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_booking_rules.js"`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_admin_rules.js"`
- JSON/Dart project-ID validation cho firebase.json, .firebaserc,
  firebase_options.dart, google-services.json và firestore.indexes.json
- G9.5 architecture/legacy source review bằng `rg` và file inspection
- `flutter analyze lib/screens/admin/add_destination_view.dart lib/screens/booking/checkout_view.dart lib/screens/admin/system_management_view.dart lib/screens/auth/login_view.dart`
- `flutter test test/widget_test.dart`
- `firebase emulators:exec --only auth,firestore --project demo-viet-du-ky "node tools/test_auth_profile_rules.js"`
- `flutter test test/data/profile_repository_test.dart`
- `flutter analyze lib/data/repositories/admin_repository.dart lib/data/repositories/destination_repository.dart lib/data/repositories/profile_repository.dart lib/data/repositories/auth_repository.dart`
- `flutter test test/models/booking_model_test.dart`
- `flutter test`
- `flutter analyze`
- `flutter analyze lib/data/repositories/booking_repository.dart lib/services/booking_service.dart lib/services/booking_pricing.dart`
- `Set-Location android; .\gradlew assembleDebug --no-daemon '-Pkotlin.incremental=false'`
- `flutter test test/models/admin_model_test.dart ...`
- `firebase emulators:exec --only firestore --project demo-viet-du-ky "node tools/test_admin_rules.js"`

## G10 - Chờ xác nhận chủ dự án

- Chưa deploy Rules/indexes Cloud.
- Chưa seed Cloud bằng Admin SDK.
- Chưa tạo 1 Admin và 2 Traveler demo Cloud.
- Chưa chạy Cloud query/index verification cho G11.
- Chưa chạy Android/device integration hoặc cloud integration.
- G9.6 Booking Rules DONE: `Booking_G96.js` 14/14 PASS,
  `test_booking_rules.js` 19/19 PASS, `test_admin_rules.js` PASS.
- G9.2 Favorite/Review/Notification Emulator tests PASS.
- G9.2 Booking regression đã được G9.6 xác nhận PASS bằng G96 và test mở rộng.
- G9.3 Seed Emulator PASS: 21 document tạo lần đầu, 0 lần hai.
- G9.3 Admin/Auth/Profile focused tests PASS.
- Chưa seed Cloud hoặc tạo Admin demo Cloud; G10 đang chờ xác nhận.
- G9.4 Full Flutter test: 17/17 PASS.
- G9.4 Full analyze: 140 info, 0 warning, 0 error.
- G9.4 Android debug build PASS sau `-Pkotlin.incremental=false`.
- G9.4 Emulator Favorite/Review/Notification/Admin/Auth/Profile PASS.
- G9.4 Booking Rules regression lịch sử đã được G9.6 thay thế bằng PASS.
- G9.5 Architecture review PASS: không phát hiện UI trực tiếp Firestore
  transaction; không refactor rộng.
- G9.5 Legacy classification PASS; không xóa source legacy.
- G9.5 targeted UI analyze: 30 info deprecated, 0 error/warning.
- G9.5 widget smoke test PASS.

## Hướng dẫn Cloud chưa thực hiện

Chỉ chạy sau khi chủ dự án xác nhận:

1. Cấp credentials Admin SDK riêng cho project `vietdukyproject`; không
   commit credentials vào Git.
2. Mở PowerShell:

```powershell
$env:GCLOUD_PROJECT = "vietdukyproject"
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\path\to\service-account.json"
node tools/seed_firestore.js
```

3. Chạy lại `node tools/seed_firestore.js` để xác nhận `created=0`.
4. Tạo tài khoản demo trong Firebase Console > Authentication.
5. Trong Firestore Console, tạo `users/{uid}` của tài khoản demo với
   `role: "ADMIN"`, `status: "ACTIVE"` và các field profile bắt buộc.
6. Không deploy Rules lên Cloud cho đến khi Emulator tests PASS và chủ dự án
   xác nhận.
