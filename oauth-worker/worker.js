// Deploy this file as the Cloudflare Worker at seminar-notes-auth.
// Configure GITHUB_CLIENT_ID, GITHUB_CLIENT_SECRET, and ALLOWED_ORIGIN as
// Cloudflare Worker variables/secrets. Never commit the client secret.

const GITHUB_AUTHORIZE_URL = "https://github.com/login/oauth/authorize";
const GITHUB_TOKEN_URL = "https://github.com/login/oauth/access_token";

function cookieValue(request, name) {
  const cookies = request.headers.get("Cookie") || "";
  const match = cookies.match(new RegExp(`(?:^|;\\s*)${name}=([^;]+)`));
  return match ? decodeURIComponent(match[1]) : null;
}

function htmlResponse(status, payload, allowedOrigin) {
  const message = `authorization:github:${status}:${JSON.stringify(payload)}`;
  const page = `<!doctype html><meta charset="utf-8"><title>Seminar Notes login</title>
<script>
  const message = ${JSON.stringify(message)};
  const allowedOrigin = ${JSON.stringify(allowedOrigin)};
  window.addEventListener("message", (event) => {
    if (event.origin !== allowedOrigin || !window.opener) return;
    window.opener.postMessage(message, event.origin);
    window.close();
  }, false);
  if (window.opener) window.opener.postMessage("authorizing:github", "*");
</script>`;
  return new Response(page, { headers: { "content-type": "text/html; charset=utf-8" } });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (!env.GITHUB_CLIENT_ID || !env.GITHUB_CLIENT_SECRET || !env.ALLOWED_ORIGIN) {
      return new Response("OAuth Worker variables are not configured.", { status: 500 });
    }

    if (url.pathname === "/auth") {
      const state = crypto.randomUUID();
      const authorize = new URL(GITHUB_AUTHORIZE_URL);
      authorize.searchParams.set("client_id", env.GITHUB_CLIENT_ID);
      authorize.searchParams.set("redirect_uri", `${url.origin}/callback`);
      authorize.searchParams.set("scope", "repo");
      authorize.searchParams.set("state", state);

      return new Response(null, {
        status: 302,
        headers: {
          location: authorize.toString(),
          "set-cookie": `oauth_state=${encodeURIComponent(state)}; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=600`,
        },
      });
    }

    if (url.pathname === "/callback") {
      const code = url.searchParams.get("code");
      const state = url.searchParams.get("state");
      if (!code || !state || state !== cookieValue(request, "oauth_state")) {
        return htmlResponse("error", { error: "OAuth state validation failed." }, env.ALLOWED_ORIGIN);
      }

      const tokenResponse = await fetch(GITHUB_TOKEN_URL, {
        method: "POST",
        headers: { Accept: "application/json", "content-type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({
          client_id: env.GITHUB_CLIENT_ID,
          client_secret: env.GITHUB_CLIENT_SECRET,
          code,
          redirect_uri: `${url.origin}/callback`,
        }),
      });
      const token = await tokenResponse.json();
      if (!tokenResponse.ok || !token.access_token) {
        return htmlResponse("error", { error: token.error_description || "GitHub token exchange failed." }, env.ALLOWED_ORIGIN);
      }

      return htmlResponse("success", { token: token.access_token, provider: "github" }, env.ALLOWED_ORIGIN);
    }

    return new Response("Seminar Notes OAuth service", { status: 200 });
  },
};
