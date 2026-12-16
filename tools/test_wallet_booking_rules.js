// Rules test: thanh toán đặt tour bằng Ví Du Ký Pay, đơn chờ duyệt (PENDING),
// admin/khách hủy -> hoàn tiền. Chạy bằng Firestore Emulator:
//   firebase emulators:exec --only firestore --project demo-viet-du-ky \
//     "node tools/test_wallet_booking_rules.js"
const fs = require('fs');
const path = require('path');
const assert = require('assert').strict;
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

const projectId = 'demo-viet-du-ky';
const START_BALANCE = 5000000;

function makeItem(ticketId, quantity = 1, price = 1000) {
  return {
    ticketId: String(ticketId),
    destinationId: 1,
    ticketName: 'Vé người lớn',
    quantity,
    unitPrice: price,
    subTotal: price * quantity,
  };
}

function orderData(orderId, userId, method) {
  const items = [makeItem('1')];
  const subTotal = items[0].subTotal;
  const taxAmount = Math.round(subTotal * 0.08);
  return {
    legacyId: orderId,
    userId,
    totalAmount: subTotal + taxAmount,
    bookingDate: '2026-12-20',
    visitDate: '2026-12-20',
    status: 'PENDING',
    paymentMode: 'DEMO',
    paymentMethod: method,
    adultCount: 1,
    childCount: 0,
    items,
    taxAmount,
    discountAmount: 0,
    pointsUsed: 0,
    voucherCode: null,
    cabinClass: 'Deluxe Ocean View',
    destinationId: 1,
    ticketName: 'Vé người lớn',
    inventoryReleased: false,
  };
}

function notification(orderId, uid, items, status) {
  return {
    userId: uid,
    relatedOrderId: orderId,
    relatedOrderStatus: status,
    relatedOrderItems: items.map(i => ({
      ticketId: i.ticketId,
      quantity: i.quantity,
    })),
    type: 'tour',
    title: status === 'CANCELLED' ? 'Đơn đã bị hủy' : 'Đặt vé thành công',
    content: 'Thông báo',
    isRead: false,
  };
}

// Giống BookingRepository.submitDemoBooking: tạo đơn PENDING, thanh toán và
// (nếu WALLET) trừ ví trong CÙNG transaction.
async function book(db, data, opts = {}) {
  const id = String(data.legacyId);
  const isWallet = data.paymentMethod === 'WALLET';
  const orderRef = db.collection('orders').doc(id);
  const userRef = db.collection('users').doc(data.userId);
  const txRef = db.collection('walletTransactions').doc(`PAY${id}`);
  return db.runTransaction(async t => {
    const user = (await t.get(userRef)).data();
    const ticketRef = db.collection('tickets').doc('1');
    const ticket = (await t.get(ticketRef)).data();
    t.update(ticketRef, {
      stockQuantity: ticket.stockQuantity - 1,
      lastMutationOrderId: id,
      updatedAt: 'now',
    });
    t.set(orderRef, data);
    t.set(orderRef.collection('orderDetails').doc('1'), {
      orderId: data.legacyId,
      destinationId: 1,
      ticketId: '1',
      quantity: 1,
      unitPrice: 1000,
      subTotal: 1000,
      ticketName: 'Vé người lớn',
    });
    t.set(db.collection('payments').doc(id), {
      orderId: data.legacyId,
      userId: data.userId,
      paymentMethod: opts.paymentMethod ?? data.paymentMethod,
      amount: data.totalAmount,
      mode: 'DEMO',
      status:
        opts.paymentStatus ??
        (data.paymentMethod === 'CASH' ? 'PENDING' : 'SUCCESS'),
    });
    t.set(
      db.collection('notifications').doc(id),
      notification(data.legacyId, data.userId, data.items, 'PENDING'),
    );
    if (isWallet) {
      const debit = opts.debit ?? data.totalAmount;
      if (!opts.skipTx) {
        t.set(txRef, {
          transactionCode: `PAY${id}`,
          userId: data.userId,
          type: 'PAYMENT',
          status: 'SUCCESS',
          mode: 'DEMO',
          amount: opts.txAmount ?? data.totalAmount,
          fee: 0,
          paymentMethod: 'WALLET',
          orderId: data.legacyId,
        });
      }
      t.update(userRef, {
        walletBalance: user.walletBalance - debit,
        lastWalletTxId: `PAY${id}`,
        updatedAt: 'now',
      });
    }
  });
}

// Giống cancelDemoOrder / cancelOrderAsAdmin: hủy đơn, hoàn kho, hoàn tiền.
async function cancelWithRefund(db, orderId, opts = {}) {
  const id = String(orderId);
  const orderRef = db.collection('orders').doc(id);
  const paymentRef = db.collection('payments').doc(id);
  return db.runTransaction(async t => {
    const order = (await t.get(orderRef)).data();
    await t.get(paymentRef);
    const userRef = db.collection('users').doc(order.userId);
    const user = (await t.get(userRef)).data();
    const ticketRef = db.collection('tickets').doc('1');
    const ticket = (await t.get(ticketRef)).data();
    const isWallet = order.paymentMethod === 'WALLET';

    t.update(ticketRef, {
      stockQuantity: ticket.stockQuantity + 1,
      lastMutationOrderId: id,
      updatedAt: 'now',
    });
    if (!opts.leaveOrderOpen) {
      t.set(orderRef, {
        ...order,
        status: 'CANCELLED',
        inventoryReleased: true,
        cancelledAt: 'now',
        cancellationReason: 'Hủy đơn',
        updatedAt: 'now',
      });
      t.update(paymentRef, {
        status:
          opts.paymentStatus ??
          (order.paymentMethod === 'CASH' ? 'CANCELLED' : 'REFUNDED'),
        updatedAt: 'now',
      });
    }
    if (isWallet || opts.forceCredit != null) {
      const credit = opts.credit ?? order.totalAmount;
      if (!opts.skipTx) {
        t.set(db.collection('walletTransactions').doc(`REFUND${id}`), {
          transactionCode: `REFUND${id}`,
          userId: order.userId,
          type: 'REFUND',
          status: 'SUCCESS',
          mode: 'DEMO',
          amount: opts.txAmount ?? order.totalAmount,
          fee: 0,
          paymentMethod: 'WALLET',
          orderId: order.legacyId,
        });
      }
      t.update(userRef, {
        walletBalance: user.walletBalance + credit,
        lastWalletTxId: `REFUND${id}`,
        updatedAt: 'now',
      });
    }
    t.set(
      db.collection('notifications').doc(`${id}-cancel`),
      notification(order.legacyId, order.userId, order.items, 'CANCELLED'),
    );
  });
}

// Giống AdminRepository.completeOrder: check-in hoàn tất + cộng điểm + thu CASH.
async function complete(db, orderId) {
  const id = String(orderId);
  const orderRef = db.collection('orders').doc(id);
  const paymentRef = db.collection('payments').doc(id);
  const noticeRef = db.collection('notifications').doc(`${id}-completed`);
  return db.runTransaction(async t => {
    const order = (await t.get(orderRef)).data();
    const userRef = db.collection('users').doc(order.userId);
    const user = (await t.get(userRef)).data();
    const paySnap = await t.get(paymentRef);
    const pay = paySnap.data();
    const isPendingCash =
      paySnap.exists && pay.paymentMethod === 'CASH' && pay.status === 'PENDING';

    t.update(userRef, {
      rewardPoints: (user.rewardPoints ?? 0) + 1,
      memberTier: 'BRONZE',
      updatedAt: 'now',
    });
    t.update(orderRef, {
      status: 'COMPLETED',
      subStatus: 'CHECKED_IN',
      completionPoints: 1,
      completedAt: 'now',
      updatedAt: 'now',
    });
    if (isPendingCash) {
      t.update(paymentRef, {
        status: 'SUCCESS',
        paymentDate: 'now',
        updatedAt: 'now',
      });
    }
    t.set(
      noticeRef,
      notification(order.legacyId, order.userId, order.items, 'COMPLETED'),
    );
  });
}

async function main() {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error('Phải chạy bằng Firebase Firestore Emulator');
  }
  const env = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync(
        path.join(__dirname, '..', 'firestore.rules'),
        'utf8',
      ),
    },
  });

  try {
    await env.clearFirestore();
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      for (const [uid, role] of [
        ['alice', 'TRAVELER'],
        ['bob', 'TRAVELER'],
        ['admin', 'ADMIN'],
      ]) {
        await db.collection('users').doc(uid).set({
          email: `${uid}@example.com`,
          fullName: uid,
          phone: '0900000000',
          role,
          status: 'ACTIVE',
          rewardPoints: 0,
          walletBalance: START_BALANCE,
        });
      }
      await db.collection('destinations').doc('1').set({
        status: 'PUBLISHED',
      });
      await db.collection('tickets').doc('1').set({
        destinationId: 1,
        ticketName: 'Vé người lớn',
        status: 'AVAILABLE',
        price: 1000,
        stockQuantity: 20,
        ticketType: 'ADULT',
      });
    });

    const alice = env.authenticatedContext('alice', {
      email: 'alice@example.com',
    }).firestore();
    const bob = env.authenticatedContext('bob', {
      email: 'bob@example.com',
    }).firestore();
    const admin = env.authenticatedContext('admin', {
      email: 'admin@example.com',
    }).firestore();

    async function read(collection, id) {
      let data;
      await env.withSecurityRulesDisabled(async ctx => {
        data = (await ctx.firestore().collection(collection).doc(String(id)).get()).data();
      });
      return data;
    }
    async function balance(uid) {
      return (await read('users', uid)).walletBalance;
    }

    const total = orderData(1, 'alice', 'WALLET').totalAmount; // 1080

    // 1. Đặt bằng ví: đơn PENDING + trừ đúng số tiền.
    console.log('CASE:wallet-booking-debit');
    await assertSucceeds(book(alice, orderData(1, 'alice', 'WALLET')));
    assert.equal((await read('orders', 1)).status, 'PENDING');
    assert.equal((await read('payments', 1)).status, 'SUCCESS');
    assert.equal(await balance('alice'), START_BALANCE - total);
    console.log('PASS:wallet-booking-debit');

    // 2. Trừ sai số tiền / thiếu giao dịch ví / giao dịch sai số tiền bị chặn.
    console.log('CASE:wallet-debit-tamper-deny');
    await assertFails(book(alice, orderData(2, 'alice', 'WALLET'), { debit: total - 500 }));
    await assertFails(book(alice, orderData(2, 'alice', 'WALLET'), { skipTx: true }));
    await assertFails(book(alice, orderData(2, 'alice', 'WALLET'), { txAmount: total - 500 }));
    assert.equal(await balance('alice'), START_BALANCE - total);
    console.log('PASS:wallet-debit-tamper-deny');

    // 3. Người khác không được trừ ví của alice.
    console.log('CASE:wallet-debit-other-user-deny');
    await assertFails(book(bob, orderData(3, 'alice', 'WALLET')));
    console.log('PASS:wallet-debit-other-user-deny');

    // 4. Khách không được tự cộng tiền ví hay tự tạo đơn đã duyệt.
    console.log('CASE:wallet-self-credit-deny');
    await assertFails(
      alice.collection('users').doc('alice').update({
        walletBalance: START_BALANCE * 10,
        lastWalletTxId: 'FAKE',
        updatedAt: 'now',
      }),
    );
    await assertFails(
      book(alice, { ...orderData(4, 'alice', 'WALLET'), status: 'PAID' }),
    );
    console.log('PASS:wallet-self-credit-deny');

    // 5. Admin từ chối đơn chờ duyệt -> hoàn đúng số tiền về ví khách.
    console.log('CASE:admin-reject-refund');
    await assertSucceeds(book(alice, orderData(5, 'alice', 'WALLET')));
    assert.equal(await balance('alice'), START_BALANCE - 2 * total);
    await assertSucceeds(cancelWithRefund(admin, 5));
    assert.equal((await read('orders', 5)).status, 'CANCELLED');
    assert.equal((await read('payments', 5)).status, 'REFUNDED');
    assert.equal(await balance('alice'), START_BALANCE - total);
    assert.equal((await read('walletTransactions', 'REFUND5')).type, 'REFUND');
    console.log('PASS:admin-reject-refund');

    // 6. Hoàn tiền chỉ một lần, đúng số tiền, đúng người.
    console.log('CASE:refund-tamper-deny');
    await assertFails(cancelWithRefund(admin, 5));
    await assertSucceeds(book(alice, orderData(6, 'alice', 'WALLET')));
    await assertFails(cancelWithRefund(admin, 6, { credit: total * 10 }));
    await assertFails(cancelWithRefund(admin, 6, { skipTx: true }));
    await assertFails(cancelWithRefund(admin, 6, { txAmount: total * 10 }));
    await assertFails(cancelWithRefund(admin, 6, { leaveOrderOpen: true }));
    await assertFails(cancelWithRefund(bob, 6));
    assert.equal(await balance('alice'), START_BALANCE - 2 * total);
    console.log('PASS:refund-tamper-deny');

    // 7. Khách tự hủy đơn chờ duyệt -> được hoàn ví.
    console.log('CASE:traveler-cancel-refund');
    await assertSucceeds(cancelWithRefund(alice, 6));
    assert.equal(await balance('alice'), START_BALANCE - total);
    console.log('PASS:traveler-cancel-refund');

    // 8. Thanh toán QR/thẻ: không đụng tới ví; hủy thì chỉ đánh dấu REFUNDED.
    console.log('CASE:bank-payment-no-wallet-change');
    await assertSucceeds(book(alice, orderData(7, 'alice', 'BANK_QR')));
    assert.equal(await balance('alice'), START_BALANCE - total);
    await assertFails(cancelWithRefund(admin, 7, { forceCredit: true }));
    await assertSucceeds(cancelWithRefund(admin, 7));
    assert.equal((await read('payments', 7)).status, 'REFUNDED');
    assert.equal(await balance('alice'), START_BALANCE - total);
    console.log('PASS:bank-payment-no-wallet-change');

    // 9. Duyệt đơn: admin chuyển PENDING -> PAID, khách không tự duyệt được.
    console.log('CASE:approve-pending-order');
    await assertSucceeds(book(alice, orderData(8, 'alice', 'BANK_CARD')));
    await assertFails(
      alice.collection('orders').doc('8').update({
        status: 'PAID',
        subStatus: 'NONE',
        updatedAt: 'now',
      }),
    );
    await assertSucceeds(
      admin.collection('orders').doc('8').update({
        status: 'PAID',
        subStatus: 'NONE',
        updatedAt: 'now',
      }),
    );
    assert.equal((await read('orders', 8)).status, 'PAID');
    console.log('PASS:approve-pending-order');

    // 10. Thanh toán tiền mặt (CASH): đơn PENDING, payment PENDING, không đụng ví.
    console.log('CASE:cash-booking-pending-payment');
    await assertSucceeds(book(alice, orderData(20, 'alice', 'CASH')));
    assert.equal((await read('orders', 20)).status, 'PENDING');
    assert.equal((await read('payments', 20)).status, 'PENDING');
    assert.equal(await balance('alice'), START_BALANCE - total);
    console.log('PASS:cash-booking-pending-payment');

    // 11. Chặn gian lận trạng thái/phương thức thanh toán CASH và phi-CASH.
    console.log('CASE:cash-payment-tamper-deny');
    await assertFails(
      book(alice, orderData(21, 'alice', 'CASH'), { paymentStatus: 'SUCCESS' }),
    );
    await assertFails(
      book(alice, orderData(21, 'alice', 'BANK_QR'), { paymentStatus: 'PENDING' }),
    );
    await assertFails(
      book(alice, orderData(21, 'alice', 'WALLET'), { paymentMethod: 'CASH' }),
    );
    console.log('PASS:cash-payment-tamper-deny');

    // 12. Hủy đơn tiền mặt: payment chuyển CANCELLED, không được đánh dấu REFUNDED, không đụng ví.
    console.log('CASE:cash-cancel-no-refund');
    await assertFails(
      cancelWithRefund(admin, 20, { paymentStatus: 'REFUNDED' }),
    );
    await assertSucceeds(cancelWithRefund(admin, 20));
    assert.equal((await read('orders', 20)).status, 'CANCELLED');
    assert.equal((await read('payments', 20)).status, 'CANCELLED');
    assert.equal(await balance('alice'), START_BALANCE - total);
    console.log('PASS:cash-cancel-no-refund');

    // 13. Check-in đơn tiền mặt: chỉ admin được thu tiền khi check-in hoàn tất + cộng điểm.
    console.log('CASE:admin-complete-cash-collect');
    await assertSucceeds(book(alice, orderData(22, 'alice', 'CASH')));
    await assertSucceeds(
      admin.collection('orders').doc('22').update({
        status: 'PAID',
        subStatus: 'NONE',
        updatedAt: 'now',
      }),
    );
    await assertFails(
      alice.collection('payments').doc('22').update({
        status: 'SUCCESS',
        paymentDate: 'now',
        updatedAt: 'now',
      }),
    );
    const pointsBefore = (await read('users', 'alice')).rewardPoints ?? 0;
    await assertSucceeds(complete(admin, 22));
    assert.equal((await read('orders', 22)).status, 'COMPLETED');
    assert.equal((await read('payments', 22)).status, 'SUCCESS');
    assert.equal((await read('users', 'alice')).rewardPoints, pointsBefore + 1);
    console.log('PASS:admin-complete-cash-collect');

    // 14. Check-in đơn phi tiền mặt: vẫn hoàn tất + cộng điểm, payment giữ SUCCESS.
    console.log('CASE:admin-complete-non-cash');
    await assertSucceeds(complete(admin, 8));
    assert.equal((await read('orders', 8)).status, 'COMPLETED');
    assert.equal((await read('payments', 8)).status, 'SUCCESS');
    assert.equal((await read('users', 'alice')).rewardPoints, pointsBefore + 2);
    console.log('PASS:admin-complete-non-cash');

    console.log('WALLET_BOOKING_RULES_PASS');
  } finally {
    await env.cleanup();
  }
}

main().catch(error => {
  console.error(error);
  process.exit(1);
});
