const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

const projectId = 'demo-viet-du-ky';

function emulatorAddress(variable) {
  const value = process.env[variable];
  if (!value) {
    throw new Error(`${variable} is required.`);
  }
  const separator = value.lastIndexOf(':');
  return {
    host: value.slice(0, separator),
    port: Number(value.slice(separator + 1)),
  };
}

async function authRequest(endpoint, body) {
  const address = emulatorAddress('FIREBASE_AUTH_EMULATOR_HOST');
  const response = await fetch(
    `http://${address.host}:${address.port}/identitytoolkit.googleapis.com/v1/${endpoint}?key=fake-api-key`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    },
  );
  const data = await response.json();
  if (!response.ok) {
    throw new Error(`${endpoint}: ${data.error?.message || response.status}`);
  }
  return data;
}

async function main() {
  const authAddress = emulatorAddress('FIREBASE_AUTH_EMULATOR_HOST');
  const firestoreAddress = emulatorAddress('FIRESTORE_EMULATOR_HOST');
  const testEnv = await initializeTestEnvironment({
    projectId,
    auth: authAddress,
    firestore: {
      host: firestoreAddress.host,
      port: firestoreAddress.port,
      rules: fs.readFileSync(
        path.join(__dirname, '..', 'firestore.rules'),
        'utf8',
      ),
    },
  });

  const email = 'g93-traveler@example.com';
  const password = 'DemoPass123!';
  const signUp = await authRequest('accounts:signUp', {
    email,
    password,
    returnSecureToken: true,
  });
  await authRequest('accounts:signInWithPassword', {
    email,
    password,
    returnSecureToken: true,
  });

  const traveler = testEnv.authenticatedContext(signUp.localId, {
    email,
  });
  await assertSucceeds(
    traveler.firestore().collection('users').doc(signUp.localId).set({
      email,
      fullName: 'G9.3 Traveler',
      phone: '0900000001',
      role: 'TRAVELER',
      status: 'ACTIVE',
      rewardPoints: 0,
      walletBalance: 0,
    }),
  );
  const invalidReward = await authRequest('accounts:signUp', {
    email: 'g93-invalid-reward@example.com',
    password,
    returnSecureToken: true,
  });
  await assertFails(
    testEnv.authenticatedContext(invalidReward.localId, {
      email: 'g93-invalid-reward@example.com',
    }).firestore().collection('users').doc(invalidReward.localId).set({
      email: 'g93-invalid-reward@example.com',
      fullName: 'Invalid Reward',
      phone: '0900000004',
      role: 'TRAVELER',
      status: 'ACTIVE',
      rewardPoints: 500,
      walletBalance: 0,
    }),
  );
  await authRequest('accounts:delete', {
    idToken: invalidReward.idToken,
  });

  const invalidWallet = await authRequest('accounts:signUp', {
    email: 'g93-invalid-wallet@example.com',
    password,
    returnSecureToken: true,
  });
  await assertFails(
    testEnv.authenticatedContext(invalidWallet.localId, {
      email: 'g93-invalid-wallet@example.com',
    }).firestore().collection('users').doc(invalidWallet.localId).set({
      email: 'g93-invalid-wallet@example.com',
      fullName: 'Invalid Wallet',
      phone: '0900000005',
      role: 'TRAVELER',
      status: 'ACTIVE',
      rewardPoints: 0,
      walletBalance: 1000,
    }),
  );
  await authRequest('accounts:delete', {
    idToken: invalidWallet.idToken,
  });
  await assertSucceeds(
    traveler.firestore().collection('users').doc(signUp.localId).update({
      fullName: 'G9.3 Traveler Updated',
      phone: '0900000002',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    traveler.firestore().collection('users').doc(signUp.localId).update({
      role: 'ADMIN',
      updatedAt: 'now',
    }),
  );
  await assertFails(
    testEnv.authenticatedContext('other-user', {
      email: 'other@example.com',
    }).firestore().collection('users').doc(signUp.localId).update({
      fullName: 'Sai chủ sở hữu',
      phone: '0900000003',
      updatedAt: 'now',
    }),
  );

  await authRequest('accounts:delete', {
    idToken: signUp.idToken,
  });
  await testEnv.cleanup();
  console.log('AUTH_PROFILE_RULES_PASS');
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
