
const fs = require('fs');
const path = require('path');
const assert = require('assert').strict;

const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

const projectId = 'demo-viet-du-ky';

function makeItem(ticketId, quantity = 1, price = 1000) {
  return {
    ticketId: String(ticketId),
    destinationId: 1,
    ticketName: 'Vé người lớn',
    ticketName: ticketId === '3'
      ? 'Vé trẻ em'
      : 'Vé người lớn',
    quantity,
    unitPrice: price,
    subTotal: price * quantity,
  };
}

function cabinSurchargeFor(cabinClass) {
  if (/Royal Suite|Tổng Thống/.test(cabinClass)) return 650000;
  if (/Panorama|VIP/.test(cabinClass)) return 300000;
  return 0;
}

function orderData(
  orderId,
  userId,
  items,
  cabinClass = 'Deluxe Ocean View'
) {
  const subTotal = items.reduce(
    (sum, item) => sum + item.subTotal, 0
  );
  const surcharge = cabinSurchargeFor(cabinClass);
  const taxAmount = Math.round((subTotal + surcharge) * 0.08);
  const adultCount = items
    .filter(item => item.ticketId !== '3')
    .reduce((sum, item) => sum + item.quantity, 0);
  const childCount = items
    .filter(item => item.ticketId === '3')
    .reduce((sum, item) => sum + item.quantity, 0);

  return {
    legacyId: orderId,
    userId,
    totalAmount: subTotal + surcharge + taxAmount,
    bookingDate: '2026-12-20',
    visitDate: '2026-12-20',
    status: 'PENDING',
    paymentMode: 'DEMO',
    adultCount,
    childCount,
    items,
    taxAmount,
    discountAmount: 0,
    pointsUsed: 0,
    voucherCode: null,
    cabinClass,
    cabinSurcharge: surcharge,
    destinationId: 1,
    ticketName: 'Vé người lớn',
    inventoryReleased: false,
  };
}

function paymentData(orderId, uid, amount) {
  return {
    orderId,
    userId: uid,
    paymentMethod: 'DEMO',
    amount,
    mode: 'DEMO',
    status: 'SUCCESS',
  };
}

function notificationData(orderId, uid, items, status) {
  return {
    userId: uid,
    relatedOrderId: orderId,
    relatedOrderStatus: status,
    relatedOrderItems: items.map(item => ({
      ticketId: item.ticketId,
      quantity: item.quantity,
    })),
    type: 'tour',
    title: status !== 'CANCELLED'
      ? 'Đặt vé DEMO thành công'
      : 'Đơn DEMO đã được hủy',
    content: status !== 'CANCELLED'
      ? 'Đơn đã xác nhận'
      : 'Tồn kho đã được hoàn',
    isRead: false,
  };
}

// Transaction đặt vé
async function book(db, data, bookedStatus = 'PENDING') {
  const orderId = String(data.legacyId);

  const orderRef = db.collection('orders').doc(orderId);
  const paymentRef = db.collection('payments').doc(orderId);
  const notificationRef =
    db.collection('notifications').doc(orderId);

  return db.runTransaction(async transaction => {
    const existing = await transaction.get(orderRef);

    if (existing.exists) {
      if (existing.data().userId !== data.userId) {
        throw new Error('Wrong order owner');
      }
      return;
    }

    const ticketRefs = data.items.map(item =>
      db.collection('tickets').doc(item.ticketId)
    );

    const snapshots = await Promise.all(
      ticketRefs.map(ref => transaction.get(ref))
    );

    for (let i = 0; i < data.items.length; i++) {
      const item = data.items[i];
      const snapshot = snapshots[i];

      if (!snapshot.exists) {
        throw new Error('Ticket does not exist');
      }

      const stock = snapshot.data().stockQuantity;

      if (stock < item.quantity) {
        throw new Error('Not enough stock');
      }

      transaction.update(ticketRefs[i], {
        stockQuantity: stock - item.quantity,
        lastMutationOrderId: orderId,
        updatedAt: 'now',
      });
    }

    transaction.set(orderRef, {
      ...data,
      status: bookedStatus,
    });
    for (const item of data.items) {
      transaction.set(
        orderRef
          .collection('orderDetails')
          .doc(item.ticketId),
        {
          orderId: data.legacyId,
          destinationId: item.destinationId,
          ticketId: item.ticketId,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          subTotal: item.subTotal,
          ticketName: item.ticketName,
        },
      );
    }

    transaction.set(
      paymentRef,
      paymentData(
        data.legacyId,
        data.userId,
        data.totalAmount
      )
    );

    transaction.set(
      notificationRef,
      notificationData(
        data.legacyId,
        data.userId,
        data.items,
        'PENDING'
      )
    );

    // Không REFUNDED trong transaction đặt vé.
  });
}

// Transaction hủy vé
async function cancel(db, orderId) {
  const id = String(orderId);

  const orderRef = db.collection('orders').doc(id);
  const paymentRef = db.collection('payments').doc(id);
  const notificationRef =
    db.collection('notifications').doc(`${id}-cancel`);

  return db.runTransaction(async transaction => {
    const orderSnapshot = await transaction.get(orderRef);
    const paymentSnapshot = await transaction.get(paymentRef);

    if (!orderSnapshot.exists) {
      throw new Error('Order does not exist');
    }

    const data = orderSnapshot.data();

    if (
      !['PENDING', 'PAID'].includes(data.status) ||
      data.inventoryReleased !== false
    ) {
      throw new Error('Order cannot be cancelled');
    }

    if (
      !paymentSnapshot.exists ||
      paymentSnapshot.data().status !== 'SUCCESS'
    ) {
      throw new Error('Invalid payment');
    }

    const ticketRefs = data.items.map(item =>
      db.collection('tickets').doc(item.ticketId)
    );

    const snapshots = await Promise.all(
      ticketRefs.map(ref => transaction.get(ref))
    );

    for (let i = 0; i < data.items.length; i++) {
      if (!snapshots[i].exists) {
        throw new Error('Ticket does not exist');
      }

      const stock = snapshots[i].data().stockQuantity;

      transaction.update(ticketRefs[i], {
        stockQuantity: stock + data.items[i].quantity,
        lastMutationOrderId: id,
        updatedAt: 'now',
      });
    }

    transaction.set(orderRef, {
      ...data,
      status: 'CANCELLED',
      inventoryReleased: true,
      cancelledAt: 'now',
      cancellationReason: 'Người dùng hủy',
      updatedAt: 'now',
    });

    // Chỉ hoàn tiền khi thực hiện hủy đơn.
    transaction.update(paymentRef, {
      status: 'REFUNDED',
      updatedAt: 'now',
    });

    transaction.set(
      notificationRef,
      notificationData(
        orderId,
        data.userId,
        data.items,
        'CANCELLED'
      )
    );
  });
}

async function main() {
  // Bảo đảm chỉ chạy trên Emulator.
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error(
      'Phải chạy bằng Firebase Firestore Emulator'
    );
  }

  const testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync(
        path.join(__dirname, '..', 'firestore.rules'),
        'utf8'
      ),
    },
  });

  try {
    await testEnv.clearFirestore();

    // Tạo dữ liệu mẫu trên Emulator.
    await testEnv.withSecurityRulesDisabled(
      async context => {
        const db = context.firestore();

        await db.collection('users').doc('alice').set({
          email: 'alice@example.com',
          fullName: 'Alice',
          phone: '0900000001',
          role: 'TRAVELER',
          status: 'ACTIVE',
          rewardPoints: 0,
        });

        await db.collection('users').doc('bob').set({
          email: 'bob@example.com',
          fullName: 'Bob',
          phone: '0900000002',
          role: 'TRAVELER',
          status: 'ACTIVE',
          rewardPoints: 0,
        });

        await db.collection('users').doc('admin').set({
          email: 'admin@example.com',
          fullName: 'Admin',
          phone: '0900000003',
          role: 'ADMIN',
          status: 'ACTIVE',
          rewardPoints: 0,
        });

        await db.collection('destinations').doc('1').set({
          status: 'PUBLISHED',
        });

        for (const id of ['1', '2', '3']) {
          await db.collection('tickets').doc(id).set({
            destinationId: 1,
            ticketName: id === '3'
              ? 'Vé trẻ em'
              : 'Vé người lớn',
            status: 'AVAILABLE',
            price: 1000,
            stockQuantity: 5,
            ticketType: id === '3' ? 'CHILD' : 'ADULT',
          });
        }
      }
    );

    const alice = testEnv.authenticatedContext('alice', {
      email: 'alice@example.com',
    }).firestore();

    const bob = testEnv.authenticatedContext('bob', {
      email: 'bob@example.com',
    }).firestore();

    const admin = testEnv.authenticatedContext('admin', {
      email: 'admin@example.com',
    }).firestore();

    // Chỉ đọc để kiểm tra kết quả thực tế.
    async function readDoc(collection, id) {
      let data;

      await testEnv.withSecurityRulesDisabled(
        async context => {
          const snapshot = await context.firestore()
            .collection(collection)
            .doc(String(id))
            .get();

          data = snapshot.data();
        }
      );

      return data;
    }

    async function checkStock(id, expected) {
      const ticket = await readDoc('tickets', id);

      assert.equal(
        ticket.stockQuantity,
        expected,
        `Sai tồn kho ticket ${id}`
      );

      console.log(
        `STOCK ${id}: ${ticket.stockQuantity} - PASS`
      );
    }

    // 1. Đặt vé đầu tiên
    console.log('CASE:first-booking');

    const firstOrder = orderData(
      123, 'alice', [makeItem('1')]
    );

    await assertSucceeds(book(alice, firstOrder));

    await checkStock('1', 4);

    assert.equal(
      (await readDoc('orders', 123)).status,
      'PENDING'
    );

    assert.equal(
      (await readDoc('payments', 123)).status,
      'SUCCESS'
    );

    console.log('PASS:first-booking');

    // 1b. Khách không được tự tạo đơn đã ở trạng thái PAID (phải chờ admin duyệt)
    console.log('CASE:self-paid-order-deny');

    await assertFails(
      book(
        alice,
        orderData(910, 'alice', [makeItem('1')]),
        'PAID'
      )
    );

    console.log('PASS:self-paid-order-deny');

    // 2. Đặt lại cùng requestId
    console.log('CASE:duplicate-booking');

    await assertSucceeds(book(alice, firstOrder));

    await checkStock('1', 4);

    console.log('PASS:duplicate-booking');

    // 3. Người khác đặt hộ trái phép
    console.log('CASE:wrong-owner');

    await assertFails(
      book(
        bob,
        orderData(124, 'alice', [makeItem('1')])
      )
    );

    await checkStock('1', 4);

    console.log('PASS:wrong-owner');

    // 4. Đặt hai loại vé
    console.log('CASE:two-types');

    await assertSucceeds(
      book(
        alice,
        orderData(300, 'alice', [
          makeItem('1'),
          makeItem('3'),
        ])
      )
    );

    await checkStock('1', 3);
    await checkStock('3', 4);

    console.log('PASS:two-types');

    // 5. Tổng tiền không hợp lệ
    console.log('CASE:invalid-two-types-total');

    const invalidOrder = orderData(
      301,
      'alice',
      [makeItem('1'), makeItem('3')]
    );

    invalidOrder.totalAmount = 1080;

    await assertFails(book(alice, invalidOrder));

    await checkStock('1', 3);
    await checkStock('3', 4);

    console.log('PASS:invalid-two-types-total');

    // 6. Vé có phụ thu Royal Suite (1 lần/đơn, không cộng vào đơn giá vé)
    console.log('CASE:surcharge');

    await assertSucceeds(
      book(
        alice,
        orderData(
          302,
          'alice',
          [makeItem('1', 1, 1000)],
          'Royal Suite Tổng Thống'
        )
      )
    );

    await checkStock('1', 2);

    // Chặn kiểu cũ cộng phụ thu vào unitPrice và chặn thiếu cabinSurcharge
    await assertFails(
      book(
        alice,
        orderData(
          303,
          'alice',
          [makeItem('1', 1, 651000)],
          'Royal Suite Tổng Thống'
        )
      )
    );
    const missingSurcharge = orderData(
      304,
      'alice',
      [makeItem('1', 1, 1000)],
      'Royal Suite Tổng Thống'
    );
    missingSurcharge.cabinSurcharge = 0;
    missingSurcharge.taxAmount = Math.round(1000 * 0.08);
    missingSurcharge.totalAmount = 1000 + missingSurcharge.taxAmount;
    await assertFails(book(alice, missingSurcharge));

    await checkStock('1', 2);

    console.log('PASS:surcharge');

    // 7. Hai người đặt cùng lúc
    console.log('CASE:concurrent');

    const concurrent = await Promise.allSettled([
      book(
        alice,
        orderData(
          200,
          'alice',
          [makeItem('2', 4)]
        )
      ),
      book(
        bob,
        orderData(
          201,
          'bob',
          [makeItem('2', 4)]
        )
      ),
    ]);

    const fulfilled = concurrent.filter(
      result => result.status === 'fulfilled'
    );

    assert.equal(
      fulfilled.length,
      1,
      'Chỉ được có một đơn đặt thành công'
    );

    await checkStock('2', 1);

    console.log('PASS:concurrent');

    // 8. Tạo payment giả
    console.log('CASE:payment-deny');

    await assertFails(
      alice.collection('payments').doc('fake').set({
        orderId: 123,
        userId: 'alice',
        paymentMethod: 'DEMO',
        amount: 999,
        mode: 'DEMO',
        status: 'SUCCESS',
      })
    );

    console.log('PASS:payment-deny');

    // 9. Tự ý hoàn tiền không hủy đơn
    console.log('CASE:refund-only-deny');

    await assertFails(
      alice.collection('payments').doc('123').update({
        status: 'REFUNDED',
        updatedAt: 'now',
      })
    );

    console.log('PASS:refund-only-deny');

    // 10. Tự ý sửa tồn kho
    console.log('CASE:ticket-deny');

    await assertFails(
      alice.collection('tickets').doc('1').update({
        stockQuantity: 0,
        lastMutationOrderId: '123',
        updatedAt: 'now',
      })
    );

    await checkStock('1', 2);

    console.log('PASS:ticket-deny');

    // 11. Hủy đơn đầu tiên
    console.log('CASE:cancel');

    await assertSucceeds(cancel(alice, 123));

    // Tồn kho 2 + 1 = 3, không phải 5.
    await checkStock('1', 3);

    const cancelledOrder = await readDoc('orders', 123);
    const refundedPayment = await readDoc('payments', 123);

    assert.equal(cancelledOrder.status, 'CANCELLED');
    assert.equal(cancelledOrder.inventoryReleased, true);
    assert.equal(refundedPayment.status, 'REFUNDED');

    console.log('PASS:cancel');

    // 12. Không được hủy lặp lại
    console.log('CASE:repeat-cancel');

    await assertFails(
      alice.collection('orders').doc('123').update({
        status: 'CANCELLED',
        inventoryReleased: true,
        cancelledAt: 'now',
        cancellationReason: 'Hủy lần hai',
        updatedAt: 'now',
      })
    );

    await checkStock('1', 3);

    console.log('PASS:repeat-cancel');

    // 13. Không được hoàn tồn kho lần hai
    console.log('CASE:repeat-stock-release');

    await assertFails(
      alice.collection('tickets').doc('1').update({
        stockQuantity: 4,
        lastMutationOrderId: '123',
        updatedAt: 'now',
      })
    );

    await checkStock('1', 3);

    console.log('PASS:repeat-stock-release');

    // 14. Hủy ngay sau khi đặt
    console.log('CASE:immediate-cancel');

    await assertSucceeds(
      book(
        alice,
        orderData(400, 'alice', [makeItem('1')])
      )
    );

    await checkStock('1', 2);

    await assertSucceeds(cancel(alice, 400));

    await checkStock('1', 3);

    assert.equal(
      (await readDoc('payments', 400)).status,
      'REFUNDED'
    );

    console.log('PASS:immediate-cancel');

    // 15. Admin hủy đơn và hoàn kho, hoàn tiền
    console.log('CASE:admin-cancel');

    await assertSucceeds(
      book(
        alice,
        orderData(500, 'alice', [makeItem('1')])
      )
    );

    await checkStock('1', 2);

    await assertSucceeds(
      admin.runTransaction(async transaction => {
        const orderRef =
          admin.collection('orders').doc('500');
        const paymentRef =
          admin.collection('payments').doc('500');
        const ticketRef =
          admin.collection('tickets').doc('1');
        const notificationRef =
          admin.collection('notifications').doc('500-admin-cancel');

        const orderSnapshot = await transaction.get(orderRef);
        const ticketSnapshot = await transaction.get(ticketRef);

        transaction.set(orderRef, {
          ...orderSnapshot.data(),
          status: 'CANCELLED',
          subStatus: 'ADMIN_CANCELLED',
          inventoryReleased: true,
          cancelledAt: 'now',
          cancellationReason: 'Admin hủy',
          updatedAt: 'now',
        });
        transaction.update(ticketRef, {
          stockQuantity:
            ticketSnapshot.data().stockQuantity +
            orderSnapshot.data().items[0].quantity,
          lastMutationOrderId: '500',
          updatedAt: 'now',
        });
        transaction.update(paymentRef, {
          status: 'REFUNDED',
          updatedAt: 'now',
        });
        transaction.set(notificationRef, notificationData(
          500,
          'alice',
          orderSnapshot.data().items,
          'CANCELLED'
        ));
      })
    );

    await checkStock('1', 3);
    assert.equal(
      (await readDoc('orders', 500)).status,
      'CANCELLED'
    );
    assert.equal(
      (await readDoc('payments', 500)).status,
      'REFUNDED'
    );

    console.log('PASS:admin-cancel');

    // 16. Hủy đơn không kèm hoàn kho
    console.log('CASE:cancel-without-stock-release');

    await assertSucceeds(
      book(
        alice,
        orderData(501, 'alice', [makeItem('1')])
      )
    );

    await assertFails(
      alice.runTransaction(async transaction => {
        const orderRef =
          alice.collection('orders').doc('501');
        const paymentRef =
          alice.collection('payments').doc('501');
        const orderSnapshot = await transaction.get(orderRef);

        transaction.set(orderRef, {
          ...orderSnapshot.data(),
          status: 'CANCELLED',
          inventoryReleased: true,
          cancelledAt: 'now',
          cancellationReason: 'Thiếu hoàn kho',
          updatedAt: 'now',
        });
        transaction.update(paymentRef, {
          status: 'REFUNDED',
          updatedAt: 'now',
        });
      })
    );

    await checkStock('1', 2);
    assert.equal(
      (await readDoc('orders', 501)).status,
      'PENDING'
    );
    assert.equal(
      (await readDoc('payments', 501)).status,
      'SUCCESS'
    );

    console.log('PASS:cancel-without-stock-release');

    // 17. Đặt đơn không kèm payment
    console.log('CASE:booking-without-payment');

    const noPaymentOrder = orderData(
      502,
      'alice',
      [makeItem('1')]
    );

    await assertFails(
      alice.runTransaction(async transaction => {
        const orderRef =
          alice.collection('orders').doc('502');
        const ticketRef =
          alice.collection('tickets').doc('1');
        const detailRef =
          orderRef.collection('orderDetails').doc('1');
        const notificationRef =
          alice.collection('notifications').doc('502');
        const ticketSnapshot = await transaction.get(ticketRef);

        transaction.set(orderRef, noPaymentOrder);
        transaction.set(detailRef, {
          orderId: 502,
          destinationId: 1,
          ticketId: '1',
          quantity: 1,
          unitPrice: 1000,
          subTotal: 1000,
          ticketName: 'Vé người lớn',
        });
        transaction.update(ticketRef, {
          stockQuantity:
            ticketSnapshot.data().stockQuantity - 1,
          lastMutationOrderId: '502',
          updatedAt: 'now',
        });
        transaction.set(
          notificationRef,
          notificationData(
            502,
            'alice',
            noPaymentOrder.items,
            'PAID'
          )
        );
      })
    );

    await checkStock('1', 2);
    assert.equal(
      (await readDoc('orders', 502)),
      undefined
    );

    console.log('PASS:booking-without-payment');

    // 18. Order không có OrderDetails trong transaction
    console.log('CASE:booking-without-order-details');

    const noDetailsOrder = orderData(
      503,
      'alice',
      [makeItem('1')]
    );
    const stockBeforeNoDetails =
      (await readDoc('tickets', '1')).stockQuantity;

    await assertFails(
      alice.runTransaction(async transaction => {
        const orderRef =
          alice.collection('orders').doc('503');
        const ticketRef =
          alice.collection('tickets').doc('1');
        const paymentRef =
          alice.collection('payments').doc('503');
        const notificationRef =
          alice.collection('notifications').doc('503');
        const ticketSnapshot = await transaction.get(ticketRef);

        transaction.set(orderRef, noDetailsOrder);
        transaction.update(ticketRef, {
          stockQuantity:
            ticketSnapshot.data().stockQuantity - 1,
          lastMutationOrderId: '503',
          updatedAt: 'now',
        });
        transaction.set(
          paymentRef,
          paymentData(503, 'alice', noDetailsOrder.totalAmount)
        );
        transaction.set(
          notificationRef,
          notificationData(
            503,
            'alice',
            noDetailsOrder.items,
            'PAID'
          )
        );
      })
    );

    await checkStock('1', stockBeforeNoDetails);
    assert.equal((await readDoc('orders', 503)), undefined);
    assert.equal((await readDoc('payments', 503)), undefined);

    console.log('PASS:booking-without-order-details');

    // 19. Payment trùng orderId
    console.log('CASE:duplicate-payment-order-id');

    await assertSucceeds(
      book(
        alice,
        orderData(600, 'alice', [makeItem('1')])
      )
    );

    await assertFails(
      alice.collection('payments').doc('duplicate-600').set({
        orderId: 600,
        userId: 'alice',
        paymentMethod: 'DEMO',
        amount: 1080,
        mode: 'DEMO',
        status: 'SUCCESS',
      })
    );

    assert.equal(
      (await readDoc('payments', 600)).status,
      'SUCCESS'
    );

    console.log('PASS:duplicate-payment-order-id');

    // 20. Notification giả không đổi tồn kho
    console.log('CASE:fake-notification-stock-mutation');

    await assertFails(
      alice.runTransaction(async transaction => {
        transaction.set(
          alice.collection('notifications').doc('fake-600'),
          notificationData(
            600,
            'alice',
            [makeItem('1')],
            'PAID'
          )
        );
        transaction.update(
          alice.collection('tickets').doc('1'),
          {
            stockQuantity: 999,
            lastMutationOrderId: '600',
            updatedAt: 'now',
          }
        );
      })
    );

    await checkStock('1', 1);

    console.log('PASS:fake-notification-stock-mutation');

    console.log('==========================');
    console.log('BOOKING_RULES_PASS');
    console.log('==========================');

  } finally {
    await testEnv.cleanup();
  }
}

main().catch(error => {
  console.error('==========================');
  console.error('BOOKING_RULES_FAIL');
  console.error(error);
  console.error('==========================');
  process.exitCode = 1;
});
