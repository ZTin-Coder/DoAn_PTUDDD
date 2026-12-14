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
    await context.firestore().collection('users').doc('alice').set({
      email: 'alice@example.com',
      fullName: 'Alice',
      phone: '0900000001',
      role: 'TRAVELER',
      status: 'ACTIVE',
    });
    await context.firestore().collection('users').doc('blocked').set({
      email: 'blocked@example.com',
      fullName: 'Blocked',
      phone: '0900000002',
      role: 'TRAVELER',
      status: 'BLOCKED',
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
    alice.firestore().runTransaction(async (transaction) => {
      const ref = alice.firestore().collection('favorites').doc('alice_42');
      const snapshot = await transaction.get(ref);
      if (snapshot.exists) {
        transaction.delete(ref);
      } else {
        transaction.set(ref, {
          userId: 'alice',
          destinationId: 42,
        });
      }
    }),
  );

  await assertSucceeds(
    alice.firestore().runTransaction(async (transaction) => {
      const ref = alice.firestore().collection('favorites').doc('alice_42');
      const snapshot = await transaction.get(ref);
      if (snapshot.exists) {
        transaction.delete(ref);
      } else {
        transaction.set(ref, {
          userId: 'alice',
          destinationId: 42,
        });
      }
    }),
  );

  await assertFails(
    bob.firestore().collection('favorites').doc('alice_42').get(),
  );
  await assertFails(
    bob.firestore().collection('favorites').doc('alice_42').delete(),
  );
  await assertFails(
    alice.firestore().collection('favorites').doc('alice_43').set({
      userId: 'bob',
      destinationId: 43,
    }),
  );
  await assertFails(
    blocked.firestore().collection('favorites').doc('blocked_42').set({
      userId: 'blocked',
      destinationId: 42,
    }),
  );

  await testEnv.cleanup();
  console.log('FAVORITE_RULES_PASS');
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
