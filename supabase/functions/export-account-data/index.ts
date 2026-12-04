import { createClient } from 'npm:@supabase/supabase-js@2';
import { handlePreflight, jsonResponse } from '../_shared/cors.ts';

const SIGNED_URL_EXPIRES_IN_SECONDS = 900;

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
    console.error('Supabase export-account-data secrets are not configured.');
    return jsonResponse({ error: 'server_not_configured' }, 500);
  }

  const accessToken = authorization.slice('Bearer '.length);
  const userClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${accessToken}` } },
  });
  const {
    data: { user },
    error: userError,
  } = await userClient.auth.getUser(accessToken);
  if (userError || !user) {
    return jsonResponse({ error: 'unauthorized' }, 401);
  }

  const uid = user.id;
  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const [
    profileResult,
    postsResult,
    commentsResult,
    savedPostsResult,
    communitiesResult,
  ] = await Promise.all([
    adminClient.from('profiles').select('*').eq('id', uid).maybeSingle(),
    adminClient.from('posts').select('*').eq('owner_uid', uid),
    adminClient.from('comments').select('*').eq('author_uid', uid),
    adminClient.from('saved_posts').select('*').eq('uid', uid),
    adminClient.from('community_members').select('*').eq('uid', uid),
  ]);

  if (
    profileResult.error ||
    postsResult.error ||
    commentsResult.error ||
    savedPostsResult.error ||
    communitiesResult.error
  ) {
    console.error('Failed to export account database rows:', {
      profile: profileResult.error?.message,
      posts: postsResult.error?.message,
      comments: commentsResult.error?.message,
      savedPosts: savedPostsResult.error?.message,
      communities: communitiesResult.error?.message,
    });
    return jsonResponse({ error: 'export_failed' }, 500);
  }

  const bucket = adminClient.storage.from('mafqud-media');
  const mediaPaths = new Set<string>();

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
        console.warn(`Could not list ${prefix} during export:`, listError.message);
        break;
      }
      if (!data || data.length === 0) break;
      allEntries.push(...data);
      if (data.length < pageSize) break;
      offset += data.length;
    }
    return allEntries;
  };

  try {
    // Check legacy avatar path: user_avatars/${uid}.jpg
    const { data: legacyMatches, error: legacyError } = await bucket.list(
      'user_avatars',
      {
        limit: 10,
        search: `${uid}.jpg`,
      },
    );
    if (!legacyError && legacyMatches) {
      for (const entry of legacyMatches) {
        if (entry.name === `${uid}.jpg` && entry.id !== null) {
          mediaPaths.add(`user_avatars/${uid}.jpg`);
        }
      }
    }

    // List user_avatars/${uid}/...
    const avatarEntries = await listAll(`user_avatars/${uid}`);
    for (const entry of avatarEntries) {
      if (entry.name && entry.id !== null) {
        mediaPaths.add(`user_avatars/${uid}/${entry.name}`);
      }
    }

    // List post_images/${uid}/... (including nested post folders)
    const postEntries = await listAll(`post_images/${uid}`);
    for (const entry of postEntries) {
      if (!entry.name) continue;
      if (entry.id === null) {
        const nested = await listAll(`post_images/${uid}/${entry.name}`);
        for (const child of nested) {
          if (child.name && child.id !== null) {
            mediaPaths.add(`post_images/${uid}/${entry.name}/${child.name}`);
          }
        }
      } else {
        mediaPaths.add(`post_images/${uid}/${entry.name}`);
      }
    }
  } catch (storageError) {
    console.warn('Could not list all media files during export:', storageError);
  }

  const allPaths = Array.from(mediaPaths);
  const mediaDownloadLinks: Array<{
    path: string;
    signed_url: string;
    expires_in_seconds: number;
  }> = [];

  for (let i = 0; i < allPaths.length; i += 100) {
    const chunk = allPaths.slice(i, i + 100);
    const { data: signedBatch, error: signedError } = await bucket
      .createSignedUrls(chunk, SIGNED_URL_EXPIRES_IN_SECONDS);
    if (signedError || !signedBatch) {
      console.warn(
        'Could not create signed URLs for chunk during export:',
        signedError?.message,
      );
      continue;
    }
    for (const item of signedBatch) {
      if (item.path && item.signedUrl && !item.error) {
        mediaDownloadLinks.push({
          path: item.path,
          signed_url: item.signedUrl,
          expires_in_seconds: SIGNED_URL_EXPIRES_IN_SECONDS,
        });
      }
    }
  }

  const profile = profileResult.data;

  return jsonResponse({
    exported_at: new Date().toISOString(),
    account_status: profile?.account_status ?? 'active',
    ban_reason: profile?.ban_reason ?? '',
    deletion_scheduled_at: profile?.deletion_scheduled_at ?? null,
    profile: profile ?? null,
    posts: postsResult.data ?? [],
    comments: commentsResult.data ?? [],
    saved_posts: savedPostsResult.data ?? [],
    communities: communitiesResult.data ?? [],
    media_download_links: mediaDownloadLinks,
  });
});
