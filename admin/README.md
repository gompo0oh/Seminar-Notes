# Admin setup

`/admin/` is the edit interface for Decap CMS. It is intentionally not active
until GitHub authentication is configured.

When the repository is created:

1. Configure a GitHub OAuth application and an authentication service for Decap
   CMS. GitHub Pages can host the editor, but cannot run the OAuth server.
2. In the repository settings, set **Pages → Build and deployment → Source**
   to **GitHub Actions**.

After that, editors visit `/admin/`, sign in with GitHub, create or edit a
Talk, and save. A commit to `main` triggers the Pages workflow automatically.
