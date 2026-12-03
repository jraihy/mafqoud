import { createClient } from 'npm:@supabase/supabase-js@2';
import { handlePreflight, jsonResponse } from '../_shared/cors.ts';

Deno.serve(async (request) => {
  const preflight = handlePreflight(request);
  if (preflight) return preflight;
  if (request.method !== 'POST') {
    return jsonResponse({ error: 'method_not_allowed' }, 405);
  }

  const authorization = request.headers.get('Authorization');
  if (!authorization?.startsWith('Bearer ')) {
    return jsonResponse({ error: 'unauthorized' }, 401);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    console.error('Supabase account-deletion secrets are not configured.');
    return jsonResponse({ error: 'server_not_configured' }, 500);
  }

  const accessToken = authorization.slice('Bearer '.length);
  const userClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${accessToken}` } },
  });
  const { data: { user }, error: userError } = await userClient.auth.getUser(accessToken);
  if (userError || !user) {
    return jsonResponse({ error: 'unauthorized' }, 401);
  }

  const RECENT_LOGIN_WINDOW_MS = 15 * 60 * 1000;
  const lastSignInMs = user.last_sign_in_at
    ? Date.parse(user.last_sign_in_at)
    : Number.NaN;
  if (
    !Number.isFinite(lastSignInMs) ||
    Date.now() - lastSignInMs > RECENT_LOGIN_WINDOW_MS
  ) {
    return jsonResponse({ error: 'requires_recent_login' }, 401);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { error } = await adminClient.auth.admin.deleteUser(user.id);
  if (error) {
    console.error('Supabase account deletion failed:', error.message);
    return jsonResponse({ error: 'account_deletion_failed' }, 500);
  }

  // Best-effort purge of user-owned storage objects after deleting the auth user
  try {
    const bucket = adminClient.storage.from('mafqud-media');
    const pathsToRemove: string[] = [`user_avatars/${user.id}.jpg`];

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
          console.warn(`Could not list ${prefix} during deletion:`, listError.message);
          break;
        }
        if (!data || data.length === 0) break;
        allEntries.push(...data);
        if (data.length < pageSize) break;
        offset += data.length;
      }
      return allEntries;
    };

    const avatarEntries = await listAll(`user_avatars/${user.id}`);
    for (const entry of avatarEntries) {
      if (entry.name && entry.id !== null) {
        pathsToRemove.push(`user_avatars/${user.id}/${entry.name}`);
      }
    }

    const postEntries = await listAll(`post_images/${user.id}`);
    for (const entry of postEntries) {
      if (!entry.name) continue;
      if (entry.id === null) {
        const nested = await listAll(`post_images/${user.id}/${entry.name}`);
        for (const child of nested) {
          if (child.name && child.id !== null) {
            pathsToRemove.push(`post_images/${user.id}/${entry.name}/${child.name}`);
          }
        }
      } else {
        pathsToRemove.push(`post_images/${user.id}/${entry.name}`);
      }
    }

    for (let i = 0; i < pathsToRemove.length; i += 100) {
      const chunk = pathsToRemove.slice(i, i + 100);
      const { error: removeError } = await bucket.remove(chunk);
      if (removeError) {
        console.warn('Could not remove user media chunk:', removeError.message);
      }
    }
  } catch (storageError) {
    console.warn('Best-effort media cleanup failed:', storageError);
  }

  return jsonResponse({ deleted: true });
});
