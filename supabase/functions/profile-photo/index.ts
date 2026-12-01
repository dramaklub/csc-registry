const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
function reply(status: number, message: object) {
  return Response.json(message, { status, headers: cors });
}
Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return reply(405, { error: "Use POST" });
  const token = request.headers.get("Authorization");
  if (!token) return reply(401, { error: "Sign in first" });
  const base = Deno.env.get("SUPABASE_URL")!;
  const headers = { Authorization: token, apikey: Deno.env.get("SUPABASE_ANON_KEY")! };
  try {
    const auth = await fetch(base + "/auth/v1/user", { headers });
    if (!auth.ok) return reply(401, { error: "Sign in again" });
    const { id } = await auth.json();
    const limit = 5 * 1024 * 1024;
    const reader = request.body?.getReader();
    if (!reader) return reply(400, { error: "Choose an image" });
    const chunks: Uint8Array<ArrayBuffer>[] = [];
    let size = 0;
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.length;
      if (size > limit) {
        await reader.cancel();
        return reply(413, { error: "Choose an image under 5 MB" });
      }
      chunks.push(new Uint8Array(value));
    }
    const file = new Blob(chunks);
    const prefix = new Uint8Array(await file.slice(0, 12).arrayBuffer());
    const ascii = new TextDecoder().decode(prefix);
    if (!(prefix[0] === 255 && prefix[1] === 216 && prefix[2] === 255 ||
          prefix[0] === 137 && ascii.slice(1,4) === "PNG" ||
          ascii.startsWith("RIFF") && ascii.endsWith("WEBP"))) {
      return reply(400, { error: "Choose a JPEG, PNG or WebP photo" });
    }
    const cloud = Deno.env.get("CLOUDINARY_CLOUD_NAME")!;
    const params = new URLSearchParams({
      asset_folder: "skills-clinic/profiles", overwrite: "true", public_id: "clinic_avatar_" + id,
      timestamp: String(Math.floor(Date.now()/1000)),
      transformation: "c_fill,g_auto,h_512,w_512",
    });
    const signing = Array.from(params, ([k,v]) => k + "=" + v).join("&");
    const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(signing + Deno.env.get("CLOUDINARY_API_SECRET")));
    const form = new FormData();
    params.forEach((v,k) => form.set(k,v));
    form.set("signature", Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2,"0")).join(""));
    form.set("api_key", Deno.env.get("CLOUDINARY_API_KEY")!);
    form.set("file", file, "photo");
    const upload = await fetch("https://api.cloudinary.com/v1_1/" + encodeURIComponent(cloud) + "/image/upload", { method: "POST", body: form });
    if (!upload.ok) {
      console.error("Cloudinary upload rejected", upload.status);
      if (upload.status === 403) return reply(502, { error: "Photo storage denied this upload. Contact the clinic administrator." });
      return reply(502, { error: "Photo upload failed. Please retry." });
    }
    const { secure_url } = await upload.json();
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const save = await fetch(base + "/rest/v1/users?id=eq." + encodeURIComponent(id) + "&select=id", {
      method: "PATCH", headers: { apikey: service, Authorization: "Bearer " + service, "Content-Type": "application/json", Prefer: "return=representation" },
      body: JSON.stringify({ photo_url: secure_url }),
    });
    if (!save.ok || (await save.json()).length !== 1) return reply(500, { error: "Could not save profile photo" });
    return reply(200, { photo_url: secure_url });
  } catch {
    return reply(500, { error: "Photo upload unavailable" });
  }
});
