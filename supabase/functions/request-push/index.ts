import { JWT } from "npm:google-auth-library@9";
import { createClient } from "npm:@supabase/supabase-js@2";

type Target = { token: string; recipient: string; targeted: boolean };

Deno.serve(async (request) => {
  const hook = request.headers.get("x-request-hook");
  if (request.method !== "POST" || !hook || hook.length !== 72) {
    return new Response(null, { status: 403 });
  }
  try {
    const { id, event } = await request.json();
    if (!["pending", "accepted"].includes(event) || typeof id !== "string") {
      return new Response(null, { status: 400 });
    }
    const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const { data, error } = await db.rpc("request_push_targets", {
      hook, room: id, event_name: event,
    });
    if (error) throw new Error("Recipient lookup failed");
    const targets: Target[] = data;
    if (!targets.length) return new Response(null, { status: 204 });
    const account = JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT_JSON")!);
    const auth = new JWT({ email: account.client_email, key: account.private_key,
      scopes: ["https://www.googleapis.com/auth/firebase.messaging"] });
    const { token } = await auth.getAccessToken();
    const url = `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`;
    let failed = false;
    for (let start = 0; start < targets.length; start += 10) {
      await Promise.all(targets.slice(start, start + 10).map(async (target) => {
        const title = event === "accepted" ? "Your mentor confirmed the request"
          : target.targeted ? "A mentee requested you" : "New open mentorship request";
        const response = await fetch(url, { method: "POST", headers: {
          Authorization: `Bearer ${token}`, "Content-Type": "application/json",
        }, body: JSON.stringify({ message: { token: target.token,
          notification: { title, body: event === "accepted" ? "Tap to open the session room." : "Tap to review the request." },
          data: { appointment_id: id, event, recipient: target.recipient },
          android: { priority: "high", ttl: "3600s", notification: { tag: id } },
        } }) });
        if (!response.ok) {
          failed = true;
          console.error("FCM rejected notification", response.status);
        }
      }));
    }
    return new Response(null, { status: failed ? 502 : 204 });
  } catch {
    return new Response("Push delivery unavailable", { status: 500 });
  }
});
