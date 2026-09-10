const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { isDisposableDomain, hasValidMxRecord } = require('./disposableDomains');

function normalizeEmail(email) {
  if (typeof email !== 'string') throw new HttpsError('invalid-argument', 'Email is required.');
  const trimmed = email.trim().toLowerCase();
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(trimmed)) {
    throw new HttpsError('invalid-argument', 'That email address looks invalid.');
  }
  return trimmed;
}

/**
 * Called by the client during registration, BEFORE
 * `createUserWithEmailAndPassword`. Rejects known disposable/temporary
 * domains and domains with no mail server at all.
 *
 * Note on enforcement: this is invoked by the client, not a Firebase
 * Auth blocking function — a modified client could in principle skip
 * calling it. Real server-side enforcement (a `beforeUserCreated`
 * blocking trigger) requires upgrading the project to Identity
 * Platform, which is a bigger infrastructure step than this app needs
 * for an MVP; this callable is a deliberate, documented trade-off
 * (see README_PHASE7.md) rather than a gap nobody decided on.
 */
const checkEmailEligibility = onCall(async (request) => {
  const email = normalizeEmail(request.data?.email);
  const domain = email.split('@')[1];

  if (await isDisposableDomain(domain)) {
    throw new HttpsError('failed-precondition', 'Temporary/disposable email addresses are not allowed.', { reason: 'disposable-email' });
  }
  if (!(await hasValidMxRecord(domain))) {
    throw new HttpsError('failed-precondition', 'This email domain cannot receive mail.', { reason: 'invalid-domain' });
  }

  return { eligible: true };
});

module.exports = { checkEmailEligibility };
