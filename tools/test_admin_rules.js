const fs = require('fs');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');
const timestamp = () => firebase.firestore.FieldValue.serverTimestamp();
const path = require('path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

const projectId = 'demo-viet-du-ky';

async function main() {
  const testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync(
        path.join(__dirname, '..', 'firestore.rules'),
        'utf8',
      ),
    },
  });

  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await db.collection('users').doc('admin').set({
      email: 'admin@example.com',
      fullName: 'Admin',
      phone: '0900000001',
      role: 'ADMIN',
      status: 'ACTIVE',
    });
    await db.collection('users').doc('traveler').set({
      email: 'traveler@example.com',
      fullName: 'Traveler',
      phone: '0900000002',
      role: 'TRAVELER',
      status: 'ACTIVE',
    });
    await db.collection('users').doc('blocked').set({
      email: 'blocked@example.com',
      fullName: 'Blocked',
      phone: '0900000003',
      role: 'ADMIN',
      status: 'BLOCKED',
    });
    await db.collection('orders').doc('123').set({
      userId: 'traveler',
      status: 'PENDING',
      subStatus: 'NONE',
      totalAmount: 1080,
    });
    await db.collection('orders').doc('456').set({
      userId: 'traveler',
      status: 'PAID',
      subStatus: 'NONE',
      totalAmount: 1080,
      inventoryReleased: false,
      items: [
        {
          ticketId: '1',
          destinationId: 1,
          quantity: 1,
          unitPrice: 1000,
          subTotal: 1000,
        },
      ],
    });
    await db.collection('tickets').doc('1').set({
      destinationId: 1,
      status: 'AVAILABLE',
      price: 1000,
      stockQuantity: 5,
      ticketType: 'ADULT',
    });
    await db.collection('payments').doc('456').set({
      orderId: 456,
      userId: 'traveler',
      mode: 'DEMO',
      status: 'SUCCESS',
      amount: 1080,
    });
    await db.collection('reviews').doc('42').set({
      destinationId: 1,
      userId: 'traveler',
      rating: 5,
      comment: 'Đáng nhớ',
      status: 'PENDING',
    });
  });

  const admin = testEnv.authenticatedContext('admin', {
    email: 'admin@example.com',
  });
  const traveler = testEnv.authenticatedContext('traveler', {
    email: 'traveler@example.com',
  });
  const blocked = testEnv.authenticatedContext('blocked', {
    email: 'blocked@example.com',
  });

  await assertSucceeds(
    admin.firestore().collection('users').doc('traveler').get(),
  );
  await assertSucceeds(
    admin.firestore().collection('destinations').doc('789').set({
      legacyId: 789,
      status: 'PUBLISHED',
      basePrice: 3850000,
      maxCapacity: 20,
      bookedCount: 14,
    }),
  );
  await assertSucceeds(
    admin.firestore().collection('tickets').doc('7891').set({
      legacyId: 7891,
      destinationId: 789,
      ticketName: 'Vé người lớn',
      ticketType: 'ADULT',
      price: 3850000,
      stockQuantity: 6,
      status: 'AVAILABLE',
    }),
  );
  await assertSucceeds(
    admin.firestore().collection('tickets').doc('7892').set({
      legacyId: 7892,
      destinationId: 789,
      ticketName: 'Vé trẻ em',
      ticketType: 'CHILD',
      price: 2502500,
      stockQuantity: 6,
      status: 'AVAILABLE',
    }),
  );
  await assertFails(
    traveler.firestore().collection('destinations').doc('790').set({
      legacyId: 790,
      status: 'PUBLISHED',
      basePrice: 3850000,
    }),
  );

  await assertSucceeds(
    admin.firestore().runTransaction(async (transaction) => {
      transaction.update(
        admin.firestore().collection('orders').doc('456'),
        {
          status: 'CANCELLED',
          subStatus: 'NONE',
          inventoryReleased: true,
          cancelledAt: 'now',
          cancellationReason: 'Admin hủy',
          updatedAt: 'now',
        },
      );
      transaction.update(
        admin.firestore().collection('tickets').doc('1'),
        {
          stockQuantity: 6,
          lastMutationOrderId: '456',
          updatedAt: 'now',
        },
      );
      transaction.update(
        admin.firestore().collection('payments').doc('456'),
        {
          status: 'REFUNDED',
          updatedAt: 'now',
        },
      );
      transaction.set(
        admin.firestore().collection('notifications').doc('456-admin-cancel'),
        {
          userId: 'traveler',
          relatedOrderId: 456,
          relatedOrderStatus: 'CANCELLED',
          relatedOrderItems: [
            { ticketId: '1', quantity: 1 },
          ],
          type: 'tour',
          title: 'Đơn DEMO đã được admin hủy',
          content: 'Admin hủy',
          isRead: false,
        },
      );
    }),
  );

  await assertFails(
    admin.firestore().runTransaction(async (transaction) => {
      transaction.update(
        admin.firestore().collection('orders').doc('456'),
        {
          status: 'CANCELLED',
          subStatus: 'NONE',
          inventoryReleased: true,
          cancelledAt: 'now',
          cancellationReason: 'Hủy lần hai',
          updatedAt: 'now',
        },
      );
      transaction.update(
        admin.firestore().collection('tickets').doc('1'),
        {
          stockQuantity: 7,
          lastMutationOrderId: '456',
          updatedAt: 'now',
        },
      );
    }),
  );
  await assertSucceeds(
    admin.firestore().collection('orders').doc('123').get(),
  );
  await assertSucceeds(
    admin.firestore().collection('reviews').doc('42').get(),
  );
  await assertFails(
    traveler.firestore().collection('users').doc('admin').get(),
  );
  await assertFails(
    blocked.firestore().collection('users').doc('traveler').get(),
  );

  await assertSucceeds(
    admin.firestore().collection('orders').doc('123').update({
      status: 'PAID',
      subStatus: 'NONE',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    traveler.firestore().collection('orders').doc('123').update({
      status: 'COMPLETED',
      subStatus: 'CHECKED_IN',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    admin.firestore().collection('reviews').doc('42').update({
      status: 'VISIBLE', moderationNote: null,
      moderationVersion: 1, updatedAt: timestamp(),
    }),
  );
  await assertSucceeds((async () => {
    const db = admin.firestore();
    const batch = db.batch();
    batch.update(db.collection('reviews').doc('42'), {
      status: 'VISIBLE', moderationNote: null,
      moderationVersion: 1, updatedAt: timestamp(),
    });
    batch.set(db.collection('notifications').doc('review_42_1'), {
      userId: 'traveler', relatedDestinationId: 1, relatedOrderId: null,
      relatedReviewId: '42', moderationVersion: 1, moderatedBy: 'admin',
      reviewStatus: 'VISIBLE', type: 'system', labelTag: 'Kiểm duyệt',
      title: 'Đánh giá đã được duyệt',
      content: 'Đánh giá của bạn đã được công khai.',
      isRead: false, createdAt: timestamp(),
    });
    return batch.commit();
  })());
  await assertFails(
    traveler.firestore().collection('reviews').doc('42').update({
      status: 'VISIBLE',
      moderationNote: 'Tự duyệt',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    traveler.firestore().collection('users').doc('traveler').update({
      role: 'ADMIN',
      status: 'ACTIVE',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    traveler.firestore().collection('users').doc('traveler').update({
      status: 'BLOCKED',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    admin.firestore().collection('users').doc('traveler').update({
      role: 'UNSUPPORTED',
      status: 'ACTIVE',
      updatedAt: 'now',
    }),
  );
  await assertSucceeds(
    admin.firestore().collection('users').doc('traveler').update({
      role: 'ADMIN',
      status: 'ACTIVE',
      updatedAt: 'now',
    }),
  );
  const promotedTraveler = await admin.firestore()
      .collection('users').doc('traveler').get();
  const promotedData = promotedTraveler.data();
  if (promotedData.email !== 'traveler@example.com' ||
      promotedData.fullName !== 'Traveler' ||
      promotedData.phone !== '0900000002') {
    throw new Error('Role promotion must preserve the existing profile.');
  }
  await assertFails(
    admin.firestore().collection('users').doc('admin').update({
      role: 'TRAVELER',
      status: 'ACTIVE',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    admin.firestore().collection('users').doc('admin').update({
      role: 'ADMIN',
      status: 'BLOCKED',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    admin.firestore().collection('users').doc('admin').delete(),
  );

  await testEnv.cleanup();
  console.log('ADMIN_RULES_PASS');
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
