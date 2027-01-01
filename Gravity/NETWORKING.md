# Online services and multiplayer

GRAVITY uses EOS only for Internet lobby discovery and P2P transport. It does not use Epic Account Portal sign-in or an online account service.

## Local player name

The multiplayer dialog stores one username in the local Godot user configuration:

```text
user://gravity_local_profile.cfg
```

The name is a display label only. It is not encrypted, not tied to a server account, and is not identity verification. The host must approve each player and should confirm participants out of band.

## EOS setup for Internet multiplayer

EOS Connect Device ID authentication is used for P2P identity. The local device ID and EOS Product User ID are managed by EOSG.

The EOSG addon is included under `addons/epic-online-services-godot`. Its native extension must load successfully on the target platform.

### One-time EOS product setup

1. Create an EOS product and a Development sandbox/deployment in the Epic Developer Portal.
2. Under **Product Settings > Clients**, create a normal game client with the predefined **Peer2Peer** client policy.
3. Do not use a TrustedServer policy and do not grant Trusted Server Required permissions.
4. Copy the Product ID, Sandbox ID, Deployment ID, Client ID and Client Secret into **Project Settings > General > Eosg > Credentials**.
5. Keep the product name as `GRAVITY` and version as `0.1.0`.

A normal EOS game-client Client ID and Client Secret are distributed with the game by design. They are not server passwords. This is only appropriate for a restricted game-client policy such as Peer2Peer. Never ship TrustedServer credentials or an EOS encryption key used for private data.

## Hosting and joining

1. Set a local username.
2. Open **MULTIPLAYER** and select **EOS Internet (lobby code)**.
3. Choose **HOST** and share the generated 6-character lobby code privately.
4. The other player sets a local username, enters the lobby code and chooses **JOIN**.
5. The guest sends its local name and EOS Product User ID to the host.
6. The host approves the incoming player before they receive the flight state or can send controls.

The lobby is publicly advertised by EOS and the lobby ID is not an authentication secret. Host approval is required. Only approve people you trust.

The lobby supports up to 16 players. The host owns the campaign and runs the authoritative simulation. Guests send validated flight-control requests. Network state is sent at the existing 10 Hz baseline and clients interpolate received states for display.

Physics Versus forces Compressed world scale and infinite propellant. Lasers are instant but range-limited, ballistic guns use gravity and drag, and missiles use bounded homing. Hull and shields are host-authoritative and destroyed players respawn after five seconds.

EOS P2P attempts direct connectivity and can use EOS relay fallback. Connectivity still depends on the platform, firewall and EOS service conditions.

## LAN/private VPN mode

Choose **LAN / private VPN** for the existing direct ENet connection. The host binds to a selected private IPv4 address and the guest enters it with the UDP port shown in the dialog. Public addresses are rejected. No router port forwarding is required.

LAN mode does not require EOS sign-in or a local username.

## Security and privacy

- EOS P2P does not make a connected peer trustworthy.
- The locally stored username is a display label, not authentication.
- The host validates guest control requests and remains authoritative for simulation state.
- The lobby ID is not a password. Host approval is the access gate.
- A guest's local game can be modified; do not treat a client-reported display name or local state as proof of identity.
- The game does not execute guest-provided scripts or files.
- The EOS GDExtension runs native code with the same permissions as the game. Keep it updated from its upstream release and review its license and Epic SDK terms.
- No real-world cross-network security or interoperability review has been completed yet. Test with trusted players before wider distribution.
