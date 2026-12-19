import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { AccessToken } from "npm:livekit-server-sdk@2.13.3";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

function reply(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), { status, headers: cors });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const livekitUrl = Deno.env.get("LIVEKIT_URL");
  const livekitApiKey = Deno.env.get("LIVEKIT_API_KEY");
  const livekitApiSecret = Deno.env.get("LIVEKIT_API_SECRET");

  if (!supabaseUrl || !anonKey || !serviceKey) return reply(503, { error: "supabase_server_configuration_missing" });
  if (!livekitUrl || !livekitApiKey || !livekitApiSecret) {
    return reply(503, { error: "livekit_not_configured", message: "LiveKit server secrets must be configured before live media can start." });
  }

  const authHeader = req.headers.get("Authorization") ?? "";
  const jwt = authHeader.startsWith("Bearer ") ? authHeader.slice(7) : "";
  if (!jwt) return reply(401, { error: "authentication_required" });

  let input: { roomId?: string; mode?: "audio" | "video" };
  try { input = await req.json(); } catch { return reply(400, { error: "invalid_json" }); }
  const roomId = input.roomId;
  const mode = input.mode;
  if (!roomId || !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(roomId)) {
    return reply(400, { error: "invalid_room_id" });
  }
  if (mode !== "audio" && mode !== "video") return reply(400, { error: "invalid_media_mode" });

  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${jwt}` } },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser(jwt);
  if (authError || !authData.user) return reply(401, { error: "invalid_session" });

  const admin = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const uid = authData.user.id;
  const [{ data: profile }, { data: room }, { data: feature }] = await Promise.all([
    admin.from("profiles").select("is_suspended").eq("id", uid).maybeSingle(),
    admin.from("rooms").select("id,owner_id,status,room_mode,visibility,password_hash").eq("id", roomId).maybeSingle(),
    admin.from("platform_feature_flags").select("enabled").eq("feature_key", "video_rooms_enabled").maybeSingle(),
  ]);

  if (!profile || profile.is_suspended) return reply(403, { error: "account_unavailable" });
  if (!room || room.status !== "live") return reply(404, { error: "live_room_not_found" });
  if (mode === "video" && (room.room_mode !== "video" || !feature?.enabled)) {
    return reply(403, { error: "video_rooms_disabled" });
  }
  if (mode === "audio" && room.room_mode !== "voice") return reply(400, { error: "room_mode_mismatch" });

  const isOwner = room.owner_id === uid;
  const [{ data: seat }, { data: moderator }] = await Promise.all([
    admin.from("room_seats").select("user_id,is_moderation_muted").eq("room_id", roomId).eq("user_id", uid).maybeSingle(),
    admin.from("room_moderators").select("user_id").eq("room_id", roomId).eq("user_id", uid).maybeSingle(),
  ]);

  const canPublishMic = isOwner || (!!seat && !seat.is_moderation_muted);
  const canPlayMusic = isOwner || !!moderator;
  const canPublish = mode === "audio" ? (canPublishMic || canPlayMusic) : canPublishMic;
  const requiresSeat = room.visibility !== "public" || !!room.password_hash;
  if (requiresSeat && !canPublish) return reply(403, { error: "room_membership_required" });

  // Screen-share audio is the dedicated LiveKit source for live music capture.
  // Only the owner and appointed room moderators receive this source grant.
  const canPublishSources = mode === "audio"
    ? (canPlayMusic ? (canPublishMic ? ["microphone", "screen_share_audio"] : ["screen_share_audio"]) : (canPublishMic ? ["microphone"] : []))
    : (canPublishMic ? ["camera", "microphone"] : []);

  const identity = uid;
  const token = new AccessToken(livekitApiKey, livekitApiSecret, {
    identity,
    name: authData.user.user_metadata?.display_name ?? "Ghazala member",
    ttl: "2h",
  });
  token.addGrant({
    roomJoin: true,
    room: `ghazala-${roomId}`,
    canPublish,
    canPublishSources,
    canSubscribe: true,
    canPublishData: canPublish,
  });

  return reply(200, {
    token: await token.toJwt(),
    serverUrl: livekitUrl,
    roomName: `ghazala-${roomId}`,
    identity,
    mode,
    canPublish,
    canPublishMic: mode === "audio" ? canPublishMic : canPublishMic,
    canPlayMusic: mode === "audio" && canPlayMusic,
    canPublishSources,
    expiresIn: 7200,
  });
});
