import { createClient } from "npm:@supabase/supabase-js@2";
import { handlePreflight, jsonResponse } from "../_shared/cors.ts";

type NotificationRecord = {
  id: string;
  user_id: string;
  title: string;
  body: string;
  data: Record<string, unknown>;
  sent: boolean;
};

Deno.serve(async (request) => {
  const preflight = handlePreflight(request);
  if (preflight) return preflight;
  if (request.method !== "POST") {
    return jsonResponse({ error: "method_not_allowed" }, 405);
  }
  const webhookSecret = Deno.env.get("NOTIFICATION_WEBHOOK_SECRET");
  if (
    !webhookSecret ||
    request.headers.get("x-notification-secret") !== webhookSecret
  ) {
    return jsonResponse({ error: "unauthorized" }, 401);
  }

  let body: {
    type?: string;
    table?: string;
    record?: NotificationRecord;
  } | null;
  try {
    body = await request.json();
  } catch {
    return jsonResponse({ error: "invalid_json" }, 400);
  }
  const notification = body?.record as NotificationRecord | undefined;
  if (
    body?.type !== "INSERT" || body?.table !== "notifications" ||
    !notification?.id
  ) {
    return jsonResponse({ error: "invalid_webhook_payload" }, 400);
  }
  if (notification.data?.source === "notify-new-post") {
    return jsonResponse({ skipped: true, reason: "post_push_sent_in_batch" });
  }
  if (notification.sent || !notification.user_id) {
    return jsonResponse({ skipped: true });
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
    { p_id: notification.id },
  );
  if (claimError) {
    console.error("Failed to claim notification:", claimError.message);
    return jsonResponse({ error: "claim_failed" }, 500);
  }
  if (claimed !== true) return jsonResponse({ skipped: true });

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
        data: { ...notification.data, notificationId: notification.id },
      }),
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
