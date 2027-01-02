# Gravity moderation service

This Worker stores persistent EOS Device ID bans, owner/admin roles, and moderation history. It does not store spacecraft saves or simulation state. Permanent bans are keyed to the EOS Connect Product User ID used by the game, not a hardware fingerprint. They therefore identify that EOS device identity rather than proving that the same physical computer is being used.

## Required Cloudflare setup

1. Create a D1 database named `gravity-moderation`.
2. Put its database ID into `wrangler.toml`.
3. Apply the migration with `npx wrangler d1 migrations apply gravity-moderation --remote`.
4. Set these Worker secrets/variables:
   - `OWNER_PRODUCT_USER_ID`: your EOS Connect Product User ID.
   - `EOS_CLIENT_ID`: the EOS client ID used by Gravity.
   - `EOS_PRODUCT_ID`: Gravity's EOS Product ID.
   - `EOS_SANDBOX_ID`: Gravity's EOS Sandbox ID.
   - `EOS_DEPLOYMENT_ID`: Gravity's EOS Deployment ID.
5. Deploy with `npx wrangler deploy`.
6. Copy the deployed `workers.dev` URL into `[gravity] moderation/worker_url` in `project.godot`.
7. In `Project Settings > EOSG > Credentials`, set the EOS client ID and client secret for Gravity's player-facing game client. These client credentials are distributed with the P2P game build, so the associated EOS client policy must require a logged-in user and must not be a Trusted Server policy.

The owner Product User ID can be copied from the local player dialog after EOS sign-in using **COPY EOS DEVICE ID**. Configure it with `npx wrangler secret put OWNER_PRODUCT_USER_ID`.

The EOS client secret belongs to the player-facing EOS client policy and is included in the distributed game build. Never use a Trusted Server client ID or secret in the game. Keep `OWNER_PRODUCT_USER_ID` and any Cloudflare API credentials in Worker secrets, not in the game.

The EOS client secret was previously present in the tracked project configuration. Removing it from the current version does not remove it from Git history. Rotate that credential in the EOS Developer Portal before distributing a build, then set the replacement in `Project Settings > EOSG > Credentials`.

The owner Product User ID must be configured as a Worker secret. Never put it in the game client or a public configuration file. The EOS Connect ID token is verified against Epic's published JWKS before any account, ban, or moderation request is accepted.

## API

- `POST /v1/session`: verifies the caller and checks active bans.
- `POST /v1/moderation/ban`: admins may issue temporary bans; only the owner may issue permanent bans.
- `POST /v1/moderation/unban`: owner-only.
- `POST /v1/moderation/admin`: owner-only admin grant.
- `POST /v1/moderation/remove-admin`: owner-only admin removal.
- `GET /v1/moderation/bans`: moderator ban list.
- `GET /v1/moderation/audit`: moderation history.

Every protected request requires `Authorization: Bearer <EOS Connect ID token>`. A Product User ID supplied in JSON is never trusted as proof of the caller's identity.
