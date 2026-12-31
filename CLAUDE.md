# Book Stock

Read `requirements.md` first; it is the source of truth. Keep it small: final decisions only.

- `index.html`: the app, on Supabase (`schema.sql`; sign-in and loading as in Book Distribution's `app.js`). `style.css` is copied from `../book distribution/index.html`'s styles; keep the look the same.
- `sw.js`: bump VERSION on each release (as in Book Distribution).
- Run locally with preview_start "book-stock" (port 8001; it stops any stray server there). If another chat's preview holds 8001, ask the user to stop it.
  To sign in locally without Google: `node dev-login.mjs` prints a one-time `localhost:8001/#dev=…` link; open it in the pane
  (needs `.env.local`, git-ignored: SUPABASE_SECRET_KEY, DEV_EMAIL).
- Backup: schema `backup_20261207` in the Supabase project holds every table as of 2026-12-07 (before others tried the app;
  not visible to the app). `restore.sql` puts all tables back from it, audit log included. Same project only: no off-site copy yet.
- `import/`: temple request lists as CSVs (see its `README.md`); compare against these instead of re-reading screenshots.
- The parked earlier design is `../book distribution/archive/stock/stock-requirements.md`.
- Same rules as Book Distribution: mobile first, very little text, no alert/confirm/prompt (use `.modal`), main action in the bottom bar.
