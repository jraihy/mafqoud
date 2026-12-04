import { createClient } from 'npm:@supabase/supabase-js@2';
import { handlePreflight, jsonResponse } from '../_shared/cors.ts';

function constantTimeEquals(a: string, b: string): boolean {
  const encoder = new TextEncoder();
  const aBytes = encoder.encode(a);
  const bBytes = encoder.encode(b);
  const maxLen = Math.max(aBytes.length, bBytes.length);
  let diff = aBytes.length ^ bBytes.length;
  for (let i = 0; i < maxLen; i++) {
    diff |= (aBytes[i] ?? 0) ^ (bBytes[i] ?? 0);
  }
  return diff === 0;
}

Deno.serve(async (request) => {
  const preflight = handlePreflight(request);
  if (preflight) return preflight;
  if (request.method !== 'POST') {
    return jsonResponse({ error: 'method_not_allowed' }, 405);
  }

  const cronSecret = Deno.env.get('CRON_SECRET');
  const authorization = request.headers.get('Authorization');
  if (
    !cronSecret ||
    !authorization?.startsWith('Bearer ') ||
    !constantTimeEquals(authorization.slice('Bearer '.length), cronSecret)
  ) {
    return jsonResponse({ error: 'unauthorized' }, 401);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !serviceRoleKey) {
    console.error('Supabase purge-banned-accounts secrets are not configured.');
    return jsonResponse({ error: 'server_not_configured' }, 500);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const nowIso = new Date().toISOString();
  const { data: dueProfiles, error: queryError } = await adminClient
    .from('profiles')
    .select('id')
    .eq('account_status', 'banned_grace')
    .lte('deletion_scheduled_at', nowIso)
    .limit(100);

  if (queryError) {
    console.error('Failed to query due banned accounts:', queryError.message);
    return jsonResponse({ error: 'query_failed' }, 500);
  }

  const bucket = adminClient.storage.from('mafqud-media');

  const listAll = async (prefix: string) => {
    const pageSize = 1000;
    const allEntries: Array<{ name?: string; id: string | null }> = [];
    let offset = 0;
    while (true) {
      const { data, error: listError } = await bucket.list(prefix, {
        limit: pageSize,
        offset,
      });
      if (listError) {
        console.warn(`Could not list ${prefix} during purge:`, listError.message);
        break;
      }
      if (!data || data.length === 0) break;
      allEntries.push(...data);
      if (data.length < pageSize) break;
      offset += data.length;
    }
    return allEntries;
  };

  let purged = 0;
  const failed: string[] = [];

  for (const row of dueProfiles ?? []) {
    const uid = row.id as string;
    const { error: deleteError } = await adminClient.auth.admin.deleteUser(uid);
    if (deleteError) {
      console.error(`Failed to delete auth user ${uid}:`, deleteError.message);
      failed.push(uid);
      continue;
    }

    purged += 1;

    // Only purge storage objects after auth user deletion succeeds
    try {
      const pathsToRemove: string[] = [`user_avatars/${uid}.jpg`];

      const avatarEntries = await listAll(`user_avatars/${uid}`);
      for (const entry of avatarEntries) {
        if (entry.name && entry.id !== null) {
          pathsToRemove.push(`user_avatars/${uid}/${entry.name}`);
        }
      }

      const postEntries = await listAll(`post_images/${uid}`);
      for (const entry of postEntries) {
        if (!entry.name) continue;
        if (entry.id === null) {
          const nested = await listAll(`post_images/${uid}/${entry.name}`);
          for (const child of nested) {
            if (child.name && child.id !== null) {
              pathsToRemove.push(`post_images/${uid}/${entry.name}/${child.name}`);
            }
          }
        } else {
          pathsToRemove.push(`post_images/${uid}/${entry.name}`);
        }
      }

      for (let i = 0; i < pathsToRemove.length; i += 100) {
        const chunk = pathsToRemove.slice(i, i + 100);
        const { error: removeError } = await bucket.remove(chunk);
        if (removeError) {
          console.warn(
            `Could not remove media chunk for ${uid}:`,
            removeError.message,
          );
        }
      }
    } catch (storageError) {
      console.warn(`Best-effort storage purge failed for ${uid}:`, storageError);
    }
  }

  return jsonResponse({ purged, failed });
});
