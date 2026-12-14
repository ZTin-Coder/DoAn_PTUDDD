const admin = require('firebase-admin');
const {
  provinces,
  categories,
  destinations,
  tickets,
  vouchers,
} = require('./seed_firestore_data');

const projectId =
  process.env.GCLOUD_PROJECT ||
  process.env.FIREBASE_PROJECT_ID;
const dryRun = process.argv.includes('--dry-run');
const createDemoUsers =
  process.argv.includes('--create-demo-users');

if (!projectId) {
  throw new Error(
    'Set GCLOUD_PROJECT or FIREBASE_PROJECT_ID.',
  );
}

admin.initializeApp({ projectId });
const db = admin.firestore();

async function createIfMissing(collection, id, data) {
  const ref = db.collection(collection).doc(String(id));
  const snapshot = await ref.get();
  if (snapshot.exists) return false;
  if (!dryRun) {
    await ref.create({
      ...data,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
  return true;
}

async function createDemoAccounts() {
  if (!createDemoUsers) return 0;

  const specs = [
    {
      emailEnv: 'DEMO_ADMIN_EMAIL',
      passwordEnv: 'DEMO_ADMIN_PASSWORD',
      role: 'ADMIN',
      fullName: 'Admin Demo',
      phone: '0900000001',
    },
    {
      emailEnv: 'DEMO_TRAVELER1_EMAIL',
      passwordEnv: 'DEMO_TRAVELER1_PASSWORD',
      role: 'TRAVELER',
      fullName: 'Traveler Demo 1',
      phone: '0900000003',
    },
    {
      emailEnv: 'DEMO_TRAVELER2_EMAIL',
      passwordEnv: 'DEMO_TRAVELER2_PASSWORD',
      role: 'TRAVELER',
      fullName: 'Traveler Demo 2',
      phone: '0900000004',
    },
    {
      emailEnv: 'DEMO_TRAVELER3_EMAIL',
      passwordEnv: 'DEMO_TRAVELER3_PASSWORD',
      role: 'TRAVELER',
      fullName: 'Traveler Demo 3',
      phone: '0900000005',
    },
  ];

  let created = 0;
  for (const spec of specs) {
    const email = process.env[spec.emailEnv];
    const password = process.env[spec.passwordEnv];
    if (!email || !password) {
      throw new Error(
        `Missing ${spec.emailEnv} or ${spec.passwordEnv}.`,
      );
    }

    let authUser;
    try {
      authUser = await admin.auth().getUserByEmail(email);
    } catch (error) {
      if (error.code !== 'auth/user-not-found') throw error;
      if (!dryRun) {
        authUser = await admin.auth().createUser({
          email,
          password,
          displayName: spec.fullName,
        });
      }
    }

    if (dryRun || !authUser) continue;
    const profileCreated = await createIfMissing(
      'users',
      authUser.uid,
      {
        email,
        fullName: spec.fullName,
        phone: spec.phone,
        role: spec.role,
        status: 'ACTIVE',
        rewardPoints: 0,
        walletBalance: 0,
        subRole: spec.role,
      },
    );
    if (profileCreated) created += 1;
  }
  return created;
}

async function main() {
  let created = 0;

  for (const province of provinces) {
    const { id, ...data } = province;
    if (
      await createIfMissing(
        'provinces',
        id,
        { legacyId: id, ...data, status: 'ACTIVE' },
      )
    ) {
      created += 1;
    }
  }

  for (const category of categories) {
    const { id, ...data } = category;
    if (
      await createIfMissing(
        'categories',
        id,
        { legacyId: id, ...data, status: 'ACTIVE' },
      )
    ) {
      created += 1;
    }
  }

  for (const destination of destinations) {
    const { id, images, ...data } = destination;
    if (
      await createIfMissing(
        'destinations',
        id,
        {
          legacyId: id,
          ...data,
          avgRating: 0,
          ratingSum: 0,
          reviewCount: 0,
          images,
        },
      )
    ) {
      created += 1;
    }

    for (let index = 0; index < images.length; index += 1) {
      const image = images[index];
      if (
        await createIfMissing(
          'destinationImages',
          `${id}_${index}`,
          {
            destinationId: id,
            imageUrl: image.imageUrl,
            sortOrder: image.sortOrder,
          },
        )
      ) {
        created += 1;
      }
    }
  }

  for (const ticket of tickets) {
    const { id, ...data } = ticket;
    if (
      await createIfMissing(
        'tickets',
        id,
        { legacyId: id, ...data },
      )
    ) {
      created += 1;
    }
  }

  const validFrom = new Date('2026-01-01T00:00:00Z');
  const validUntil = new Date('2027-12-31T23:59:59Z');
  for (const voucher of vouchers) {
    if (
      await createIfMissing(
        'vouchers',
        voucher.code,
        {
          code: voucher.code,
          discountAmount: voucher.discountAmount,
          status: 'ACTIVE',
          description: voucher.description,
          validFrom,
          validUntil,
        },
      )
    ) {
      created += 1;
    }
  }

  created += await createDemoAccounts();

  console.log(
    `${dryRun ? 'DRY RUN' : 'SEED'} project=${projectId} created=${created}`,
  );
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
