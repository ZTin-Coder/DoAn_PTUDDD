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
    await db.collection('users').doc('bob').set({
      email: 'bob@example.com',
      fullName: 'Bob',
      phone: '0900000003',
      role: 'TRAVELER',
      status: 'ACTIVE',
    });
    await db.collection('users').doc('blocked').set({
      email: 'blocked@example.com',
      fullName: 'Blocked',
      phone: '0900000002',
      role: 'TRAVELER',
      status: 'BLOCKED',
    });
    await db.collection('reviews').doc('visible-1').set({
      destinationId: 1,
      userId: 'bob',
      rating: 5,
      comment: 'Visible',
      status: 'VISIBLE',
      helpfulCount: 0,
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

  await assertSucceeds(
    alice.firestore().collection('reviews').doc('pending-1').set({
      destinationId: 1,
      userId: 'alice',
      rating: 5,
      comment: 'Đáng nhớ',
      status: 'PENDING',
    }),
  );
  await assertFails(
    alice.firestore().collection('reviews').doc('visible-2').set({
      destinationId: 1,
      userId: 'alice',
      rating: 5,
      comment: 'Không được tự công khai',
      status: 'VISIBLE',
    }),
  );
  await assertFails(
    alice.firestore().collection('reviews').doc('rating-6').set({
      destinationId: 1,
      userId: 'alice',
      rating: 6,
      comment: 'Sai rating',
      status: 'PENDING',
    }),
  );
  await assertFails(
    bob.firestore().collection('reviews').doc('wrong-owner').set({
      destinationId: 1,
      userId: 'alice',
      rating: 5,
      comment: 'Giả danh',
      status: 'PENDING',
    }),
  );
  await assertFails(
    blocked.firestore().collection('reviews').doc('blocked-review').set({
      destinationId: 1,
      userId: 'blocked',
      rating: 5,
      comment: 'Bị khóa',
      status: 'PENDING',
    }),
  );
  await assertSucceeds(
    alice.firestore().collection('reviews').doc('visible-1').update({
      helpfulCount: 1,
      updatedAt: 'now',
    }),
  );
  await assertSucceeds(
    bob.firestore().collection('reviews').doc('visible-1').update({
      rating: 4,
      comment: 'Cập nhật để kiểm duyệt lại',
      status: 'PENDING',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    bob.firestore().collection('reviews').doc('visible-1').update({
      rating: 6,
      comment: 'Sai rating',
      status: 'PENDING',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    bob.firestore().collection('reviews').doc('visible-1').update({
      userId: 'alice',
      rating: 4,
      comment: 'Giả danh',
      status: 'PENDING',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    bob.firestore().collection('reviews').doc('visible-1').update({
      rating: 4,
      comment: 'Tự công khai',
      status: 'VISIBLE',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    bob.firestore().collection('reviews').doc('visible-1').update({
      rating: 4,
      comment: 'x'.repeat(1001),
      status: 'PENDING',
      updatedAt: 'now',
    }),
  );

  await testEnv.cleanup();
  console.log('REVIEW_RULES_PASS');
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
