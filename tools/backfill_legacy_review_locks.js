// Run with project owner's Admin SDK credentials or on the Firestore emulator.
// Dry-run by default. Never removes reviews; locks old orders against new reviews.
const admin = require('firebase-admin');

async function main() {
  const project = process.argv.find((a) => a.startsWith('--project='))?.slice(10);
  if (!project) throw new Error('Supply --project=<project-id>');
  const apply = process.argv.includes('--apply');
  const emulated = !!process.env.FIRESTORE_EMULATOR_HOST;
  if (apply && !emulated && !process.argv.includes('--confirm-owner-approved')) {
    throw new Error('Cloud writes require owner approval, backup and --confirm-owner-approved');
  }
  admin.initializeApp({ projectId: project });
  const db = admin.firestore();
  const reviews = await db.collection('reviews').get();
  const groups = new Map();
  const publicNotes = [];
  for (const doc of reviews.docs) {
    const data = doc.data();
    if (data.status === 'VISIBLE' && data.moderationNote != null) publicNotes.push(doc.id);
    if (data.orderId == null) continue;
    if (!Number.isSafeInteger(data.orderId) || data.orderId <= 0) {
      console.warn('Invalid order reference:', doc.id);
      continue;
    }
    const list = groups.get(data.orderId) || [];
    list.push(doc);
    groups.set(data.orderId, list);
  }
  let duplicates = 0, invalid = 0, locks = 0;
  const planned = [];
  for (const [id, docs] of groups) {
    const trip = (await db.collection('orders').doc(String(id)).get()).data();
    if (!trip || docs.some(d => d.data().userId !== trip.userId ||
      d.data().destinationId !== trip.destinationId)) {
      invalid++;
      console.warn('Review/order mismatch; inspect with leader:', id);
    }
    if (docs.length > 1) {
      duplicates++;
      console.warn('Duplicate existing reviews; manual decision required:', id,
        docs.map(d => d.id).join(', '));
    }
    const legacy = docs.filter(d => d.id !== 'order_' + id);
    if (!legacy.length) continue;
    const ref = db.collection('legacyReviewLocks').doc(String(id));
    planned.push({ ref, data: {
      reviewIds: legacy.map(d => d.id),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    }});
    locks++;
  }
  console.log({ project, apply, locks, duplicates, invalid, publicNotes: publicNotes.length });
  if (publicNotes.length) console.warn('Visible legacy notes must be reviewed/cleared by leader:', publicNotes.join(', '));
  if (apply) {
    // Idempotent; preserve reviews and existing lock documents.
    for (const item of planned) {
      await db.runTransaction(async tx => {
        if (!(await tx.get(item.ref)).exists) tx.create(item.ref, item.data);
      });
    }
    console.log('Locks backfilled. No reviews were deleted or modified.');
  } else {
    console.log('Dry-run only; no writes.');
  }
}

main().catch(error => { console.error(error); process.exitCode = 1; });
