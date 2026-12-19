import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

type NotificationRecipient = {
  id: string;
  user_id: string;
};

type PublicPostContext = {
  id: string;
  owner_uid: string;
  latitude: number | null;
  longitude: number | null;
};

const pageSize = 1000;

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function timingSafeEqual(a: string, b: string): Promise<boolean> {
  const encoder = new TextEncoder();
  const [hashA, hashB] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoder.encode(a)),
    crypto.subtle.digest("SHA-256", encoder.encode(b)),
  ]);
  const bytesA = new Uint8Array(hashA);
  const bytesB = new Uint8Array(hashB);
  let diff = 0;
  for (let i = 0; i < bytesA.length; i++) {
    diff |= bytesA[i] ^ bytesB[i];
  }
  return diff === 0;
}

function haversineKm(
  lat1: number,
  lon1: number,
  lat2: number,
  lon2: number,
): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a = Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 6371 * 2 * Math.asin(Math.sqrt(Math.min(1, Math.max(0, a))));
}

async function fetchBlockedUserIds(
  client: SupabaseClient,
  ownerUid: string,
): Promise<Set<string>> {
  const blocked = new Set<string>();
  const { data, error } = await client
    .from("blocked_users")
    .select("uid, blocked_uid")
    .or(`uid.eq.${ownerUid},blocked_uid.eq.${ownerUid}`);
  if (error) throw error;
  for (const row of data ?? []) {
    if (row.uid === ownerUid && row.blocked_uid) blocked.add(row.blocked_uid);
    if (row.blocked_uid === ownerUid && row.uid) blocked.add(row.uid);
  }
  return blocked;
}

async function fetchNearbyNotifiedUserIds(
  client: SupabaseClient,
  postId: string,
): Promise<Set<string>> {
  const notified = new Set<string>();
  const { data, error } = await client
    .from("notifications")
    .select("user_id")
    .eq("report_id", postId)
    .like("id", `nearby_${postId}_%`);
  if (error) throw error;
  for (const row of data ?? []) {
    if (row.user_id) notified.add(row.user_id);
  }
  return notified;
}

async function fetchPublicRecipientIds(
  client: SupabaseClient,
  post: PublicPostContext,
  blockedIds: Set<string>,
): Promise<string[]> {
  const alreadyNearbyNotified = await fetchNearbyNotifiedUserIds(client, post.id);
  const hasPostCoords = typeof post.latitude === "number" &&
    typeof post.longitude === "number" &&
    post.latitude >= -90 && post.latitude <= 90 &&
    post.longitude >= -180 && post.longitude <= 180;
  const ids: string[] = [];

  for (let offset = 0;; offset += pageSize) {
    const { data, error } = await client
      .from("profiles")
      .select("id, home_latitude, home_longitude, notify_radius_km")
      .eq("nearby_alerts_enabled", true)
      .order("id")
      .range(offset, offset + pageSize - 1);
    if (error) throw error;

    for (const profile of data ?? []) {
      const uid = profile.id as string;
      if (uid === post.owner_uid || blockedIds.has(uid) || alreadyNearbyNotified.has(uid)) {
        continue;
      }
      if (
        hasPostCoords &&
        typeof profile.home_latitude === "number" &&
        typeof profile.home_longitude === "number"
      ) {
        const radiusKm = typeof profile.notify_radius_km === "number"
          ? profile.notify_radius_km
          : 10;
        const dist = haversineKm(
          post.latitude!,
          post.longitude!,
          profile.home_latitude,
          profile.home_longitude,
        );
        if (dist > radiusKm) continue;
      }
      ids.push(uid);
    }
    if (!data || data.length < pageSize) return ids;
  }
}

async function fetchCommunityRecipientIds(
  client: SupabaseClient,
  communityId: string,
): Promise<string[]> {
  const ids: string[] = [];

  for (let offset = 0;; offset += pageSize) {
    const { data, error } = await client
      .from("community_members")
      .select("uid")
      .eq("community_id", communityId)
      .order("uid")
      .range(offset, offset + pageSize - 1);
    if (error) throw error;

    ids.push(...(data ?? []).map((member) => member.uid));
    if (!data || data.length < pageSize) return ids;
  }
}

function splitIntoChunks<T>(items: T[], size: number): T[][] {
  const chunks: T[][] = [];
  for (let index = 0; index < items.length; index += size) {
    chunks.push(items.slice(index, index + size));
  }
  return chunks;
}

async function recordFailure(
  client: SupabaseClient,
  notificationIds: string[],
  message: string,
): Promise<void> {
  const { error } = await client
    .from("notifications")
    .update({
      sent: false,
      sending: false,
      last_error: message.slice(0, 1000),
    })
    .in("id", notificationIds);
  if (error) {
    console.error("Could not record OneSignal failure:", error.message);
  }
}

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return jsonResponse({ error: "method_not_allowed" }, 405);
  }

  const webhookSecret = Deno.env.get("NOTIFICATION_WEBHOOK_SECRET");
  const providedSecret = request.headers.get("x-notification-secret");
  if (
    !webhookSecret ||
    !providedSecret ||
    !(await timingSafeEqual(providedSecret, webhookSecret))
  ) {
    return jsonResponse({ error: "unauthorized" }, 401);
  }

  let payload: { post_id?: unknown } | null;
  try {
    payload = await request.json();
  } catch {
    return jsonResponse({ error: "invalid_json" }, 400);
  }

  const postId = payload?.post_id;
  if (typeof postId !== "string" || postId.trim().length === 0) {
    return jsonResponse({ error: "invalid_post_id" }, 400);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    console.error("Supabase service credentials are not configured.");
    return jsonResponse({ error: "server_not_configured" }, 500);
  }

  const client = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: post, error: postError } = await client
    .from("posts")
    .select(
      "id, owner_uid, title, reporter_name, status, audience, community_id, recipient_user_ids, latitude, longitude",
    )
    .eq("id", postId)
    .maybeSingle();
  if (postError) {
    console.error("Could not load post for notification:", postError.message);
    return jsonResponse({ error: "post_lookup_failed" }, 500);
  }
  if (!post) return jsonResponse({ error: "post_not_found" }, 404);
  if (post.status !== "missing" && post.status !== "found") {
    console.error("Post has an unsupported status:", post.status);
    return jsonResponse({ error: "unsupported_post_status" }, 422);
  }

  let recipientIds: string[];
  let blockedIds: Set<string>;
  try {
    blockedIds = await fetchBlockedUserIds(client, post.owner_uid);
    if (post.audience === "specific") {
      recipientIds = post.recipient_user_ids ?? [];
    } else if (post.audience === "community") {
      if (!post.community_id) {
        return jsonResponse({ error: "community_id_missing" }, 422);
      }
      recipientIds = await fetchCommunityRecipientIds(
        client,
        post.community_id,
      );
    } else if (post.audience === "public") {
      recipientIds = await fetchPublicRecipientIds(client, post, blockedIds);
    } else {
      return jsonResponse({ error: "unsupported_post_audience" }, 422);
    }
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.error("Could not resolve post notification recipients:", message);
    return jsonResponse({ error: "recipient_lookup_failed" }, 500);
  }

  recipientIds = [...new Set(recipientIds)].filter((id) =>
    id !== post.owner_uid && !blockedIds.has(id)
  );
  if (recipientIds.length === 0) {
    return jsonResponse({ recipients: 0, sent: 0 });
  }

  const { data: author, error: authorError } = await client
    .from("profiles")
    .select("full_name")
    .eq("id", post.owner_uid)
    .maybeSingle();
  if (authorError) {
    console.error("Could not load post author name:", authorError.message);
  }
  const authorName = author?.full_name?.trim() || post.reporter_name.trim() ||
    "مستخدم";
  const isMissing = post.status === "missing";
  const isAnnouncement = post.status === "announcement";
  const titleAr = isAnnouncement
    ? "منشور إداري جديد"
    : isMissing
    ? "بلاغ مفقود جديد"
    : "بلاغ عن شيء تم العثور عليه";
  const titleEn = isAnnouncement
    ? "New admin post"
    : isMissing
    ? "New missing report"
    : "New found report";
  const bodyAr = isAnnouncement
    ? `${authorName} نشر منشورًا إداريًا: ${post.title}`
    : isMissing
    ? `${authorName} نشر بلاغًا عن مفقود: ${post.title}`
    : `${authorName} نشر بلاغًا عن شيء تم العثور عليه: ${post.title}`;
  const bodyEn = isAnnouncement
    ? `${authorName} published an admin post: ${post.title}`
    : isMissing
    ? `${authorName} posted a missing report: ${post.title}`
    : `${authorName} posted a found report: ${post.title}`;
  const notificationType = post.audience === "community"
    ? "community_post"
    : "post";
  const oneSignalAppId = Deno.env.get("ONESIGNAL_APP_ID");
  const oneSignalApiKey = Deno.env.get("ONESIGNAL_REST_API_KEY") ??
    Deno.env.get("ONESIGNAL_API_KEY");
  let sentCount = 0;
  let failedCount = 0;

  for (const recipientChunk of splitIntoChunks(recipientIds, pageSize)) {
    const rows = recipientChunk.map((userId) => {
      const id = `post_${post.id}_${userId}`;
      return {
        id,
        user_id: userId,
        type: notificationType,
        title: titleAr,
        body: bodyAr,
        report_id: post.id,
        data: {
          type: "post",
          post_id: post.id,
          source: "notify-new-post",
        },
        dedupe_key: id,
      };
    });

    const { error: insertError } = await client
      .from("notifications")
      .upsert(rows, { onConflict: "dedupe_key", ignoreDuplicates: true });
    if (insertError) {
      console.error(
        "Could not create in-app post notifications:",
        insertError.message,
      );
      failedCount += recipientChunk.length;
      continue;
    }

    const { data: claimed, error: claimError } = await client.rpc(
      "claim_post_notifications",
      { p_ids: rows.map((row) => row.id) },
    );
    if (claimError) {
      console.error("Could not claim post notifications:", claimError.message);
      failedCount += recipientChunk.length;
      continue;
    }
    const claimedRows = (claimed ?? []) as NotificationRecipient[];
    if (claimedRows.length === 0) continue;

    const notificationIds = claimedRows.map((row) => row.id);
    if (!oneSignalAppId || !oneSignalApiKey) {
      const message = "OneSignal secrets are not configured.";
      console.error(message);
      await recordFailure(client, notificationIds, message);
      failedCount += claimedRows.length;
      continue;
    }

    try {
      const response = await fetch("https://api.onesignal.com/notifications", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Key ${oneSignalApiKey}`,
        },
        body: JSON.stringify({
          app_id: oneSignalAppId,
          include_aliases: {
            external_id: claimedRows.map((row) => row.user_id),
          },
          target_channel: "push",
          headings: { ar: titleAr, en: titleEn },
          contents: { ar: bodyAr, en: bodyEn },
          data: { type: "post", post_id: post.id },
        }),
        signal: AbortSignal.timeout(10000),
      });
      const responseText = await response.text();
      if (!response.ok) {
        throw new Error(`OneSignal ${response.status}: ${responseText}`);
      }

      let providerResponse: unknown = {};
      if (responseText) {
        try {
          providerResponse = JSON.parse(responseText);
        } catch {
          console.error("OneSignal returned a non-JSON success response.");
          providerResponse = { response: responseText };
        }
      }

      const { error: updateError } = await client
        .from("notifications")
        .update({
          sent: true,
          sending: false,
          sent_at: new Date().toISOString(),
          provider_response: providerResponse,
        })
        .in("id", notificationIds);
      if (updateError) throw updateError;
      sentCount += claimedRows.length;
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      console.error("Post push delivery failed:", message);
      await recordFailure(client, notificationIds, message);
      failedCount += claimedRows.length;
    }
  }

  return jsonResponse(
    { recipients: recipientIds.length, sent: sentCount, failed: failedCount },
    failedCount > 0 ? 502 : 200,
  );
});
