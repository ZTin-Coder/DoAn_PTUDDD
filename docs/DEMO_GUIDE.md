# Demo Guide - G10

## Chuẩn bị Cloud

Chỉ thực hiện sau khi chủ dự án xác nhận:

1. Đăng nhập Firebase CLI với tài khoản có quyền project.
2. Chạy `firebase use vietdukyproject`.
3. Xác nhận `firebase.json`, `.firebaserc`, Rules và indexes.
4. Deploy Rules/indexes bằng lệnh đã ghi trong README.
5. Seed dữ liệu bằng Admin SDK credentials ngoài workspace.

Không commit credentials hoặc mật khẩu. Không dùng Blaze, Storage hoặc
Cloud Functions.

## Seed

```powershell
$env:GCLOUD_PROJECT = "vietdukyproject"
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\secure\vietdukyproject-admin.json"
node tools\seed_firestore.js --dry-run
node tools\seed_firestore.js
node tools\seed_firestore.js
```

Seed tạo 12 tỉnh, 7 danh mục, 20 địa danh, ảnh, 40 vé và 5 voucher.
Seed chỉ tạo document thiếu. Không tạo orders/payments.

## Tài khoản demo

Không hardcode mật khẩu. Truyền biến môi trường:

```powershell
$env:DEMO_ADMIN_EMAIL = "..."
$env:DEMO_ADMIN_PASSWORD = "..."
$env:DEMO_TRAVELER1_EMAIL = "..."
$env:DEMO_TRAVELER1_PASSWORD = "..."
$env:DEMO_TRAVELER2_EMAIL = "..."
$env:DEMO_TRAVELER2_PASSWORD = "..."
$env:DEMO_TRAVELER3_EMAIL = "..."
$env:DEMO_TRAVELER3_PASSWORD = "..."
node tools\seed_firestore.js --create-demo-users
```

Script tạo 1 Admin và 3 Traveler. Profile Firestore chỉ tạo nếu
document UID chưa tồn tại. Không overwrite profile hiện có.

## Xác nhận

- 1 Admin, 3 Traveler.
- UID Auth khớp `users/{uid}`.
- role/status/profile hợp lệ.
- Không có orders/payments giả.
- Không deploy/seed trước xác nhận chủ dự án.
