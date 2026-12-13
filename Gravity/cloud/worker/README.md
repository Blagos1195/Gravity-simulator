# Gravity online services

This Cloudflare Worker provides Gravity accounts and multiplayer identity verification. D1 stores account records, password hashes, sessions, rate-limit counters and one-time multiplayer tickets. Game saves remain local on each player's computer. This service does not use R2 or provide cloud saves.

## Create the Cloudflare resources

Run these commands from this directory:

```sh
npx wrangler d1 create gravity-accounts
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

The deployed Worker URL is the game's online API base URL. Set it in Godot under Project Settings > General > Gravity > Online > API Base URL. A custom domain is not required. No R2 bucket, R2 credentials or R2 billing activation are required.

## API

- `POST /api/register` with `username`, `displayName`, and `password`.
- `POST /api/login` with `username` and `password`.
- `GET /api/me` with a bearer token.
- `POST /api/logout` with a bearer token.
- `POST /api/multiplayer-ticket` creates a 60-second one-time ticket bound to the authenticated account and supplied EOS Product User ID.
- `POST /api/verify-multiplayer-ticket` consumes a ticket once and verifies the Product User ID observed by the EOS host.

## Account security

Passwords are salted and hashed with PBKDF2-HMAC-SHA-256. Session tokens are signed with a Worker secret and each session can be revoked server-side. Login and registration attempts are rate-limited using D1.

Multiplayer hosts verify guests using one-time tickets bound to the EOS Product User ID observed by the host; the guest never sends their long-lived account token to another player. Tickets expire after 60 seconds and can only be consumed once.

The current account system does not include email verification or password recovery. Those require an email-delivery provider and should be added before public release. The game stores its session token locally, so local operating-system account security still matters.

## Game saves

Campaign saves, autosaves and save history are stored locally. No cloud storage is used.