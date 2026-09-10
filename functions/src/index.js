const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { setGlobalOptions } = require('firebase-functions/v2/options');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { initializeApp } = require('firebase-admin/app');
const { sendPush, oneSignalApiKey, oneSignalAppId } = require('./onesignal');

initializeApp();
setGlobalOptions({ region: 'us-central1', maxInstances: 10 });
const db = getFirestore();

function notificationDoc({ recipientId, type, title, body, data, dedupeKey }) {
  return {
    recipientId,
    type,
    title,
    body,
    data: data || {},
    dedupeKey: dedupeKey || null,
    sent: false,
    createdAt: FieldValue.serverTimestamp(),
  };
}

exports.createCommentNotification = onDocumentCreated(
  { document: 'posts/{postId}/comments/{commentId}', secrets: [oneSignalApiKey, oneSignalAppId] },
  async (event) => {
    const comment = event.data?.data();
    if (!comment?.authorUid) return;
    const postSnap = await db.doc(`posts/${event.params.postId}`).get();
    if (!postSnap.exists) return;
    const post = postSnap.data();
    const ownerUid = post.ownerUid;
    if (!ownerUid || ownerUid === comment.authorUid) return;

    const ref = db.collection('notifications').doc(`comment_${event.params.commentId}`);
    await ref.set(notificationDoc({
      recipientId: ownerUid,
      type: 'comment',
      title: 'تعليق جديد',
      body: `${comment.authorName || 'أحد المستخدمين'} علّق على بلاغك`,
      data: { type: 'post', postId: event.params.postId, commentId: event.params.commentId },
      dedupeKey: `comment_${event.params.commentId}`,
    }), { merge: false });
  },
);

exports.createLikeNotification = onDocumentUpdated(
  { document: 'posts/{postId}', secrets: [oneSignalApiKey, oneSignalAppId] },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after || before.ownerUid !== after.ownerUid) return;

    const oldLikes = new Set(before.likedBy || []);
    const newLikes = new Set(after.likedBy || []);
    const added = [...newLikes].filter((uid) => !oldLikes.has(uid));
    if (!added.length || !after.ownerUid) return;

    // One notification per actor/post pair. Repeated unlike/like cycles can
    // legitimately create another notification only after the previous one
    // has been delivered; the stable id prevents duplicate event retries.
    for (const actorUid of added) {
      if (actorUid === after.ownerUid) continue;
      const notificationId = `like_${event.params.postId}_${actorUid}`;
      const ref = db.collection('notifications').doc(notificationId);
      const existing = await ref.get();
      if (existing.exists) continue;
      await ref.set(notificationDoc({
        recipientId: after.ownerUid,
        type: 'like',
        title: 'إعجاب جديد',
        body: 'أحد المستخدمين أعجب ببلاغك',
        data: { type: 'post', postId: event.params.postId },
        dedupeKey: notificationId,
      }));
    }
  },
);

// When the report owner marks an item as returned or closes the report,
// everyone who showed interest gets a single useful update. This avoids
// leaving commenters and likers wondering whether help is still needed.
exports.createPostResolutionNotifications = onDocumentUpdated(
  { document: 'posts/{postId}', secrets: [oneSignalApiKey, oneSignalAppId] },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after || !after.ownerUid) return;

    const oldResolution = before.resolution || 'open';
    const newResolution = after.resolution || 'open';
    if (oldResolution === newResolution || newResolution === 'open') return;

    const comments = await db.collection(`posts/${event.params.postId}/comments`).get();
    const recipients = new Set([...(after.likedBy || []), ...comments.docs.map((doc) => doc.data().authorUid)]);
    recipients.delete(after.ownerUid);

    const isResolved = newResolution === 'resolved';
    const batch = db.batch();
    for (const uid of [...recipients].filter(Boolean).slice(0, 450)) {
      const notificationId = `resolution_${event.params.postId}_${newResolution}_${uid}`;
      const notificationRef = db.collection('notifications').doc(notificationId);
      // Firestore triggers are at-least-once. Never overwrite an already
      // delivered notification during a retry, or it could be marked unsent.
      const existing = await notificationRef.get();
      if (existing.exists) continue;
      batch.set(notificationRef, notificationDoc({
        recipientId: uid,
        type: 'post_update',
        title: isResolved ? 'تمت استعادة البلاغ' : 'تم إغلاق البلاغ',
        body: after.title || 'تم تحديث حالة بلاغ تفاعلت معه',
        data: { type: 'post', postId: event.params.postId, resolution: newResolution },
        dedupeKey: notificationId,
      }));
    }
    await batch.commit();
  },
);

exports.createPostNotifications = onDocumentCreated(
  { document: 'posts/{postId}', secrets: [oneSignalApiKey, oneSignalAppId] },
  async (event) => {
    const post = event.data?.data();
    if (!post?.ownerUid) return;

    let recipients = [];
    if (post.audience === 'specific') {
      recipients = (post.recipientUserIds || []).filter((uid) => uid !== post.ownerUid);
    } else if (post.audience === 'community' && post.communityId) {
      const members = await db.collection(`communities/${post.communityId}/members`).get();
      recipients = members.docs.map((doc) => doc.id).filter((uid) => uid !== post.ownerUid);
    }

    if (!recipients.length) return;
    const batch = db.batch();
    for (const uid of recipients.slice(0, 450)) {
      const ref = db.collection('notifications').doc(`post_${event.params.postId}_${uid}`);
      batch.set(ref, notificationDoc({
        recipientId: uid,
        type: post.audience === 'community' ? 'community_post' : 'post',
        title: 'بلاغ جديد',
        body: post.title || 'تم نشر بلاغ جديد',
        data: { type: 'post', postId: event.params.postId },
        dedupeKey: `post_${event.params.postId}_${uid}`,
      }));
    }
    await batch.commit();
  },
);

exports.deliverNotification = onDocumentCreated(
  { document: 'notifications/{notificationId}', secrets: [oneSignalApiKey, oneSignalAppId] },
  async (event) => {
    const ref = event.data?.ref;
    const notification = event.data?.data();
    if (!ref || !notification || notification.sent === true || !notification.recipientId) return;

    const lock = await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      const current = snap.data();
      if (!current || current.sent === true || current.sending === true) return false;
      tx.update(ref, { sending: true, sendingAt: FieldValue.serverTimestamp() });
      return true;
    });
    if (!lock) return;

    try {
      const result = await sendPush({
        recipientIds: [notification.recipientId],
        title: notification.title,
        body: notification.body,
        data: notification.data || {},
        notificationId: event.params.notificationId,
      });
      await ref.update({ sent: true, sending: false, sentAt: FieldValue.serverTimestamp(), providerResponse: result });
    } catch (error) {
      await ref.update({ sent: false, sending: false, attempts: FieldValue.increment(1), lastError: String(error).slice(0, 1000), failedAt: FieldValue.serverTimestamp() });
      throw error;
    }
  },
);
