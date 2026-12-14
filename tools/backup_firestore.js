const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const projectId =
  process.env.GCLOUD_PROJECT ||
  process.env.FIREBASE_PROJECT_ID;
const outputArg = process.argv.find(
  argument => argument.startsWith('--output='),
);
const output = outputArg
  ? outputArg.slice('--output='.length)
  : path.join(
    process.cwd(),
    `vietduky-${new Date().toISOString().replace(/[:.]/g, '-')}.json`,
  );

if (!projectId) {
  throw new Error(
    'Set GCLOUD_PROJECT or FIREBASE_PROJECT_ID.',
  );
}

admin.initializeApp({ projectId });
const db = admin.firestore();
const collections = [
  'users',
  'provinces',
  'categories',
  'destinations',
  'destinationImages',
  'favorites',
  'reviews',
  'notifications',
  'tickets',
  'orders',
  'payments',
  'vouchers',
  'adminDestinationMetadata',
];

async function exportCollection(name) {
  const snapshot = await db.collection(name).get();
  const docs = {};
  snapshot.forEach(doc => {
    docs[doc.id] = doc.data();
  });
  return docs;
}

async function exportOrderDetails() {
  const orders = await db.collection('orders').get();
  const result = {};
  for (const order of orders.docs) {
    const details = await order.ref.collection('orderDetails').get();
    details.forEach(detail => {
      result[`${order.id}/${detail.id}`] = detail.data();
    });
  }
  return result;
}

async function main() {
  const result = {
    projectId,
    exportedAt: new Date().toISOString(),
    collections: {},
  };

  for (const collection of collections) {
    result.collections[collection] =
      await exportCollection(collection);
  }
  result.collections.orderDetails =
    await exportOrderDetails();

  fs.writeFileSync(
    output,
    JSON.stringify(result, null, 2),
    'utf8',
  );
  console.log(`BACKUP_WRITTEN ${output}`);
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
