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

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Best-effort purge of user-owned storage objects before deleting the auth user
  try {
    const bucket = adminClient.storage.from('mafqud-media');
    const pathsToRemove: string[] = [`user_avatars/${user.id}.jpg`];

    const { data: postEntries, error: listError } = await bucket.list(
      `post_images/${user.id}`,
      { limit: 1000 },
    );
    if (listError) {
      console.warn('Could not list user post images during deletion:', listError.message);
    } else if (postEntries && postEntries.length > 0) {
      for (const entry of postEntries) {
        if (!entry.name) continue;
        if (entry.id === null) {
          const { data: nested, error: nestedError } = await bucket.list(
            `post_images/${user.id}/${entry.name}`,
            { limit: 1000 },
          );
          if (nestedError) {
            console.warn('Could not list nested post images:', nestedError.message);
            continue;
          }
          for (const child of nested ?? []) {
            if (child.name) {
              pathsToRemove.push(`post_images/${user.id}/${entry.name}/${child.name}`);
            }
          }
        } else {
          pathsToRemove.push(`post_images/${user.id}/${entry.name}`);
        }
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

  const { error } = await adminClient.auth.admin.deleteUser(user.id);
  if (error) {
    console.error('Supabase account deletion failed:', error.message);
    return jsonResponse({ error: 'account_deletion_failed' }, 500);
  }

  return jsonResponse({ deleted: true });
});
