// Rules test cho toàn bộ nghiệp vụ mới:
// 1. Voucher %, maxDiscountAmount, minOrderAmount, INACTIVE & delete
// 2. Đổi 1000 điểm Ký Sự (-100.000đ) và hoàn điểm khi hủy
// 3. Thu hồi Admin phụ, bảo vệ Admin chính (admin@vietduky.com)
// 4. Hoàn tiền theo chính sách (75%, 0%, 100%) về Ví Du Ký Pay
// 5. Đánh giá có aiNote & Admin duyệt cộng điểm (isRewarded)
const fs = require('fs');
const path = require('path');
const assert = require('assert').strict;
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

const tsFromMs = ms => firebase.firestore.Timestamp.fromMillis(ms);
const serverTs = () => firebase.firestore.FieldValue.serverTimestamp();
const projectId = 'demo-viet-du-ky';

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
    const now = Date.now();
    const dayMs = 24 * 60 * 60 * 1000;

    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await db.collection('users').doc('primaryAdmin').set({
        email: 'admin@vietduky.com',
        fullName: 'Primary Admin',
        phone: '0900000001',
        role: 'ADMIN',
        status: 'ACTIVE',
        isPrimaryAdmin: true,
        walletBalance: 0,
        rewardPoints: 0,
      });
      await db.collection('users').doc('subAdmin').set({
        email: 'subadmin@example.com',
        fullName: 'Sub Admin',
        phone: '0900000002',
        role: 'ADMIN',
        status: 'ACTIVE',
        isPrimaryAdmin: false,
        walletBalance: 0,
        rewardPoints: 0,
      });
      await db.collection('users').doc('thinh').set({
        email: 'thinh@example.com',
        fullName: 'Thịnh',
        phone: '0900000003',
        role: 'TRAVELER',
        status: 'ACTIVE',
        walletBalance: 0,
        rewardPoints: 0,
      });
      await db.collection('users').doc('alice').set({
        email: 'alice@example.com',
        fullName: 'Alice',
        phone: '0900000004',
        avatarUrl: null,
        role: 'TRAVELER',
        status: 'ACTIVE',
        userCode: '#VDK-004',
        title: 'Hội viên Lữ Hành',
        memberTier: 'ĐỒNG',
        rewardPoints: 2500,
        walletBalance: 5000000,
        subRole: 'TRAVELER',
        isPrimaryAdmin: false,
        lastWalletTxId: 'DEP001',
        createdAt: tsFromMs(now - 10 * dayMs),
        updatedAt: tsFromMs(now - dayMs),
      });
      await db.collection('destinations').doc('1').set({
        status: 'PUBLISHED',
      });
      await db.collection('tickets').doc('11').set({
        destinationId: 1,
        ticketName: 'Vé người lớn 3tr',
        ticketType: 'ADULT',
        price: 3000000,
        stockQuantity: 20,
        status: 'AVAILABLE',
      });
      await db.collection('tickets').doc('12').set({
        destinationId: 1,
        ticketName: 'Vé người lớn 500k',
        ticketType: 'ADULT',
        price: 500000,
        stockQuantity: 20,
        status: 'AVAILABLE',
      });
      await db.collection('orders').doc('501').set({
        legacyId: 501,
        userId: 'alice',
        destinationId: 1,
        status: 'COMPLETED',
        totalAmount: 3240000,
      });
      // Đơn PAID khởi hành sau > 3 ngày (4 ngày) -> hoàn 75%
      await db.collection('orders').doc('601').set({
        legacyId: 601,
        userId: 'alice',
        destinationId: 1,
        status: 'PAID',
        paymentMode: 'DEMO',
        paymentMethod: 'BANK_QR',
        totalAmount: 1000000,
        pointsUsed: 0,
        visitDate: tsFromMs(now + 4 * dayMs),
        bookingDate: tsFromMs(now + 4 * dayMs),
        inventoryReleased: false,
        items: [{
          ticketId: '12',
          destinationId: 1,
          ticketName: 'Vé người lớn 500k',
          quantity: 2,
          unitPrice: 500000,
          subTotal: 1000000,
        }],
      });
      await db.collection('payments').doc('601').set({
        orderId: 601,
        userId: 'alice',
        mode: 'DEMO',
        paymentMethod: 'BANK_QR',
        status: 'SUCCESS',
        amount: 1000000,
      });
      // Đơn PAID khởi hành trong 10 giờ (< 24h) -> hoàn 0%
      await db.collection('orders').doc('602').set({
        legacyId: 602,
        userId: 'alice',
        destinationId: 1,
        status: 'PAID',
        paymentMode: 'DEMO',
        paymentMethod: 'BANK_QR',
        totalAmount: 1000000,
        pointsUsed: 0,
        visitDate: tsFromMs(now + 10 * 60 * 60 * 1000),
        bookingDate: tsFromMs(now + 10 * 60 * 60 * 1000),
        inventoryReleased: false,
        items: [{
          ticketId: '12',
          destinationId: 1,
          ticketName: 'Vé người lớn 500k',
          quantity: 2,
          unitPrice: 500000,
          subTotal: 1000000,
        }],
      });
      await db.collection('payments').doc('602').set({
        orderId: 602,
        userId: 'alice',
        mode: 'DEMO',
        paymentMethod: 'BANK_QR',
        status: 'SUCCESS',
        amount: 1000000,
      });
      // Đơn PAID cũ có visitDate/bookingDate lưu dạng String (> 3 ngày) -> hoàn 75%
      await db.collection('orders').doc('603').set({
        legacyId: 603,
        userId: 'alice',
        destinationId: 1,
        status: 'PAID',
        paymentMode: 'DEMO',
        paymentMethod: 'BANK_QR',
        totalAmount: 1000000,
        pointsUsed: 0,
        visitDate: new Date(now + 4 * dayMs).toISOString(),
        bookingDate: new Date(now + 4 * dayMs).toISOString(),
        inventoryReleased: false,
        items: [{
          ticketId: '12',
          destinationId: 1,
          ticketName: 'Vé người lớn 500k',
          quantity: 2,
          unitPrice: 500000,
          subTotal: 1000000,
        }],
      });
      await db.collection('payments').doc('603').set({
        orderId: 603,
        userId: 'alice',
        mode: 'DEMO',
        paymentMethod: 'BANK_QR',
        status: 'SUCCESS',
        amount: 1000000,
      });
      // Đơn PAID có totalAmount == 0 (giảm 100%) -> hủy đặt payment.status = CANCELLED
      await db.collection('orders').doc('604').set({
        legacyId: 604,
        userId: 'alice',
        destinationId: 1,
        status: 'PAID',
        paymentMode: 'DEMO',
        paymentMethod: 'BANK_QR',
        totalAmount: 0,
        discountAmount: 1000000,
        pointsUsed: 0,
        visitDate: tsFromMs(now + 4 * dayMs),
        bookingDate: tsFromMs(now + 4 * dayMs),
        inventoryReleased: false,
        items: [{
          ticketId: '12',
          destinationId: 1,
          ticketName: 'Vé người lớn 500k',
          quantity: 2,
          unitPrice: 500000,
          subTotal: 1000000,
        }],
      });
      await db.collection('payments').doc('604').set({
        orderId: 604,
        userId: 'alice',
        mode: 'DEMO',
        paymentMethod: 'BANK_QR',
        status: 'SUCCESS',
        amount: 0,
      });
    });

    const primaryAdmin = env.authenticatedContext('primaryAdmin', {
      email: 'admin@vietduky.com',
    }).firestore();
    const subAdmin = env.authenticatedContext('subAdmin', {
      email: 'subadmin@example.com',
    }).firestore();
    const alice = env.authenticatedContext('alice', {
      email: 'alice@example.com',
    }).firestore();

    async function read(col, id) {
      let data;
      await env.withSecurityRulesDisabled(async ctx => {
        data = (await ctx.firestore().collection(col).doc(String(id)).get()).data();
      });
      return data;
    }

    // 1. Voucher %, maxDiscountAmount, minOrderAmount, INACTIVE, delete
    console.log('CASE:voucher-percent-cap-min-delete');
    await assertFails(
      alice.collection('vouchers').doc('PCT10').set({
        code: 'PCT10',
        discountType: 'PERCENT',
        discountAmount: 10,
        maxDiscountAmount: 150000,
        minOrderAmount: 1000000,
        status: 'ACTIVE',
        description: 'Hack',
        validFrom: tsFromMs(now - dayMs),
        validUntil: tsFromMs(now + 10 * dayMs),
      }),
    );
    await assertSucceeds(
      primaryAdmin.collection('vouchers').doc('PCT10').set({
        code: 'PCT10',
        discountType: 'PERCENT',
        discountAmount: 10,
        maxDiscountAmount: 150000,
        minOrderAmount: 1000000,
        status: 'INACTIVE',
        description: 'Giảm 10% tối đa 150k đơn từ 1tr',
        validFrom: tsFromMs(now - dayMs),
        validUntil: tsFromMs(now + 10 * dayMs),
      }),
    );
    await assertSucceeds(
      primaryAdmin.collection('vouchers').doc('PCT10').update({
        status: 'ACTIVE',
        updatedAt: serverTs(),
      }),
    );
    await assertSucceeds(
      primaryAdmin.collection('vouchers').doc('TEMP').set({
        code: 'TEMP',
        discountType: 'VND',
        discountAmount: 50000,
        maxDiscountAmount: 0,
        minOrderAmount: 0,
        status: 'ACTIVE',
        description: 'Xóa thử',
        validFrom: tsFromMs(now - dayMs),
        validUntil: tsFromMs(now + dayMs),
      }),
    );
    await assertFails(alice.collection('vouchers').doc('TEMP').delete());
    await assertSucceeds(primaryAdmin.collection('vouchers').doc('TEMP').delete());

    // Đặt đơn dưới minOrderAmount (540k < 1tr) với PCT10 -> bị chặn
    async function bookOrder(orderId, { ticketId = '11', price = 3000000, voucherCode = null, discount = 0, pointsUsed = 0, deductPoints = false }) {
      return alice.runTransaction(async tx => {
        const orderRef = alice.collection('orders').doc(String(orderId));
        const ticketRef = alice.collection('tickets').doc(ticketId);
        const paymentRef = alice.collection('payments').doc(String(orderId));
        const userRef = alice.collection('users').doc('alice');
        const detailRef = orderRef.collection('orderDetails').doc(ticketId);
        const ticketSnap = await tx.get(ticketRef);
        const userSnap = await tx.get(userRef);
        const tax = Math.round(price * 0.08);
        const total = price + tax - discount;
        tx.set(orderRef, {
          legacyId: orderId,
          userId: 'alice',
          destinationId: 1,
          status: 'PENDING',
          paymentMode: 'DEMO',
          paymentMethod: 'BANK_QR',
          adultCount: 1,
          childCount: 0,
          cabinClass: 'Deluxe Ocean View',
          items: [{
            ticketId,
            destinationId: 1,
            ticketName: 'Vé người lớn',
            quantity: 1,
            unitPrice: price,
            subTotal: price,
          }],
          taxAmount: tax,
          discountAmount: discount,
          pointsUsed,
          voucherCode,
          totalAmount: total,
          inventoryReleased: false,
        });
        tx.update(ticketRef, {
          stockQuantity: ticketSnap.data().stockQuantity - 1,
          lastMutationOrderId: String(orderId),
          updatedAt: 'now',
        });
        tx.set(detailRef, {
          orderId,
          destinationId: 1,
          ticketId,
          quantity: 1,
          unitPrice: price,
          subTotal: price,
        });
        tx.set(paymentRef, {
          orderId,
          userId: 'alice',
          paymentMethod: 'BANK_QR',
          mode: 'DEMO',
          status: 'SUCCESS',
          amount: total,
        });
        if (deductPoints) {
          tx.update(userRef, {
            rewardPoints: userSnap.data().rewardPoints - 1000,
            updatedAt: serverTs(),
          });
        }
      });
    }

    await assertFails(
      bookOrder(701, {
        ticketId: '12',
        price: 500000,
        voucherCode: 'PCT10',
        discount: 54000,
      }),
    );
    // Đủ 3.240.000 >= 1tr + kết hợp 1000 điểm (-100k), PCT10 trần 150k => tổng giảm 250k
    await assertFails(
      bookOrder(702, {
        ticketId: '11',
        price: 3000000,
        voucherCode: 'PCT10',
        discount: 250000,
        pointsUsed: 1000,
        deductPoints: false, // Không trừ điểm phải bị chặn
      }),
    );
    await assertSucceeds(
      bookOrder(703, {
        ticketId: '11',
        price: 3000000,
        voucherCode: 'PCT10',
        discount: 250000,
        pointsUsed: 1000,
        deductPoints: true,
      }),
    );
    assert.equal((await read('users', 'alice')).rewardPoints, 1500);
    console.log('PASS:voucher-and-points');

    // 2. Phân quyền thu hồi Admin phụ & bảo vệ Admin chính
    console.log('CASE:admin-revoke-and-primary-protection');
    await assertSucceeds(
      primaryAdmin.collection('users').doc('thinh').update({
        role: 'ADMIN',
        status: 'ACTIVE',
        updatedAt: serverTs(),
      }),
    );
    // Admin phụ không thể thu hồi / khóa Admin chính hoặc tự hạ quyền mình
    await assertFails(
      subAdmin.collection('users').doc('primaryAdmin').update({
        role: 'TRAVELER',
        status: 'ACTIVE',
        updatedAt: serverTs(),
      }),
    );
    await assertFails(
      subAdmin.collection('users').doc('subAdmin').update({
        role: 'TRAVELER',
        status: 'ACTIVE',
        updatedAt: serverTs(),
      }),
    );
    // Admin chính thu hồi quyền của Thịnh thành công
    await assertSucceeds(
      primaryAdmin.collection('users').doc('thinh').update({
        role: 'TRAVELER',
        status: 'ACTIVE',
        updatedAt: serverTs(),
      }),
    );
    assert.equal((await read('users', 'thinh')).role, 'TRAVELER');
    console.log('PASS:admin-revoke-and-primary-protection');

    // 3. Chính sách hủy đơn hoàn tiền về Ví Du Ký Pay
    console.log('CASE:cancellation-policy-refund');
    // Hủy đơn 601 (> 3 ngày) -> hoàn 75% (750.000đ) vào Ví
    await assertSucceeds(
      alice.runTransaction(async tx => {
        const orderRef = alice.collection('orders').doc('601');
        const payRef = alice.collection('payments').doc('601');
        const userRef = alice.collection('users').doc('alice');
        const ticketRef = alice.collection('tickets').doc('12');
        const order = (await tx.get(orderRef)).data();
        const user = (await tx.get(userRef)).data();
        const ticket = (await tx.get(ticketRef)).data();
        tx.update(ticketRef, {
          stockQuantity: ticket.stockQuantity + 2,
          lastMutationOrderId: '601',
          updatedAt: serverTs(),
        });
        tx.set(orderRef, {
          ...order,
          status: 'CANCELLED',
          refundPercent: 75,
          refundAmount: 750000,
          inventoryReleased: true,
          cancelledAt: serverTs(),
          cancellationReason: 'Khách hủy',
          updatedAt: serverTs(),
        });
        tx.update(payRef, { status: 'REFUNDED', updatedAt: serverTs() });
        tx.set(alice.collection('walletTransactions').doc('REFUND601'), {
          transactionCode: 'REFUND601',
          userId: 'alice',
          type: 'REFUND',
          status: 'SUCCESS',
          mode: 'DEMO',
          paymentMethod: 'WALLET',
          amount: 750000,
          fee: 0,
          orderId: 601,
        });
        tx.update(userRef, {
          walletBalance: user.walletBalance + 750000,
          lastWalletTxId: 'REFUND601',
          updatedAt: serverTs(),
        });
      }),
    );
    assert.equal((await read('users', 'alice')).walletBalance, 5750000);

    // Hủy đơn 602 (trong 24h) nhưng đòi hoàn tiền -> bị chặn
    await assertFails(
      alice.runTransaction(async tx => {
        const orderRef = alice.collection('orders').doc('602');
        const payRef = alice.collection('payments').doc('602');
        const userRef = alice.collection('users').doc('alice');
        const ticketRef = alice.collection('tickets').doc('12');
        const order = (await tx.get(orderRef)).data();
        const user = (await tx.get(userRef)).data();
        const ticket = (await tx.get(ticketRef)).data();
        tx.update(ticketRef, {
          stockQuantity: ticket.stockQuantity + 2,
          lastMutationOrderId: '602',
          updatedAt: serverTs(),
        });
        tx.set(orderRef, {
          ...order,
          status: 'CANCELLED',
          refundPercent: 50,
          refundAmount: 500000,
          inventoryReleased: true,
          cancelledAt: serverTs(),
          cancellationReason: 'Hack hoàn tiền',
          updatedAt: serverTs(),
        });
        tx.update(payRef, { status: 'REFUNDED', updatedAt: serverTs() });
        tx.set(alice.collection('walletTransactions').doc('REFUND602'), {
          transactionCode: 'REFUND602',
          userId: 'alice',
          type: 'REFUND',
          status: 'SUCCESS',
          mode: 'DEMO',
          paymentMethod: 'WALLET',
          amount: 500000,
          fee: 0,
          orderId: 602,
        });
        tx.update(userRef, {
          walletBalance: user.walletBalance + 500000,
          lastWalletTxId: 'REFUND602',
          updatedAt: serverTs(),
        });
      }),
    );
    // Hủy đơn 602 đúng chính sách 0% (không hoàn tiền) -> thành công
    await assertSucceeds(
      alice.runTransaction(async tx => {
        const orderRef = alice.collection('orders').doc('602');
        const payRef = alice.collection('payments').doc('602');
        const ticketRef = alice.collection('tickets').doc('12');
        const order = (await tx.get(orderRef)).data();
        const ticket = (await tx.get(ticketRef)).data();
        tx.update(ticketRef, {
          stockQuantity: ticket.stockQuantity + 2,
          lastMutationOrderId: '602',
          updatedAt: serverTs(),
        });
        tx.set(orderRef, {
          ...order,
          status: 'CANCELLED',
          refundPercent: 0,
          refundAmount: 0,
          inventoryReleased: true,
          cancelledAt: serverTs(),
          cancellationReason: 'Hủy trong 24h',
          updatedAt: serverTs(),
        });
        tx.update(payRef, { status: 'CANCELLED', updatedAt: serverTs() });
      }),
    );
    // Hủy đơn 603 (visitDate kiểu String): hoàn sai mốc 60% -> bị chặn, hoàn đúng 75% -> thành công
    await assertFails(
      alice.runTransaction(async tx => {
        const orderRef = alice.collection('orders').doc('603');
        const payRef = alice.collection('payments').doc('603');
        const userRef = alice.collection('users').doc('alice');
        const ticketRef = alice.collection('tickets').doc('12');
        const order = (await tx.get(orderRef)).data();
        const user = (await tx.get(userRef)).data();
        const ticket = (await tx.get(ticketRef)).data();
        tx.update(ticketRef, {
          stockQuantity: ticket.stockQuantity + 2,
          lastMutationOrderId: '603',
          updatedAt: serverTs(),
        });
        tx.set(orderRef, {
          ...order,
          status: 'CANCELLED',
          refundPercent: 60,
          refundAmount: 600000,
          inventoryReleased: true,
          cancelledAt: serverTs(),
          cancellationReason: 'Sai mốc hoàn',
          updatedAt: serverTs(),
        });
        tx.update(payRef, { status: 'REFUNDED', updatedAt: serverTs() });
        tx.set(alice.collection('walletTransactions').doc('REFUND603'), {
          transactionCode: 'REFUND603',
          userId: 'alice',
          type: 'REFUND',
          status: 'SUCCESS',
          mode: 'DEMO',
          paymentMethod: 'WALLET',
          amount: 600000,
          fee: 0,
          orderId: 603,
        });
        tx.update(userRef, {
          walletBalance: user.walletBalance + 600000,
          lastWalletTxId: 'REFUND603',
          updatedAt: serverTs(),
        });
      }),
    );
    await assertSucceeds(
      alice.runTransaction(async tx => {
        const orderRef = alice.collection('orders').doc('603');
        const payRef = alice.collection('payments').doc('603');
        const userRef = alice.collection('users').doc('alice');
        const ticketRef = alice.collection('tickets').doc('12');
        const order = (await tx.get(orderRef)).data();
        const user = (await tx.get(userRef)).data();
        const ticket = (await tx.get(ticketRef)).data();
        tx.update(ticketRef, {
          stockQuantity: ticket.stockQuantity + 2,
          lastMutationOrderId: '603',
          updatedAt: serverTs(),
        });
        tx.set(orderRef, {
          ...order,
          status: 'CANCELLED',
          refundPercent: 75,
          refundAmount: 750000,
          inventoryReleased: true,
          cancelledAt: serverTs(),
          cancellationReason: 'Khách hủy đơn cũ',
          updatedAt: serverTs(),
        });
        tx.update(payRef, { status: 'REFUNDED', updatedAt: serverTs() });
        tx.set(alice.collection('walletTransactions').doc('REFUND603'), {
          transactionCode: 'REFUND603',
          userId: 'alice',
          type: 'REFUND',
          status: 'SUCCESS',
          mode: 'DEMO',
          paymentMethod: 'WALLET',
          amount: 750000,
          fee: 0,
          orderId: 603,
        });
        tx.update(userRef, {
          walletBalance: user.walletBalance + 750000,
          lastWalletTxId: 'REFUND603',
          updatedAt: serverTs(),
        });
      }),
    );
    // Hủy đơn 604 (totalAmount == 0) -> thành công với payment CANCELLED
    await assertSucceeds(
      alice.runTransaction(async tx => {
        const orderRef = alice.collection('orders').doc('604');
        const payRef = alice.collection('payments').doc('604');
        const ticketRef = alice.collection('tickets').doc('12');
        const order = (await tx.get(orderRef)).data();
        const ticket = (await tx.get(ticketRef)).data();
        tx.update(ticketRef, {
          stockQuantity: ticket.stockQuantity + 2,
          lastMutationOrderId: '604',
          updatedAt: serverTs(),
        });
        tx.set(orderRef, {
          ...order,
          status: 'CANCELLED',
          refundPercent: 75,
          refundAmount: 0,
          inventoryReleased: true,
          cancelledAt: serverTs(),
          cancellationReason: 'Hủy đơn 0đ',
          updatedAt: serverTs(),
        });
        tx.update(payRef, { status: 'CANCELLED', updatedAt: serverTs() });
      }),
    );
    console.log('PASS:cancellation-policy-refund');

    // 4. Đánh giá có aiNote & duyệt cộng điểm (isRewarded)
    console.log('CASE:review-ainote-reward');
    await assertSucceeds(
      alice.collection('reviews').doc('order_501').set({
        legacyId: 501,
        orderId: 501,
        userId: 'alice',
        destinationId: 1,
        rating: 5,
        comment: 'Chuyến đi quá tuyệt vời và chuyên nghiệp.',
        sceneryRating: 5,
        serviceRating: 5,
        foodRating: 5,
        safetyRating: 5,
        tripType: 'Gia đình',
        imageUrl: '',
        status: 'PENDING',
        moderationNote: null,
        helpfulCount: 0,
        replyCount: 0,
        replyContent: null,
        isRewarded: false,
        aiNote: 'AI gợi ý: Hợp lệ (độ tin cậy 98%).',
        revision: 0,
        moderationVersion: 0,
        createdAt: serverTs(),
        updatedAt: serverTs(),
      }),
    );
    const batch = primaryAdmin.batch();
    batch.update(primaryAdmin.collection('reviews').doc('order_501'), {
      status: 'VISIBLE',
      moderationNote: null,
      moderationVersion: 1,
      isRewarded: true,
      updatedAt: serverTs(),
    });
    batch.set(
      primaryAdmin.collection('notifications').doc('review_order_501_1'),
      {
        userId: 'alice',
        relatedDestinationId: 1,
        relatedOrderId: 501,
        relatedReviewId: 'order_501',
        moderationVersion: 1,
        moderatedBy: 'primaryAdmin',
        reviewStatus: 'VISIBLE',
        type: 'system',
        labelTag: 'Kiểm duyệt',
        title: 'Đánh giá đã được duyệt',
        content:
          'Đánh giá của bạn đã được công khai. Bạn nhận +100 điểm Ký Sự!',
        rewardPoints: 100,
        isRead: false,
        createdAt: serverTs(),
      },
    );
    await assertSucceeds(batch.commit());
    console.log('PASS:review-ainote-reward');

    console.log('NEW_FLOWS_RULES_PASS');
  } finally {
    await env.cleanup();
  }
}

main().catch(err => {
  console.error(err);
  process.exit(1);
});
