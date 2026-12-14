const fs = require('fs');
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
    await db.collection('users').doc('alice').set({
      email: 'alice@example.com',
      fullName: 'Alice',
      phone: '0900000001',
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
    await db.collection('users').doc('blocked').set({
      email: 'blocked@example.com',
      fullName: 'Blocked',
      phone: '0900000002',
      role: 'TRAVELER',
      status: 'BLOCKED',
    });
    await db.collection('notifications').doc('42').set({
      userId: 'alice',
      title: 'Đã đặt vé',
      content: 'Đơn đã được xác nhận',
      isRead: false,
      type: 'tour',
    });
    await db.collection('orders').doc('123').set({
      userId: 'alice',
      status: 'PAID',
      totalAmount: 1080,
    });
  });

  const alice = testEnv.authenticatedContext('alice', {
    email: 'alice@example.com',
  });
  const bob = testEnv.authenticatedContext('bob', {
    email: 'bob@example.com',
  });
  const blocked = testEnv.authenticatedContext('blocked', {
    email: 'blocked@example.com',
  });
  const admin = testEnv.authenticatedContext('admin', {
    email: 'admin@example.com',
  });

  await assertSucceeds(
    alice.firestore().collection('notifications').doc('42').get(),
  );
  await assertFails(
    bob.firestore().collection('notifications').doc('42').get(),
  );
  await assertSucceeds(
    alice.firestore().collection('notifications').doc('42').update({
      isRead: true,
      updatedAt: 'now',
    }),
  );
  await assertFails(
    alice.firestore().collection('notifications').doc('42').update({
      title: 'Giả mạo',
    }),
  );
  await assertFails(
    blocked.firestore().collection('notifications').doc('42').get(),
  );
  await assertSucceeds(
    admin.firestore().collection('notifications').doc('admin-created').set({
      userId: 'alice',
      relatedOrderId: 123,
      relatedOrderStatus: 'PAID',
      relatedOrderItems: [{ ticketId: '1', quantity: 1 }],
      type: 'tour',
      title: 'Admin gửi thông báo',
      content: 'Thông báo quản trị',
      isRead: false,
    }),
  );
  await assertSucceeds(
    alice.firestore().collection('notifications').doc('traveler-created').set({
      userId: 'alice',
      relatedOrderId: 123,
      relatedOrderStatus: 'PAID',
      relatedOrderItems: [{ ticketId: '1', quantity: 1 }],
      type: 'tour',
      title: 'Traveler gửi thông báo',
      content: 'Thông báo từ đơn của tôi',
      isRead: false,
    }),
  );
  await assertFails(
    alice.firestore().collection('notifications').doc('wrong-owner').set({
      userId: 'bob',
      relatedOrderId: 123,
      relatedOrderStatus: 'PAID',
      relatedOrderItems: [{ ticketId: '1', quantity: 1 }],
      type: 'tour',
      title: 'Giả danh',
      content: 'Không được tạo',
      isRead: false,
    }),
  );
  await assertFails(
    blocked.firestore().collection('notifications').doc('blocked-created').set({
      userId: 'blocked',
      relatedOrderId: 123,
      relatedOrderStatus: 'PAID',
      relatedOrderItems: [{ ticketId: '1', quantity: 1 }],
      type: 'tour',
      title: 'Bị khóa',
      content: 'Không được tạo',
      isRead: false,
    }),
  );

  await testEnv.cleanup();
  console.log('NOTIFICATION_RULES_PASS');
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
