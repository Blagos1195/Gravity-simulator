# Online services and multiplayer

GRAVITY uses Gravity accounts for player identity and cloud saves. Epic Account Portal sign-in is not used. Players do not need an Epic Games account or a custom domain.

## Gravity accounts and cloud saves

The Cloudflare Worker is in `cloud/worker`.

- Cloudflare Workers provides the account and save API.
- D1 stores account records, password hashes, sessions, save metadata and rate-limit counters.
- R2 stores compressed save files and retained versions.
- Passwords are salted and hashed with PBKDF2-HMAC-SHA-256.
- Session tokens are signed by a Worker secret and can be revoked.
- Save operations are scoped to the authenticated account.
- Uploads use version checks to prevent silent cross-computer overwrites.
- Each save is limited to 16 MiB compressed.
- Each account is limited to 100 MiB of retained cloud-save data.
- The latest five versions of each save are retained.

Email verification and password recovery are not included yet. They need an email-delivery provider and must be added before public release.

### Deploy the Cloudflare service

Follow `cloud/worker/README.md` to create the D1 database and R2 bucket, apply the migration, set `SESSION_SIGNING_KEY` as a Worker secret and deploy.

After deployment, copy the Worker URL into **Project Settings > General > Gravity > Online > API Base URL**. Do not put the Worker signing key or database credentials in the Godot project.

The game stores its short-lived bearer session token in its local user configuration so players can remain signed in. This file is protected by the local operating-system account, not by a separate encrypted credential vault.

### Cloud save workflow

Open **GAME LOAD > CLOUD SAVES**.

- Upload or update a local save.
- View cloud save versions and sizes.
- Download a cloud save into a selected local slot.
- Restore one of the latest five retained cloud versions.
- Delete a cloud save.
- Keep local saves and local history available offline.

Cloud saves are synchronised when the player chooses to upload or download. Autosaves are not uploaded automatically.

If another computer has uploaded a newer version, an outdated upload is rejected with a conflict instead of overwriting it. Download the latest cloud version before continuing to update that cloud save.

## EOS setup for Internet multiplayer

EOS is used for lobby discovery and P2P transport, not Gravity account authentication. The game signs into EOS using EOS Connect Device ID authentication after the player signs into a Gravity account. Device IDs are local to each computer; the same Gravity account can therefore have a different EOS Product User ID on another computer. Cloud saves remain linked to the Gravity account.

The EOSG addon is included under `addons/epic-online-services-godot`. Its native extension must load successfully on the target platform.

### One-time EOS product setup

1. Create an EOS product and a Development sandbox/deployment in the Epic Developer Portal.
2. Under **Product Settings > Clients**, create a normal game client with the predefined **Peer2Peer** client policy.
3. Do not use a TrustedServer policy and do not grant Trusted Server Required permissions.
4. Copy the Product ID, Sandbox ID, Deployment ID, Client ID and Client Secret into **Project Settings > General > Eosg > Credentials**.
5. Keep the product name as `GRAVITY` and version as `0.1.0`.

Players do not sign in through Epic Account Portal. The game uses Device ID authentication through EOS Connect, which does not require players to own Epic accounts or complete a website-based account flow.

A normal EOS game-client Client ID and Client Secret are distributed with the game by design. They are not server passwords. This is only appropriate for a restricted game-client policy such as Peer2Peer. Never ship TrustedServer credentials, Cloudflare secrets or an EOS encryption key used for private data.

## Hosting and joining

1. Sign into a Gravity account.
2. Open **MULTIPLAYER TEST** and select **EOS Internet (lobby code)**.
3. Choose **HOST** and share the generated lobby ID privately.
4. The other player signs into their own Gravity account, enters the lobby ID and chooses **JOIN**.
5. The host verifies a short-lived, one-time Gravity account ticket against the EOS Product User ID observed by the host, then must approve the incoming player before they receive the flight state or can control the host's vehicle.

The lobby is publicly advertised by EOS and the lobby ID is not an authentication secret. Host approval is required. Only approve people you trust.

The current session supports one guest. The host owns the campaign and runs the authoritative simulation. Guests send validated flight-control requests. Network state is sent at the existing 10 Hz baseline and clients interpolate received states for display.

EOS P2P attempts direct connectivity and can use EOS relay fallback. Connectivity still depends on the platform, firewall and EOS service conditions.

## LAN/private VPN mode

Choose **LAN / private VPN** for the existing direct ENet connection. The host binds to a selected private IPv4 address and the guest enters it with the UDP port shown in the dialog. Public addresses are rejected. No router port forwarding is required.

LAN mode does not require a Gravity account or EOS sign-in.

## Security and privacy

- Cloudflare validates every account session and checks save ownership on the server.
- Passwords are never stored as plaintext.
- Worker signing keys and database credentials remain server-side.
- Save uploads are size-limited and version-checked.
- EOS P2P does not make a connected peer trustworthy.
- The host validates guest control requests and remains authoritative for simulation state.
- The lobby ID is not a password. Host approval is the access gate.
- A guest's local game can be modified; do not treat a client-reported display name or local state as proof of identity.
- The game does not execute guest-provided scripts or files.
- The EOS GDExtension runs native code with the same permissions as the game. Keep it updated from its upstream release and review its license and Epic SDK terms.
- No real-world cross-network security or interoperability review has been completed yet. Test with trusted players before wider distribution.
