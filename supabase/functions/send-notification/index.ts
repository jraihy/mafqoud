import { createClient } from "npm:@supabase/supabase-js@2";

type NotificationRecord = {
  id: string;
  user_id: string;
  title: string;
  body: string;
  data: Record<string, unknown> | null;
  sent: boolean;
};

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

  let body: {
    type?: string;
    table?: string;
    record?: { id?: unknown; data?: Record<string, unknown> | null };
  } | null;
  try {
    body = await request.json();
  } catch {
    return jsonResponse({ error: "invalid_json" }, 400);
  }
  const notificationId = typeof body?.record?.id === "string"
    ? body.record.id.trim()
    : "";
  if (
    body?.type !== "INSERT" || body?.table !== "notifications" ||
    !notificationId
  ) {
    return jsonResponse({ error: "invalid_webhook_payload" }, 400);
  }
  if (body?.record?.data?.source === "notify-new-post") {
    return jsonResponse({ skipped: true, reason: "post_push_sent_in_batch" });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const oneSignalAppId = Deno.env.get("ONESIGNAL_APP_ID");
  const oneSignalApiKey = Deno.env.get("ONESIGNAL_REST_API_KEY") ??
    Deno.env.get("ONESIGNAL_API_KEY");
  if (!supabaseUrl || !serviceRoleKey || !oneSignalAppId || !oneSignalApiKey) {
    console.error("Notification delivery secrets are not configured.");
    return jsonResponse({ error: "server_not_configured" }, 500);
  }

  const client = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: claimed, error: claimError } = await client.rpc(
    "claim_notification",
    { p_id: notificationId },
  );
  if (claimError) {
    console.error("Failed to claim notification:", claimError.message);
    return jsonResponse({ error: "claim_failed" }, 500);
  }
  if (claimed !== true) return jsonResponse({ skipped: true });

  const { data: dbNotification, error: lookupError } = await client
    .from("notifications")
    .select("id, user_id, title, body, data, sent")
    .eq("id", notificationId)
    .maybeSingle();
  if (lookupError || !dbNotification) {
    const message = lookupError?.message ?? "notification_not_found";
    console.error("Failed to reload claimed notification:", message);
    await client.rpc("fail_notification", {
      p_id: notificationId,
      p_error: message,
    });
    return jsonResponse({ error: "notification_lookup_failed" }, 500);
  }

  const notification = dbNotification as NotificationRecord;
  if (notification.data?.source === "notify-new-post") {
    await client.from("notifications").update({
      sending: false,
      sending_at: null,
    }).eq("id", notification.id);
    return jsonResponse({ skipped: true, reason: "post_push_sent_in_batch" });
  }
  if (notification.sent || !notification.user_id) {
    await client.from("notifications").update({
      sending: false,
      sending_at: null,
    }).eq("id", notification.id);
    return jsonResponse({ skipped: true });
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
        target_channel: "push",
        include_aliases: { external_id: [notification.user_id] },
        headings: { en: notification.title, ar: notification.title },
        contents: { en: notification.body, ar: notification.body },
        data: { ...(notification.data ?? {}), notificationId: notification.id },
      }),
      signal: AbortSignal.timeout(10000),
    });
    const text = await response.text();
    if (!response.ok) throw new Error(`OneSignal ${response.status}: ${text}`);
    const providerResponse = text ? JSON.parse(text) : {};
    const { error } = await client.from("notifications").update({
      sent: true,
      sending: false,
      sent_at: new Date().toISOString(),
      provider_response: providerResponse,
    }).eq("id", notification.id);
    if (error) throw error;
    return jsonResponse({ sent: true });
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.error("Notification delivery failed:", message);
    const { error: updateError } = await client.rpc("fail_notification", {
      p_id: notification.id,
      p_error: message,
    });
    if (updateError) {
      console.error("Could not record delivery failure:", updateError.message);
    }
    return jsonResponse({ error: "delivery_failed" }, 502);
  }
});
