# Cloudflare OAuth Worker setup

1. In the Cloudflare Worker editor, replace the default code with `worker.js`
   and deploy it.
2. Under **Settings → Variables and Secrets**, add:
   - `GITHUB_CLIENT_ID` — Worker secret
   - `GITHUB_CLIENT_SECRET` — Worker secret
   - `ALLOWED_ORIGIN` — plain-text variable: `https://gompo0oh.github.io`
3. In the GitHub OAuth App, set the callback URL to:
   `https://seminar-notes-auth.alex030628.workers.dev/callback`

The worker only exchanges GitHub OAuth codes. Each editor's token is returned
to the CMS popup and GitHub still enforces repository write permissions.
