/**
 * Praylog — Firebase Cloud Functions
 *
 * Deploy: firebase deploy --only functions
 *
 * Dependencies (functions/package.json):
 *   "firebase-admin": "^12.0.0"
 *   "firebase-functions": "^4.9.0"
 */

const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { onSchedule }         = require('firebase-functions/v2/scheduler');
const { initializeApp }      = require('firebase-admin/app');
const { getFirestore }       = require('firebase-admin/firestore');
const { getMessaging }       = require('firebase-admin/messaging');

initializeApp();
const db  = getFirestore();
const fcm = getMessaging();

// ─── 1. Notify subscribers when a prayer is marked answered ──────────────────
exports.onPrayerAnswered = onDocumentUpdated('prayers/{prayerId}', async (event) => {
  const before = event.data.before.data();
  const after  = event.data.after.data();

  // Only trigger when status changes to 'answered'
  if (before.status === 'answered' || after.status !== 'answered') return;

  const subscribers = after.subscribers ?? [];
  if (subscribers.length === 0) return;

  // Fetch FCM tokens for all subscribers
  const tokenPromises = subscribers.map(uid =>
    db.collection('users').doc(uid).get().then(doc => doc.data()?.fcmToken)
  );
  const tokens = (await Promise.all(tokenPromises)).filter(Boolean);
  if (tokens.length === 0) return;

  // Send multicast notification
  await fcm.sendEachForMulticast({
    tokens,
    notification: {
      title: '🎉 Prayer Answered!',
      body: `"${after.title}" has been answered. Read the testimony!`,
    },
    data: {
      type: 'prayerAnswered',
      prayerId: event.params.prayerId,
    },
    android: {
      notification: { color: '#C9A84C', channelId: 'praylog_channel' },
    },
    apns: {
      payload: { aps: { badge: 1, sound: 'default' } },
    },
  });

  console.log(`Notified ${tokens.length} subscribers for prayer ${event.params.prayerId}`);
});

// ─── 2. Daily reminder — PUSH prayers with no recent log ─────────────────────
exports.dailyPushReminder = onSchedule('every day 08:00', async () => {
  const twoDaysAgo = new Date(Date.now() - 2 * 24 * 60 * 60 * 1000);

  // Find PUSH prayers that haven't been prayed in 2 days
  const snap = await db.collection('prayers')
    .where('duration', '==', 'push')
    .where('status', 'in', ['open', 'ongoing'])
    .get();

  const toNotify = snap.docs.filter(doc => {
    const data = doc.data();
    const log  = data.prayerLog ?? [];
    if (log.length === 0) return true;
    const lastDate = log[log.length - 1].date.toDate();
    return lastDate < twoDaysAgo;
  });

  for (const doc of toNotify) {
    const data = doc.data();
    const userDoc = await db.collection('users').doc(data.userId).get();
    const token = userDoc.data()?.fcmToken;
    if (!token) continue;

    await fcm.send({
      token,
      notification: {
        title: '🔥 Keep pushing in prayer',
        body: `Don't stop praying for "${data.title}"`,
      },
      data: { type: 'pushReminder', prayerId: doc.id },
    });
  }

  console.log(`Sent PUSH reminders for ${toNotify.length} prayers`);
});

// ─── 3. Increment user prayer count on new prayer ────────────────────────────
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { FieldValue } = require('firebase-admin/firestore');

exports.onPrayerCreated = onDocumentCreated('prayers/{prayerId}', async (event) => {
  const data = event.data.data();
  await db.collection('users').doc(data.userId).update({
    prayerCount: FieldValue.increment(1),
  });
});
