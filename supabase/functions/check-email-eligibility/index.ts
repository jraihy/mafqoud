import { handlePreflight, jsonResponse } from '../_shared/cors.ts';

const domainListUrl =
  'https://disposable.github.io/disposable-email-domains/domains.txt';
const cacheDurationMs = 24 * 60 * 60 * 1000;
const fallbackDomains = new Set([
  'mailinator.com',
  '10minutemail.com',
  'guerrillamail.com',
  'yopmail.com',
  'tempmail.com',
  'temp-mail.org',
  'trashmail.com',
  'throwawaymail.com',
  'sharklasers.com',
  'dispostable.com',
  'getnada.com',
  'moakt.com',
  'maildrop.cc',
  'fakeinbox.com',
  'spamgourmet.com',
  'mytemp.email',
  'discard.email',
  'mailnesia.com',
  'mohmal.com',
  'emailondeck.com',
  'guerrillamail.info',
  '33mail.com',
  'mintemail.com',
  'tempinbox.com',
]);

let domainCache: { domains: Set<string>; fetchedAt: number } | null = null;

async function getDisposableDomains(): Promise<Set<string>> {
  if (domainCache && Date.now() - domainCache.fetchedAt < cacheDurationMs) {
    return domainCache.domains;
  }
  try {
    const response = await fetch(domainListUrl, {
      signal: AbortSignal.timeout(8000),
    });
    if (!response.ok) throw new Error(`domain list returned ${response.status}`);
    const domains = new Set(
      (await response.text())
        .split('\n')
        .map((domain) => domain.trim().toLowerCase())
        .filter((domain) => domain.length > 0 && !domain.startsWith('#')),
    );
    domainCache = { domains, fetchedAt: Date.now() };
    return domains;
  } catch (error) {
    console.warn('Disposable-domain list unavailable; using fallback list.', error);
    return fallbackDomains;
  }
}

async function hasMxRecord(domain: string): Promise<boolean> {
  try {
    const response = await fetch(
      `https://dns.google/resolve?name=${encodeURIComponent(domain)}&type=MX`,
      { signal: AbortSignal.timeout(5000) },
    );
    if (!response.ok) return false;
    const result = await response.json();
    return result.Status === 0 && Array.isArray(result.Answer) &&
      result.Answer.some((record: { type?: number }) => record.type === 15);
  } catch (error) {
    console.warn('MX record lookup failed:', error);
    return false;
  }
}

Deno.serve(async (request) => {
  const preflight = handlePreflight(request);
  if (preflight) return preflight;
  if (request.method !== 'POST') {
    return jsonResponse({ error: 'method_not_allowed' }, 405);
  }

  let body: { email?: unknown } | null;
  try {
    body = await request.json();
  } catch {
    return jsonResponse({ error: 'invalid_json' }, 400);
  }
  const rawEmail = body?.email;
  if (typeof rawEmail !== 'string') {
    return jsonResponse({ eligible: false, reason: 'invalid-email' });
  }

  const email = rawEmail.trim().toLowerCase();
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
    return jsonResponse({ eligible: false, reason: 'invalid-email' });
  }
  const domain = email.split('@')[1];
  const disposable = await getDisposableDomains();
  if (disposable.has(domain) || fallbackDomains.has(domain)) {
    return jsonResponse({ eligible: false, reason: 'disposable-email' });
  }
  if (!(await hasMxRecord(domain))) {
    return jsonResponse({ eligible: false, reason: 'invalid-domain' });
  }
  return jsonResponse({ eligible: true });
});
