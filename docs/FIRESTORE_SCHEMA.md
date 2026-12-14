# Firestore Schema - Việt Du Ký

## Nguyên tắc

- Project: `vietdukyproject`.
- UID Firebase là khóa `users/{uid}` và owner của dữ liệu cá nhân.
- `orders/{orderId}` là nguồn trạng thái đơn; `orders/{orderId}/orderDetails`
  là mirror chi tiết được ghi cùng transaction.
- `destinations/{id}.images` vẫn được giữ để tương thích dữ liệu cũ.
  `destinationImages/{id}` là collection chuẩn mới; repository ưu tiên
  collection mới và fallback document nhúng cho dữ liệu legacy.
- `vouchers/{code}` là nguồn mã giảm giá; không hardcode discount trong
  Flutter. Voucher không giới hạn số lượt sử dụng.
- Booking chỉ đọc voucher để kiểm tra document tồn tại, status `ACTIVE`,
  thời hạn sử dụng, giá trị giảm hợp lệ và tổng tiền sau giảm chính xác,
  không âm. Discount do client gửi được Rules xác thực; booking transaction
  không cập nhật voucher.
- Document cũ có thể còn `usageLimit`/`usedCount`; các field này được bỏ qua,
  không cần xóa dữ liệu. Traveler không được phép sửa document voucher.
- Không tạo `orders`, `payments`, hoặc đơn hàng giả trong seed.

## Collection hiện hành

| Collection | Key | Owner / quyền | Trường chính |
|---|---|---|---|
| `users` | Firebase UID | self/admin | email, fullName, phone, role, status, rewardPoints |
| `provinces` | legacyId | public read/admin write | name, region, status |
| `categories` | legacyId | public read/admin write | name, status |
| `destinations` | legacyId | published read/admin write | provinceId, categoryId, name, status, basePrice, images[] |
| `destinationImages` | `{destinationId}_{sortOrder}` | published read/admin write | destinationId, imageUrl, caption, sortOrder |
| `favorites` | `{uid}_{destinationId}` | owner | userId, destinationId |
| `reviews` | legacyId | visible/public, owner/admin moderation | destinationId, userId, rating, comment, status |
| `notifications` | notificationId | owner/admin create | userId, relatedOrderId, relatedOrderStatus, relatedOrderItems |
| `tickets` | legacyId | available read, traveler stock mutation, admin write | destinationId, ticketType, price, stockQuantity, status |
| `orders` | requestId | owner/admin read, traveler/admin cancel | userId, status, items[], paymentMode, inventoryReleased |
| `payments` | orderId | owner/admin | orderId, userId, mode, status, amount |
| `vouchers` | code | active read/admin read/write; traveler cannot write | code, discountAmount, status, validFrom, validUntil, description |
| `adminDestinationMetadata` | destinationId | admin only | managerEmail |

## Subcollection orderDetails

`orders/{orderId}/orderDetails/{ticketId}`:

- `orderId`: int, khớp document ID.
- `destinationId`: int.
- `ticketId`: string.
- `quantity`: int > 0.
- `unitPrice`: int.
- `subTotal`: int.
- `ticketName`: string.

`ticketId` luôn là string, khớp `tickets/{ticketId}` và
`orders.items[].ticketId`.

Rules chỉ cho phép create khi:

- User là owner của order.
- Order sau transaction có `status == PAID`.
- Detail khớp một item trong `orders.items`.
- Detail ID là `ticketId`.
- Detail `ticketName` khớp ticket hiện tại.
- `orders.items` có đủ detail tương ứng.
- Update/delete bị từ chối.

Read OrderDetails kiểm tra owner bằng `orders/{orderId}.userId`;
OrderDetail document không lưu `userId`.

`BookingRepository` ghi order, payment, notification, ticket và
`orderDetails` trong cùng transaction. `orders.items` vẫn là nguồn tương
thích Rules hiện hành; `orderDetails` là mirror kiểm tra/khai thác.

## Quan hệ nghiệp vụ

- `destinations.provinceId -> provinces.legacyId`
- `destinations.categoryId -> categories.legacyId`
- `tickets.destinationId -> destinations.legacyId`
- `destinationImages.destinationId -> destinations.legacyId`
- `favorites.userId -> users.uid`
- `reviews.userId -> users.uid`
- `reviews.destinationId -> destinations.legacyId`
- `orders.userId -> users.uid`
- `payments.orderId -> orders.legacyId`
- `orders.items[].ticketId -> tickets.legacyId`
- `orderDetails.ticketId -> tickets.legacyId`
- `notifications.relatedOrderId -> orders.legacyId`

## Dữ liệu legacy

SQLite legacy dùng `app_state` JSON, không còn bootstrap app. Backend ASP.NET
chỉ có `Landmarks`, không còn được app gọi. Các bảng nguồn cũ cần backup
và nghiệm thu trước khi xóa ở G12.
