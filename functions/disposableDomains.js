const dns = require('node:dns').promises;
const { getFirestore } = require('firebase-admin/firestore');
const { logger } = require('firebase-functions');

// Actively-maintained, daily-updated public list (250k+ domains at time
// of writing). See https://github.com/disposable/disposable-email-domains
const DOMAIN_LIST_URL = 'https://disposable.github.io/disposable-email-domains/domains.txt';
const CACHE_TTL_MS = 24 * 60 * 60 * 1000; // 24h — this list changes daily upstream
const CACHE_DOC = 'config/disposableDomainsCache';

// Small hardcoded fallback covering the most common/well-known
// disposable services, used ONLY if both the live fetch and the
// Firestore-cached copy are unavailable (e.g. first deploy, or the
// upstream source is briefly down) — better than failing open entirely.
const FALLBACK_DOMAINS = new Set([
  'mailinator.com', '10minutemail.com', 'guerrillamail.com', 'yopmail.com',
  'tempmail.com', 'temp-mail.org', 'trashmail.com', 'throwawaymail.com',
  'sharklasers.com', 'dispostable.com', 'getnada.com', 'moakt.com',
  'maildrop.cc', 'fakeinbox.com', 'spamgourmet.com', 'mytemp.email',
  'discard.email', 'mailnesia.com', 'mohmal.com', 'emailondeck.com',
  'guerrillamail.info', '33mail.com', 'mintemail.com', 'tempinbox.com',
]);

/** In-memory cache — persists across warm invocations of the same
 * Cloud Function instance, avoiding a refetch on every single call. */
let memoryCache = { domains: null, fetchedAt: 0 };

async function fetchRemoteList() {
  const response = await fetch(DOMAIN_LIST_URL, { signal: AbortSignal.timeout(8000) });
  if (!response.ok) throw new Error(`domains.txt fetch failed: ${response.status}`);
  const text = await response.text();
  return text
    .split('\n')
    .map((line) => line.trim().toLowerCase())
    .filter((line) => line.length > 0 && !line.startsWith('#'));
}

async function getDisposableDomainSet() {
  const now = Date.now();
  if (memoryCache.domains && now - memoryCache.fetchedAt < CACHE_TTL_MS) {
    return memoryCache.domains;
  }

  const db = getFirestore();

  try {
    const list = await fetchRemoteList();
    const domainSet = new Set(list);
    memoryCache = { domains: domainSet, fetchedAt: now };
    // Best-effort cache to Firestore so a cold-started instance (or one
    // hitting a temporary network blip) has a recent fallback instead
    // of the small hardcoded list.
    db.doc(CACHE_DOC).set({ domains: list, updatedAt: now }).catch((e) => logger.warn('cache write failed', e));
    return domainSet;
  } catch (error) {
    logger.warn('Live disposable-domain fetch failed, trying Firestore cache', error);
  }

  try {
    const cached = await db.doc(CACHE_DOC).get();
    if (cached.exists) {
      const domainSet = new Set(cached.data().domains || []);
      memoryCache = { domains: domainSet, fetchedAt: now };
      return domainSet;
    }
  } catch (error) {
    logger.warn('Firestore cache read failed', error);
  }

  logger.warn('Falling back to the small hardcoded disposable-domain list');
  return FALLBACK_DOMAINS;
}

async function isDisposableDomain(domain) {
  const normalized = domain.trim().toLowerCase();
  const domainSet = await getDisposableDomainSet();
  return domainSet.has(normalized) || FALLBACK_DOMAINS.has(normalized);
}

/** A domain with no mail server can't actually receive the OTP email —
 * treat it the same as disposable/invalid rather than let a typo'd or
 * fabricated domain through. */
async function hasValidMxRecord(domain) {
  try {
    const records = await dns.resolveMx(domain);
    return records.length > 0;
  } catch (_error) {
    return false;
  }
}

module.exports = { isDisposableDomain, hasValidMxRecord };
