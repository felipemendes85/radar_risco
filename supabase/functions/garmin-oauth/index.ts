// OAuth2 (PKCE) da Garmin Health API.
//
// ⚠️ Requer aprovação no Garmin Developer Program. Os endpoints/escopos exatos
// vêm com as credenciais aprovadas — configuráveis por env abaixo.
//
// Fluxo:
//   POST { action: "authorize" }  -> devolve a URL de autorização (app abre no browser)
//   GET  ?code=...&state=<userId> -> callback: troca code por token e salva
import { corsHeaders, json } from "../_shared/cors.ts";
import { adminClient, userClient } from "../_shared/pregnancy.ts";

const AUTH_URL = Deno.env.get("GARMIN_AUTH_URL") ??
  "https://connect.garmin.com/oauth2Confirm";
const TOKEN_URL = Deno.env.get("GARMIN_TOKEN_URL") ??
  "https://diauth.garmin.com/di-oauth2-service/oauth/token";
const CLIENT_ID = Deno.env.get("GARMIN_CLIENT_ID") ?? "";
const CLIENT_SECRET = Deno.env.get("GARMIN_CLIENT_SECRET") ?? "";
const REDIRECT_URI = Deno.env.get("GARMIN_REDIRECT_URI") ?? "";

function b64url(buf: Uint8Array): string {
  return btoa(String.fromCharCode(...buf))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

async function pkce() {
  const verifierBytes = crypto.getRandomValues(new Uint8Array(32));
  const verifier = b64url(verifierBytes);
  const digest = new Uint8Array(
    await crypto.subtle.digest("SHA-256", new TextEncoder().encode(verifier)),
  );
  return { verifier, challenge: b64url(digest) };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  const url = new URL(req.url);

  // ---- callback do navegador ----
  if (req.method === "GET" && url.searchParams.has("code")) {
    try {
      const code = url.searchParams.get("code")!;
      const userId = url.searchParams.get("state")!;
      const admin = adminClient();

      const { data: row } = await admin
        .from("garmin_tokens")
        .select("pkce_verifier")
        .eq("user_id", userId)
        .single();

      const res = await fetch(TOKEN_URL, {
        method: "POST",
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({
          grant_type: "authorization_code",
          client_id: CLIENT_ID,
          client_secret: CLIENT_SECRET,
          code,
          code_verifier: row?.pkce_verifier ?? "",
          redirect_uri: REDIRECT_URI,
        }),
      });
      const tok = await res.json();
      if (!tok.access_token) throw new Error(JSON.stringify(tok));

      await admin.from("garmin_tokens").upsert({
        user_id: userId,
        garmin_user_id: tok.user_id ?? null,
        access_token: tok.access_token,
        refresh_token: tok.refresh_token,
        expires_at: new Date(Date.now() + (tok.expires_in ?? 3600) * 1000)
          .toISOString(),
        updated_at: new Date().toISOString(),
      });
      await admin.from("wearable_connections").upsert({
        user_id: userId,
        provider: "garmin",
        status: "connected",
      }, { onConflict: "user_id,provider" });

      // volta pro app via deep link
      return new Response(null, {
        status: 302,
        headers: { Location: "cice://garmin/connected" },
      });
    } catch (e) {
      return json({ error: String(e) }, 500);
    }
  }

  // ---- início do fluxo (app autenticado) ----
  try {
    const supa = userClient(req);
    const { data: userData } = await supa.auth.getUser();
    const user = userData.user;
    if (!user) return json({ error: "Não autenticado" }, 401);

    const { verifier, challenge } = await pkce();
    await adminClient().from("garmin_tokens").upsert({
      user_id: user.id,
      pkce_verifier: verifier,
      updated_at: new Date().toISOString(),
    });

    const authUrl = `${AUTH_URL}?` + new URLSearchParams({
      response_type: "code",
      client_id: CLIENT_ID,
      redirect_uri: REDIRECT_URI,
      code_challenge: challenge,
      code_challenge_method: "S256",
      state: user.id,
    }).toString();

    return json({ url: authUrl });
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
});
