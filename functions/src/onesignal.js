const { defineSecret } = require('firebase-functions/params');

const oneSignalApiKey = defineSecret('ONESIGNAL_API_KEY');
const oneSignalAppId = defineSecret('ONESIGNAL_APP_ID');

async function sendPush({ recipientIds, title, body, data, notificationId }) {
  const ids = [...new Set((recipientIds || []).filter(Boolean))];
  if (!ids.length) return { skipped: true, reason: 'no_recipients' };

  const response = await fetch('https://api.onesignal.com/notifications', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Key ${oneSignalApiKey.value()}`,
    },
    body: JSON.stringify({
      app_id: oneSignalAppId.value(),
      target_channel: 'push',
      include_aliases: { external_id: ids },
      headings: { en: title, ar: title },
      contents: { en: body, ar: body },
      data: { ...data, notificationId },
    }),
  });

  const text = await response.text();
  if (!response.ok) {
    throw new Error(`OneSignal ${response.status}: ${text}`);
  }
  return text ? JSON.parse(text) : {};
}

module.exports = { oneSignalApiKey, oneSignalAppId, sendPush };
