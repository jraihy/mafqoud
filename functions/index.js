const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { logger } = require('firebase-functions');
const { checkEmailEligibility } = require('./emailEligibility');

initializeApp();
const db = getFirestore();
const messaging = getMessaging();

exports.checkEmailEligibility = checkEmailEligibility;

const EARTH_RADIUS_KM = 6371;

/**
 * Haversine distance between two lat/lng points, in kilometers.
 * Plain-JS on purpose — no geohashing library. At the scale a
 * lost-and-found community app runs at (this is an MVP, not a
 * billion-row system), scanning users who opted into nearby alerts
 * and computing distance in-memory is simpler, has fewer moving
 * parts to get wrong, and is easy to replace with geohash bucketing
 * later if the `users` collection ever gets large enough for that to
 * matter (documented in README_PHASE6.md).
 */
function distanceKm(lat1, lon1, lat2, lon2) {
  const toRad = (deg) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return EARTH_RADIUS_KM * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

/** Collects every fcmToken across a set of Firestore user docs. */
function collectTokens(userDocs) {
  const tokens = new Set();
  for (const doc of userDocs) {
    const data = doc.data();
    for (const token of data.fcmTokens || []) tokens.add(token);
  }
  return [...tokens];
}

async function sendToTokens(tokens, notification, data) {
  if (tokens.length === 0) return;
  // sendEachForMulticast caps at 500 tokens per call.
  for (let i = 0; i < tokens.length; i += 500) {
    const batch = tokens.slice(i, i + 500);
    try {
      const response = await messaging.sendEachForMulticast({
        tokens: batch,
        notification,
        data,
      });
      logger.info(`Sent ${response.successCount}/${batch.length} (${notification.title})`);
    } catch (error) {
      logger.error('sendEachForMulticast failed', error);
    }
  }
}

exports.onPostCreated = onDocumentCreated('posts/{postId}', async (event) => {
  const snapshot = event.data;
  if (!snapshot) return;
  const post = snapshot.data();
  const postId = event.params.postId;

  // MVP scope: only public posts trigger notifications. Community and
  // "specific members" posts have a much smaller, already-aware
  // audience and don't need the same discovery push.
  if (post.audience !== 'public') return;

  const keywords = Array.isArray(post.searchKeywords) ? post.searchKeywords.slice(0, 10) : [];
  const notifiedUids = new Set([post.ownerUid]);

  // ── 1. Match-making: opposite-status posts sharing keywords ──────
  if (keywords.length > 0) {
    const oppositeStatus = post.status === 'missing' ? 'found' : 'missing';
    const matchesSnap = await db
      .collection('posts')
      .where('audience', '==', 'public')
      .where('status', '==', oppositeStatus)
      .where('searchKeywords', 'array-contains-any', keywords)
      .limit(20)
      .get();

    const matchOwnerUids = [...new Set(matchesSnap.docs.map((d) => d.data().ownerUid))].filter(
      (uid) => uid && !notifiedUids.has(uid),
    );

    if (matchOwnerUids.length > 0) {
      const ownerDocs = await db.getAll(...matchOwnerUids.map((uid) => db.collection('users').doc(uid)));
      const tokens = collectTokens(ownerDocs.filter((d) => d.exists));
      await sendToTokens(
        tokens,
        {
          title: post.status === 'missing' ? 'قد يكون أحدهم بحث عمّا فقدته' : 'Someone may be looking for what you found',
          body: post.title || 'Mafqud',
        },
        { postId, type: 'match' },
      );
      matchOwnerUids.forEach((uid) => notifiedUids.add(uid));
    }
  }

  // ── 2. Nearby alerts ──────────────────────────────────────────────
  if (post.geoPoint) {
    const usersSnap = await db
      .collection('users')
      .where('nearbyAlertsEnabled', '==', true)
      .limit(500) // MVP-scale safety cap — see the note on distanceKm() above.
      .get();

    const nearbyDocs = usersSnap.docs.filter((doc) => {
      if (notifiedUids.has(doc.id)) return false;
      const data = doc.data();
      if (!data.homeGeoPoint) return false;
      const radiusKm = data.notifyRadiusKm || 10;
      const d = distanceKm(
        post.geoPoint.latitude,
        post.geoPoint.longitude,
        data.homeGeoPoint.latitude,
        data.homeGeoPoint.longitude,
      );
      return d <= radiusKm;
    });

    const tokens = collectTokens(nearbyDocs);
    await sendToTokens(
      tokens,
      {
        title: 'بلاغ جديد بالقرب منك',
        body: post.title || 'Mafqud',
      },
      { postId, type: 'nearby' },
    );
  }
});
