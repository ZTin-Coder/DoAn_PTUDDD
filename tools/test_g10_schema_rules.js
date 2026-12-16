const fs = require('fs');
const path = require('path');
const assert = require('assert').strict;
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

const projectId = 'demo-viet-du-ky';

async function bookVoucher(
  db,
  orderId,
  code,
  discount,
  stock,
  pointsUsed = 0,
  detailSubTotal = 3000000,
) {
  return db.runTransaction(async transaction => {
    const orderRef =
      db.collection('orders').doc(String(orderId));
    const ticketRef =
      db.collection('tickets').doc('11');
    const paymentRef =
      db.collection('payments').doc(String(orderId));
    const detailRef =
      orderRef.collection('orderDetails').doc('11');
    const ticketSnapshot = await transaction.get(ticketRef);
    transaction.set(orderRef, {
      legacyId: orderId,
      userId: 'alice',
      totalAmount: 3240000 - discount,
      bookingDate: '2026-12-20',
      visitDate: '2026-12-20',
      status: 'PENDING',
      paymentMode: 'DEMO',
      adultCount: 1,
      childCount: 0,
      items: [
        {
          ticketId: '11',
          destinationId: 1,
          ticketName: 'Vé người lớn',
          quantity: 1,
          unitPrice: 3000000,
          subTotal: 3000000,
        },
      ],
      taxAmount: 240000,
      discountAmount: discount,
      pointsUsed,
      voucherCode: code,
      cabinClass: 'Deluxe Ocean View',
      destinationId: 1,
      inventoryReleased: false,
    });
    const nextStock = stock === null
      ? ticketSnapshot.data().stockQuantity - 1
      : stock;
    transaction.update(ticketRef, {
      stockQuantity: nextStock,
      lastMutationOrderId: String(orderId),
      updatedAt: 'now',
    });
    transaction.set(paymentRef, {
      orderId,
      userId: 'alice',
      paymentMethod: 'DEMO',
      amount: 3240000 - discount,
      mode: 'DEMO',
      status: 'SUCCESS',
    });
    transaction.set(detailRef, {
      orderId,
      destinationId: 1,
      ticketId: '11',
      quantity: 1,
      unitPrice: 3000000,
      subTotal: detailSubTotal,
      ticketName: 'Vé người lớn',
    });
  });
}

async function bookTwoType(
  db,
  orderId,
  {
    voucherCode = null,
    discount = 0,
    adultQty = 1,
    childQty = 1,
    adultCountOverride = null,
    childCountOverride = null,
    adultPrice = 3000000,
    childPrice = 1500000,
    destinationId = 1,
    adultTicketId = '11',
    childTicketId = '12',
  } = {},
) {
  return db.runTransaction(async transaction => {
    const orderRef =
      db.collection('orders').doc(String(orderId));
    const adultTicketRef =
      db.collection('tickets').doc(adultTicketId);
    const childTicketRef =
      db.collection('tickets').doc(childTicketId);
    const paymentRef =
      db.collection('payments').doc(String(orderId));
    const notificationRef =
      db.collection('notifications').doc(String(orderId));
    const adultDetailRef =
      orderRef.collection('orderDetails').doc(adultTicketId);
    const childDetailRef =
      orderRef.collection('orderDetails').doc(childTicketId);
    const [adultSnapshot, childSnapshot] =
      await Promise.all([
        transaction.get(adultTicketRef),
        transaction.get(childTicketRef),
      ]);

    const subTotal =
      adultPrice * adultQty + childPrice * childQty;
    const taxAmount = Math.round(subTotal * 0.08);
    const totalAmount = subTotal + taxAmount - discount;
    const items = [
      {
        ticketId: adultTicketId,
        destinationId,
        ticketName: 'Vé người lớn',
        quantity: adultQty,
        unitPrice: adultPrice,
        subTotal: adultPrice * adultQty,
      },
      {
        ticketId: childTicketId,
        destinationId,
        ticketName: 'Vé trẻ em',
        quantity: childQty,
        unitPrice: childPrice,
        subTotal: childPrice * childQty,
      },
    ];

    transaction.set(orderRef, {
      legacyId: orderId,
      userId: 'alice',
      totalAmount,
      bookingDate: '2026-12-20',
      visitDate: '2026-12-20',
      status: 'PENDING',
      paymentMode: 'DEMO',
      items,
      adultCount:
        adultCountOverride === null
          ? adultQty
          : adultCountOverride,
      childCount:
        childCountOverride === null
          ? childQty
          : childCountOverride,
      taxAmount,
      discountAmount: discount,
      pointsUsed: 0,
      voucherCode,
      cabinClass: 'Deluxe Ocean View',
      destinationId,
      inventoryReleased: false,
    });
    transaction.update(adultTicketRef, {
      stockQuantity:
        adultSnapshot.data().stockQuantity - adultQty,
      lastMutationOrderId: String(orderId),
      updatedAt: 'now',
    });
    transaction.update(childTicketRef, {
      stockQuantity:
        childSnapshot.data().stockQuantity - childQty,
      lastMutationOrderId: String(orderId),
      updatedAt: 'now',
    });
    transaction.set(adultDetailRef, {
      orderId,
      destinationId,
      ticketId: adultTicketId,
      quantity: adultQty,
      unitPrice: adultPrice,
      subTotal: adultPrice * adultQty,
      ticketName: 'Vé người lớn',
    });
    transaction.set(childDetailRef, {
      orderId,
      destinationId,
      ticketId: childTicketId,
      quantity: childQty,
      unitPrice: childPrice,
      subTotal: childPrice * childQty,
      ticketName: 'Vé trẻ em',
    });
    transaction.set(paymentRef, {
      orderId,
      userId: 'alice',
      paymentMethod: 'DEMO',
      amount: totalAmount,
      mode: 'DEMO',
      status: 'SUCCESS',
    });
    transaction.set(notificationRef, {
      userId: 'alice',
      relatedOrderId: orderId,
      relatedOrderStatus: 'PAID',
      relatedOrderItems: items.map(item => ({
        ticketId: item.ticketId,
        quantity: item.quantity,
      })),
    });
  });
}

async function cancelTwoType(db, orderId) {
  return db.runTransaction(async transaction => {
    const orderRef =
      db.collection('orders').doc(String(orderId));
    const paymentRef =
      db.collection('payments').doc(String(orderId));
    const notificationRef =
      db.collection('notifications').doc(`${orderId}-cancel`);
    const orderSnapshot = await transaction.get(orderRef);
    const paymentSnapshot = await transaction.get(paymentRef);
    const data = orderSnapshot.data();
    const ticketRefs = data.items.map(item =>
      db.collection('tickets').doc(item.ticketId),
    );
    const ticketSnapshots = await Promise.all(
      ticketRefs.map(ref => transaction.get(ref)),
    );

    transaction.set(orderRef, {
      ...data,
      status: 'CANCELLED',
      inventoryReleased: true,
      cancelledAt: 'now',
      cancellationReason: 'Hủy hai loại vé',
      updatedAt: 'now',
    });
    for (let i = 0; i < data.items.length; i += 1) {
      transaction.update(ticketRefs[i], {
        stockQuantity:
          ticketSnapshots[i].data().stockQuantity +
          data.items[i].quantity,
        lastMutationOrderId: String(orderId),
        updatedAt: 'now',
      });
    }

    transaction.update(paymentRef, {
      status: 'REFUNDED',
      updatedAt: 'now',
    });
    transaction.set(notificationRef, {
      userId: data.userId,
      relatedOrderId: orderId,
      relatedOrderStatus: 'CANCELLED',
      relatedOrderItems: data.items.map(item => ({
        ticketId: item.ticketId,
        quantity: item.quantity,
      })),
    });
  });
}

async function readDoc(testEnv, collection, id) {
  let data;
  await testEnv.withSecurityRulesDisabled(async context => {
    const snapshot = await context.firestore()
      .collection(collection)
      .doc(String(id))
      .get();
    data = snapshot.data();
  });
  return data;
}

async function main() {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error('Phải chạy bằng Firebase Firestore Emulator');
  }

  const testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync(
        path.join(__dirname, '..', 'firestore.rules'),
        'utf8',
      ),
    },
  });

  try {
    await testEnv.withSecurityRulesDisabled(async context => {
      const db = context.firestore();
      await db.collection('users').doc('alice').set({
        email: 'alice@example.com',
        fullName: 'Alice',
        phone: '0900000001',
        role: 'TRAVELER',
        status: 'ACTIVE',
      });
      await db.collection('users').doc('bob').set({
        email: 'bob@example.com',
        fullName: 'Bob',
        phone: '0900000002',
        role: 'TRAVELER',
        status: 'ACTIVE',
      });
      await db.collection('users').doc('admin').set({
        email: 'admin@example.com',
        fullName: 'Admin',
        phone: '0900000003',
        role: 'ADMIN',
        status: 'ACTIVE',
      });
      await db.collection('destinations').doc('1').set({
        status: 'PUBLISHED',
      });
      await db.collection('orders').doc('900').set({
        userId: 'alice',
        status: 'PENDING',
        paymentMode: 'DEMO',
        adultCount: 1,
        childCount: 0,
        inventoryReleased: false,
        destinationId: 1,
        cabinClass: 'Deluxe Ocean View',
        items: [
          {
            ticketId: '11',
            destinationId: 1,
            ticketName: 'Vé người lớn',
            quantity: 2,
            unitPrice: 3000000,
            subTotal: 6000000,
          },
        ],
      });
      await db.collection('tickets').doc('11').set({
        destinationId: 1,
        ticketName: 'Vé người lớn',
        status: 'AVAILABLE',
        price: 3000000,
        stockQuantity: 5,
        ticketType: 'ADULT',
      });
      await db.collection('tickets').doc('12').set({
        destinationId: 1,
        ticketName: 'Vé trẻ em',
        status: 'AVAILABLE',
        price: 1500000,
        stockQuantity: 5,
        ticketType: 'CHILD',
      });
      await db.collection('destinations').doc('2').set({
        status: 'HIDDEN',
      });
      await db.collection('tickets').doc('13').set({
        destinationId: 2,
        ticketName: 'Vé người lớn',
        status: 'AVAILABLE',
        price: 1000,
        stockQuantity: 5,
        ticketType: 'ADULT',
      });
      await db.collection('tickets').doc('14').set({
        destinationId: 2,
        ticketName: 'Vé trẻ em',
        status: 'AVAILABLE',
        price: 500,
        stockQuantity: 5,
        ticketType: 'CHILD',
      });
      await db.collection('destinationImages').doc('1_0').set({
        destinationId: 1,
        imageUrl: 'https://example.test/image-0.jpg',
        caption: 'Ảnh mẫu',
        sortOrder: 0,
      });
      await db.collection('vouchers').doc('VIETDUKY20').set({
        code: 'VIETDUKY20',
        discountAmount: 200000,
        status: 'ACTIVE',
        description: 'Giảm 200.000đ',
        validFrom: new Date('2026-01-01T00:00:00Z'),
        validUntil: new Date('2027-12-31T00:00:00Z'),
        usageLimit: 100,
        usedCount: 0,
      });
      await db.collection('vouchers').doc('TRAVEL50').set({
        code: 'TRAVEL50',
        discountAmount: 50000,
        status: 'ACTIVE',
        description: 'Voucher mới',
        validFrom: new Date('2026-01-01T00:00:00Z'),
        validUntil: new Date('2027-12-31T00:00:00Z'),
        usageLimit: 1,
        usedCount: 0,
      });
      await db.collection('vouchers').doc('EXPIRED50').set({
        code: 'EXPIRED50',
        discountAmount: 50000,
        status: 'ACTIVE',
        validFrom: new Date('2025-01-01T00:00:00Z'),
        validUntil: new Date('2026-01-01T00:00:00Z'),
        usageLimit: 10,
        usedCount: 0,
      });
      await db.collection('vouchers').doc('EXHAUSTED50').set({
        code: 'EXHAUSTED50',
        discountAmount: 50000,
        status: 'ACTIVE',
        validFrom: new Date('2026-01-01T00:00:00Z'),
        validUntil: new Date('2027-12-31T00:00:00Z'),
        usageLimit: 1,
        usedCount: 1,
      });
      await db.collection('vouchers').doc('ONCE50').set({
        code: 'ONCE50',
        discountAmount: 50000,
        status: 'ACTIVE',
        validFrom: new Date('2026-01-01T00:00:00Z'),
        validUntil: new Date('2027-12-31T00:00:00Z'),
        usageLimit: 1,
        usedCount: 0,
      });
      await db.collection('vouchers').doc('EDIT50').set({
        code: 'EDIT50',
        discountAmount: 50000,
        status: 'ACTIVE',
        description: 'Voucher chỉnh sửa',
        validFrom: new Date('2026-01-01T00:00:00Z'),
        validUntil: new Date('2027-12-31T00:00:00Z'),
        usageLimit: 10,
        usedCount: 0,
      });
      await db.collection('vouchers').doc('COMBO50').set({
        code: 'COMBO50',
        discountAmount: 50000,
        status: 'ACTIVE',
        validFrom: new Date('2026-01-01T00:00:00Z'),
        validUntil: new Date('2027-12-31T00:00:00Z'),
        usageLimit: 10,
        usedCount: 0,
      });
      await db.collection('orders').doc('940').set({
        userId: 'alice',
        status: 'PENDING',
        paymentMode: 'DEMO',
        adultCount: 1,
        childCount: 0,
        items: [
          {
            ticketId: '11',
            destinationId: 1,
            quantity: 1,
            unitPrice: 3000000,
            subTotal: 3000000,
          },
        ],
        taxAmount: 240000,
        discountAmount: 50000,
        pointsUsed: 0,
        voucherCode: 'TRAVEL50',
        destinationId: 1,
        totalAmount: 3190000,
      });
      await db.collection('orders').doc('940')
        .collection('orderDetails').doc('11').set({
          orderId: 940,
          destinationId: 1,
          ticketId: '11',
          quantity: 1,
          unitPrice: 3000000,
          subTotal: 3000000,
          ticketName: 'Vé người lớn',
        });
      await db.collection('vouchers').doc('NEGATIVE50').set({
        code: 'NEGATIVE50',
        discountAmount: 4000000,
        status: 'ACTIVE',
        validFrom: new Date('2026-01-01T00:00:00Z'),
        validUntil: new Date('2027-12-31T00:00:00Z'),
      });
    });

    const alice = testEnv.authenticatedContext('alice', {
      email: 'alice@example.com',
    }).firestore();
    const bob = testEnv.authenticatedContext('bob', {
      email: 'bob@example.com',
    }).firestore();
    const admin = testEnv.authenticatedContext('admin', {
      email: 'admin@example.com',
    }).firestore();
    console.log('CASE:voucher-payment-direct');
    await assertSucceeds(
      alice.collection('payments').doc('940').set({
        orderId: 940,
        userId: 'alice',
        paymentMethod: 'DEMO',
        amount: 3190000,
        mode: 'DEMO',
        status: 'SUCCESS',
      }),
    );

    console.log('CASE:order-detail-match');
    await assertSucceeds(
      alice.runTransaction(async transaction => {
        const orderRef =
          alice.collection('orders').doc('910');
        transaction.set(orderRef, {
          legacyId: 910,
          userId: 'alice',
          totalAmount: 6480000,
          bookingDate: '2026-12-20',
          visitDate: '2026-12-20',
          status: 'PENDING',
          paymentMode: 'DEMO',
          adultCount: 2,
          childCount: 0,
          items: [
            {
              ticketId: '11',
              destinationId: 1,
              ticketName: 'Vé người lớn',
              quantity: 2,
              unitPrice: 3000000,
              subTotal: 6000000,
            },
          ],
          taxAmount: 480000,
          discountAmount: 0,
          pointsUsed: 0,
          voucherCode: null,
          cabinClass: 'Deluxe Ocean View',
          destinationId: 1,
          inventoryReleased: false,
        });
        transaction.set(
          orderRef.collection('orderDetails').doc('11'),
          {
            orderId: 910,
            destinationId: 1,
            ticketId: '11',
            quantity: 2,
            unitPrice: 3000000,
            subTotal: 6000000,
            ticketName: 'Vé người lớn',
          },
        );
        transaction.update(
          alice.collection('tickets').doc('11'),
          {
            stockQuantity: 3,
            lastMutationOrderId: '910',
            updatedAt: 'now',
          },
        );
        transaction.set(
          alice.collection('payments').doc('910'),
          {
            orderId: 910,
            userId: 'alice',
            paymentMethod: 'DEMO',
            amount: 6480000,
            voucherCode: null,
            discountAmount: 0,
            mode: 'DEMO',
            status: 'SUCCESS',
          },
        );
      }),
    );

    console.log('CASE:order-detail-mismatch');
    await assertFails(
      alice
        .collection('orders')
        .doc('910')
        .collection('orderDetails')
        .doc('12')
        .set({
          orderId: 910,
          destinationId: 1,
          ticketId: '12',
          quantity: 2,
          unitPrice: 1000,
          subTotal: 2000,
          ticketName: 'Vé trẻ em',
        }),
    );

    console.log('CASE:order-detail-wrong-owner');
    await assertFails(
      bob
        .collection('orders')
        .doc('910')
        .collection('orderDetails')
        .doc('11')
        .set({
          orderId: 910,
          destinationId: 1,
          ticketId: '11',
          quantity: 2,
          unitPrice: 1000,
          subTotal: 2000,
          ticketName: 'Vé người lớn',
        }),
    );

    console.log('CASE:order-detail-owner-read');
    await assertSucceeds(
      alice
        .collection('orders')
        .doc('910')
        .collection('orderDetails')
        .doc('11')
        .get(),
    );

    console.log('CASE:order-detail-wrong-owner-read');
    await assertFails(
      bob
        .collection('orders')
        .doc('910')
        .collection('orderDetails')
        .doc('11')
        .get(),
    );

    console.log('CASE:order-detail-admin-read');
    await assertSucceeds(
      admin
        .collection('orders')
        .doc('900')
        .collection('orderDetails')
        .doc('11')
        .get(),
    );

    console.log('CASE:order-detail-update-deny');
    await assertFails(
      alice
        .collection('orders')
        .doc('900')
        .collection('orderDetails')
        .doc('11')
        .update({ quantity: 3 }),
    );

    console.log('CASE:destination-image-read');
    await assertSucceeds(
      alice.collection('destinationImages').doc('1_0').get(),
    );

    console.log('CASE:destination-image-query');
    await assertSucceeds(
      alice
        .collection('destinationImages')
        .where('destinationId', '==', 1)
        .get(),
    );

    console.log('CASE:destination-image-create-deny');
    await assertFails(
      alice.collection('destinationImages').doc('1_1').set({
        destinationId: 1,
        imageUrl: 'https://example.test/image-1.jpg',
        sortOrder: 1,
      }),
    );

    console.log('CASE:destination-image-admin-create');
    await assertSucceeds(
      admin.collection('destinationImages').doc('1_1').set({
        destinationId: 1,
        imageUrl: 'https://example.test/image-1.jpg',
        sortOrder: 1,
      }),
    );

    console.log('CASE:destination-image-traveler-deny');
    await assertFails(
      alice.collection('destinationImages').doc('1_2').set({
        destinationId: 1,
        imageUrl: 'https://example.test/image-2.jpg',
        sortOrder: 2,
      }),
    );

    console.log('CASE:voucher-read');
    await assertSucceeds(
      alice.collection('vouchers').doc('VIETDUKY20').get(),
    );

    console.log('CASE:voucher-create-deny');
    await assertFails(
      alice.collection('vouchers').doc('TRAVEL50').set({
        code: 'TRAVEL50',
        discountAmount: 50000,
        status: 'ACTIVE',
        validFrom: new Date('2026-01-01T00:00:00Z'),
        validUntil: new Date('2027-12-31T00:00:00Z'),
      }),
    );

    console.log('CASE:voucher-booking');
    await assertSucceeds(
      bookVoucher(alice, 901, 'TRAVEL50', 50000, null),
    );

    console.log('CASE:voucher-reusable');
    await assertSucceeds(
      bookVoucher(alice, 902, 'TRAVEL50', 50000, null),
    );

    console.log('CASE:voucher-expired-deny');
    await assertFails(
      bookVoucher(alice, 903, 'EXPIRED50', 50000, 3),
    );

    console.log('CASE:voucher-discount-mismatch-deny');
    await assertFails(
      bookVoucher(alice, 905, 'TRAVEL50', 60000, 3),
    );

    console.log('CASE:voucher-negative-total-deny');
    await assertFails(
      bookVoucher(alice, 908, 'NEGATIVE50', 4000000, 3),
    );

    console.log('CASE:null-voucher-nonzero-discount-deny');
    await assertFails(
      bookVoucher(alice, 930, null, 1, null),
    );

    console.log('CASE:empty-voucher-nonzero-discount-deny');
    await assertFails(
      bookVoucher(alice, 931, '', 1, null),
    );

    console.log('CASE:points-used-with-valid-voucher-deny');
    await assertFails(
      bookVoucher(
        alice,
        932,
        'TRAVEL50',
        50000,
        null,
        1,
      ),
    );

    console.log('CASE:order-detail-subtotal-mismatch-deny');
    await assertFails(
      bookVoucher(
        alice,
        933,
        null,
        0,
        null,
        0,
        3000001,
      ),
    );

    console.log('CASE:admin-voucher-legacy-fields-deny');
    await assertFails(
      admin.collection('vouchers').doc('EDIT50').update({
        usedCount: 1,
        updatedAt: 'now',
      }),
    );

    console.log('CASE:booking-missing-order-detail');
    await assertFails(
      alice.runTransaction(async transaction => {
        const orderRef =
          alice.collection('orders').doc('905');
        const ticketRef =
          alice.collection('tickets').doc('11');
        const paymentRef =
          alice.collection('payments').doc('905');
        const notificationRef =
          alice.collection('notifications').doc('905');

        transaction.set(orderRef, {
          legacyId: 905,
          userId: 'alice',
          totalAmount: 3240000,
          bookingDate: '2026-12-20',
          visitDate: '2026-12-20',
          status: 'PENDING',
          paymentMode: 'DEMO',
          adultCount: 1,
          childCount: 0,
          items: [
            {
              ticketId: '11',
              destinationId: 1,
              ticketName: 'Vé người lớn',
              quantity: 1,
              unitPrice: 3000000,
              subTotal: 3000000,
            },
          ],
          taxAmount: 240000,
          discountAmount: 0,
          pointsUsed: 0,
          voucherCode: null,
          cabinClass: 'Deluxe Ocean View',
          destinationId: 1,
          inventoryReleased: false,
        });
        transaction.update(ticketRef, {
          stockQuantity: 2,
          lastMutationOrderId: '905',
          updatedAt: 'now',
        });
        transaction.set(paymentRef, {
          orderId: 905,
          userId: 'alice',
          paymentMethod: 'DEMO',
          amount: 3240000,
          voucherCode: null,
          discountAmount: 0,
          mode: 'DEMO',
          status: 'SUCCESS',
        });
        transaction.set(notificationRef, {
          userId: 'alice',
          relatedOrderId: 905,
          relatedOrderStatus: 'PAID',
          relatedOrderItems: [
            { ticketId: '11', quantity: 1 },
          ],
        });
      }),
    );

    console.log('CASE:reward-points-deny');
    await assertFails(
      alice.runTransaction(async transaction => {
        const orderRef =
          alice.collection('orders').doc('908');
        const ticketRef =
          alice.collection('tickets').doc('11');
        const paymentRef =
          alice.collection('payments').doc('908');
        const detailRef =
          orderRef.collection('orderDetails').doc('11');

        transaction.set(orderRef, {
          legacyId: 908,
          userId: 'alice',
          totalAmount: 3140000,
          bookingDate: '2026-12-20',
          visitDate: '2026-12-20',
          status: 'PENDING',
          paymentMode: 'DEMO',
          adultCount: 1,
          childCount: 0,
          items: [
            {
              ticketId: '11',
              destinationId: 1,
              ticketName: 'Vé người lớn',
              quantity: 1,
              unitPrice: 3000000,
              subTotal: 3000000,
            },
          ],
          taxAmount: 240000,
          discountAmount: 100000,
          pointsUsed: 500,
          voucherCode: null,
          cabinClass: 'Deluxe Ocean View',
          destinationId: 1,
          inventoryReleased: false,
        });
        transaction.update(ticketRef, {
          stockQuantity: 1,
          lastMutationOrderId: '908',
          updatedAt: 'now',
        });
        transaction.set(paymentRef, {
          orderId: 908,
          userId: 'alice',
          paymentMethod: 'DEMO',
          amount: 3140000,
          mode: 'DEMO',
          status: 'SUCCESS',
        });
        transaction.set(detailRef, {
          orderId: 908,
          destinationId: 1,
          ticketId: '11',
          quantity: 1,
          unitPrice: 3000000,
          subTotal: 3000000,
          ticketName: 'Vé người lớn',
        });
      }),
    );

    console.log('CASE:two-type-voucher-booking');
    const beforeAdultStock =
      (await readDoc(testEnv, 'tickets', '11')).stockQuantity;
    const beforeChildStock =
      (await readDoc(testEnv, 'tickets', '12')).stockQuantity;
    await assertSucceeds(
      bookTwoType(alice, 920, {
        voucherCode: 'COMBO50',
        discount: 50000,
      }),
    );
    assert.equal(
      (await readDoc(testEnv, 'tickets', '11')).stockQuantity,
      beforeAdultStock - 1,
    );
    assert.equal(
      (await readDoc(testEnv, 'tickets', '12')).stockQuantity,
      beforeChildStock - 1,
    );

    console.log('CASE:two-type-voucher-cancel');
    await assertSucceeds(cancelTwoType(alice, 920));
    assert.equal(
      (await readDoc(testEnv, 'tickets', '11')).stockQuantity,
      beforeAdultStock,
    );
    assert.equal(
      (await readDoc(testEnv, 'tickets', '12')).stockQuantity,
      beforeChildStock,
    );
    assert.equal(
      (await readDoc(testEnv, 'payments', '920')).status,
      'REFUNDED',
    );

    console.log('CASE:wrong-adult-count-deny');
    await assertFails(
      bookTwoType(alice, 921, {
        adultCountOverride: 2,
      }),
    );

    console.log('CASE:wrong-ticket-price-deny');
    await assertFails(
      bookTwoType(alice, 922, {
        adultPrice: 3000001,
      }),
    );

    console.log('CASE:hidden-destination-deny');
    await assertFails(
      bookTwoType(alice, 923, {
        destinationId: 2,
        adultTicketId: '13',
        childTicketId: '14',
      }),
    );

    console.log('G10_SCHEMA_RULES_PASS');
  } finally {
    await testEnv.cleanup();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
