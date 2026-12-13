# Gravity online services

This Cloudflare Worker provides Gravity accounts and cloud-save storage. D1 stores account and save metadata. R2 stores compressed or uncompressed save files.

## Create the Cloudflare resources

Run these commands from this directory:

```sh
npx wrangler d1 create gravity-accounts
npx wrangler r2 bucket create gravity-cloud-saves
```

Copy the D1 database ID into `wrangler.toml`, then apply the schema:

```sh
npx wrangler d1 migrations apply gravity-accounts --remote
```

Set a random signing key of at least 32 characters. Do not put this value in the Godot project or commit it:

```sh
npx wrangler secret put SESSION_SIGNING_KEY
npx wrangler deploy
```

The deployed Worker URL is the game's online API base URL. Set it in Godot under Project Settings > General > Gravity > Online > API Base URL. A custom domain is not required.

## API

- `POST /api/register` with `username`, `displayName`, and `password`.
- `POST /api/login` with `username` and `password`.
- `GET /api/me` with a bearer token.
- `POST /api/logout` with a bearer token.
- `POST /api/multiplayer-ticket` creates a 60-second one-time ticket bound to the authenticated account and supplied EOS Product User ID.
- `POST /api/verify-multiplayer-ticket` consumes a ticket once and verifies the Product User ID observed by the EOS host.
- `GET /api/saves` lists the signed-in player's saves.
- `POST /api/saves` uploads a new save as raw bytes; provide `X-Save-Name`.
- `GET /api/saves/{id}/versions` lists retained versions.
- `GET /api/saves/{id}/content` downloads the latest version.
- `GET /api/saves/{id}/content?version={n}` downloads a retained version.
- `PUT /api/saves/{id}/content` uploads a new version; provide `X-Save-Name` and `If-Match: {currentVersion}`.
- `DELETE /api/saves/{id}` deletes the save and its retained versions.

Uploads are limited to 16 MiB compressed. Each account has a 100 MiB retained-cloud-save limit. The service retains the latest five versions per save. The game compresses save JSON with Zstandard before upload. Uploads use version checks to prevent one computer silently overwriting a newer save from another computer.

## Account security

Passwords are salted and hashed with PBKDF2-HMAC-SHA-256. Session tokens are signed with a Worker secret and each session can be revoked server-side. Login and registration attempts are rate-limited using D1. All save queries are scoped to the authenticated account.

Multiplayer hosts verify guests using one-time tickets bound to the EOS Product User ID observed by the host; the guest never sends its long-lived account token to another player. Tickets expire after 60 seconds and can only be consumed once.

The current account system does not include email verification or password recovery. Those require an email-delivery provider and should be added before public release. The game stores its session token locally, so local operating-system account security still matters.
