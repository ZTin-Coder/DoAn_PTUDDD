const fs = require('fs');
const path = require('path');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');
const { initializeTestEnvironment, assertFails, assertSucceeds } =
  require('@firebase/rules-unit-testing');
const timestamp = () => firebase.firestore.FieldValue.serverTimestamp();
const projectId = 'demo-viet-du-ky';

async function main() {
  const env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8') },
  });
  try {
    await env.clearFirestore();
    await env.withSecurityRulesDisabled(async context => {
      const db = context.firestore();
      for (const uid of ['alice', 'bob', 'blocked', 'admin']) {
        await db.collection('users').doc(uid).set({
          role: uid === 'admin' ? 'ADMIN' : 'TRAVELER',
          status: uid === 'blocked' ? 'BLOCKED' : 'ACTIVE',
        });
      }
      for (const [id, uid, status] of [
        [101, 'alice', 'COMPLETED'], [102, 'alice', 'PAID'],
        [103, 'bob', 'COMPLETED'], [104, 'blocked', 'COMPLETED'],
        [105, 'alice', 'COMPLETED'], [106, 'alice', 'COMPLETED'],
      ]) await db.collection('orders').doc(String(id)).set({ userId: uid, status, destinationId: 1 });
      await db.collection('legacyReviewLocks').doc('105').set({ reviewIds: ['old-105'] });
      await db.collection('reviews').doc('old-105').set({
        userId: 'alice', destinationId: 1, orderId: 105, status: 'HIDDEN',
        rating: 4, comment: 'Đánh giá cũ hợp lệ', moderationNote: 'Chỉnh sửa nội dung',
      });
    });
    const alice = env.authenticatedContext('alice').firestore();
    const bob = env.authenticatedContext('bob').firestore();
    const blocked = env.authenticatedContext('blocked').firestore();
    const admin = env.authenticatedContext('admin').firestore();
    const publicDb = env.unauthenticatedContext().firestore();
    const ref = (db, id = 'order_101') => db.collection('reviews').doc(id);
    const payload = (orderId = 101, extra = {}) => ({
      legacyId: orderId, orderId, userId: 'alice', destinationId: 1,
      userName: 'Alice', userAvatar: null, destinationName: 'Vịnh Hạ Long',
      visitDate: '2026-12-16', reviewerLocation: 'Lữ khách Việt Du Ký',
      badgeTag: 'Hành trình đã xác thực',
      rating: 4, comment: 'Chuyến đi rất đáng nhớ',
      sceneryRating: 4, serviceRating: 4, foodRating: 4, safetyRating: 5,
      tripType: 'Gia đình', imageUrl: '', status: 'PENDING',
      moderationNote: null, aiNote: '[AI: Hợp lệ • 100%] Đánh giá hợp lệ.',
      helpfulCount: 0, replyCount: 0, replyContent: null,
      isRewarded: false, revision: 0, moderationVersion: 0,
      createdAt: timestamp(), updatedAt: timestamp(), ...extra,
    });
    const moderation = (db, { id = 'order_101', orderId = 101, version = 1,
        status = 'HIDDEN', reason = 'Ngôn từ không phù hợp',
        uid = 'alice', includeNotification = true } = {}) => {
      const batch = db.batch();
      batch.update(ref(db, id), {
        status, moderationNote: status === 'HIDDEN' ? reason : null,
        moderationVersion: version, updatedAt: timestamp(),
      });
      if (includeNotification) batch.set(db.collection('notifications').doc(`review_${id}_${version}`), {
        userId: uid, relatedOrderId: orderId, relatedDestinationId: 1,
        relatedReviewId: id, moderationVersion: version, moderatedBy: 'admin',
        reviewStatus: status, type: 'system', labelTag: 'Kiểm duyệt',
        title: status === 'HIDDEN' ? 'Đánh giá đã bị ẩn' : 'Đánh giá đã được duyệt',
        content: status === 'HIDDEN' ? `Lý do: ${reason}` : 'Đánh giá của bạn đã được công khai.',
        isRead: false, createdAt: timestamp(),
      });
      return batch.commit();
    };
    const resubmit = (db, id = 'order_101', extra = {}) => ref(db, id).update({
      rating: 5, comment: 'Đã chỉnh sửa nội dung đánh giá',
      sceneryRating: 5, serviceRating: 4, foodRating: 4, safetyRating: 5,
      tripType: 'Gia đình', imageUrl: '', status: 'PENDING',
      moderationNote: null, aiNote: '[AI: Hợp lệ • 99%] Nội dung đã chỉnh sửa.',
      revision: 1, updatedAt: timestamp(), ...extra,
    });

    // Only the owner of a completed trip can submit, once per order.
    await assertFails(ref(alice, 'random').set(payload()));
    await assertFails(ref(alice, 'order_999').set(payload(999)));
    await assertFails(ref(alice, 'order_102').set(payload(102)));
    await assertFails(ref(alice, 'order_103').set(payload(103)));
    await assertFails(ref(blocked, 'order_104').set(payload(104, { userId: 'blocked' })));
    await assertFails(ref(alice, 'order_105').set(payload(105)));
    await assertFails(ref(alice).set(payload(101, { destinationId: 2 })));
    await assertFails(ref(alice).set(payload(101, { rating: 6 })));
    await assertFails(ref(alice).set(payload(101, { sceneryRating: 6 })));
    await assertFails(ref(alice).set(payload(101, { comment: '          ' })));
    await assertFails(ref(alice).set(payload(101, { status: 'VISIBLE' })));
    await assertFails(ref(alice).set(payload(101, { helpfulCount: 999 })));
    await assertFails(ref(alice).set(payload(101, { isRewarded: true })));
    await assertFails(ref(alice).set(payload(101, { aiNote: 'x'.repeat(501) })));
    await assertSucceeds(ref(alice).set(payload()));
    await assertFails(ref(alice).set(payload()));
    await assertFails(ref(publicDb).get());
    await assertFails(ref(bob).get());
    await assertSucceeds(ref(alice).get());
    await assertFails(resubmit(alice)); // PENDING cannot be edited
    await assertFails(moderation(alice));
    await assertFails(moderation(admin, { reason: '   ' }));
    await assertFails(moderation(admin, { reason: 'x'.repeat(501) }));
    await assertFails(moderation(admin, { includeNotification: false }));
    await assertFails(moderation(admin, { uid: 'bob' }));
    await assertSucceeds(moderation(admin));
    const hidden = (await ref(alice).get()).data();
    if (hidden.status !== 'HIDDEN' || hidden.moderationNote !== 'Ngôn từ không phù hợp') throw Error('hidden state');
    const note = alice.collection('notifications').doc('review_order_101_1');
    const savedNote = (await assertSucceeds(note.get())).data();
    if (!savedNote.content.includes(hidden.moderationNote)) throw Error('missing reason');
    await assertFails(bob.collection('notifications').doc(note.id).get());
    await assertFails(ref(publicDb).get());
    await assertFails(resubmit(bob));
    await assertFails(resubmit(alice, 'order_101', { orderId: 106 }));
    await assertFails(resubmit(alice, 'order_101', { status: 'VISIBLE' }));
    await assertFails(resubmit(alice, 'order_101', { isRewarded: true }));
    await assertSucceeds(resubmit(alice));
    if ((await ref(alice).get()).data().revision !== 1) throw Error('revision');
    await assertFails(resubmit(alice));
    await assertSucceeds(moderation(admin, { version: 2, status: 'VISIBLE' }));
    const visible = (await assertSucceeds(ref(publicDb).get())).data();
    if (visible.moderationNote !== null || visible.status !== 'VISIBLE') throw Error('private reason leaked');
    await assertFails(moderation(admin, { version: 3, status: 'VISIBLE' }));
    await assertSucceeds(ref(alice, 'order_106').set(payload(106)));
    // Legacy ID may still be corrected by its owner; new canonical duplicate remains blocked.
    await assertSucceeds(resubmit(alice, 'old-105'));

    // Helpful count and UID vote must be written together.
    const vote = (db, uid, count, remove = false) => {
      const batch = db.batch();
      const v = ref(db).collection('helpfulVotes').doc(uid);
      if (remove) batch.delete(v); else batch.set(v, { createdAt: timestamp() });
      batch.update(ref(db), { helpfulCount: count, updatedAt: timestamp() });
      return batch.commit();
    };
    await assertFails(ref(bob).update({ helpfulCount: 1, updatedAt: timestamp() }));
    await assertFails(ref(bob).collection('helpfulVotes').doc('bob').set({ createdAt: timestamp() }));
    await assertFails(vote(bob, 'alice', 1));
    await assertSucceeds(vote(bob, 'bob', 1));
    await assertFails(vote(bob, 'bob', 2));
    await assertFails(ref(alice).collection('helpfulVotes').doc('bob').get());
    await assertSucceeds(vote(bob, 'bob', 0, true));
    await assertFails(vote(bob, 'bob', -1, true));
    console.log('REVIEW_RULES_PASS');
  } finally {
    await env.cleanup();
  }
}

main().catch(error => { console.error(error); process.exitCode = 1; });
