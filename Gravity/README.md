# GRAVITY

A procedural 2D spaceflight simulator built with Godot 4.

## Current prototype

- Procedural starfield and vector-drawn spacecraft
- Earth-relative Newtonian flight dynamics evaluated in a heliocentric inertial gravity frame, including differential solar, lunar and planetary perturbations
- Time-dependent Keplerian planetary ephemerides for all eight planets, with position-consistent velocity estimates
- Double-precision rocket and ephemeris coordinates for local gravity, atmosphere, encounter and trajectory calculations
- Time-dependent circular Moon orbit and lunar gravity
- Layered standard-atmosphere pressure and temperature model through 120 km
- Vehicle assembly screen with 2–8 configurable stages and payload mass
- Adjustable stage dry mass, propellant capacity, engine count, sea-level/vacuum thrust and per-engine fuel flow
- Live vehicle preview, initial mass, ideal delta-v and launch thrust-to-weight estimates
- Rocket design validation for specific impulse, stage mass fraction, minimum upper-stage ignition TWR, burnout acceleration, total mass and total delta-v
- Local JSON save/load rejects invalid vehicle designs
- Custom vehicle parameters applied to flight mass, engine thrust, propellant use, staging and telemetry
- Surface launch pad with toggleable engine controls
- Multi-stage launch vehicle with automatic and manual staging
- Variable-mass thrust integrated with the rocket equation for each stage
- Optional infinite propellant mode for experimentation; propellant mass is retained
- Engine thrust varies with ambient atmospheric pressure rather than a linear altitude approximation
- Separate sea-level and vacuum engine performance
- Engine gimbal controls
- Adaptive substepping based on orbital timescale, atmospheric travel distance, drag, thrust and exact propellant depletion
- Sutton–Graves stagnation-point heating estimate and radiative heat-shield temperature response
- Earth rotation inherited at launch and rotating-atmosphere-relative aerodynamics
- Arcade, Standard, Realistic and Hardcore presets with progressively more atmospheric forces, lift and heating
- Live Mach number, dynamic-pressure and peak Max-Q telemetry
- Atmospheric heat-flux and radiative heat-shield temperature telemetry
- Differential gravity from the Moon, Sun and other planets
- Optional gravity-turn guidance assist
- Orbital flight computer with osculating orbit elements, circularisation burns, lunar transfers and heliocentric Hohmann estimates
- Destination planner for the Moon, all seven other planets, and cataloged planetary moons, including transfer estimates and capture delta-v
- Orbit autopilot with ascent, coast-to-apoapsis and prograde/retrograde circularisation
- Destination autopilot selects any modeled planet, the Moon, or a cataloged planetary moon and a target orbit altitude; inbound arrivals begin capture on entry to the destination sphere of influence, before closest approach, then circularize at the requested altitude
- Destination-relative range and velocity telemetry, plus selected-planet rendering during interplanetary flight
- Planetary Hill-sphere encounter radii and target-relative ephemeris/velocity calculations
- Approximate Venus, Mars and gas-giant atmospheric density, temperature, rotation, drag, heating and engine-pressure effects
- Body-relative orbital telemetry and orbit drawing around the local planet
- Surface contact, low-speed landing and high-speed crash states for the Moon and rocky planets; gas-giant 1-bar reference levels are treated as atmospheric loss boundaries
- Powered landing guidance from a stable orbit around the Moon or a solid planet, with body-relative velocity control and variable throttle
- Deep-space adaptive integration with up to 1,000,000× time warp while retaining fine steps near Earth
- Automated orbital stability regression tests covering three LEO revolutions and one full MEO and GEO revolution
- Manual engine controls disengage autopilot; saved flight state preserves the selected target, departure burn vector and guidance phase
- Remaining ideal vehicle delta-v and thrust-to-weight telemetry
- Orbital trajectory, periapsis, apoapsis and thrust-to-weight readouts
- Adjustable time warp
- The requested time-warp rate remains visible while bounded per-frame physics catches up queued simulation time instead of discarding it
- Compressed, balanced and realistic-distance display scales
- Solar-system overview showing catalog planets, animated planetary moons, rings, the main asteroid belt and Kuiper belt
- Optional small-body encounter mode: deterministic belt test particles follow individual Sun-centered paths and can collide with the spacecraft; mutual asteroid gravity is intentionally omitted
- Predicted rocket trajectory overlay using current flight state and engine settings
- Rocket and launch-pad graphics scale with camera zoom
- Continuous camera zoom from close orbital views through a rocket-centred full-solar-system view, with a wider close-up range
- Edge-of-screen direction indicators identify the nearest off-screen celestial bodies
- Resizable window with a minimum supported size and expanded viewport scaling
- Save-aware main menu with Continue, New Game, Game Load and global Settings
- Simulator, Sandbox and Career game modes; Simulator starts from configurable body-relative altitude and radial/tangential velocity, with circular, elliptical, escape, radial-escape, retrograde and rendezvous presets plus a live orbit/ideal-Δv preview; rendezvous starts include a matching-orbit target 5 km ahead
- Orbital-assembly launch prep for new modules: target a stable-orbit spacecraft or station, choose manual launch, guided orbit insertion, or assisted launch and automatic docking, and use relative range/closing-speed guidance while assembling a large craft
- Host-authoritative multiplayer for up to 16 players over LAN/private VPN or EOS lobby/P2P. Co-op, challenge, versus, and asymmetric match modes include local usernames, crew roles, crew control limits, and lobby discovery. Physics Versus forces compressed scale and infinite propellant, with lasers, ballistic guns, missiles, shields, hull damage, and respawns. See [NETWORKING.md](NETWORKING.md)
- Flight recorder samples body-relative telemetry, orbit elements, stage changes, autopilot phases and terminal outcomes; the flight HUD provides a scrub/playback debrief with trajectory and telemetry plots plus CSV export
- New-game setup for physics preset, universe scale, game mode and per-save infinite propellant
- Universe scale is physical: Compressed uses 10% of real orbital distances, Balanced uses 35%, and Realistic uses 100%, so smaller scales shorten moon and interplanetary distances and orbital periods
- Global fullscreen, autosave and small-body collision preferences; infinite propellant is selected independently in each new-game setup and stored in that save
- Persistent keyboard remapping for engine toggle/cutoff, rotation, pause, staging and guidance
- Distinct Arcade, Standard, Realistic and Hardcore aerodynamic/heating presets
- Peak dynamic-pressure (Max-Q) telemetry saved with flight state
- Eight selectable JSON save slots, manual save and 60-second automatic save

## Requirements

- Godot Engine 4.7 or newer
- Windows, Linux or macOS for development

## Run

1. Install Godot 4.
2. Open `project.godot` using Godot's Project Manager.
3. Press F6 or F5 to run the project.

## Development checks

Run the full regression suite from the project directory using Godot 4.7:

```powershell
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/compile_simulation_view.gd --quit-after 1
godot --headless --path . --script res://tests/orbital_propagator_test.gd --quit-after 1
godot --headless --path . --script res://tests/space_discovery_test.gd --quit-after 1
godot --headless --path . --script res://tests/career_economy_test.gd --quit-after 1
godot --headless --path . --script res://tests/mission_system_test.gd --quit-after 1
godot --headless --path . --script res://tests/rocket_design_test.gd --quit-after 1
godot --headless --path . --script res://tests/rocket_assembly_test.gd --quit-after 1
godot --headless --path . --script res://tests/rocket_builder_test.gd --quit-after 1
godot --headless --path . --script res://tests/spacecraft_systems_test.gd --quit-after 1
godot --headless --path . --script res://tests/rocket_builder_ui_test.gd --quit-after 1
godot --headless --path . --script res://tests/ui_theme_test.gd --quit-after 1
godot --headless --path . --script res://tests/flight_hud_ui_test.gd --quit-after 1
godot --headless --path . --script res://tests/main_runtime_smoke_test.gd --quit-after 1
godot --headless --path . --script res://tests/multiplayer_session_test.gd --quit-after 120
godot --headless --path . --script res://tests/booster_physics_test.gd --quit-after 1
godot --headless --path . --script res://tests/rocket_visual_scale_test.gd --quit-after 1
godot --headless --path . --script res://tests/multi_vehicle_test.gd --quit-after 1
godot --headless --path . --script res://tests/docking_fuel_test.gd --quit-after 1
godot --headless --path . --script res://tests/spacecraft_collision_test.gd --quit-after 1
godot --headless --path . --script res://tests/flight_computer_test.gd --quit-after 1
godot --headless --path . --script res://tests/orbital_stability_test.gd --quit-after 1
godot --headless --path . --script res://tests/simulation_lifecycle_test.gd --quit-after 1
godot --headless --path . --script res://tests/flight_recorder_test.gd --quit-after 1
godot --headless --path . --script res://tests/leo_autopilot_mission_test.gd --quit-after 1
godot --headless --path . --script res://tests/body_agnostic_orbit_test.gd --quit-after 1
godot --headless --path . --script res://tests/scenario_lab_test.gd --quit-after 1
```

These commands cover the full regression scripts run by GitHub Actions; CI also performs editor-import and main-scene startup checks. Script errors, parse errors, failed assertions, and resource leaks fail the workflow.

### Next steps for this repository

1. Create the EOS Peer2Peer product configuration and enter its IDs and client credentials under **Project Settings > Eosg > Credentials**.
2. Verify that EOSG loads correctly in an exported Windows build and that EOS Connect Device ID sign-in succeeds.
3. Run the LAN host/client smoke test in two terminals.
4. Test EOS lobby hosting and joining on two real Internet connections.
5. Approve the guest and verify snapshots, 10 Hz state updates, controls, leave/cleanup, and lobby rejection behavior.
6. Add cross-build compatibility checks and lobby reconnect/host-disconnect handling before wider release.

No Cloudflare account, database, password, or multiplayer-ticket service is required. A locally stored username is only a display label.

The LAN multiplayer smoke test needs two terminals on the same machine. Start the host first, then the client; both processes exit after verifying that public addresses are rejected, the guest receives the approved host flight, and the guest can send an engine command:

```powershell
godot --headless --path . --script res://tests/multiplayer_session_test.gd -- host
godot --headless --path . --script res://tests/multiplayer_session_test.gd -- client
```

The multiplayer smoke test covers LAN only. EOS lobby/P2P setup requires the EOSG extension and a configured Epic developer product. A local username is stored on the device for display during play; it is not account authentication. EOS Connect Device ID sign-in is handled by the game. See [NETWORKING.md](NETWORKING.md).

In the game, use **MULTIPLAYER** from the main menu. EOS Internet play is the standard mode and uses a private 6-character lobby code plus EOS P2P transport. LAN/private VPN remains an optional mode: the host selects a local interface and the guest enters that private IPv4 address and UDP port; public addresses are rejected. Direct public-IP hosting and port forwarding remain disabled.

The LAN host must explicitly approve each peer before flight data is shared or guest controls are accepted. For a LAN session, allow the game through Windows Firewall on the Private profile only. VPN adapter firewall profiles vary; allow only the VPN interface/profile as narrowly as Windows permits. EOS Internet play has not been tested across real networks. Version/mod compatibility checks are not implemented.

For local, hardware-specific timing diagnostics (passive orbital coast, atmosphere, high warp and route planning), run:

```powershell
godot --headless --path . --script res://tests/performance_profile_test.gd --quit-after 120
```

The profile reports measurements without enforcing a machine-dependent time threshold.

## Flight computer

The Flight Computer has two navigation workflows. **Destination navigation** selects any modeled planet or cataloged moon, sets a target orbit altitude, runs a bounded coarse trajectory search followed by one local refinement of burn direction, magnitude and duration, interpolates closest approach between integration samples, and previews the selected trajectory against the current solar-system body positions. It reports departure and capture ΔV, total estimated ΔV, flight time, closest approach, arrival speed and candidate count. The selected trajectory is previewed on a zoomable Earth-centred map with live body positions. The calculated departure solution is handed directly to the autopilot rather than silently running a second, different search; if the spacecraft has moved materially since calculation, the plan is recalculated before engagement. The Flight Computer displays live mission phase, range and relative speed, and can cancel an active destination mission. For a transfer from a body inside its sphere of influence, the vehicle must first establish a safe parking orbit. Destination navigation can be engaged while landed: the autopilot launches, establishes a bound parking orbit with a safe periapsis and an apoapsis inside the body's stable-orbit band, and only then calculates the transfer. When already outside every modeled body's sphere of influence, navigation can plan from the current deep-space state instead of treating the spacecraft as if it were still orbiting Earth. If no immediate transfer satisfies the arrival and delta-v constraints, the autopilot scans up to 540 days of future departure dates. It propagates the current trajectory with the simulation gravity model while waiting, stores the selected departure state in the flight save, and checks the propagated state again before committing to the burn; a stale plan is discarded and recalculated. **Local manoeuvre planning** lets you click the orbital plot or enter body-centred X/Y coordinates in kilometres (positive X right, positive Y up) to solve a single-revolution Lambert transfer within the current body's sphere of influence. It previews the predicted path and arrival speed, creates a departure burn, and supports additional editable manoeuvre nodes that can be moved along the full planned route. These local transfers use a simplified two-body model and are not suitable for interplanetary destinations. Active local routes can be cancelled and completed routes cleared. Neither workflow claims a trajectory is solved when its constraints fail; the displayed transfer estimates remain approximations and do not include finite-burn losses or guarantee that a finite-thrust vehicle follows the instantaneous-burn prediction exactly. Some burns require attitude torque beyond engine gimbal capability; the autopilot reports when RCS is required, so ensure the vehicle has working RCS and propellant for those manoeuvres.

## Controls

| Input | Action |
|---|---|
| W | Toggle engine on/off; disengages autopilot for manual control |
| S | Cut engine; disengages autopilot for manual control |
| X | Separate current stage |
| Q / E | Adjust engine gimbal |
| A / D | Rotate left / right |
| H | Toggle guidance / disengage autopilot |

The engine, cutoff, rotation, pause, staging and guidance keys can be remapped in global Settings.
| Space | Pause / resume |
| + / - | Increase / decrease time warp |
| Mouse wheel | Zoom flight view or solar-system map |
| Home | Reset zoom |
| O | Toggle current rocket orbit display |
| M | Toggle full solar-system overview |
| P | Toggle predicted rocket trajectory |
| G | Toggle grid |
| V | Toggle velocity vector; also available from the flight HUD |
| F5 | Save current slot |
| F9 | Load current slot |
| Escape | Pause / resume |

Flight saves are stored in the user's Godot application data directory under `saves/`. The active vehicle design can be saved separately as `rocket_design.json` in the same user data area.

## Content catalog and mods

The editable built-in catalog is [`data/content_catalog.json`](data/content_catalog.json). Mods can override only the values they need, add new planets, moons, rocket parts and presets, or replace the full catalog. Put the mod JSON at `mods/content_catalog.json` inside the game's Godot user data directory (`user://`). The full directory can be found with `OS.get_user_data_dir()`. See [MODDING.md](MODDING.md) for the overlay format and examples. The game validates the combined catalog before loading it; an invalid mod is ignored and the built-in data remains available.

The catalog is JSON with `schema_version: 1` and four main sections:

- `system`: gravitational constant, astronomical unit, Sun data and color, ephemeris epoch, Earth's atmosphere, and `small_body_belts`. Belt bounds use AU; particle count, seed, display size, opacity, and RGB color control their overview-map appearance. Optional `collision_radius_min_m` and `collision_radius_max_m` set the test-particle collision sizes in metres. Atmosphere profile arrays correspond by index; altitudes are metres, temperatures kelvin, lapse rates kelvin per metre, and pressures pascals.
- `moon`: mass and radius in SI units, orbital and rotation parameters, sphere-of-influence radius, solidity, and display color. The orbit elements ending in `_rad` are radians; periods are seconds.
- `planets`: each planet's mass (kg), radius (m), Keplerian elements and element rates, orbital period (days), rotation rate (rad/s), solidity, RGB display color, and atmosphere model. `a` is in astronomical units; angles are degrees and element rates are per Julian century. Each atmosphere provides its model (`none`, `standard`, or `exponential`), physical and visual height (m), surface density (kg/m³), scale height (m), temperature (K), gas constant (J/(kg·K)), heat-capacity ratio, and RGB color. `surface_color_rgb` can override a body's color in the close-up view; optional `rings` define inner/outer radius ratios, color, and opacity. `satellites` contains each moon's mass, radius, circular orbit radius and period, phase at the ephemeris epoch, optional `orbital_direction` (`-1` for retrograde, otherwise prograde), rotation rate, solidity, color, and optional atmosphere data.
- `rocket`: a default design and named presets reference reusable `stage_parts` by `id`. A stage part defines dry mass and fuel capacity (kg), sea-level and vacuum thrust (N per engine), fuel flow (kg/s per engine), and engine count. `builder_options` defines payload choices, editable payload-mass limits, engine-count choices and tank-scale choices shown by the workshop.

Keep required fields and array lengths intact when editing. Preset/default stage references must match defined part IDs, and each design must contain 2–8 stages. The loader validates these relationships before accepting a mod.

## Important

The vehicle assembly system supports 2–8 configurable stages. It checks engine specific impulse (220–380 s sea-level and 250–465 s vacuum), stage mass fractions, ignition and burnout thrust-to-weight, total mass (maximum 5,000 tonnes) and total ideal delta-v (8.5–16.5 km/s). Invalid designs cannot be launched or saved. Stage-level values remain an abstraction rather than a detailed component-by-component engineering model. Infinite propellant is a per-save cheat option selected during new-game setup; fuel does not deplete, but the propellant still contributes to vehicle mass and staging remains manual in this mode. The velocity vector can be toggled independently with V or the flight HUD button, and its visibility is saved with the flight.

This remains an early Earth-centred prototype. The multi-stage vehicle, adaptive substepping, gimbal, lift, heating, gravity-turn and powered-landing guidance are simplified gameplay models, not validated launch-vehicle engineering. Planetary positions use time-dependent Keplerian orbital elements and approximate two-dimensional ephemerides rather than a live n-body solar-system integration. Major planetary moons are included as simplified circular, coplanar orbits and affect gravity and collision checks; rings remain visual-only. Belt particles are deterministic massless test particles with individual Sun-centered orbital paths; the optional small-body collision setting checks their swept paths against the spacecraft, but particles do not mutually interact or perturb the spacecraft gravitationally. Rocket gravity is evaluated in a heliocentric inertial frame and converted to Earth-relative acceleration, including differential solar, lunar, planetary and modeled satellite gravity. This is more consistent than a stationary-Earth approximation, but the planetary ephemerides remain approximate and do not model full three-dimensional motion. Godot's standard `Vector2` coordinates are single precision, so the flight state, ephemeris and interplanetary transfer-search integration now retain double-precision coordinate components internally, including collision checks and target-relative closest-approach calculations. Gravity, local-body distances, atmosphere sampling, and predicted trajectories use these components before conversion to display vectors. Rendering and legacy vector-based interfaces remain approximate at interplanetary scales, and planetary surface operations still require further validation. Interplanetary transfer estimates assume simplified planar trajectories; the autopilot calculates a transfer, begins capture while still inbound inside the destination sphere of influence, captures into an ellipse with the selected orbit altitude as periapsis, and circularizes at that altitude. Precise transfer-search sampling is bounded to reduce long main-thread stalls. Future departure-window scans propagate the spacecraft under the modeled gravity field rather than assuming a circular Earth orbit; the scan is still a bounded sample of candidate dates and trajectories, not a global optimum. Deliberate gravity-assist route search is not implemented, so the autopilot does not claim to plan gravity-assist missions. Powered landing guidance is available from a stable orbit around the Moon or a solid planet, but terrain, parachutes, landing legs and detailed surface operations are not implemented. Gas-giant reference levels are atmospheric loss boundaries, not solid surfaces. Lunar departure timing is a two-body phase estimate. Planetary atmospheric profiles and heating are approximations, and heating does not yet damage or destroy the vehicle. Detailed tank and engine structural modelling and higher-fidelity aerodynamic coefficients remain future simulation improvements. Multiplayer supports a host and up to 15 guests. Physics Versus uses the compressed solar-system scale and infinite propellant. Weapons are defined in `data/content_catalog.json` and include lasers, ballistic guns, and guided missiles. EOS Internet operation requires the optional EOSG extension and real cross-network testing before release.


## Regenerate the splash screen

The splash artwork is rendered by Godot using the same rocket design data and `RocketVisual` renderer used during gameplay. To regenerate the 1920×1080 PNG after changing the default rocket or its visuals, run this from the repository root:

```bash
godot --path Gravity --script res://tools/generate_splash.gd
```

The generator replaces `Gravity/splash.png`, which is already configured as the project boot splash.
