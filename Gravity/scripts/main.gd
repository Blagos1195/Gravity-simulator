extends Control

class MenuBackdrop extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var viewport := size
		var rng := RandomNumberGenerator.new()
		rng.seed = 194711
		for index in range(180):
			var star_position := Vector2(rng.randf_range(0.0, viewport.x), rng.randf_range(0.0, viewport.y))
			var star_size := rng.randf_range(0.45, 1.35)
			var brightness := rng.randf_range(0.25, 0.75)
			draw_circle(star_position, star_size, Color(0.62, 0.76, 0.86, brightness))
		var planet_center := Vector2(viewport.x * 0.79, viewport.y * 0.55)
		var planet_radius := minf(viewport.y * 0.27, viewport.x * 0.18)
		draw_circle(planet_center, planet_radius * 1.08, Color(0.12, 0.28, 0.36, 0.12))
		draw_circle(planet_center, planet_radius, Color(0.055, 0.105, 0.14, 0.96))
		draw_arc(planet_center, planet_radius, -2.55, 2.55, 96, Color(0.26, 0.56, 0.65, 0.55), 2.0, true)
		draw_arc(planet_center, planet_radius * 1.22, -2.2, 1.85, 96, Color(0.28, 0.52, 0.61, 0.24), 1.0, true)
		draw_line(Vector2(viewport.x * 0.53, viewport.y * 0.81), Vector2(viewport.x * 0.94, viewport.y * 0.24), Color(0.2, 0.38, 0.46, 0.12), 1.0, true)


class FlightInstrumentDisplay extends Control:
	var telemetry: Dictionary = {}

	func set_telemetry(values: Dictionary) -> void:
		telemetry = values
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.052, 0.068, 0.96))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.22, 0.31, 0.36, 0.95), false, 1.0)
		var gap := 8.0
		var cell_width := (size.x - 24.0 - gap * 3.0) / 4.0
		var labels := ["SPEED", "ALTITUDE", "VERTICAL SPEED", "HEADING"]
		var values := [str(telemetry.get("speed", "0 m/s")), str(telemetry.get("altitude", "0 km")), str(telemetry.get("vertical_speed", "0 m/s")), str(telemetry.get("heading", "000°"))]
		for index in range(4):
			var x := 12.0 + float(index) * (cell_width + gap)
			var rect := Rect2(Vector2(x, 10.0), Vector2(cell_width, 66.0))
			draw_rect(rect, Color(0.055, 0.078, 0.092, 0.9))
			draw_rect(rect, Color(0.16, 0.24, 0.28, 0.95), false, 1.0)
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(8.0, 17.0), labels[index], HORIZONTAL_ALIGNMENT_LEFT, cell_width - 16.0, 10, Color(0.52, 0.68, 0.72))
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(8.0, 48.0), values[index], HORIZONTAL_ALIGNMENT_LEFT, cell_width - 16.0, 20, Color(0.88, 0.95, 0.94))
		var bar_width := maxf(40.0, size.x - 24.0)
		var bar_cell_width := (bar_width - 16.0) / 3.0
		var bars := [
			{"label": "PROPELLANT", "fraction": clampf(float(telemetry.get("fuel_fraction", 0.0)), 0.0, 1.0), "color": Color(0.36, 0.75, 0.66)},
			{"label": "RCS", "fraction": clampf(float(telemetry.get("rcs_fraction", 0.0)), 0.0, 1.0), "color": Color(0.42, 0.68, 0.82)},
			{"label": "THROTTLE", "fraction": clampf(float(telemetry.get("throttle", 0.0)), 0.0, 1.0), "color": Color(0.9, 0.68, 0.32)}
		]
		for index in range(bars.size()):
			var bar: Dictionary = bars[index]
			var x := 12.0 + float(index) * (bar_cell_width + 8.0)
			draw_string(ThemeDB.fallback_font, Vector2(x, 100.0), str(bar.label), HORIZONTAL_ALIGNMENT_LEFT, bar_cell_width, 10, Color(0.52, 0.68, 0.72))
			var track := Rect2(Vector2(x, 108.0), Vector2(bar_cell_width, 7.0))
			draw_rect(track, Color(0.09, 0.13, 0.15))
			draw_rect(Rect2(track.position, Vector2(track.size.x * float(bar.fraction), track.size.y)), bar.color)
		draw_string(ThemeDB.fallback_font, Vector2(12.0, size.y - 9.0), str(telemetry.get("warp", "TIME WARP x1")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 24.0, 12, Color(0.82, 0.88, 0.86))

const SimulationView = preload("res://scripts/simulation_view.gd")
const NetworkInterpolation = preload("res://scripts/network_interpolation.gd")
const GravityTheme = preload("res://scripts/ui_theme.gd")
const ModuleGraph = preload("res://scripts/module_graph.gd")
const StagingSystem = preload("res://scripts/staging_system.gd")
const ResourceNetwork = preload("res://scripts/resource_network.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")
const RocketBuilder = preload("res://scripts/rocket_builder.gd")
const RocketVisual = preload("res://scripts/rocket_visual.gd")
const FlightComputer = preload("res://scripts/flight_computer.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")
const RoutePlanner = preload("res://scripts/route_planner.gd")
const MultiplayerGameModes = preload("res://scripts/multiplayer_game_modes.gd")
const CombatSystem = preload("res://scripts/combat_system.gd")
const OrbitalPropagator = preload("res://scripts/orbital_propagator.gd")
const SpaceDiscovery = preload("res://scripts/space_discovery.gd")
const MissionSystem = preload("res://scripts/mission_system.gd")
const SpaceObjectPhysics = preload("res://scripts/space_object_physics.gd")
const ScenarioLab = preload("res://scripts/scenario_lab.gd")
const STARTING_FUNDS := 150000000.0
const LAUNCH_BASE_COST := 1000000.0
const LAUNCH_COST_PER_KG := 75.0
const SAVE_DIR := "user://saves"
const AUTOSAVE_INTERVAL := 60.0
const DOCKING_CAPTURE_DISTANCE := 100.0
const DOCKING_CAPTURE_SPEED := 2.5
const DOCKING_ASSIST_MAX_RANGE := 2000000.0
const DOCKING_ASSIST_ACCELERATION := 0.15
const DOCKING_ASSIST_MAX_CLOSING_SPEED := 8.0
const RENDEZVOUS_ESTIMATED_ASCENT_TIME_S := 360.0
const NETWORK_MAX_SNAPSHOT_BYTES := 4194304
const NETWORK_MAX_VEHICLES := 32
const NETWORK_EOS_CHUNK_BYTES := 900
const NETWORK_EOS_MAX_CHUNKS := 5000
const NETWORK_EOS_TRANSFER_TIMEOUT_MSEC := 30000
const NETWORK_PAYLOAD_SNAPSHOT := 1
const NETWORK_PAYLOAD_STATE := 2
const NETWORK_MAX_CONTROL_REQUESTS_PER_SECOND := 40
const NETWORK_MAX_COMBAT_PROJECTILES := 128
const NETWORK_APPROVAL_TIMEOUT_S := 30.0
const EOS_MULTIPLAYER_MAX_PLAYERS := 16
const EOS_MULTIPLAYER_BUCKET_ID := "gravity-simulator-v1"
const EOS_JOIN_CODE_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const EOS_MULTIPLAYER_TRANSPORT := 1
const EOS_WINDOWS_ENABLE_OVERLAY_OPENGL_FLAG := 64

class OrbitPreviewControl extends Control:
	var preview_bound := true
	var preview_eccentricity := 0.0
	var preview_periapsis := 0.0
	var preview_apoapsis := 0.0

	func set_orbit(bound: bool, eccentricity: float, periapsis: float, apoapsis: float) -> void:
		preview_bound = bound
		preview_eccentricity = clampf(eccentricity, 0.0, 0.95)
		preview_periapsis = maxf(0.0, periapsis)
		preview_apoapsis = maxf(preview_periapsis, apoapsis)
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var body_radius := clampf(minf(size.x, size.y) * 0.075, 10.0, 18.0)
		draw_circle(center, body_radius + 5.0, Color(0.12, 0.28, 0.44, 0.45))
		draw_circle(center, body_radius, Color(0.16, 0.39, 0.72))
		draw_arc(center, body_radius, 0.0, TAU, 72, Color(0.45, 0.72, 1.0), 1.5)
		var orbit_radius := clampf(minf(size.x, size.y) * 0.28, 55.0, 96.0)
		var curves := [
			{"radius": orbit_radius * (1.0 - preview_eccentricity * 0.18), "color": Color(0.35, 0.78, 1.0, 0.72)},
			{"radius": orbit_radius * 0.78, "color": Color(0.55, 0.88, 1.0, 0.34)},
			{"radius": orbit_radius * 1.20, "color": Color(0.55, 0.88, 1.0, 0.22)}
		]
		for curve in curves:
			draw_arc(center, float(curve.radius), 0.0, TAU, 96, curve.color, 1.4)
		var angle := 0.55
		var marker_radius := orbit_radius * (1.0 - preview_eccentricity * 0.18)
		var marker := center + Vector2(cos(angle), sin(angle)) * marker_radius
		draw_circle(marker, 4.5, Color(1.0, 0.86, 0.35))

var mode := "menu"
var network_role := ""
var network_moderation_role := "player"
var network_transport := ""
var network_operation_in_progress := false
var eos_platform_ready := false
var eos_credentials_factory: Callable
var network_snapshot_elapsed := 0.0
var network_state_sequence := 0
var network_last_state_sequence := -1
var network_interpolation := NetworkInterpolation.new()
var network_roster_signature := ""
var network_payload_transfer_id := 0
var network_payload_receivers: Dictionary = {}
var network_payload_receive_bytes := 0
var network_authorized_peer_id := 0
var network_pending_peer_id := 0
var network_pending_peer_queue: Array[int] = []
var network_approval_timer: Timer
var network_approval_dialog: ConfirmationDialog
var network_control_window_start_msec := 0
var network_control_request_count := 0
var network_rotation_controls: Dictionary = {}
var network_peer_accounts: Dictionary = {}
var network_player_roster: Dictionary = {}
var network_player_ready: Dictionary = {}
var network_peer_flight_ready: Dictionary = {}
var network_roster_panel: VBoxContainer
var network_disconnected_slots: Dictionary = {}
const NETWORK_RECONNECT_GRACE_SECONDS := 60.0
var network_peer_vehicle_names: Dictionary = {}
var network_local_vehicle_name := ""
var network_spectator_vehicle_name := ""
var network_host_vehicle_name := ""
var network_control_windows: Dictionary = {}
var network_control_counts: Dictionary = {}
var network_peer_rotation_controls: Dictionary = {}
var realism := "Realistic"
var world_scale := "Compressed"
var game_mode := "Sandbox"
var career_enabled := false
var infinite_weightless_fuel := false
var simulator_scenario := {
	"body": "Earth",
	"altitude_km": 200.0,
	"radial_speed_m_s": 0.0,
	"tangential_speed_m_s": 7784.0,
	"preset": "Custom",
	"rendezvous_target": false
}
var simulate_belt_collisions := false
var save_slot := 1
var new_game_slot := 1
var pending_network_host_transport := ""
var pending_network_host_port := 24565
var pending_network_host_bind_address := "127.0.0.1"
var sim
var active_route_planner: Window
var fleet_sims: Array = []
var pending_debris: Array[Dictionary] = []
var rendezvous_launch_preparations: Dictionary = {}
var debris_sequence := 0
var active_vehicle_index := 0
var fleet_time_backlog := 0.0
var discovery_state: Dictionary = SpaceDiscovery.new_campaign_state()
var funds := STARTING_FUNDS
var economy_last_sim_time := 0.0
var total_revenue_earned := 0.0
var total_operating_costs := 0.0
var funds_label: Label
var mission_state: Dictionary = MissionSystem.new_state()
var orbited_body_names: Dictionary = {}
var vehicle_selector: OptionButton
var telescope_button: Button
var missions_button: Button
var docking_links: Array[Dictionary] = []
var docking_assists: Dictionary = {}
var docking_assist_modes: Dictionary = {}
var autosave_elapsed := 0.0
var autosave_enabled := true
var speed_unit := "m/s"
var altitude_unit := "km"
var rebinding_action := ""
var rebinding_button: Button
var network_dialog_status: Label
var network_invite_code_field: LineEdit
var network_host_code_field: LineEdit
var network_leave_button: Button
var network_eos_account_button: Button
var network_join_account_button: Button
const CONTROL_BINDINGS := {
	"engine_toggle": ["ENGINE TOGGLE", KEY_W],
	"throttle_cutoff": ["ENGINE CUTOFF", KEY_S],
	"rotate_left": ["ROTATE LEFT", KEY_A],
	"rotate_right": ["ROTATE RIGHT", KEY_D],
	"pause_game": ["PAUSE", KEY_ESCAPE],
	"stage_next": ["NEXT STAGE", KEY_SPACE],
	"stage_separation": ["STAGE SEPARATION", KEY_X],
	"guidance_toggle": ["GUIDANCE", KEY_H]
}
var status_label: Label
var menu_root: VBoxContainer
var settings_root: VBoxContainer
var hud_root: Control
var flight_hud_top: PanelContainer
var flight_hud_right_panel: PanelContainer
var flight_hud_right_scroll: ScrollContainer
var flight_hud_bottom: Label
var flight_instruments: FlightInstrumentDisplay
var flight_hud_right: VBoxContainer
var network_lobby_code_label: Label
var network_lobby_code := ""
var network_host_is_public := false
var network_game_mode := MultiplayerGameModes.COOP_CAMPAIGN
var network_host_role := "pilot"
var network_guest_role := "pilot"
var network_challenge := "earth_orbit"
var network_build_budget := 250000000.0
var network_max_stages := 6
var network_max_mass_kg := 250000.0
var network_max_weapons := 4
var network_preparation_seconds := 90.0
var network_host_preparation_input: SpinBox
var network_world_scale := "Multiplayer 0.01x"
var network_previous_world_scale := "Compressed"
var network_previous_realism := "Realistic"
var network_previous_infinite_fuel := false
var network_vehicle_builder: RocketBuilder
var network_vehicle_builder_window: Window
var network_host_scale_selector: OptionButton
var network_host_budget_input: SpinBox
var network_host_stages_input: SpinBox
var network_host_mass_input: SpinBox
var network_host_weapons_input: SpinBox
var network_match: Dictionary = MultiplayerGameModes.new_match()
var network_match_started_msec := 0
var network_match_last_sync_msec := 0
var network_authorized_peer_ids: Dictionary = {}
var network_match_elapsed_seconds := 0.0
var network_match_label: Label
var network_combat_states: Dictionary = {}
var network_combat_projectiles: Array[Dictionary] = []
var network_combat_debris: Array[Dictionary] = []
var network_weapon_cooldowns: Dictionary = {}
var network_combat_last_sync_msec := 0
var network_selected_weapon := CombatSystem.LASER
var network_weapon_buttons: Dictionary = {}
var network_moderation_peer_picker: OptionButton
var network_kick_player_button: Button
var network_transfer_host_button: Button
var network_ban_target_picker: OptionButton
var network_ban_reason_input: LineEdit
var network_permanent_ban_toggle: CheckBox
var network_ban_button: Button
var network_unban_button: Button
var network_admin_button: Button
var network_remove_admin_button: Button
var network_view_bans_button: Button
var network_view_audit_button: Button
var network_moderation_target_ids: Array[String] = []
var network_results_window: Window
var network_results_signature := ""
var network_host_privacy: OptionButton
var network_join_lobby_mode: OptionButton
var network_public_lobby_row: VBoxContainer
var network_public_lobby_selector: OptionButton
var scale_factor := 1.0
var rocket_design: Dictionary = RocketDesign.create_default()
var active_builder: Control
var design_stats_label: Label
var design_error_label: Label
var design_preview: Control
var stage_manager_picker: OptionButton
var stage_manager_status: Label

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	var main_window := get_tree().root
	if not main_window.close_requested.is_connected(_show_quit_confirmation):
		main_window.close_requested.connect(_show_quit_confirmation)
	theme = GravityTheme.create_theme()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	_configure_input_actions()
	_load_general_settings()
	_build_menu()

func _show_quit_confirmation() -> void:
	var existing := get_node_or_null("QuitConfirmation")
	if existing is ConfirmationDialog:
		existing.popup_centered()
		return
	var dialog := ConfirmationDialog.new()
	dialog.name = "QuitConfirmation"
	dialog.transient = true
	dialog.always_on_top = true
	dialog.title = "QUIT GRAVITY"
	dialog.dialog_text = "Are you sure you want to quit?"
	dialog.ok_button_text = "QUIT"
	dialog.cancel_button_text = "CANCEL"
	dialog.confirmed.connect(func(): get_tree().quit())
	add_child(dialog)
	dialog.popup_centered()

func _configure_input_actions() -> void:
	var config := ConfigFile.new()
	config.load("user://controls.cfg")
	for action in CONTROL_BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var keycode := int(config.get_value("controls", action, CONTROL_BINDINGS[action][1]))
		if action == "pause_game" and keycode == KEY_SPACE:
			keycode = KEY_ESCAPE
		var key_event := InputEventKey.new()
		key_event.keycode = keycode
		InputMap.action_add_event(action, key_event)

func _save_controls() -> void:
	var config := ConfigFile.new()
	for action in CONTROL_BINDINGS:
		var events := InputMap.action_get_events(action)
		if not events.is_empty() and events[0] is InputEventKey:
			config.set_value("controls", action, int(events[0].keycode))
	config.save("user://controls.cfg")

func _load_general_settings() -> void:
	var config := ConfigFile.new()
	config.load("user://settings.cfg")
	autosave_enabled = bool(config.get_value("general", "autosave", true))
	speed_unit = str(config.get_value("general", "speed_unit", "m/s"))
	altitude_unit = str(config.get_value("general", "altitude_unit", "km"))
	if speed_unit not in ["m/s", "km/h", "km/s"]:
		speed_unit = "m/s"
	if altitude_unit not in ["m", "km", "ft", "mi"]:
		altitude_unit = "km"
	simulate_belt_collisions = bool(config.get_value("general", "simulate_belt_collisions", false))
	var fullscreen := bool(config.get_value("general", "fullscreen", false))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _save_general_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("general", "autosave", autosave_enabled)
	config.set_value("general", "speed_unit", speed_unit)
	config.set_value("general", "altitude_unit", altitude_unit)
	config.set_value("general", "simulate_belt_collisions", simulate_belt_collisions)
	config.set_value("general", "fullscreen", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	config.save("user://settings.cfg")

func _input(event: InputEvent) -> void:
	if network_role == "client" and mode == "flight" and event is InputEventKey and not event.echo:
		if is_instance_valid(sim) and sim._flight_input_blocked_by_gui():
			return
		if event.is_action_pressed("pause_game"):
			get_viewport().set_input_as_handled()
			return
		var network_action := _network_action_for_key(event)
		if not network_action.is_empty():
			rpc_id(1, "_network_request_control", network_action, event.pressed)
			get_viewport().set_input_as_handled()
			return
	if network_role == "host" and network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS and mode == "flight" and event is InputEventKey and event.pressed and event.is_action_pressed("pause_game"):
		get_viewport().set_input_as_handled()
		return
	if network_role == "host" and mode == "flight" and event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F1:
				_fire_network_weapon(0, CombatSystem.LASER)
				get_viewport().set_input_as_handled()
				return
			KEY_F2:
				_fire_network_weapon(0, CombatSystem.GUN)
				get_viewport().set_input_as_handled()
				return
			KEY_F3:
				_fire_network_weapon(0, CombatSystem.MISSILE)
				get_viewport().set_input_as_handled()
				return
	if rebinding_action.is_empty() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		rebinding_action = ""
		if is_instance_valid(rebinding_button):
			rebinding_button.text = _binding_label(str(rebinding_button.get_meta("action")))
		rebinding_button = null
		return
	var candidate_key: int = int(event.keycode)
	for action in CONTROL_BINDINGS:
		if action == rebinding_action:
			continue
		for assigned_event in InputMap.action_get_events(action):
			if assigned_event is InputEventKey and assigned_event.keycode == candidate_key:
				if is_instance_valid(rebinding_button):
					rebinding_button.text = "KEY ALREADY ASSIGNED"
				return
	var key_event := InputEventKey.new()
	key_event.keycode = candidate_key
	InputMap.action_erase_events(rebinding_action)
	InputMap.action_add_event(rebinding_action, key_event)
	_save_controls()
	if is_instance_valid(rebinding_button):
		rebinding_button.text = _binding_label(rebinding_action)
	rebinding_action = ""
	rebinding_button = null

func _binding_label(action: String) -> String:
	var events := InputMap.action_get_events(action)
	var key_name := "UNBOUND"
	if not events.is_empty() and events[0] is InputEventKey:
		key_name = OS.get_keycode_string(events[0].keycode)
	return "%s  [%s]" % [str(CONTROL_BINDINGS[action][0]), key_name]

func _add_rebind_button(parent: Node, action: String) -> void:
	var button := Button.new()
	button.set_meta("action", action)
	button.text = _binding_label(action)
	button.custom_minimum_size = Vector2(0, 42)
	button.pressed.connect(func():
		rebinding_action = action
		rebinding_button = button
		button.text = "PRESS A KEY  •  ESC TO CANCEL"
	)
	parent.add_child(button)

func _process(delta: float) -> void:
	_fit_windows_to_screen()
	if mode == "flight":
		_refresh_flight_instruments()
	_expire_network_payloads()
	_expire_disconnected_network_slots()
	if mode == "flight":
		if network_role == "client":
			_update_network_interpolation()
			_update_network_gameification()
			return
		_advance_fleet(delta)
		_update_network_combat(delta)
		autosave_elapsed += delta
		if autosave_enabled and autosave_elapsed >= AUTOSAVE_INTERVAL:
			autosave_elapsed = 0.0
			_save_game(true)
		if network_role == "host":
			_update_network_gameification()
			network_snapshot_elapsed += delta
			if network_snapshot_elapsed >= 0.1:
				network_snapshot_elapsed = 0.0
				_broadcast_network_state()
			var current_roster := _network_roster_signature()
			if current_roster != network_roster_signature:
				network_roster_signature = current_roster
				_broadcast_network_snapshot()

func _network_action_for_key(event: InputEventKey) -> String:
	var keycode := event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	match keycode:
		KEY_W:
			return "engine_toggle" if event.pressed else ""
		KEY_S:
			return "engine_cutoff" if event.pressed else ""
		KEY_SPACE:
			return "stage_next" if event.pressed else ""
		KEY_X:
			return "stage_separation" if event.pressed else ""
		KEY_H:
			return "guidance_toggle" if event.pressed else ""
		KEY_F1:
			return "fire_laser" if event.pressed else ""
		KEY_F2:
			return "fire_gun" if event.pressed else ""
		KEY_F3:
			return "fire_missile" if event.pressed else "" if event.pressed else ""
		KEY_A:
			return "rotate_left"
		KEY_D:
			return "rotate_right"
	return ""

func _start_lan_host(port: int, bind_address: String = "127.0.0.1") -> bool:
	if port < 1024 or port > 65535:
		_set_network_status("CHOOSE A PORT BETWEEN 1024 AND 65535")
		return false
	if not _is_private_multiplayer_address(bind_address) or not IP.get_local_addresses().has(bind_address):
		_set_network_status("HOST ONLY ON A LOCAL OR PRIVATE VPN IPv4 ADDRESS")
		return false
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_address)
	var error := peer.create_server(port, EOS_MULTIPLAYER_MAX_PLAYERS - 1)
	if error != OK:
		_set_network_status("COULD NOT HOST ON PORT %d  •  %s" % [port, error_string(error)])
		return false
	multiplayer.multiplayer_peer = peer
	_prepare_network_session("host", "lan")
	network_roster_signature = _network_roster_signature()
	network_snapshot_elapsed = 0.0
	_set_network_status("PRIVATE NETWORK HOST  •  %s:%d" % [bind_address, port])
	_show_network_wait_screen()
	return true

func _join_lan_session(address: String, port: int) -> bool:
	var host_address := address.strip_edges()
	if not _is_private_multiplayer_address(host_address) or port < 1024 or port > 65535:
		_set_network_status("ENTER A PRIVATE LAN/VPN IPv4 ADDRESS AND PORT (1024–65535)")
		return false
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(host_address, port)
	if error != OK:
		_set_network_status("COULD NOT CONNECT  •  %s" % error_string(error))
		return false
	multiplayer.multiplayer_peer = peer
	_prepare_network_session("joining", "lan")
	_connect_network_client_signals()
	_set_network_status("CONNECTING TO %s:%d ..." % [host_address, port])
	_show_network_wait_screen()
	return true

func _prepare_network_session(role: String, transport: String) -> void:
	if network_role.is_empty():
		network_previous_world_scale = world_scale
		network_previous_realism = realism
		network_previous_infinite_fuel = infinite_weightless_fuel
	network_role = role
	network_transport = transport
	_initialize_network_combat()
	network_authorized_peer_id = 0
	network_pending_peer_id = 0
	network_pending_peer_queue.clear()
	network_authorized_peer_ids.clear()
	network_match = MultiplayerGameModes.new_match(
		network_game_mode,
		network_host_role,
		network_guest_role,
		network_challenge,
		network_preparation_seconds
	)
	network_match_started_msec = Time.get_ticks_msec()
	if network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING]:
		world_scale = network_world_scale
		infinite_weightless_fuel = false
		realism = "Realistic"
		PlanetarySystem.set_world_scale(network_world_scale)
		FlightComputer.set_world_scale(network_world_scale)
	if role == "host" and network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING] and is_instance_valid(sim):
		sim.world_scale = world_scale
		sim.realism = realism
		sim.infinite_weightless_fuel = false
		sim.allow_time_warp_input = false
		sim.time_warp = 1.0
		sim.paused = false
		if not _place_network_vehicle_in_orbit(sim, 0.0):
			_set_network_status("COULD NOT PREPARE THE MULTIPLAYER STARTING ORBIT.")
	network_rotation_controls.clear()
	network_payload_transfer_id = 0
	network_payload_receivers.clear()
	network_payload_receive_bytes = 0
	network_peer_accounts.clear()
	network_peer_vehicle_names.clear()
	network_player_ready.clear()
	network_host_vehicle_name = str(sim.vehicle_name) if role == "host" and _network_requires_player_vehicles() and is_instance_valid(sim) else ""
	network_local_vehicle_name = ""
	network_spectator_vehicle_name = ""
	network_control_windows.clear()
	network_control_counts.clear()
	network_peer_rotation_controls.clear()
	network_payload_receivers.clear()
	network_payload_receive_bytes = 0
	network_state_sequence = 0
	network_last_state_sequence = -1
	network_interpolation.reset()
	if not multiplayer.peer_connected.is_connected(_on_network_peer_connected):
		multiplayer.peer_connected.connect(_on_network_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_network_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_network_peer_disconnected)
	if transport == "eos":
		var eos_multiplayer := _eos_multiplayer_service()
		if eos_multiplayer != null and eos_multiplayer.has_signal("peer_joined"):
			var callback := Callable(self, "_on_eos_peer_joined")
			if not eos_multiplayer.is_connected("peer_joined", callback):
				eos_multiplayer.connect("peer_joined", callback)
	if mode == "flight" and network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS:
		_build_flight_hud()

func _connect_network_client_signals() -> void:
	if not multiplayer.connected_to_server.is_connected(_on_network_connected_to_server):
		multiplayer.connected_to_server.connect(_on_network_connected_to_server)
	if not multiplayer.connection_failed.is_connected(_on_network_connection_failed):
		multiplayer.connection_failed.connect(_on_network_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_network_server_disconnected):
		multiplayer.server_disconnected.connect(_on_network_server_disconnected)
	var eos_multiplayer := _eos_multiplayer_service()
	if eos_multiplayer != null and eos_multiplayer.has_signal("peer_replaced"):
		var migration_callback := Callable(self, "_on_eos_peer_replaced")
		if not eos_multiplayer.is_connected("peer_replaced", migration_callback):
			eos_multiplayer.connect("peer_replaced", migration_callback)
		if eos_multiplayer.has_signal("migration_failed"):
			var failure_callback := Callable(self, "_on_eos_migration_failed")
			if not eos_multiplayer.is_connected("migration_failed", failure_callback):
				eos_multiplayer.connect("migration_failed", failure_callback)

func _eos_platform_service() -> Node:
	return get_node_or_null("/root/HPlatform")

func _eos_auth_service() -> Node:
	return get_node_or_null("/root/HAuth")

func _eos_multiplayer_service() -> Node:
	return get_node_or_null("/root/GravityEOSMultiplayer")

func _eos_services_available() -> bool:
	return (
		_eos_platform_service() != null
		and _eos_auth_service() != null
	)

func _refresh_eos_account_button() -> void:
	var profile := get_node_or_null("/root/LocalPlayer")
	var button_text := "SET LOCAL USERNAME"
	if profile != null and bool(profile.call("is_signed_in")):
		button_text = "PLAYER: %s" % str(profile.get("username"))
	for account_button in [network_eos_account_button, network_join_account_button]:
		if is_instance_valid(account_button):
			account_button.text = button_text
			account_button.disabled = false

func _sign_in_to_eos() -> void:
	_show_local_player_dialog_window()

func _ensure_eos_online_ready() -> bool:
	var profile := get_node_or_null("/root/LocalPlayer")
	if profile == null or not bool(profile.call("is_signed_in")):
		_set_network_status("SET A LOCAL USERNAME BEFORE USING EOS INTERNET PLAY.")
		return false
	if not _eos_services_available():
		_set_network_status("EOSG IS NOT INSTALLED. ENABLE IT IN PROJECT SETTINGS > PLUGINS.")
		return false
	var platform := _eos_platform_service()
	var auth := _eos_auth_service()
	if not eos_platform_ready:
		var credentials: Variant = _create_eos_credentials()
		if credentials == null:
			return false
		if OS.get_name() == "Windows":
			platform.set("flags", int(platform.get("flags")) | EOS_WINDOWS_ENABLE_OVERLAY_OPENGL_FLAG)
		var setup_succeeded := bool(await platform.call("setup_eos_async", credentials))
		if not setup_succeeded:
			_set_network_status("EOS PLATFORM SETUP FAILED. CHECK THE EOSG LOG AND CREDENTIALS.")
			return false
		eos_platform_ready = true
	var display_name := str(profile.get("username")).strip_edges()
	if display_name.is_empty():
		_set_network_status("ENTER A LOCAL USERNAME.")
		return false
	var product_user_id := str(auth.get("product_user_id"))
	var current_display_name := str(auth.get("display_name"))
	if product_user_id.is_empty() or current_display_name != display_name:
		if not product_user_id.is_empty():
			var eos_multiplayer := _eos_multiplayer_service()
			if eos_multiplayer != null and bool(eos_multiplayer.call("is_active")):
				_set_network_status("LEAVE YOUR EOS SESSION BEFORE SWITCHING LOCAL USERNAMES.")
				return false
			var logout_result: Variant = await auth.call("logout_async")
			if logout_result is int and logout_result != 0:
				_set_network_status("COULD NOT SWITCH THE EOS DEVICE SESSION. CHECK THE EOSG LOG.")
				return false
		_set_network_status("CONNECTING TO EOS USING YOUR LOCAL USERNAME ...")
		var login_succeeded := bool(await auth.call("login_anonymous_async", display_name))
		if not login_succeeded:
			_set_network_status("EOS DEVICE SIGN-IN FAILED. CHECK THE EOSG LOG.")
			return false
	if str(auth.get("product_user_id")).is_empty():
		_set_network_status("EOS DID NOT RETURN A PRODUCT USER ID.")
		return false
	var moderation := get_node_or_null("/root/GravityModeration")
	if moderation == null or not bool(moderation.call("is_configured")):
		_set_network_status("CLOUDFLARE MODERATION SERVICE IS NOT CONFIGURED. EOS MULTIPLAYER IS LOCKED UNTIL BAN CHECKS ARE AVAILABLE.")
		return false
	var moderation_result: Dictionary = await moderation.call("authenticate")
	if not bool(moderation_result.get("success", false)):
		var moderation_data: Dictionary = moderation_result.get("data", {})
		_set_network_status("MULTIPLAYER ACCESS DENIED: %s" % str(moderation_data.get("error", "MODERATION SERVICE UNAVAILABLE")))
		return false
	var moderation_data: Dictionary = moderation_result.get("data", {})
	network_moderation_role = str(moderation_data.get("role", "player"))
	_refresh_eos_account_button()
	_set_network_status("EOS DEVICE IDENTITY READY  •  MODERATION ROLE: %s" % network_moderation_role.to_upper())
	return true

func _show_local_player_dialog_window() -> void:
	var profile := get_node_or_null("/root/LocalPlayer")
	if profile == null:
		_set_network_status("LOCAL PLAYER PROFILE IS NOT AVAILABLE.")
		return
	var window := Control.new()
	window.name = "LocalPlayerScreen"
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(window)
	var surface := PanelContainer.new()
	surface.theme = theme
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(surface)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	surface.add_child(margin)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 14)
	margin.add_child(layout)
	var description := Label.new()
	description.text = "Choose a display name stored only on this device. It is not an account or identity verification."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(description)
	var username := LineEdit.new()
	username.placeholder_text = "Username"
	username.max_length = 20
	username.text = str(profile.get("username"))
	layout.add_child(username)
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = "SAVED LOCALLY AS %s" % str(profile.get("username")) if bool(profile.call("is_signed_in")) else "Enter a username."
	layout.add_child(status)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	layout.add_child(actions)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(window.queue_free)
	actions.add_child(close_button)
	var copy_device_id_button := Button.new()
	copy_device_id_button.text = "COPY EOS DEVICE ID"
	copy_device_id_button.pressed.connect(func():
		var auth := _eos_auth_service()
		var platform := _eos_platform_service()
		if auth == null or platform == null:
			status.text = "EOSG IS NOT AVAILABLE. CHECK PROJECT SETTINGS > PLUGINS."
			return
		var display_name := str(profile.get("username")).strip_edges()
		if display_name.is_empty():
			status.text = "SAVE A LOCAL USERNAME FIRST."
			return
		if not eos_platform_ready:
			var credentials: Variant = _create_eos_credentials()
			if credentials == null:
				status.text = "EOS CREDENTIALS ARE NOT CONFIGURED."
				return
			if OS.get_name() == "Windows":
				platform.set("flags", int(platform.get("flags")) | EOS_WINDOWS_ENABLE_OVERLAY_OPENGL_FLAG)
			if not bool(await platform.call("setup_eos_async", credentials)):
				status.text = "EOS PLATFORM SETUP FAILED. CHECK THE EOSG LOG."
				return
			eos_platform_ready = true
		if str(auth.get("product_user_id")).is_empty() or str(auth.get("display_name")) != display_name:
			if not str(auth.get("product_user_id")).is_empty():
				var logout_result: Variant = await auth.call("logout_async")
				if logout_result is int and logout_result != 0:
					status.text = "COULD NOT RESET THE EOS DEVICE SESSION."
					return
			status.text = "CONNECTING TO EOS..."
			if not bool(await auth.call("login_anonymous_async", display_name)):
				status.text = "EOS DEVICE SIGN-IN FAILED. CHECK THE EOSG LOG."
				return
		var product_user_id := str(auth.get("product_user_id"))
		if product_user_id.is_empty():
			status.text = "EOS DID NOT RETURN A PRODUCT USER ID. CHECK THE EOSG LOG."
			return
		DisplayServer.clipboard_set(product_user_id)
		status.text = "EOS PRODUCT USER ID COPIED."
	)
	actions.add_child(copy_device_id_button)
	var clear_button := Button.new()
	clear_button.text = "CLEAR"
	clear_button.disabled = not network_role.is_empty()
	clear_button.pressed.connect(func():
		profile.call("clear_profile")
		username.text = ""
		status.text = "LOCAL USERNAME CLEARED."
		_refresh_eos_account_button()
	)
	actions.add_child(clear_button)
	var save_button := Button.new()
	save_button.text = "SAVE"
	save_button.disabled = not network_role.is_empty()
	save_button.pressed.connect(func():
		if bool(profile.call("set_username", username.text)):
			status.text = "SAVED LOCALLY AS %s" % str(profile.get("username"))
			_refresh_eos_account_button()
		else:
			status.text = "ENTER A USERNAME."
	)
	actions.add_child(save_button)

func _show_local_player_dialog() -> void:
	_show_local_player_dialog_window()

func _create_eos_credentials() -> Variant:
	var setting_names := {
		"product_name": "eosg/credentials/product_name",
		"product_version": "eosg/credentials/product_version",
		"product_id": "eosg/credentials/product_id",
		"sandbox_id": "eosg/credentials/sandbox_id",
		"deployment_id": "eosg/credentials/deployment_id",
		"client_id": "eosg/credentials/client_id",
		"client_secret": "eosg/credentials/client_secret",
		"encryption_key": "eosg/credentials/encryption_key"
	}
	var values: Dictionary = {}
	var missing: Array[String] = []
	for field in ["product_name", "product_version", "product_id", "sandbox_id", "deployment_id", "client_id"]:
		var value := str(ProjectSettings.get_setting(setting_names[field], "")).strip_edges()
		values[field] = value
		if value.is_empty():
			missing.append(field)
	values.client_secret = str(ProjectSettings.get_setting(setting_names.client_secret, "")).strip_edges()
	if values.client_secret.is_empty():
		missing.append("EOSG client secret in Project Settings > EOSG > Credentials")
	values.encryption_key = str(ProjectSettings.get_setting(setting_names.encryption_key, "")).strip_edges()
	if not missing.is_empty():
		_set_network_status("FILL THESE FIELDS IN PROJECT SETTINGS > EOSG > CREDENTIALS: %s." % ", ".join(missing).to_upper())
		return null
	if eos_credentials_factory.is_valid():
		return eos_credentials_factory.call(values)
	var credentials_script_path := "res://addons/epic-online-services-godot/heos/hcredentials.gd"
	if not ResourceLoader.exists(credentials_script_path):
		_set_network_status("EOSG HCredentials SCRIPT IS MISSING. REINSTALL THE EOSG ADDON.")
		return null
	var credentials_script := load(credentials_script_path) as Script
	if credentials_script == null:
		_set_network_status("EOSG HCredentials SCRIPT COULD NOT BE LOADED. REINSTALL THE EOSG ADDON.")
		return null
	var credentials: Object = credentials_script.new()
	for field in values:
		credentials.set(field, values[field])
	return credentials

func _publish_eos_lobby_metadata_async(lobby: Variant) -> bool:
	if lobby == null or not is_instance_valid(lobby) or not bool(lobby.call("is_owner")):
		return false
	var profile := get_node_or_null("/root/LocalPlayer")
	var host_name := str(profile.get("username")) if profile != null else "Host"
	var metadata := {
		"game_mode": network_game_mode,
		"host_name": host_name.substr(0, 20),
		"preparation_seconds": int(round(network_preparation_seconds)),
		"host_role": network_host_role,
		"guest_role": network_guest_role,
		"challenge": network_challenge,
		"world_scale": network_world_scale,
		"build_budget": int(round(network_build_budget)),
		"max_stages": network_max_stages,
		"max_mass_kg": int(round(network_max_mass_kg)),
		"match_duration_seconds": int(round(float(network_match.get("match_duration_seconds", 600.0)))),
		"score_limit": int(network_match.get("score_limit", 500)),
		"win_condition": str(network_match.get("deathmatch_win_condition", "first_to_points"))
	}
	for key in metadata:
		lobby.call("add_attribute", "gravity_" + str(key), str(metadata[key]))
	var updated := bool(await lobby.call("update_async"))
	if not updated:
		_set_network_status("LOBBY CREATED, BUT ITS PUBLIC SETTINGS COULD NOT BE PUBLISHED.")
	return updated

func _refresh_eos_lobby_metadata_async() -> void:
	if network_role != "host" or network_transport != "eos":
		return
	var eos_multiplayer := _eos_multiplayer_service()
	var lobby: Variant = eos_multiplayer.get("lobby") if eos_multiplayer != null else null
	if lobby is Object and is_instance_valid(lobby):
		await _publish_eos_lobby_metadata_async(lobby)

func _host_eos_session() -> void:
	if network_operation_in_progress:
		return
	network_operation_in_progress = true
	if not await _ensure_eos_online_ready():
		network_operation_in_progress = false
		return
	var eos_multiplayer := _eos_multiplayer_service()
	if eos_multiplayer == null:
		_set_network_status("EOS LOBBY HOSTING IS UNAVAILABLE. ENABLE EOSG AND THE MULTIPLAYER ADAPTER.")
		network_operation_in_progress = false
		return
	if bool(eos_multiplayer.call("is_active")):
		_set_network_status("LEAVE YOUR CURRENT MULTIPLAYER SESSION BEFORE HOSTING AGAIN.")
		network_operation_in_progress = false
		return
	eos_multiplayer.set("transport", EOS_MULTIPLAYER_TRANSPORT)
	_prepare_network_session("host", "eos")
	_connect_network_client_signals()
	network_roster_signature = _network_roster_signature()
	var host_succeeded := bool(await eos_multiplayer.call("host_async", {
		"max_players": EOS_MULTIPLAYER_MAX_PLAYERS,
		"bucket_id": "%s-%s" % [EOS_MULTIPLAYER_BUCKET_ID, network_game_mode],
		"public": network_host_is_public
	}))
	if not host_succeeded:
		_set_network_status("EOS HOST FAILED (%s)." % str(eos_multiplayer.get("last_result")))
		_leave_network_session()
		network_operation_in_progress = false
		return
	var eos_peer: Variant = eos_multiplayer.get("peer")
	if not eos_peer is MultiplayerPeer:
		_set_network_status("EOS HOSTED A LOBBY BUT DID NOT CREATE A MULTIPLAYER PEER.")
		_leave_network_session()
		network_operation_in_progress = false
		return
	multiplayer.multiplayer_peer = eos_peer
	var lobby: Variant = eos_multiplayer.get("lobby")
	var lobby_id := str(eos_multiplayer.get("join_code")).strip_edges()
	if lobby_id.is_empty():
		lobby_id = str(lobby.get("lobby_id")) if lobby is Object and is_instance_valid(lobby) else ""
	if lobby_id.is_empty():
		_set_network_status("EOS HOSTED THE SESSION BUT DID NOT RETURN A LOBBY CODE.")
		_leave_network_session()
		network_operation_in_progress = false
		return
	await _publish_eos_lobby_metadata_async(lobby)
	if is_instance_valid(network_invite_code_field):
		network_invite_code_field.text = lobby_id
		network_invite_code_field.select_all()
		network_invite_code_field.grab_focus()
	if is_instance_valid(network_host_code_field):
		network_host_code_field.text = lobby_id
		if is_instance_valid(network_host_code_field.get_parent().get_parent()):
			network_host_code_field.get_parent().get_parent().visible = true
	network_lobby_code = lobby_id
	if is_instance_valid(network_lobby_code_label):
		network_lobby_code_label.text = "LOBBY CODE  %s" % lobby_id
		network_lobby_code_label.visible = true
	if is_instance_valid(network_leave_button):
		network_leave_button.visible = true
	_set_network_status("EOS LOBBY HOSTED. SHARE THIS CODE ONLY WITH YOUR FRIEND: %s" % lobby_id)
	_show_network_wait_screen()
	network_operation_in_progress = false

func _join_eos_session(lobby_id: String) -> void:
	var code := _normalize_eos_lobby_code(lobby_id)
	if not _is_valid_eos_lobby_id(code):
		_set_network_status("ENTER A VALID EOS LOBBY CODE.")
		return
	if network_operation_in_progress:
		return
	network_operation_in_progress = true
	if not await _ensure_eos_online_ready():
		network_operation_in_progress = false
		return
	var eos_multiplayer := _eos_multiplayer_service()
	if eos_multiplayer == null:
		_set_network_status("EOS LOBBY JOINING IS UNAVAILABLE. ENABLE EOSG AND THE MULTIPLAYER ADAPTER.")
		network_operation_in_progress = false
		return
	if bool(eos_multiplayer.call("is_active")):
		_set_network_status("LEAVE YOUR CURRENT MULTIPLAYER SESSION BEFORE JOINING ANOTHER.")
		network_operation_in_progress = false
		return
	eos_multiplayer.set("transport", EOS_MULTIPLAYER_TRANSPORT)
	_prepare_network_session("joining", "eos")
	_connect_network_client_signals()
	_set_network_status("CONNECTING TO EOS LOBBY ...")
	var join_succeeded := bool(await eos_multiplayer.call("join_async", code))
	if not join_succeeded:
		_set_network_status("EOS JOIN FAILED (%s). CHECK THE LOBBY CODE AND TRY AGAIN." % str(eos_multiplayer.get("last_result")))
		_leave_network_session()
		network_operation_in_progress = false
		return
	var eos_peer: Variant = eos_multiplayer.get("peer")
	if not eos_peer is MultiplayerPeer:
		_set_network_status("EOS JOINED THE LOBBY BUT DID NOT CREATE A MULTIPLAYER PEER.")
		_leave_network_session()
		network_operation_in_progress = false
		return
	multiplayer.multiplayer_peer = eos_peer
	if is_instance_valid(network_leave_button):
		network_leave_button.visible = true
	network_lobby_code = code
	if is_instance_valid(network_lobby_code_label):
		network_lobby_code_label.text = "LOBBY CODE  %s" % code
		network_lobby_code_label.visible = true
	_set_network_status("CONNECTED TO EOS LOBBY. WAITING FOR THE HOST TO APPROVE YOU.")
	_show_network_wait_screen()
	network_operation_in_progress = false

func _is_valid_eos_lobby_id(lobby_id: String) -> bool:
	var code := _normalize_eos_lobby_code(lobby_id)
	if code.length() != 6:
		return false
	for index in range(code.length()):
		if not EOS_JOIN_CODE_ALPHABET.contains(code.substr(index, 1)):
			return false
	return true

func _normalize_eos_lobby_code(lobby_id: String) -> String:
	return lobby_id.strip_edges().replace(" ", "").replace("-", "").to_upper()

func _leave_eos_session(eos_multiplayer: Node) -> void:
	var leave_succeeded := bool(await eos_multiplayer.call("leave_async"))
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if not leave_succeeded and bool(eos_multiplayer.call("is_active")):
		_set_network_status("COULD NOT LEAVE EOS LOBBY (%s)." % str(eos_multiplayer.get("last_result")))

func _is_private_multiplayer_address(address: String) -> bool:
	var parts := address.split(".")
	if parts.size() != 4:
		return false
	var octets: Array[int] = []
	for part in parts:
		if not part.is_valid_int():
			return false
		var octet := int(part)
		if octet < 0 or octet > 255:
			return false
		octets.append(octet)
	var first := octets[0]
	var second := octets[1]
	if first == 127:
		return true
	return (
		first == 10
		or (first == 172 and second >= 16 and second <= 31)
		or (first == 192 and second == 168)
		or (first == 100 and second >= 64 and second <= 127)
	)

func _leave_network_session() -> void:
	var eos_multiplayer := _eos_multiplayer_service() if network_transport == "eos" else null
	if eos_multiplayer != null and bool(eos_multiplayer.call("is_active")):
		_leave_eos_session(eos_multiplayer)
	else:
		if multiplayer.multiplayer_peer != null:
			multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	network_role = ""
	network_transport = ""
	network_moderation_role = "player"
	network_lobby_code = ""
	if is_instance_valid(network_lobby_code_label):
		network_lobby_code_label.visible = false
	network_snapshot_elapsed = 0.0
	network_roster_signature = ""
	network_authorized_peer_id = 0
	network_authorized_peer_ids.clear()
	network_pending_peer_id = 0
	network_pending_peer_queue.clear()
	network_control_window_start_msec = 0
	network_control_request_count = 0
	_clear_network_approval_timer()
	_clear_network_approval_dialog()
	network_rotation_controls.clear()
	network_peer_accounts.clear()
	network_peer_vehicle_names.clear()
	network_player_roster.clear()
	network_peer_flight_ready.clear()
	network_disconnected_slots.clear()
	network_local_vehicle_name = ""
	network_host_vehicle_name = ""
	network_control_windows.clear()
	network_control_counts.clear()
	network_peer_rotation_controls.clear()
	network_state_sequence = 0
	network_last_state_sequence = -1
	network_interpolation.reset()
	var waiting_roster := find_child("NetworkWaitingRoster", true, false)
	if waiting_roster is RichTextLabel:
		_refresh_network_wait_screen()
	if is_instance_valid(network_host_code_field):
		network_host_code_field.text = ""
		var host_code_row: Node = network_host_code_field.get_parent().get_parent()
		if is_instance_valid(host_code_row):
			host_code_row.visible = false
	if is_instance_valid(network_leave_button):
		network_leave_button.visible = false
	if is_instance_valid(network_vehicle_builder_window):
		network_vehicle_builder_window.queue_free()
		network_vehicle_builder_window = null
		network_vehicle_builder = null
	if network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS:
		world_scale = network_previous_world_scale
		realism = network_previous_realism
		infinite_weightless_fuel = network_previous_infinite_fuel
		PlanetarySystem.set_world_scale(world_scale)
		for vehicle in fleet_sims:
			vehicle.allow_time_warp_input = true
		FlightComputer.set_world_scale(world_scale)

func _process_next_network_peer_request() -> void:
	if network_role != "host" or network_pending_peer_id != 0:
		return
	while not network_pending_peer_queue.is_empty():
		var peer_id: int = int(network_pending_peer_queue.pop_front())
		if not multiplayer.get_peers().has(peer_id):
			continue
		network_pending_peer_id = peer_id
		if network_transport == "eos":
			if network_peer_accounts.has(peer_id):
				_prompt_network_peer_approval(peer_id)
			else:
				_on_eos_peer_joined(peer_id)
		else:
			_prompt_network_peer_approval(peer_id)
		return

func _on_network_peer_connected(peer_id: int) -> void:
	if network_role == "host":
		if multiplayer.multiplayer_peer is ENetMultiplayerPeer and not _network_peer_has_private_source(peer_id):
			_reject_network_peer(peer_id)
			if is_instance_valid(status_label):
				status_label.text = "REJECTED CONNECTION FROM A NON-PRIVATE ADDRESS"
			return
		if not (multiplayer.multiplayer_peer is ENetMultiplayerPeer) and network_transport != "eos":
			_reject_network_peer(peer_id)
			return
		if network_authorized_peer_ids.size() + network_pending_peer_queue.size() + int(network_pending_peer_id != 0) >= EOS_MULTIPLAYER_MAX_PLAYERS - 1:
			_reject_network_peer(peer_id)
			return
		if network_pending_peer_id != 0:
			if not network_pending_peer_queue.has(peer_id):
				network_pending_peer_queue.append(peer_id)
			if network_transport == "eos":
				_on_eos_peer_joined(peer_id)
			return
		if network_authorized_peer_ids.size() >= EOS_MULTIPLAYER_MAX_PLAYERS - 1:
			_reject_network_peer(peer_id)
			return
		network_pending_peer_id = peer_id
		if network_transport == "eos":
			network_approval_timer = Timer.new()
			network_approval_timer.one_shot = true
			network_approval_timer.wait_time = NETWORK_APPROVAL_TIMEOUT_S
			network_approval_timer.timeout.connect(_reject_network_peer.bind(peer_id))
			add_child(network_approval_timer)
			network_approval_timer.start()
			_on_eos_peer_joined(peer_id)
			return
		_prompt_network_peer_approval(peer_id)
		if is_instance_valid(status_label):
			status_label.text = "PRIVATE NETWORK HOST  •  REVIEW ACCESS REQUEST"

func _on_eos_peer_joined(peer_id: int) -> void:
	if network_role != "host" or network_transport != "eos":
		return
	if peer_id != network_pending_peer_id and not network_pending_peer_queue.has(peer_id):
		_reject_network_peer(peer_id)
		return
	var eos_multiplayer := _eos_multiplayer_service()
	if eos_multiplayer == null:
		_reject_network_peer(peer_id)
		return
	var product_user_id := ""
	for attempt in range(10):
		product_user_id = str(eos_multiplayer.call("get_peer_user_id", peer_id))
		if not product_user_id.is_empty():
			break
		await get_tree().create_timer(0.1).timeout
		if (network_pending_peer_id != peer_id and not network_pending_peer_queue.has(peer_id)) or network_role != "host":
			return
	if product_user_id.is_empty():
		if peer_id == network_pending_peer_id:
			_reject_network_peer(peer_id)
		return
	if is_instance_valid(status_label):
		status_label.text = "EOS HOST  •  WAITING FOR LOCAL USERNAME ..."


func _network_peer_has_private_source(peer_id: int) -> bool:
	var enet_peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet_peer == null:
		return false
	var packet_peer := enet_peer.get_peer(peer_id)
	return packet_peer != null and _is_private_multiplayer_address(packet_peer.get_remote_address())

func _prompt_network_peer_approval(peer_id: int) -> void:
	if network_role != "host" or network_authorized_peer_ids.size() >= EOS_MULTIPLAYER_MAX_PLAYERS - 1:
		_reject_network_peer(peer_id)
		return
	_clear_network_approval_timer()
	network_approval_timer = Timer.new()
	network_approval_timer.one_shot = true
	network_approval_timer.wait_time = NETWORK_APPROVAL_TIMEOUT_S
	network_approval_timer.timeout.connect(_reject_network_peer.bind(peer_id))
	add_child(network_approval_timer)
	network_approval_timer.start()
	var dialog := ConfirmationDialog.new()
	if network_transport == "eos":
		var eos_multiplayer := _eos_multiplayer_service()
		var product_user_id := str(eos_multiplayer.call("get_peer_user_id", peer_id)) if eos_multiplayer != null else ""
		var account: Dictionary = network_peer_accounts.get(peer_id, {})
		dialog.title = "ALLOW EOS PLAYER?"
		dialog.dialog_text = "Local player name: %s\nEOS peer ID: %s\nThis name is not identity verification. Allowing this player shares your live flight and lets them send controls that affect your campaign. Only accept someone you trust. The request expires after 30 seconds." % [str(account.get("username", "Unknown")), product_user_id]
	else:
		dialog.title = "ALLOW PRIVATE-NETWORK GUEST?"
		dialog.dialog_text = "Peer %d is requesting access. Allowing them shares your live flight and lets them send flight controls that affect your campaign. Only accept someone you trust; this peer ID does not verify their identity. The request expires after 30 seconds." % peer_id
	dialog.ok_button_text = "ALLOW GUEST"
	dialog.cancel_button_text = "REJECT"
	network_approval_dialog = dialog
	dialog.confirmed.connect(_authorize_network_peer.bind(peer_id))
	dialog.canceled.connect(_reject_network_peer.bind(peer_id))
	dialog.close_requested.connect(func():
		_reject_network_peer(peer_id)
	)
	add_child(dialog)
	dialog.popup_centered()

func _authorize_network_peer(peer_id: int) -> void:
	if network_role != "host" or network_pending_peer_id != peer_id or network_authorized_peer_ids.has(peer_id) or not multiplayer.get_peers().has(peer_id):
		return
	if network_transport == "eos" and not network_peer_accounts.has(peer_id):
		_reject_network_peer(peer_id)
		return
	network_authorized_peer_id = peer_id
	network_authorized_peer_ids[peer_id] = true
	network_pending_peer_id = 0
	_clear_network_approval_timer()
	_clear_network_approval_dialog()
	var current_phase := str(network_match.get("phase", "waiting"))
	var joined_after_match_start := current_phase not in ["waiting", "preparing"]
	if current_phase == "waiting":
		network_match = MultiplayerGameModes.begin_preparation(network_match, Time.get_ticks_msec())
		network_match_started_msec = Time.get_ticks_msec()
	var product_user_id := ""
	if network_transport == "eos":
		var eos_multiplayer := _eos_multiplayer_service()
		product_user_id = str(eos_multiplayer.call("get_peer_user_id", peer_id)) if eos_multiplayer != null else ""
	var reconnecting_existing_slot := not product_user_id.is_empty() and network_player_roster.has(product_user_id)
	if not is_instance_valid(sim) or not bool(network_peer_flight_ready.get(peer_id, false)):
		_send_network_match_config(peer_id)
		_refresh_network_wait_screen()
		_process_next_network_peer_request()
		return
	if joined_after_match_start and _network_requires_player_vehicles() and not reconnecting_existing_slot:
		_send_network_snapshot(peer_id)
		_send_network_match_config(peer_id)
		_broadcast_network_match_state()
		_refresh_network_roster_panel()
		_process_next_network_peer_request()
		return
	if not _restore_network_player_slot(peer_id, product_user_id) and not _spawn_network_player_vehicle(peer_id):
		_reject_network_peer(peer_id)
		return
	_send_network_snapshot(peer_id)
	_send_network_match_config(peer_id)
	_broadcast_network_match_state()
	_refresh_network_roster_panel()
	_broadcast_network_ready_state()
	_process_next_network_peer_request()
	_refresh_network_wait_screen()
	if is_instance_valid(status_label):
		status_label.text = ("EOS HOST" if network_transport == "eos" else "PRIVATE NETWORK HOST") + "  •  GUEST AUTHORIZED"

func _send_network_match_config(peer_id: int) -> void:
	if network_role != "host":
		return
	rpc_id(peer_id, "_receive_network_match_config", {
		"mode": network_game_mode,
		"host_role": network_host_role,
		"guest_role": network_guest_role,
		"challenge": network_challenge,
		"vehicle_name": str(network_peer_vehicle_names.get(peer_id, "")),
		"world_scale": network_world_scale,
		"build_budget": network_build_budget,
		"max_stages": network_max_stages,
		"max_mass_kg": network_max_mass_kg,
		"max_weapons": network_max_weapons,
		"preparation_seconds": network_preparation_seconds,
		"match_state": network_match.duplicate(true),
		"player_roster": _build_network_player_roster(),
		"ready_state": network_player_ready.duplicate(true)
	})

@rpc("authority", "call_remote", "reliable")
func _receive_network_match_config(config: Dictionary) -> void:
	if network_role != "client" and network_role != "joining":
		return
	var previous_game_mode := network_game_mode
	network_game_mode = str(config.get("mode", MultiplayerGameModes.COOP_CAMPAIGN))
	network_host_role = str(config.get("host_role", "pilot"))
	network_guest_role = str(config.get("guest_role", "engineer"))
	network_challenge = str(config.get("challenge", "earth_orbit"))
	network_local_vehicle_name = str(config.get("vehicle_name", ""))
	if network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING]:
		network_world_scale = str(config.get("world_scale", "Multiplayer 0.01x"))
		if not ["Multiplayer 0.01x", "Multiplayer 0.05x"].has(network_world_scale):
			network_world_scale = "Multiplayer 0.01x"
		network_build_budget = clampf(float(config.get("build_budget", 250000000.0)), 1000000.0, 2000000000.0)
		network_max_stages = clampi(int(config.get("max_stages", 6)), 1, 12)
		network_max_mass_kg = clampf(float(config.get("max_mass_kg", 250000.0)), 1000.0, 10000000.0)
		network_max_weapons = clampi(int(config.get("max_weapons", 4)), 0, 16)
		world_scale = network_world_scale
		infinite_weightless_fuel = false
		realism = "Realistic"
		PlanetarySystem.set_world_scale(network_world_scale)
		FlightComputer.set_world_scale(network_world_scale)
		for vehicle in fleet_sims:
			vehicle.world_scale = world_scale
			vehicle.realism = realism
			vehicle.infinite_weightless_fuel = false
			vehicle.allow_time_warp_input = false
			vehicle.time_warp = 1.0
			vehicle.paused = false
	network_preparation_seconds = clampf(float(config.get("preparation_seconds", 90.0)), 0.0, 900.0)
	var incoming_roster: Variant = config.get("player_roster", {})
	network_player_ready = config.get("ready_state", {}).duplicate(true) if config.get("ready_state", {}) is Dictionary else {}
	if incoming_roster is Dictionary:
		network_player_roster = incoming_roster.duplicate(true)
	var incoming_match: Variant = config.get("match_state", {})
	if incoming_match is Dictionary and not incoming_match.is_empty():
		network_match = incoming_match.duplicate(true)
	else:
		network_match = MultiplayerGameModes.new_match(network_game_mode, network_host_role, network_guest_role, network_challenge, network_preparation_seconds)
	network_match_started_msec = Time.get_ticks_msec()
	if str(network_match.get("phase", "")) == "in_progress":
		network_match_started_msec -= int(float(network_match.get("elapsed_seconds", 0.0)) * 1000.0)
	if mode == "flight" and previous_game_mode != network_game_mode:
		_build_flight_hud()
	if not network_local_vehicle_name.is_empty():
		for vehicle_index in range(fleet_sims.size()):
			if str(fleet_sims[vehicle_index].vehicle_name) == network_local_vehicle_name:
				_switch_vehicle(vehicle_index)
				break
	_refresh_network_match_label()
	if network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS and network_role == "client" and str(network_match.get("phase", "waiting")) == "preparing":
		_show_network_vehicle_builder()

func _update_network_gameification() -> void:
	if not is_instance_valid(sim) or network_role.is_empty():
		return
	var elapsed_seconds := maxf(0.0, float(Time.get_ticks_msec() - network_match_started_msec) / 1000.0)
	if network_role == "host":
		if str(network_match.get("phase", "waiting")) == "preparing":
			network_match = MultiplayerGameModes.update_preparation(network_match, Time.get_ticks_msec())
			if str(network_match.get("phase", "")) == "in_progress":
				network_match_started_msec = Time.get_ticks_msec()
				_broadcast_network_match_state()
			elif network_match_elapsed_sync_due():
				_broadcast_network_match_state()
				_refresh_network_match_label()
				return
		var was_completed := bool(network_match.completed)
		network_match = MultiplayerGameModes.update_objective(network_match, sim, elapsed_seconds)
		if network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING]:
			network_match = MultiplayerGameModes.update_competitive_match(network_match, network_combat_states, elapsed_seconds)
			var leaderboard: Array = network_match.get("leaderboard", [])
			if not leaderboard.is_empty():
				var host_entry: Dictionary = {}
				var guest_points := 0
				for entry in leaderboard:
					if int(entry.get("peer_id", -1)) == 0:
						host_entry = entry
					else:
						guest_points += int(entry.get("points", 0))
				network_match.host_score = float(host_entry.get("points", 0))
				network_match.guest_score = float(guest_points)
		elif network_game_mode == MultiplayerGameModes.ASYMMETRIC:
			var host_combat: Dictionary = network_combat_states.get("0", {})
			network_match.guest_score = float(host_combat.get("deaths", 0))
			if not bool(network_match.completed) and int(host_combat.get("deaths", 0)) >= 3:
				network_match.completed = true
				network_match.host_score = 0.0
				network_match.objective = "DEFENDERS WIN  •  HOST CRAFT ELIMINATED THREE TIMES"
		if not was_completed and bool(network_match.completed):
			_save_network_match_result()
		if network_match_elapsed_sync_due():
			_broadcast_network_match_state()
	_refresh_network_match_label()

func _show_network_match_results() -> void:
	var winner_peer_id := int(network_match.get("winner_peer_id", -1))
	var local_peer_id := 0
	if network_role == "client":
		local_peer_id = -1
		var auth := _eos_auth_service()
		var local_product_user_id := str(auth.get("product_user_id")) if auth != null else ""
		if network_player_roster.has(local_product_user_id):
			local_peer_id = int(network_player_roster[local_product_user_id].get("peer_id", -1))
	var outcome := "DRAW"
	if winner_peer_id >= 0:
		outcome = "VICTORY" if winner_peer_id == local_peer_id else "DEFEAT"
	var signature := "%s:%d:%s" % [outcome, winner_peer_id, str(network_match.get("result_reason", ""))]
	if signature == network_results_signature and is_instance_valid(network_results_window):
		return
	if is_instance_valid(network_results_window):
		network_results_window.queue_free()
	var result_window := Window.new()
	result_window.title = "MATCH RESULTS"
	result_window.size = Vector2i(480, 340)
	result_window.min_size = Vector2i(420, 300)
	result_window.transient = true
	result_window.exclusive = true
	result_window.close_requested.connect(result_window.queue_free)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", 22)
	content.add_theme_constant_override("margin_right", 22)
	content.add_theme_constant_override("margin_top", 20)
	content.add_theme_constant_override("margin_bottom", 20)
	result_window.add_child(content)
	var heading := Label.new()
	heading.text = outcome
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	content.add_child(heading)
	var winner_name := "None" if winner_peer_id < 0 else ("Host" if winner_peer_id == 0 else "Player %d" % winner_peer_id)
	for product_user_id in network_player_roster:
		var roster_entry: Dictionary = network_player_roster[product_user_id]
		if int(roster_entry.get("peer_id", -2)) == winner_peer_id:
			winner_name = str(roster_entry.get("username", winner_name))
			break
	var detail := Label.new()
	detail.text = "Winner: %s\nReason: %s\nDuration: %.1f minutes" % [
		winner_name,
		str(network_match.get("result_reason", "Finished")).replace("_", " ").capitalize(),
		float(network_match.get("elapsed_seconds", 0.0)) / 60.0
	]
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(detail)
	var leaderboard: Array = network_match.get("leaderboard", [])
	for index in range(mini(leaderboard.size(), 5)):
		var entry: Dictionary = leaderboard[index]
		var row := Label.new()
		row.text = "%d. %s  •  %d points  •  %d eliminations" % [
			index + 1,
			"Host" if int(entry.get("peer_id", -1)) == 0 else "Player %d" % int(entry.get("peer_id", -1)),
			int(entry.get("points", 0)),
			int(entry.get("kills", 0))
		]
		content.add_child(row)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(buttons)
	if network_role == "host":
		var rematch_button := Button.new()
		rematch_button.text = "REMATCH"
		rematch_button.pressed.connect(_host_start_rematch)
		buttons.add_child(rematch_button)
	var return_button := Button.new()
	return_button.text = "RETURN TO MENU"
	return_button.pressed.connect(func():
		_leave_network_session()
		result_window.queue_free()
		_build_menu()
	)
	buttons.add_child(return_button)
	add_child(result_window)
	result_window.popup_centered()
	network_results_window = result_window
	network_results_signature = signature

func _host_start_rematch() -> void:
	if network_role != "host" or not bool(network_match.get("completed", false)):
		return
	var previous_rules := {
		"score_limit": int(network_match.get("score_limit", 500)),
		"match_duration_seconds": float(network_match.get("match_duration_seconds", 600.0)),
		"last_spacecraft_duration_seconds": float(network_match.get("last_spacecraft_duration_seconds", 900.0)),
		"deathmatch_win_condition": str(network_match.get("deathmatch_win_condition", "first_to_points"))
	}
	network_match = MultiplayerGameModes.new_match(network_game_mode, network_host_role, network_guest_role, network_challenge, network_preparation_seconds)
	network_match = MultiplayerGameModes.configure_competitive_rules(network_match, previous_rules)
	for vehicle in fleet_sims:
		if not is_instance_valid(vehicle):
			continue
		vehicle.set_rocket_design(vehicle.launch_design.duplicate(true))
		vehicle.crashed = false
	for peer_key in network_combat_states:
		network_combat_states[peer_key] = CombatSystem.new_match_state()
	network_match = MultiplayerGameModes.begin_preparation(network_match, Time.get_ticks_msec())
	network_match_started_msec = Time.get_ticks_msec()
	if is_instance_valid(network_results_window):
		network_results_window.queue_free()
		network_results_window = null
	network_results_signature = ""
	_broadcast_network_match_state()
	_refresh_network_match_label()

func _moderation_selected_product_user_id() -> String:
	if not is_instance_valid(network_ban_target_picker) or network_ban_target_picker.selected < 0 or network_ban_target_picker.selected >= network_moderation_target_ids.size():
		return ""
	return network_moderation_target_ids[network_ban_target_picker.selected]

func _moderation_issue_ban() -> void:
	var target := _moderation_selected_product_user_id()
	if target.is_empty() or network_moderation_role not in ["owner", "admin"]:
		return
	var permanent := is_instance_valid(network_permanent_ban_toggle) and network_permanent_ban_toggle.button_pressed
	if permanent and network_moderation_role != "owner":
		return
	var service := get_node_or_null("/root/GravityModeration")
	if service == null:
		return
	var result: Dictionary = await service.call("issue_ban", target, str(network_ban_reason_input.text) if is_instance_valid(network_ban_reason_input) else "", permanent, 3600)
	if bool(result.get("success", false)):
		_set_network_status("BAN RECORDED  •  DEVICE IDENTITY BLOCKED ON FUTURE CONNECTIONS")
		_enforce_network_ban(target)
	else:
		_set_network_status("BAN FAILED: %s" % str(result.get("data", {}).get("error", "Unknown error")))

func _moderation_unban() -> void:
	var target := _moderation_selected_product_user_id()
	if target.is_empty() or network_moderation_role != "owner":
		return
	var service := get_node_or_null("/root/GravityModeration")
	if service == null:
		return
	var result: Dictionary = await service.call("unban", target, str(network_ban_reason_input.text) if is_instance_valid(network_ban_reason_input) else "")
	_set_network_status("PLAYER UNBANNED" if bool(result.get("success", false)) else "UNBAN FAILED")

func _moderation_remove_admin() -> void:
	var target := _moderation_selected_product_user_id()
	if target.is_empty() or network_moderation_role != "owner":
		return
	var service := get_node_or_null("/root/GravityModeration")
	if service == null:
		return
	var result: Dictionary = await service.call("set_admin", target, false)
	_set_network_status("ADMIN PERMISSION REVOKED" if bool(result.get("success", false)) else "ADMIN REMOVAL FAILED")

func _moderation_view_bans() -> void:
	var service := get_node_or_null("/root/GravityModeration")
	if service == null:
		return
	var result: Dictionary = await service.call("get_bans")
	_show_moderation_report("ACTIVE BANS", result.get("data", {}).get("bans", []) if bool(result.get("success", false)) else [])

func _moderation_view_audit() -> void:
	var service := get_node_or_null("/root/GravityModeration")
	if service == null:
		return
	var result: Dictionary = await service.call("get_audit_log")
	_show_moderation_report("MODERATION HISTORY", result.get("data", {}).get("entries", []) if bool(result.get("success", false)) else [])

func _show_moderation_report(title_text: String, entries: Array) -> void:
	var window := Window.new()
	window.title = title_text
	window.size = Vector2i(620, 480)
	window.min_size = Vector2i(480, 320)
	window.transient = true
	window.close_requested.connect(window.queue_free)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	layout.add_theme_constant_override("margin_left", 16)
	layout.add_theme_constant_override("margin_right", 16)
	layout.add_theme_constant_override("margin_top", 14)
	layout.add_theme_constant_override("margin_bottom", 14)
	window.add_child(layout)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if entries.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No records found, or the request failed."
		list.add_child(empty_label)
	for entry in entries:
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = "%s  •  %s\nTarget: %s\nReason: %s\n%s" % [
			str(entry.get("action", "BAN")),
			Time.get_datetime_string_from_unix_time(int(entry.get("created_at", 0)), true),
			str(entry.get("target_product_user_id", entry.get("product_user_id", ""))),
			str(entry.get("reason", "")),
			"Permanent" if entry.get("expires_at", null) == null else "Expires: " + Time.get_datetime_string_from_unix_time(int(entry.get("expires_at", 0)), true)
		]
		list.add_child(label)
		var divider := HSeparator.new()
		list.add_child(divider)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(window.queue_free)
	layout.add_child(close_button)
	add_child(window)
	window.popup_centered()

func _moderation_grant_admin() -> void:
	var target := _moderation_selected_product_user_id()
	if target.is_empty() or network_moderation_role != "owner":
		return
	var service := get_node_or_null("/root/GravityModeration")
	if service == null:
		return
	var result: Dictionary = await service.call("set_admin", target, true)
	_set_network_status("ADMIN PERMISSION GRANTED" if bool(result.get("success", false)) else "ADMIN GRANT FAILED")

func _enforce_network_ban(product_user_id: String) -> void:
	if network_role != "host":
		rpc_id(1, "_network_request_ban_enforcement", product_user_id)
		return
	var service := get_node_or_null("/root/GravityModeration")
	if service == null:
		return
	var result: Dictionary = await service.call("get_ban_status", product_user_id)
	if not bool(result.get("success", false)) or not bool(result.get("data", {}).get("banned", false)):
		return
	for peer_id in network_peer_accounts:
		var account: Dictionary = network_peer_accounts[peer_id]
		if str(account.get("product_user_id", "")) == product_user_id:
			if network_transport == "eos":
				var eos_multiplayer := _eos_multiplayer_service()
				if eos_multiplayer != null:
					await eos_multiplayer.call("kick_peer_async", int(peer_id))
			if multiplayer.get_peers().has(int(peer_id)):
				multiplayer.multiplayer_peer.disconnect_peer(int(peer_id), true)
			_remove_network_player_vehicle(int(peer_id))
			network_authorized_peer_ids.erase(int(peer_id))
			network_peer_accounts.erase(int(peer_id))
			network_peer_vehicle_names.erase(int(peer_id))
			network_combat_states.erase(str(peer_id))
			break

@rpc("any_peer", "call_remote", "reliable")
func _network_request_ban_enforcement(product_user_id: String) -> void:
	if network_role != "host" or multiplayer.get_remote_sender_id() == 0:
		return
	_enforce_network_ban(product_user_id)

func _refresh_network_moderation_controls() -> void:
	if is_instance_valid(network_moderation_peer_picker) and network_role == "host":
		var previous_peer_id := int(network_moderation_peer_picker.get_item_id(network_moderation_peer_picker.selected)) if network_moderation_peer_picker.item_count > 0 and network_moderation_peer_picker.selected >= 0 else -1
		network_moderation_peer_picker.clear()
		for peer_id in multiplayer.get_peers():
			if not network_authorized_peer_ids.has(peer_id):
				continue
			var account: Dictionary = network_peer_accounts.get(peer_id, {})
			var username := str(account.get("username", "Player %d" % peer_id))
			network_moderation_peer_picker.add_item("%s  •  ID %d" % [username, peer_id], peer_id)
			if peer_id == previous_peer_id:
				network_moderation_peer_picker.select(network_moderation_peer_picker.item_count - 1)
		if network_moderation_peer_picker.item_count > 0 and network_moderation_peer_picker.selected < 0:
			network_moderation_peer_picker.select(0)
		if is_instance_valid(network_kick_player_button):
			network_kick_player_button.disabled = network_moderation_peer_picker.item_count == 0
	if is_instance_valid(network_ban_target_picker):
		var previous_target := _moderation_selected_product_user_id()
		network_ban_target_picker.clear()
		network_moderation_target_ids.clear()
		var eos_multiplayer := _eos_multiplayer_service()
		var lobby: Variant = eos_multiplayer.get("lobby") if eos_multiplayer != null else null
		var auth := _eos_auth_service()
		var local_id := str(auth.get("product_user_id")) if auth != null else ""
		if lobby != null and bool(lobby.call("is_valid")):
			for member in lobby.get("members"):
				var product_user_id := str(member.get("product_user_id"))
				if product_user_id.is_empty() or product_user_id == local_id:
					continue
				var display_name := str(member.get("display_name"))
				network_moderation_target_ids.append(product_user_id)
				network_ban_target_picker.add_item("%s  •  %s" % [display_name if not display_name.is_empty() else "Player", product_user_id.substr(0, 8)])
				if product_user_id == previous_target:
					network_ban_target_picker.select(network_ban_target_picker.item_count - 1)
		if network_ban_target_picker.item_count > 0 and network_ban_target_picker.selected < 0:
			network_ban_target_picker.select(0)
		if is_instance_valid(network_ban_button):
			network_ban_button.disabled = network_ban_target_picker.item_count == 0
		if is_instance_valid(network_unban_button):
			network_unban_button.disabled = network_ban_target_picker.item_count == 0
		if is_instance_valid(network_admin_button):
			network_admin_button.disabled = network_ban_target_picker.item_count == 0
		if is_instance_valid(network_remove_admin_button):
			network_remove_admin_button.disabled = network_ban_target_picker.item_count == 0

func _host_transfer_selected_player() -> void:
	if network_role != "host" or network_transport != "eos" or not is_instance_valid(network_moderation_peer_picker) or network_moderation_peer_picker.selected < 0:
		return
	var peer_id := network_moderation_peer_picker.get_item_id(network_moderation_peer_picker.selected)
	var account: Dictionary = network_peer_accounts.get(peer_id, {})
	var product_user_id := str(account.get("product_user_id", ""))
	if product_user_id.is_empty():
		_set_network_status("PLAYER IDENTITY IS NOT AVAILABLE FOR HOST TRANSFER.")
		return
	var eos_multiplayer := _eos_multiplayer_service()
	if eos_multiplayer == null or not bool(await eos_multiplayer.call("transfer_host_async", product_user_id)):
		_set_network_status("HOST TRANSFER FAILED.")
		return
	_set_network_status("HOST TRANSFERRED  •  RECONNECTING TO NEW HOST")

func _host_kick_selected_player() -> void:
	if network_role != "host" or not is_instance_valid(network_moderation_peer_picker) or network_moderation_peer_picker.selected < 0:
		return
	var peer_id := network_moderation_peer_picker.get_item_id(network_moderation_peer_picker.selected)
	if peer_id <= 0 or not network_authorized_peer_ids.has(peer_id):
		return
	if network_transport == "eos":
		var eos_multiplayer := _eos_multiplayer_service()
		if eos_multiplayer == null or not bool(await eos_multiplayer.call("kick_peer_async", peer_id)):
			_set_network_status("EOS COULD NOT KICK THAT PLAYER.")
			return
	if multiplayer.multiplayer_peer != null and multiplayer.get_peers().has(peer_id):
		multiplayer.multiplayer_peer.disconnect_peer(peer_id, true)
	_remove_network_player_vehicle(peer_id)
	network_authorized_peer_ids.erase(peer_id)
	network_peer_accounts.erase(peer_id)
	network_peer_vehicle_names.erase(peer_id)
	network_combat_states.erase(str(peer_id))
	_refresh_network_moderation_controls()
	_broadcast_network_match_state()

func _host_set_preparation_time(seconds: float) -> void:
	if network_role != "host" or str(network_match.get("phase", "waiting")) not in ["waiting", "preparing"]:
		return
	if str(network_match.get("phase", "waiting")) == "preparing":
		var elapsed := maxf(0.0, float(Time.get_ticks_msec() - int(network_match.get("preparation_started_msec", Time.get_ticks_msec()))) / 1000.0)
		network_match["preparation_seconds"] = clampf(seconds, 0.0, 900.0)
		network_match["preparation_started_msec"] = Time.get_ticks_msec() - int(elapsed * 1000.0)
	else:
		network_match = MultiplayerGameModes.set_preparation_seconds(network_match, seconds)
	network_preparation_seconds = clampf(seconds, 0.0, 900.0)
	_refresh_eos_lobby_metadata_async()
	_broadcast_network_match_state()
	_refresh_network_match_label()

func _host_apply_competitive_controls(target_points: float, duration_seconds: float, win_condition: String) -> void:
	if network_role != "host" or str(network_match.get("phase", "waiting")) not in ["waiting", "preparing"]:
		return
	network_match = MultiplayerGameModes.configure_competitive_rules(network_match, {
		"score_limit": int(target_points),
		"match_duration_seconds": duration_seconds,
		"last_spacecraft_duration_seconds": duration_seconds,
		"deathmatch_win_condition": win_condition
	})
	_refresh_eos_lobby_metadata_async()
	_broadcast_network_match_state()
	_refresh_network_match_label()

func _host_start_match_now() -> void:
	if network_role != "host" or str(network_match.get("phase", "waiting")) not in ["waiting", "preparing"]:
		return
	network_match = MultiplayerGameModes.start_match(network_match, Time.get_ticks_msec())
	network_match_started_msec = Time.get_ticks_msec()
	_broadcast_network_match_state()
	_refresh_network_match_label()

func network_match_elapsed_sync_due() -> bool:
	var now_msec := Time.get_ticks_msec()
	if now_msec - network_match_last_sync_msec < 1000:
		return false
	network_match_last_sync_msec = now_msec
	return true

func _broadcast_network_match_state() -> void:
	if network_role != "host":
		return
	network_match["player_roster"] = _build_network_player_roster()
	var lobby_settings := {
		"world_scale": network_world_scale,
		"build_budget": network_build_budget,
		"max_stages": network_max_stages,
		"max_mass_kg": network_max_mass_kg,
		"preparation_seconds": network_preparation_seconds
	}
	for peer_id in network_authorized_peer_ids:
		rpc_id(peer_id, "_receive_network_lobby_settings", lobby_settings)
		rpc_id(peer_id, "_receive_network_match_state", network_match)

@rpc("authority", "call_remote", "reliable")
func _receive_network_lobby_settings(settings: Dictionary) -> void:
	if network_role != "client":
		return
	network_world_scale = str(settings.get("world_scale", network_world_scale))
	network_build_budget = float(settings.get("build_budget", network_build_budget))
	network_max_stages = int(settings.get("max_stages", network_max_stages))
	network_max_mass_kg = float(settings.get("max_mass_kg", network_max_mass_kg))
	network_preparation_seconds = float(settings.get("preparation_seconds", network_preparation_seconds))
	_refresh_network_wait_screen()

@rpc("authority", "call_remote", "reliable")
func _receive_network_match_state(match_state: Dictionary) -> void:
	if network_role != "client":
		return
	network_match = match_state.duplicate(true)
	var incoming_roster: Variant = network_match.get("player_roster", {})
	if incoming_roster is Dictionary:
		network_player_roster = incoming_roster.duplicate(true)
	if str(network_match.get("phase", "")) != "preparing" and is_instance_valid(network_vehicle_builder_window):
		network_vehicle_builder_window.queue_free()
		network_vehicle_builder_window = null
		network_vehicle_builder = null
	_refresh_network_wait_screen()
	_refresh_network_match_label()

func _refresh_network_match_label() -> void:
	if not is_instance_valid(network_match_label):
		return
	var mode_label := MultiplayerGameModes.mode_label(str(network_match.get("mode", network_game_mode)))
	var role_label := MultiplayerGameModes.role_label(str(network_guest_role if network_role == "client" else network_host_role))
	var elapsed_minutes := float(network_match.get("elapsed_seconds", 0.0)) / 60.0
	var objective := str(network_match.get("objective", ""))
	if str(network_match.get("phase", "")) == "preparing":
		objective = "PREPARATION  •  %d SECONDS REMAINING" % int(ceil(float(network_match.get("preparation_remaining", 0.0))))
	elif str(network_match.get("phase", "")) == "waiting":
		objective = "WAITING FOR PLAYERS"
	var score_text := ""
	if network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING]:
		var leaderboard: Array = network_match.get("leaderboard", [])
		for index in range(mini(leaderboard.size(), 8)):
			var entry: Dictionary = leaderboard[index]
			var peer_id := int(entry.get("peer_id", -1))
			var player_name := "Host" if peer_id == 0 else "Player %d" % peer_id
			for product_user_id in network_player_roster:
				var roster_entry: Dictionary = network_player_roster[product_user_id]
				if int(roster_entry.get("peer_id", -2)) == peer_id:
					player_name = str(roster_entry.get("username", player_name))
					break
			var eliminated_text := "  •  OUT" if bool(entry.get("eliminated", false)) else ""
			score_text += "\n%d. %s  •  %d PTS  •  %d K  •  %d D%s" % [index + 1, player_name, int(entry.get("points", 0)), int(entry.get("kills", 0)), int(entry.get("deaths", 0)), eliminated_text]
	elif network_game_mode == MultiplayerGameModes.ASYMMETRIC:
		score_text = "\nHOST %.0f  •  GUESTS %.0f" % [float(network_match.get("host_score", 0.0)), float(network_match.get("guest_score", 0.0))]
	_refresh_network_moderation_controls()
	_refresh_network_roster_panel()
	var preparation_controls := hud_root.find_child("NetworkPreparationControls", true, false) if is_instance_valid(hud_root) else null
	if preparation_controls != null:
		preparation_controls.visible = network_role == "host" and str(network_match.get("phase", "waiting")) in ["waiting", "preparing"]
	var competitive_controls := hud_root.find_child("NetworkCompetitiveControls", true, false) if is_instance_valid(hud_root) else null
	if competitive_controls != null:
		competitive_controls.visible = network_role == "host" and str(network_match.get("phase", "waiting")) in ["waiting", "preparing"]
	if bool(network_match.get("completed", false)):
		objective = "MATCH COMPLETE  •  " + str(network_match.get("result_reason", network_match.get("objective", "Finished")))
		_show_network_match_results()
	elif is_instance_valid(network_results_window):
		network_results_window.queue_free()
		network_results_window = null
		network_results_signature = ""
	network_match_label.text = "%s  •  %s  •  %.1f MIN\n%s%s" % [mode_label, role_label, elapsed_minutes, objective, score_text]
	network_match_label.visible = not network_role.is_empty()

func _save_network_match_result() -> void:
	var config := ConfigFile.new()
	var path := "user://network_leaderboard.cfg"
	var load_error := config.load(path)
	var key := "%s/%s" % [str(network_match.mode), str(network_match.challenge)]
	var previous: Array = config.get_value("leaderboard", key, []) if load_error == OK else []
	var result := {
		"score": float(network_match.host_score),
		"guest_score": float(network_match.guest_score),
		"elapsed_seconds": float(network_match.elapsed_seconds),
		"completed_at": int(Time.get_unix_time_from_system())
	}
	previous.append(result)
	previous.sort_custom(func(a: Dictionary, b: Dictionary): return float(a.score) > float(b.score))
	if previous.size() > 20:
		previous.resize(20)
	config.set_value("leaderboard", key, previous)
	config.save(path)

func _initialize_network_combat() -> void:
	network_combat_states.clear()
	network_combat_projectiles.clear()
	network_combat_debris.clear()
	network_combat_last_sync_msec = 0
	network_weapon_cooldowns.clear()
	network_combat_states["0"] = CombatSystem.new_match_state()

func _network_requires_player_vehicles() -> bool:
	return network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.ASYMMETRIC]

func _network_vehicle_for_peer(peer_id: int) -> SimulationView:
	if peer_id == 0:
		if not network_host_vehicle_name.is_empty():
			return _find_vehicle_by_name(network_host_vehicle_name)
		if not is_instance_valid(sim):
			return null
		return sim as SimulationView
	if not network_peer_vehicle_names.has(peer_id):
		return sim as SimulationView if is_instance_valid(sim) else null
	return _find_vehicle_by_name(str(network_peer_vehicle_names[peer_id]))

func _network_peer_id_for_vehicle(vehicle: SimulationView) -> int:
	if not network_host_vehicle_name.is_empty() and str(vehicle.vehicle_name) == network_host_vehicle_name:
		return 0
	if network_host_vehicle_name.is_empty() and vehicle == sim:
		return 0
	for peer_id in network_peer_vehicle_names:
		if str(network_peer_vehicle_names[peer_id]) == str(vehicle.vehicle_name):
			return int(peer_id)
	return -1

func _network_weapon_component(vehicle: SimulationView, weapon_key: String) -> Dictionary:
	if vehicle == null or not is_instance_valid(vehicle):
		return {}
	var unavailable: Dictionary = {}
	for stage_index in range(maxi(0, vehicle.stage_index), vehicle.rocket_stages.size()):
		var stage: Dictionary = vehicle.rocket_stages[stage_index]
		var components: Array = stage.get("components", [])
		for component_index in range(components.size()):
			var component: Dictionary = components[component_index]
			if str(component.get("kind", "")) != "weapon" or str(component.get("weapon_type", "")) != weapon_key:
				continue
			var ammo_remaining := int(component.get("ammo_remaining", component.get("ammo_capacity", 0)))
			var destroyed := bool(component.get("destroyed", false)) or float(component.get("component_health", 100.0)) <= 0.0
			var result := {"stage_index": stage_index, "component_index": component_index, "component": component.duplicate(true), "ammo_remaining": ammo_remaining, "destroyed": destroyed, "available": not destroyed and ammo_remaining > 0}
			if bool(result.available):
				return result
			if unavailable.is_empty():
				unavailable = result
	return unavailable

func _damage_network_component(vehicle: SimulationView, hit: Dictionary, damage: float, impact_velocity: Vector2) -> void:
	if vehicle == null or not is_instance_valid(vehicle) or hit.is_empty():
		return
	var stage_index := int(hit.get("stage_index", -1))
	var component_index := int(hit.get("component_index", -1))
	if stage_index < 0 or stage_index >= vehicle.rocket_stages.size():
		return
	var stage: Dictionary = vehicle.rocket_stages[stage_index].duplicate(true)
	var components: Array = stage.get("components", []).duplicate(true)
	if component_index < 0 or component_index >= components.size():
		return
	var component: Dictionary = components[component_index]
	var was_destroyed := bool(component.get("destroyed", false))
	component = CombatSystem.apply_component_damage(component, damage)
	components[component_index] = component
	stage["components"] = components
	stage = RocketAssembly.compile_stage(stage, components)
	vehicle.rocket_stages[stage_index] = stage
	if bool(component.get("destroyed", false)) and not was_destroyed:
		if str(component.get("kind", "")) == "tank":
			for tank_index in range(vehicle.resource_tanks.size()):
				var tank: Dictionary = vehicle.resource_tanks[tank_index]
				if str(tank.get("part_uid", "")) != str(component.get("part_uid", "")):
					continue
				tank["fuel_supply_enabled"] = false
				var resources: Dictionary = tank.get("resources", {}).duplicate(true)
				for resource_name in resources:
					resources[resource_name] = 0.0
				tank["resources"] = resources
				vehicle.resource_tanks[tank_index] = tank
			vehicle._sync_legacy_fuel_from_tanks()
		var debris_direction := impact_velocity.normalized()
		if debris_direction.length_squared() < 0.0001:
			debris_direction = Vector2.RIGHT.rotated(vehicle.rotation_angle + float(component_index) * 0.73)
		network_combat_debris.append({
			"position": Vector2(hit.get("world_position", vehicle.rocket_position)),
			"velocity": vehicle.velocity + debris_direction * clampf(impact_velocity.length() * 0.12, 2.0, 80.0),
			"rotation": vehicle.rotation_angle + deg_to_rad(float(component.get("rotation_deg", 0.0))),
			"angular_velocity": float((component_index % 5) - 2) * 0.35,
			"age": 0.0,
			"lifetime": 90.0,
			"length": maxf(0.5, float(component.get("length_m", 1.0))),
			"radius": maxf(0.2, float(component.get("collision_radius_m", 0.5))),
			"kind": str(component.get("kind", "structure")),
			"source_peer_id": _network_peer_id_for_vehicle(vehicle)
		})
		if network_combat_debris.size() > 256:
			network_combat_debris.pop_front()


func _damage_network_weapon_component(vehicle: SimulationView, damage: float) -> void:
	var location := _network_weapon_component(vehicle, CombatSystem.LASER)
	if location.is_empty():
		return
	var hit := {
		"stage_index": int(location.get("stage_index", -1)),
		"component_index": int(location.get("component_index", -1)),
		"world_position": vehicle.rocket_position
	}
	_damage_network_component(vehicle, hit, damage, Vector2.ZERO)


func _spawn_network_hull_wreckage(vehicle: SimulationView) -> void:
	if vehicle == null or not is_instance_valid(vehicle):
		return
	var radius := CombatSystem.vehicle_collision_radius(vehicle.rocket_stages, vehicle.stage_index)
	network_combat_debris.append({
		"position": vehicle.rocket_position,
		"velocity": vehicle.velocity,
		"rotation": vehicle.rotation_angle,
		"angular_velocity": 0.22,
		"age": 0.0,
		"lifetime": 120.0,
		"length": maxf(2.0, radius * 1.4),
		"radius": maxf(0.5, radius * 0.35),
		"kind": "hull",
		"source_peer_id": _network_peer_id_for_vehicle(vehicle)
	})
	if network_combat_debris.size() > 256:
		network_combat_debris.pop_front()

func _network_weapon_muzzle_position(vehicle: SimulationView, component: Dictionary) -> Vector2:
	var local_position := Vector2.ZERO
	match str(component.get("attachment", "stack")):
		"free":
			var position_data: Variant = component.get("position_m", [0.0, 0.0])
			if position_data is Array and position_data.size() >= 2:
				local_position = Vector2(float(position_data[0]), -float(position_data[1]))
		"side":
			local_position = Vector2(float(component.get("side", 1)) * (float(component.get("collision_radius_m", 0.5)) + 1.0), 0.0)
		_:
			local_position = Vector2(0.0, -float(component.get("length_m", 1.0)) * 0.5)
	return vehicle.rocket_position + local_position.rotated(vehicle.rotation_angle)

func _consume_network_weapon_ammo(vehicle: SimulationView, weapon_location: Dictionary) -> void:
	var stage_index := int(weapon_location.get("stage_index", -1))
	var component_index := int(weapon_location.get("component_index", -1))
	if stage_index < 0 or stage_index >= vehicle.rocket_stages.size():
		return
	var stage: Dictionary = vehicle.rocket_stages[stage_index]
	var components: Array = stage.get("components", []).duplicate(true)
	if component_index < 0 or component_index >= components.size():
		return
	var component: Dictionary = components[component_index]
	component["ammo_remaining"] = maxi(0, int(component.get("ammo_remaining", component.get("ammo_capacity", 0))) - 1)
	components[component_index] = component
	stage["components"] = components
	vehicle.rocket_stages[stage_index] = stage
	_refresh_network_weapon_hud()

func _place_network_vehicle_in_orbit(vehicle: SimulationView, phase_rad: float) -> bool:
	if vehicle == null or not is_instance_valid(vehicle):
		return false
	var body_name := str(vehicle.landed_body_name) if not str(vehicle.landed_body_name).is_empty() else "Earth"
	var body := ScenarioLab.body_state(body_name, vehicle.sim_time)
	if body.is_empty():
		body = ScenarioLab.body_state("Earth", vehicle.sim_time)
	if body.is_empty():
		return false
	var orbit_radius := float(body.get("radius", 0.0)) + 200000.0
	var body_mass := float(body.get("mass", 0.0))
	if orbit_radius <= 0.0 or body_mass <= 0.0:
		return false
	var radial := Vector2.RIGHT.rotated(phase_rad)
	var tangential := Vector2(-radial.y, radial.x)
	var speed := FlightComputer.circular_orbit_speed(orbit_radius, FlightComputer.G * body_mass)
	vehicle._set_rocket_position_relative_to_body(body, radial * orbit_radius)
	vehicle.velocity = Vector2(body.get("velocity", Vector2.ZERO)) + tangential * speed
	vehicle.rotation_angle = (tangential * speed).angle() - Vector2.UP.angle()
	vehicle.angular_velocity = 0.0
	vehicle.landed = false
	vehicle.crashed = false
	vehicle.thrust_key_down = false
	vehicle.throttle = 0.0
	vehicle.autopilot_enabled = false
	vehicle.guidance_enabled = false
	vehicle.status_message = "MULTIPLAYER ORBIT  •  200 KM"
	return true

func _network_player_colour(product_user_id: String) -> String:
	var hue := float(abs(product_user_id.hash()) % 360) / 360.0
	return Color.from_hsv(hue, 0.68, 0.96).to_html(false)

func _build_network_player_roster() -> Dictionary:
	var roster := network_player_roster.duplicate(true)
	if network_role != "host":
		return roster
	var auth := _eos_auth_service()
	if auth != null:
		var local_id := str(auth.get("product_user_id"))
		var profile := get_node_or_null("/root/LocalPlayer")
		var local_username := str(profile.get("username")) if profile != null else "Host"
		if not local_id.is_empty():
			network_player_ready[local_id] = true
			roster[local_id] = {
				"peer_id": 0,
				"username": local_username,
				"vehicle_name": network_host_vehicle_name if _network_requires_player_vehicles() else (str(sim.vehicle_name) if is_instance_valid(sim) else ""),
				"status": "HOST",
				"ready": true,
				"colour": _network_player_colour(local_id)
			}
	for peer_id_variant in network_peer_accounts:
		var peer_id := int(peer_id_variant)
		var account: Dictionary = network_peer_accounts[peer_id_variant]
		var product_user_id := str(account.get("product_user_id", ""))
		if product_user_id.is_empty():
			continue
		var vehicle_name := str(network_peer_vehicle_names.get(peer_id, ""))
		var player_status := ("SPECTATING" if str(network_match.get("phase", "waiting")) not in ["waiting", "preparing"] else "CONNECTED") if vehicle_name.is_empty() else "IN SESSION"
		roster[product_user_id] = {
			"peer_id": peer_id,
			"username": str(account.get("username", "Player")),
			"vehicle_name": vehicle_name,
			"status": player_status,
			"ready": bool(network_player_ready.get(product_user_id, false)),
			"colour": _network_player_colour(product_user_id)
		}
	for product_user_id in roster:
		var entry: Dictionary = roster[product_user_id]
		if int(entry.get("peer_id", -1)) < 0:
			entry["status"] = "RECONNECTING"
		if not entry.has("ready"):
			entry["ready"] = bool(network_player_ready.get(str(product_user_id), false))
		if not entry.has("colour"):
			entry["colour"] = _network_player_colour(str(product_user_id))
		roster[product_user_id] = entry
	return roster

func _refresh_network_roster_panel() -> void:
	if not is_instance_valid(network_roster_panel):
		return
	for child in network_roster_panel.get_children():
		child.queue_free()
	if network_role.is_empty():
		network_roster_panel.visible = false
		return
	var roster := _build_network_player_roster()
	network_roster_panel.visible = not roster.is_empty()
	if roster.is_empty():
		return
	var heading := Label.new()
	heading.text = "LOBBY PLAYERS  •  %d" % roster.size()
	heading.add_theme_color_override("font_color", Color(0.48, 0.75, 0.94))
	network_roster_panel.add_child(heading)
	var player_ids: Array = roster.keys()
	player_ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		var first: Dictionary = roster[a]
		var second: Dictionary = roster[b]
		return str(first.get("username", "")).to_lower() < str(second.get("username", "")).to_lower()
	)
	for product_user_id in player_ids:
		var entry: Dictionary = roster[product_user_id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		var marker := ColorRect.new()
		marker.custom_minimum_size = Vector2(9, 9)
		marker.color = Color.from_string(str(entry.get("colour", "8ab8e8")), Color(0.5, 0.7, 0.9))
		row.add_child(marker)
		var player_label := Label.new()
		var player_name := str(entry.get("username", "Player"))
		var vehicle_name := str(entry.get("vehicle_name", ""))
		var player_status := str(entry.get("status", "CONNECTED"))
		var readiness := "HOST" if player_status == "HOST" else ("READY" if bool(network_player_ready.get(str(product_user_id), entry.get("ready", false))) else "NOT READY")
		player_label.text = "%s  •  %s  •  %s%s" % [player_name, player_status, readiness, "  •  " + vehicle_name if not vehicle_name.is_empty() else ""]
		player_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(player_label)
		network_roster_panel.add_child(row)
	if network_role == "client" and str(network_match.get("phase", "waiting")) in ["waiting", "preparing"]:
		var auth := _eos_auth_service()
		var local_id := str(auth.get("product_user_id")) if auth != null else ""
		var ready_button := Button.new()
		var is_ready := bool(network_player_ready.get(local_id, false))
		ready_button.text = "SET NOT READY" if is_ready else "SET READY"
		ready_button.pressed.connect(func():
			rpc_id(1, "_network_set_ready", not is_ready)
		)
		network_roster_panel.add_child(ready_button)

@rpc("any_peer", "call_remote", "reliable")
func _network_set_ready(ready: bool) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if network_role != "host" or sender_id == 0 or not network_authorized_peer_ids.has(sender_id):
		return
	var account: Dictionary = network_peer_accounts.get(sender_id, {})
	var product_user_id := str(account.get("product_user_id", ""))
	if product_user_id.is_empty():
		return
	network_player_ready[product_user_id] = ready
	_broadcast_network_ready_state()
	_refresh_network_roster_panel()

func _broadcast_network_ready_state() -> void:
	if network_role != "host":
		return
	var ready_state := network_player_ready.duplicate(true)
	for peer_id in network_authorized_peer_ids:
		if network_transport == "eos":
			rpc_id(peer_id, "_receive_network_ready_state", ready_state)
		else:
			rpc_id(peer_id, "_receive_network_ready_state", ready_state)

@rpc("authority", "call_remote", "reliable")
func _receive_network_ready_state(ready_state: Dictionary) -> void:
	if network_role != "client":
		return
	var validated: Dictionary = {}
	for product_user_id in ready_state:
		if str(product_user_id).length() < 8 or str(product_user_id).length() > 128 or not ready_state[product_user_id] is bool:
			continue
		validated[str(product_user_id)] = ready_state[product_user_id]
	network_player_ready = validated
	for product_user_id in network_player_roster:
		var entry: Dictionary = network_player_roster[product_user_id]
		entry["ready"] = bool(network_player_ready.get(str(product_user_id), false))
		network_player_roster[product_user_id] = entry
	_refresh_network_roster_panel()
func _restore_network_player_slot(peer_id: int, product_user_id: String) -> bool:
	if product_user_id.is_empty() or not network_player_roster.has(product_user_id):
		return false
	var entry: Dictionary = network_player_roster[product_user_id]
	var vehicle_name := str(entry.get("vehicle_name", ""))
	var vehicle := _find_vehicle_by_name(vehicle_name)
	if vehicle == null:
		return false
	network_peer_vehicle_names[peer_id] = vehicle_name
	var previous_peer_id := int(entry.get("peer_id", -1))
	var previous_state: Variant = entry.get("combat_state", network_combat_states.get(str(previous_peer_id), {}))
	network_disconnected_slots.erase(product_user_id)
	if previous_state is Dictionary and not previous_state.is_empty():
		network_combat_states[str(peer_id)] = previous_state.duplicate(true)
	else:
		network_combat_states[str(peer_id)] = CombatSystem.new_match_state()
	entry["peer_id"] = peer_id
	network_player_roster[product_user_id] = entry
	return true

func _spawn_network_player_vehicle(peer_id: int) -> bool:
	if not _network_requires_player_vehicles():
		return true
	if not is_instance_valid(sim) or network_peer_vehicle_names.has(peer_id):
		return network_peer_vehicle_names.has(peer_id)
	var player_index := network_peer_vehicle_names.size() + 1
	var account: Dictionary = network_peer_accounts.get(peer_id, {})
	var player_name := str(account.get("username", "Player %d" % player_index)).strip_edges()
	if player_name.is_empty():
		player_name = "Player %d" % player_index
	var vehicle_name := player_name
	var suffix := 2
	while _find_vehicle_by_name(vehicle_name) != null:
		vehicle_name = "%s %d" % [player_name, suffix]
		suffix += 1
	var player_design: Dictionary = RocketDesign.create_default()
	player_design["name"] = vehicle_name
	var vehicle := _create_vehicle(player_design, vehicle_name)
	if vehicle == null:
		return false
	vehicle.sim_time = sim.sim_time
	vehicle.launch_time = sim.launch_time
	vehicle.time_warp = sim.time_warp
	if not _place_network_vehicle_in_orbit(vehicle, float(player_index) * 0.02):
		vehicle.queue_free()
		return false
	fleet_sims.append(vehicle)
	network_peer_vehicle_names[peer_id] = vehicle_name
	network_combat_states[str(peer_id)] = CombatSystem.new_match_state()
	var product_user_id := ""
	if network_transport == "eos":
		var eos_multiplayer := _eos_multiplayer_service()
		product_user_id = str(eos_multiplayer.call("get_peer_user_id", peer_id)) if eos_multiplayer != null else ""
	if not product_user_id.is_empty():
		network_player_roster[product_user_id] = {"peer_id": peer_id, "username": player_name, "vehicle_name": vehicle_name}
	_refresh_vehicle_selector()
	_refresh_network_fleet_visuals()
	return true

func _remove_network_player_vehicle(peer_id: int) -> void:
	var vehicle_name := str(network_peer_vehicle_names.get(peer_id, ""))
	if vehicle_name.is_empty():
		network_combat_states.erase(str(peer_id))
		return
	var vehicle := _find_vehicle_by_name(vehicle_name)
	if vehicle != null:
		var index := fleet_sims.find(vehicle)
		var was_active: bool = vehicle == sim
		if index >= 0:
			fleet_sims.remove_at(index)
			if index < active_vehicle_index:
				active_vehicle_index -= 1
			elif was_active:
				active_vehicle_index = maxi(0, mini(active_vehicle_index, fleet_sims.size() - 1))
		if was_active:
			sim = null
		vehicle.queue_free()
		if was_active and not fleet_sims.is_empty():
			_switch_vehicle(active_vehicle_index)
	network_peer_vehicle_names.erase(peer_id)
	network_combat_states.erase(str(peer_id))
	_refresh_vehicle_selector()
	_refresh_network_fleet_visuals()

func _execute_network_vehicle_staging_stage(vehicle: SimulationView) -> void:
	if vehicle == null or not is_instance_valid(vehicle):
		return
	var stage_index_value := int(vehicle.action_stage_index)
	if stage_index_value < 0 or stage_index_value >= vehicle.staging_plan.size():
		return
	var stage: Dictionary = vehicle.staging_plan[stage_index_value]
	var actions: Array = stage.get("actions", []).duplicate(true)
	vehicle.execute_staging_actions(actions)
	vehicle.staging_plan = StagingSystem.mark_stage_completed(vehicle.staging_plan, stage_index_value)
	if stage_index_value + 1 < vehicle.staging_plan.size():
		vehicle.action_stage_index += 1
	vehicle.staging_changed.emit()

func _fire_network_weapon(sender_id: int, weapon: String) -> void:
	if network_role != "host" or not is_instance_valid(sim):
		return
	var shooter := _network_vehicle_for_peer(sender_id)
	if shooter == null or not is_instance_valid(shooter):
		return
	var weapon_key := str(weapon)
	var weapon_location := _network_weapon_component(shooter, weapon_key)
	if weapon_location.is_empty() or not bool(weapon_location.get("available", false)):
		return
	var weapon_component: Dictionary = weapon_location.component
	var weapon_def: Dictionary = CombatSystem.weapon_definition(weapon_key)
	var weapon_rotation := deg_to_rad(float(weapon_component.get("rotation_deg", 0.0)))
	var direction := Vector2.UP.rotated(shooter.rotation_angle + weapon_rotation)
	var muzzle_position := _network_weapon_muzzle_position(shooter, weapon_component)
	var now_msec := Time.get_ticks_msec()
	var cooldown_key := str(sender_id)
	var last_fire_msec := int(network_weapon_cooldowns.get(cooldown_key, 0))
	if now_msec - last_fire_msec < int(float(weapon_def.cooldown) * 1000.0):
		return
	network_weapon_cooldowns[cooldown_key] = now_msec
	var owner_key := str(sender_id)
	if not network_combat_states.has(owner_key):
		network_combat_states[owner_key] = CombatSystem.new_match_state()
	var owner_state: Dictionary = network_combat_states[owner_key]
	if bool(owner_state.crashed):
		return
	_consume_network_weapon_ammo(shooter, weapon_location)

	var nearest: SimulationView = null
	var nearest_peer_id := -1
	var nearest_distance: float = INF
	for vehicle in fleet_sims:
		if not is_instance_valid(vehicle) or vehicle == shooter:
			continue
		var target_peer_id := _network_peer_id_for_vehicle(vehicle)
		if target_peer_id < 0 or target_peer_id == sender_id:
			continue
		var target_state: Dictionary = network_combat_states.get(str(target_peer_id), {})
		if bool(target_state.get("crashed", false)):
			continue
		var distance: float = shooter.rocket_position.distance_to(vehicle.rocket_position)
		if distance < nearest_distance:
			nearest = vehicle
			nearest_peer_id = target_peer_id
			nearest_distance = distance

	if weapon_key == CombatSystem.LASER:
		var laser_end := muzzle_position + direction * float(weapon_def.range)
		var laser_hit_vehicle: SimulationView = null
		var laser_hit: Dictionary = {}
		var laser_hit_peer_id := -1
		var laser_fraction := INF
		for vehicle in fleet_sims:
			if not is_instance_valid(vehicle) or vehicle == shooter:
				continue
			var target_peer_id := _network_peer_id_for_vehicle(vehicle)
			if target_peer_id < 0 or target_peer_id == sender_id:
				continue
			var target_state: Dictionary = network_combat_states.get(str(target_peer_id), {})
			if bool(target_state.get("crashed", false)):
				continue
			var candidate_hit := CombatSystem.segment_component_hit(vehicle.rocket_stages, vehicle.stage_index, vehicle.rocket_position, vehicle.rotation_angle, muzzle_position, laser_end)
			if not candidate_hit.is_empty() and float(candidate_hit.fraction) < laser_fraction:
				laser_fraction = float(candidate_hit.fraction)
				laser_hit_vehicle = vehicle
				laser_hit = candidate_hit
				laser_hit_peer_id = target_peer_id
		if laser_hit_vehicle != null:
			var body_states := PlanetarySystem.gravity_body_states(sim.sim_time)
			var obstruction_fraction := INF
			for body in body_states.get("bodies", []):
				var body_fraction := CombatSystem.segment_circle_fraction(muzzle_position, laser_end, Vector2(body.get("position", Vector2.ZERO)), float(body.get("radius", 0.0)))
				if body_fraction >= 0.0:
					obstruction_fraction = minf(obstruction_fraction, body_fraction)
			for body in body_states.get("surface_bodies", []):
				var surface_fraction := CombatSystem.segment_circle_fraction(muzzle_position, laser_end, Vector2(body.get("position", Vector2.ZERO)), float(body.get("radius", 0.0)))
				if surface_fraction >= 0.0:
					obstruction_fraction = minf(obstruction_fraction, surface_fraction)
			if obstruction_fraction < laser_fraction:
				return
			var target_key := str(laser_hit_peer_id)
			var target_state: Dictionary = network_combat_states.get(target_key, CombatSystem.new_match_state())
			var was_crashed := bool(target_state.crashed)
			target_state = CombatSystem.apply_damage(target_state, float(weapon_def.damage))
			_damage_network_component(laser_hit_vehicle, laser_hit, float(weapon_def.damage), direction * 1200.0)
			network_combat_states[target_key] = target_state
			laser_hit_vehicle.crashed = bool(target_state.crashed)
			if not was_crashed and bool(target_state.crashed):
				_spawn_network_hull_wreckage(laser_hit_vehicle)
				owner_state.kills = int(owner_state.kills) + 1
				network_combat_states[owner_key] = owner_state
			if is_instance_valid(status_label):
				status_label.text = "LASER HIT  •  %s  •  %s" % [laser_hit_vehicle.vehicle_name, str(laser_hit.component.get("id", "COMPONENT")).to_upper()]
		return

	var speed := float(weapon_def.speed)
	network_combat_projectiles.append({
		"owner": sender_id,
		"weapon": weapon_key,
		"position": muzzle_position,
		"velocity": direction * speed + shooter.velocity,
		"age": 0.0,
		"damage": float(weapon_def.damage),
		"gravity_scale": float(weapon_def.gravity_scale),
		"drag": float(weapon_def.drag),
		"lifetime": float(weapon_def.lifetime),
		"homing": float(weapon_def.get("homing", 0.0)),
		"target_name": "" if nearest == null else nearest.vehicle_name
	})
	if network_combat_projectiles.size() > NETWORK_MAX_COMBAT_PROJECTILES:
		network_combat_projectiles.pop_front()

func _update_network_combat(delta: float) -> void:
	if network_role != "host" or not is_instance_valid(sim):
		return
	var surviving_projectiles: Array[Dictionary] = []
	var body_states := PlanetarySystem.gravity_body_states(sim.sim_time)
	for projectile_variant in network_combat_projectiles:
		var projectile: Dictionary = projectile_variant
		var age := float(projectile.age) + delta
		projectile.age = age
		if age >= float(projectile.lifetime):
			continue
		var previous_position: Vector2 = projectile.position
		var position := previous_position
		var velocity: Vector2 = projectile.velocity
		var gravity_acceleration := PlanetarySystem.gravity_acceleration(position, sim.sim_time)
		velocity += gravity_acceleration * float(projectile.gravity_scale) * delta
		var speed := velocity.length()
		if speed > 0.001:
			var drag_acceleration := velocity.normalized() * float(projectile.drag) * speed * speed
			velocity -= drag_acceleration * delta
		var target_name := str(projectile.get("target_name", ""))
		if float(projectile.homing) > 0.0:
			var target := _find_vehicle_by_name(target_name)
			if target != null and is_instance_valid(target) and not target.crashed:
				var desired := (target.rocket_position - position).normalized() * speed
				velocity = velocity.lerp(desired, clampf(float(projectile.homing) * delta, 0.0, 1.0))
		position += velocity * delta
		projectile.position = position
		projectile.velocity = velocity
		var body_collision_fraction := INF
		for body in body_states.get("bodies", []):
			var body_fraction := CombatSystem.segment_circle_fraction(previous_position, position, Vector2(body.get("position", Vector2.ZERO)), float(body.get("radius", 0.0)))
			if body_fraction >= 0.0:
				body_collision_fraction = minf(body_collision_fraction, body_fraction)
		for body in body_states.get("surface_bodies", []):
			var surface_fraction := CombatSystem.segment_circle_fraction(previous_position, position, Vector2(body.get("position", Vector2.ZERO)), float(body.get("radius", 0.0)))
			if surface_fraction >= 0.0:
				body_collision_fraction = minf(body_collision_fraction, surface_fraction)
		var hit := false
		var earliest_fraction := body_collision_fraction
		var hit_vehicle: SimulationView = null
		var hit_component: Dictionary = {}
		var hit_peer_id := -1
		for vehicle in fleet_sims:
			if not is_instance_valid(vehicle) or vehicle == _network_vehicle_for_peer(int(projectile.owner)):
				continue
			var target_peer_id := _network_peer_id_for_vehicle(vehicle)
			if target_peer_id < 0 or target_peer_id == int(projectile.owner):
				continue
			var target_state: Dictionary = network_combat_states.get(str(target_peer_id), {})
			if bool(target_state.get("crashed", false)):
				continue
			var candidate_hit := CombatSystem.segment_component_hit(vehicle.rocket_stages, vehicle.stage_index, vehicle.rocket_position, vehicle.rotation_angle, previous_position, position)
			if not candidate_hit.is_empty() and float(candidate_hit.fraction) < earliest_fraction:
				earliest_fraction = float(candidate_hit.fraction)
				hit_vehicle = vehicle
				hit_component = candidate_hit
				hit_peer_id = target_peer_id
		if hit_vehicle != null:
			var target_key := str(hit_peer_id)
			var target_state: Dictionary = network_combat_states.get(target_key, CombatSystem.new_match_state())
			var was_crashed := bool(target_state.crashed)
			target_state = CombatSystem.apply_damage(target_state, float(projectile.damage))
			_damage_network_component(hit_vehicle, hit_component, float(projectile.damage), velocity)
			network_combat_states[target_key] = target_state
			hit_vehicle.crashed = bool(target_state.crashed)
			if not was_crashed and bool(target_state.crashed):
				_spawn_network_hull_wreckage(hit_vehicle)
				var owner_key := str(projectile.owner)
				var owner_state: Dictionary = network_combat_states.get(owner_key, CombatSystem.new_match_state())
				owner_state.kills = int(owner_state.kills) + 1
				network_combat_states[owner_key] = owner_state
			hit = true
		elif is_finite(body_collision_fraction):
			hit = true
		if not hit:
			surviving_projectiles.append(projectile)
	network_combat_projectiles = surviving_projectiles
	for debris_index in range(network_combat_debris.size() - 1, -1, -1):
		var debris: Dictionary = network_combat_debris[debris_index]
		debris["age"] = float(debris.get("age", 0.0)) + delta
		if float(debris.age) >= float(debris.get("lifetime", 90.0)):
			network_combat_debris.remove_at(debris_index)
			continue
		var previous_debris_position: Vector2 = Vector2(debris.position)
		var debris_velocity: Vector2 = debris.get("velocity", Vector2.ZERO)
		debris_velocity += PlanetarySystem.gravity_acceleration(previous_debris_position, sim.sim_time) * delta
		var next_debris_position := previous_debris_position + debris_velocity * delta
		debris["velocity"] = debris_velocity
		debris["position"] = next_debris_position
		var debris_hit_vehicle: SimulationView = null
		var debris_hit_component: Dictionary = {}
		var debris_hit_peer_id := -1
		var debris_hit_fraction := INF
		var source_peer_id := int(debris.get("source_peer_id", -1))
		for vehicle in fleet_sims:
			if not is_instance_valid(vehicle):
				continue
			var target_peer_id := _network_peer_id_for_vehicle(vehicle)
			if target_peer_id < 0 or target_peer_id == source_peer_id:
				continue
			var target_state: Dictionary = network_combat_states.get(str(target_peer_id), {})
			if bool(target_state.get("crashed", false)):
				continue
			var candidate_hit := CombatSystem.segment_component_hit(vehicle.rocket_stages, vehicle.stage_index, vehicle.rocket_position, vehicle.rotation_angle, previous_debris_position, next_debris_position)
			if not candidate_hit.is_empty() and float(candidate_hit.get("fraction", INF)) < debris_hit_fraction:
				debris_hit_fraction = float(candidate_hit.get("fraction", INF))
				debris_hit_vehicle = vehicle
				debris_hit_component = candidate_hit
				debris_hit_peer_id = target_peer_id
		if debris_hit_vehicle != null:
			var target_key := str(debris_hit_peer_id)
			var target_state: Dictionary = network_combat_states.get(target_key, CombatSystem.new_match_state())
			var was_crashed := bool(target_state.get("crashed", false))
			var debris_damage := CombatSystem.debris_impact_damage(debris_velocity.length(), float(debris.get("radius", 0.5)))
			target_state = CombatSystem.apply_damage(target_state, debris_damage)
			_damage_network_component(debris_hit_vehicle, debris_hit_component, debris_damage, debris_velocity)
			network_combat_states[target_key] = target_state
			debris_hit_vehicle.crashed = bool(target_state.crashed)
			if not was_crashed and bool(target_state.crashed):
				_spawn_network_hull_wreckage(debris_hit_vehicle)
				var owner_key := str(source_peer_id)
				if source_peer_id >= 0 and source_peer_id != debris_hit_peer_id:
					var owner_state: Dictionary = network_combat_states.get(owner_key, CombatSystem.new_match_state())
					owner_state.kills = int(owner_state.kills) + 1
					network_combat_states[owner_key] = owner_state
			network_combat_debris.remove_at(debris_index)
			continue
		var debris_impacted := false
		for body in body_states.get("surface_bodies", []):
			if Vector2(debris.position).distance_to(Vector2(body.get("position", Vector2.ZERO))) <= float(body.get("radius", 0.0)):
				debris_impacted = true
				break
		if debris_impacted:
			network_combat_debris.remove_at(debris_index)
			continue
		debris["rotation"] = float(debris.get("rotation", 0.0)) + float(debris.get("angular_velocity", 0.0)) * delta
		network_combat_debris[debris_index] = debris
	if is_instance_valid(sim):
		sim.combat_debris = network_combat_debris
	for state_key in network_combat_states:
		var state: Dictionary = network_combat_states[state_key]
		if not bool(state.crashed):
			continue
		if network_game_mode == MultiplayerGameModes.LAST_SPACECRAFT_STANDING:
			continue
		var updated_state := CombatSystem.respawn(state, delta)
		network_combat_states[state_key] = updated_state
		if not bool(updated_state.crashed):
			var owner_id := int(state_key)
			var respawn_vehicle := _network_vehicle_for_peer(owner_id)
			if respawn_vehicle != null:
				var original_design: Dictionary = respawn_vehicle.launch_design.duplicate(true)
				respawn_vehicle.set_rocket_design(original_design)
				respawn_vehicle.crashed = false
	_broadcast_network_combat_state()

func _network_weapon_ammo_snapshot() -> Dictionary:
	var snapshot: Dictionary = {}
	for vehicle in fleet_sims:
		if not is_instance_valid(vehicle):
			continue
		var vehicle_ammo: Dictionary = {}
		for stage in vehicle.rocket_stages:
			for component in stage.get("components", []):
				if not str(component.get("part_uid", "")).is_empty():
					vehicle_ammo[str(component.get("part_uid", ""))] = {
						"kind": str(component.get("kind", "")),
						"ammo_remaining": int(component.get("ammo_remaining", component.get("ammo_capacity", 0))),
						"component_health": float(component.get("component_health", 100.0)),
						"destroyed": bool(component.get("destroyed", false))
					}
		snapshot[str(vehicle.vehicle_name)] = vehicle_ammo
	return snapshot

func _apply_network_weapon_ammo_snapshot(snapshot: Dictionary) -> void:
	for vehicle_name in snapshot:
		var vehicle := _find_vehicle_by_name(str(vehicle_name))
		if vehicle == null:
			continue
		var vehicle_ammo: Variant = snapshot[vehicle_name]
		if not vehicle_ammo is Dictionary:
			continue
		for stage_index in range(vehicle.rocket_stages.size()):
			var stage: Dictionary = vehicle.rocket_stages[stage_index].duplicate(true)
			var components: Array = stage.get("components", []).duplicate(true)
			var changed := false
			for component_index in range(components.size()):
				var component: Dictionary = components[component_index]
				var part_uid := str(component.get("part_uid", ""))
				if vehicle_ammo.has(part_uid):
					var ammo_state: Variant = vehicle_ammo[part_uid]
					if ammo_state is Dictionary:
						component["ammo_remaining"] = maxi(0, int(ammo_state.get("ammo_remaining", 0)))
						component["component_health"] = clampf(float(ammo_state.get("component_health", 100.0)), 0.0, 100.0)
						component["destroyed"] = bool(ammo_state.get("destroyed", false))
						components[component_index] = component
					changed = true
			if changed:
				stage["components"] = components
				vehicle.rocket_stages[stage_index] = stage
	_refresh_network_weapon_hud()

func _broadcast_network_combat_state() -> void:
	if network_role != "host":
		return
	var now_msec := Time.get_ticks_msec()
	if now_msec - network_combat_last_sync_msec < 100:
		return
	network_combat_last_sync_msec = now_msec
	var projectiles: Array[Dictionary] = []
	for projectile in network_combat_projectiles:
		projectiles.append(projectile)
	var payload := {"states": network_combat_states, "projectiles": projectiles, "weapon_ammo": _network_weapon_ammo_snapshot(), "debris": network_combat_debris}
	for peer_id in network_authorized_peer_ids:
		rpc_id(peer_id, "_receive_network_combat_state", payload)

@rpc("authority", "call_remote", "reliable")
func _receive_network_combat_state(payload: Dictionary) -> void:
	if network_role != "client":
		return
	var states: Variant = payload.get("states", null)
	if states is Dictionary:
		network_combat_states = states
	var projectiles: Variant = payload.get("projectiles", null)
	if projectiles is Array:
		network_combat_projectiles = projectiles
	var weapon_ammo: Variant = payload.get("weapon_ammo", null)
	if weapon_ammo is Dictionary:
		_apply_network_weapon_ammo_snapshot(weapon_ammo)
	var debris: Variant = payload.get("debris", null)
	if debris is Array:
		network_combat_debris = debris
		if is_instance_valid(sim):
			sim.combat_debris = network_combat_debris

func _reject_network_peer(peer_id: int) -> void:
	if network_role != "host":
		return
	network_authorized_peer_ids.erase(peer_id)
	network_pending_peer_queue.erase(peer_id)
	_remove_network_player_vehicle(peer_id)
	if peer_id == network_pending_peer_id:
		network_pending_peer_id = 0
		network_peer_accounts.erase(peer_id)
		_clear_network_approval_timer()
		_clear_network_approval_dialog()
	if network_transport == "eos":
		var eos_multiplayer := _eos_multiplayer_service()
		if eos_multiplayer != null and eos_multiplayer.has_method("kick_peer_async"):
			eos_multiplayer.call("kick_peer_async", peer_id)
	if multiplayer.get_peers().has(peer_id):
		multiplayer.multiplayer_peer.disconnect_peer(peer_id, true)
	_process_next_network_peer_request()
	if is_instance_valid(status_label):
		status_label.text = ("EOS HOST" if network_transport == "eos" else "PRIVATE NETWORK HOST") + "  •  GUEST ACCESS REJECTED"

func _clear_network_approval_timer() -> void:
	if is_instance_valid(network_approval_timer):
		network_approval_timer.stop()
		network_approval_timer.queue_free()
	network_approval_timer = null

func _clear_network_approval_dialog() -> void:
	if is_instance_valid(network_approval_dialog):
		network_approval_dialog.queue_free()
	network_approval_dialog = null

func _on_network_peer_disconnected(peer_id: int) -> void:
	var account: Dictionary = network_peer_accounts.get(peer_id, {})
	var product_user_id := str(account.get("product_user_id", ""))
	if product_user_id.is_empty() and network_transport == "eos":
		var eos_multiplayer := _eos_multiplayer_service()
		product_user_id = str(eos_multiplayer.call("get_peer_user_id", peer_id)) if eos_multiplayer != null else ""
	if network_role == "host" and network_transport == "eos" and not product_user_id.is_empty() and network_player_roster.has(product_user_id):
		var roster_entry: Dictionary = network_player_roster[product_user_id]
		roster_entry["peer_id"] = -1
		roster_entry["disconnected_at_unix_ms"] = int(Time.get_unix_time_from_system() * 1000.0)
		roster_entry["combat_state"] = network_combat_states.get(str(peer_id), roster_entry.get("combat_state", CombatSystem.new_match_state())).duplicate(true)
		network_player_roster[product_user_id] = roster_entry
		network_disconnected_slots[product_user_id] = {
			"vehicle_name": str(roster_entry.get("vehicle_name", "")),
			"expires_at_unix_ms": int(Time.get_unix_time_from_system() * 1000.0) + int(NETWORK_RECONNECT_GRACE_SECONDS * 1000.0)
		}
	else:
		_remove_network_player_vehicle(peer_id)
	network_peer_accounts.erase(peer_id)
	network_authorized_peer_ids.erase(peer_id)
	network_peer_vehicle_names.erase(peer_id)
	network_combat_states.erase(str(peer_id))
	network_control_windows.erase(peer_id)
	network_control_counts.erase(peer_id)
	network_peer_rotation_controls.erase(peer_id)
	if peer_id == network_pending_peer_id:
		network_pending_peer_id = 0
		_clear_network_approval_timer()
		_clear_network_approval_dialog()
	network_pending_peer_queue.erase(peer_id)
	if peer_id == network_authorized_peer_id:
		network_authorized_peer_id = 0
	_update_network_rotation_inputs()
	if network_role == "host" and is_instance_valid(status_label):
		status_label.text = "%s HOST  •  %d GUEST(S) CONNECTED" % ["EOS" if network_transport == "eos" else "LAN", multiplayer.get_peers().size()]
	_refresh_network_moderation_controls()
	_broadcast_network_match_state()
	_refresh_network_roster_panel()
	_process_next_network_peer_request()

func _expire_disconnected_network_slots() -> void:
	if network_role != "host" or network_transport != "eos":
		return
	var now_unix_ms := int(Time.get_unix_time_from_system() * 1000.0)
	for product_user_id in network_disconnected_slots.keys():
		var slot: Dictionary = network_disconnected_slots[product_user_id]
		if now_unix_ms < int(slot.get("expires_at_unix_ms", 0)):
			continue
		var vehicle_name := str(slot.get("vehicle_name", ""))
		var vehicle := _find_vehicle_by_name(vehicle_name)
		if vehicle != null:
			var was_active: bool = vehicle == sim
			var index := fleet_sims.find(vehicle)
			if index >= 0:
				fleet_sims.remove_at(index)
				if index < active_vehicle_index:
					active_vehicle_index -= 1
				elif was_active:
					active_vehicle_index = maxi(0, mini(active_vehicle_index, fleet_sims.size() - 1))
			vehicle.queue_free()
			if was_active and not fleet_sims.is_empty():
				_switch_vehicle(active_vehicle_index)
		network_player_roster.erase(product_user_id)
		network_disconnected_slots.erase(product_user_id)
		for key in network_combat_states.keys():
			if int(key) < 0:
				network_combat_states.erase(key)
	_refresh_vehicle_selector()
	_refresh_network_fleet_visuals()
	_refresh_network_moderation_controls()
	_broadcast_network_match_state()
	_refresh_network_roster_panel()

func _on_network_connected_to_server() -> void:
	_set_network_status("CONNECTED  •  WAITING FOR HOST APPROVAL")
	if network_transport == "eos":
		_send_local_player_identity()

func _send_local_player_identity() -> void:
	await get_tree().create_timer(0.15).timeout
	if network_role != "joining" and network_role != "client":
		return
	var profile := get_node_or_null("/root/LocalPlayer")
	var auth := _eos_auth_service()
	if profile == null or auth == null or not bool(profile.call("is_signed_in")):
		_set_network_status("SET A LOCAL USERNAME BEFORE JOINING.")
		_leave_network_session()
		return
	var product_user_id := str(auth.get("product_user_id"))
	if product_user_id.is_empty():
		_set_network_status("EOS DEVICE IDENTITY IS NOT READY.")
		_leave_network_session()
		return
	rpc_id(1, "_network_share_local_identity", str(profile.get("username")), product_user_id)

@rpc("any_peer", "call_remote", "reliable")
func _network_share_local_identity(username: String, product_user_id: String) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if network_role != "host" or network_transport != "eos" or sender_id == 0 or (sender_id != network_pending_peer_id and not network_pending_peer_queue.has(sender_id)):
		return
	var cleaned_username := username.strip_edges().replace("\n", "").replace("\r", "")
	if cleaned_username.is_empty() or cleaned_username.length() > 20 or product_user_id.length() < 8 or product_user_id.length() > 128:
		_reject_network_peer(sender_id)
		return
	var eos_multiplayer := _eos_multiplayer_service()
	var observed_product_user_id := ""
	for attempt in range(10):
		if eos_multiplayer == null:
			break
		observed_product_user_id = str(eos_multiplayer.call("get_peer_user_id", sender_id))
		if not observed_product_user_id.is_empty():
			break
		await get_tree().create_timer(0.1).timeout
		if sender_id != network_pending_peer_id and not network_pending_peer_queue.has(sender_id):
			return
	if observed_product_user_id.is_empty() or observed_product_user_id != product_user_id:
		_reject_network_peer(sender_id)
		return
	network_peer_accounts[sender_id] = {"username": cleaned_username, "product_user_id": product_user_id}
	if not network_player_ready.has(product_user_id):
		network_player_ready[product_user_id] = false
	if sender_id == network_pending_peer_id:
		if network_host_is_public:
			_authorize_network_peer(sender_id)
		else:
			_prompt_network_peer_approval(sender_id)
	if is_instance_valid(status_label):
		status_label.text = "EOS HOST  •  RECEIVED IDENTITY FROM %s" % cleaned_username

func _on_network_connection_failed() -> void:
	_leave_network_session()
	_set_network_status("CONNECTION FAILED  •  CHECK ADDRESS, PORT, AND FIREWALL")

func _on_network_server_disconnected() -> void:
	if network_transport == "eos":
		if is_instance_valid(status_label):
			status_label.text = "HOST DISCONNECTED  •  WAITING FOR EOS HOST MIGRATION"
		return
	_leave_network_session()
	if is_instance_valid(status_label):
		status_label.text = "HOST DISCONNECTED"
	_build_menu()

func _on_eos_peer_replaced(new_peer: MultiplayerPeer, is_new_host: bool) -> void:
	if network_transport != "eos" or new_peer == null:
		return
	multiplayer.multiplayer_peer = new_peer
	if is_new_host:
		network_role = "host"
		network_authorized_peer_id = 0
		network_authorized_peer_ids.clear()
		network_pending_peer_id = 0
		network_pending_peer_queue.clear()
		network_peer_accounts.clear()
		network_peer_vehicle_names.clear()
		var auth := _eos_auth_service()
		var local_product_user_id := str(auth.get("product_user_id")) if auth != null else ""
		network_disconnected_slots.clear()
		var now_unix_ms := int(Time.get_unix_time_from_system() * 1000.0)
		for product_user_id in network_player_roster:
			var roster_entry: Dictionary = network_player_roster[product_user_id]
			var disconnected_at := int(roster_entry.get("disconnected_at_unix_ms", 0))
			if int(roster_entry.get("peer_id", -1)) < 0 and disconnected_at > 0:
				var expires_at := disconnected_at + int(NETWORK_RECONNECT_GRACE_SECONDS * 1000.0)
				if expires_at > now_unix_ms:
					network_disconnected_slots[product_user_id] = {"vehicle_name": str(roster_entry.get("vehicle_name", "")), "expires_at_unix_ms": expires_at}
			else:
				roster_entry.erase("disconnected_at_unix_ms")
				network_player_roster[product_user_id] = roster_entry
		var host_has_vehicle := false
		if not local_product_user_id.is_empty() and network_player_roster.has(local_product_user_id):
			var local_entry: Dictionary = network_player_roster[local_product_user_id]
			var local_vehicle_name := str(local_entry.get("vehicle_name", network_local_vehicle_name))
			var local_vehicle := _find_vehicle_by_name(local_vehicle_name)
			if local_vehicle != null:
				_switch_vehicle(fleet_sims.find(local_vehicle))
				network_host_vehicle_name = local_vehicle_name
				host_has_vehicle = true
			else:
				network_host_vehicle_name = ""
			var previous_state: Variant = local_entry.get("combat_state", {})
			if previous_state is Dictionary:
				network_combat_states["0"] = previous_state.duplicate(true)
		for vehicle in fleet_sims:
			vehicle.set_process(true)
			vehicle.set_physics_process(true)
			vehicle.input_enabled = host_has_vehicle and vehicle == sim
			vehicle.visible = vehicle == sim
			vehicle.remote_rotation_input = 0.0
		if is_instance_valid(sim):
			sim.input_enabled = host_has_vehicle and not sim.crashed and not _is_docked_child(sim.vehicle_name)
			sim.visible = true
		network_match_started_msec = Time.get_ticks_msec() - int(float(network_match.get("elapsed_seconds", 0.0)) * 1000.0)
		network_state_sequence = 0
		network_last_state_sequence = -1
		network_snapshot_elapsed = 0.0
		network_payload_receivers.clear()
		network_payload_receive_bytes = 0
		if mode == "flight":
			_build_flight_hud()
		if is_instance_valid(status_label):
			status_label.text = "NEW HOST  •  RECONNECTING PLAYERS"
	else:
		network_role = "client"
		network_state_sequence = 0
		network_last_state_sequence = -1
		network_interpolation.reset()
		network_payload_receivers.clear()
		network_payload_receive_bytes = 0
		_connect_network_client_signals()
		if mode == "flight":
			_build_flight_hud()
		if is_instance_valid(status_label):
			status_label.text = "HOST MIGRATED  •  RECONNECTING"
	_refresh_network_match_label()

func _on_eos_migration_failed(message: String) -> void:
	_set_network_status(message)
	if is_instance_valid(status_label):
		status_label.text = "HOST MIGRATION FAILED  •  " + message

func _set_network_status(message: String) -> void:
	if is_instance_valid(network_dialog_status):
		network_dialog_status.text = message

func _network_roster_signature() -> String:
	var names: PackedStringArray = []
	for vehicle in fleet_sims:
		if is_instance_valid(vehicle):
			names.append(str(vehicle.vehicle_name))
	return "|".join(names)

func _build_network_snapshot() -> Dictionary:
	var data := _build_save_data()
	data["network_active_vehicle_index"] = active_vehicle_index
	return data

func _broadcast_network_snapshot() -> void:
	for peer_id in network_authorized_peer_ids:
		_send_network_snapshot(peer_id)

func _send_network_snapshot(peer_id: int) -> void:
	if network_role != "host" or fleet_sims.is_empty():
		return
	var snapshot := _build_network_snapshot()
	var vehicles: Variant = snapshot.get("vehicles", null)
	var snapshot_json := JSON.stringify(snapshot)
	if not vehicles is Array or vehicles.is_empty() or vehicles.size() > NETWORK_MAX_VEHICLES or snapshot_json.to_utf8_buffer().size() > NETWORK_MAX_SNAPSHOT_BYTES:
		if is_instance_valid(status_label):
			status_label.text = "SESSION SNAPSHOT EXCEEDS THE SAFE SIZE LIMIT"
		if multiplayer.get_peers().has(peer_id):
			multiplayer.multiplayer_peer.disconnect_peer(peer_id, true)
		return
	if network_transport == "eos":
		_send_eos_payload(peer_id, NETWORK_PAYLOAD_SNAPSHOT, snapshot)
	else:
		rpc_id(peer_id, "_receive_network_snapshot", snapshot)

func _send_eos_payload(peer_id: int, payload_kind: int, payload: Dictionary) -> bool:
	var raw_bytes := JSON.stringify(payload).to_utf8_buffer()
	if raw_bytes.is_empty() or raw_bytes.size() > NETWORK_MAX_SNAPSHOT_BYTES:
		_set_network_status("EOS FLIGHT DATA EXCEEDS THE SAFE SIZE LIMIT.")
		return false
	var chunk_count := maxi(1, ceili(float(raw_bytes.size()) / float(NETWORK_EOS_CHUNK_BYTES)))
	if chunk_count > NETWORK_EOS_MAX_CHUNKS:
		_set_network_status("EOS FLIGHT DATA REQUIRES TOO MANY PACKETS.")
		return false
	network_payload_transfer_id += 1
	if network_payload_transfer_id <= 0:
		network_payload_transfer_id = 1
	for chunk_index in range(chunk_count):
		var start := chunk_index * NETWORK_EOS_CHUNK_BYTES
		var end := mini(start + NETWORK_EOS_CHUNK_BYTES, raw_bytes.size())
		rpc_id(
			peer_id,
			"_receive_eos_payload_chunk",
			network_payload_transfer_id,
			payload_kind,
			chunk_index,
			chunk_count,
			raw_bytes.size(),
			raw_bytes.slice(start, end)
		)
	return true

@rpc("authority", "call_remote", "reliable")
func _receive_eos_payload_chunk(
	transfer_id: int,
	payload_kind: int,
	chunk_index: int,
	chunk_count: int,
	uncompressed_size: int,
	chunk: PackedByteArray
) -> void:
	if network_role != "joining" and network_role != "client":
		return
	if multiplayer.get_remote_sender_id() != 1:
		_abort_eos_payload("EOS DATA CAME FROM AN UNEXPECTED PEER.")
		return
	if (
		transfer_id <= 0
		or payload_kind not in [NETWORK_PAYLOAD_SNAPSHOT, NETWORK_PAYLOAD_STATE]
		or chunk_count < 1
		or chunk_count > NETWORK_EOS_MAX_CHUNKS
		or chunk_index < 0
		or chunk_index >= chunk_count
		or uncompressed_size < 1
		or uncompressed_size > NETWORK_MAX_SNAPSHOT_BYTES
		or chunk.is_empty()
		or chunk.size() > NETWORK_EOS_CHUNK_BYTES
	):
		_abort_eos_payload("EOS SENT INVALID FLIGHT DATA.")
		return
	_expire_network_payloads()
	if not network_payload_receivers.has(transfer_id):
		if network_payload_receivers.size() >= 2:
			_abort_eos_payload("TOO MANY EOS DATA TRANSFERS ARE IN PROGRESS.")
			return
		var chunks: Array = []
		chunks.resize(chunk_count)
		network_payload_receivers[transfer_id] = {
			"kind": payload_kind,
			"chunk_count": chunk_count,
			"uncompressed_size": uncompressed_size,
			"chunks": chunks,
			"received_count": 0,
			"received_bytes": 0,
			"started_at": Time.get_ticks_msec()
		}
	var transfer: Dictionary = network_payload_receivers[transfer_id]
	if (
		int(transfer.kind) != payload_kind
		or int(transfer.chunk_count) != chunk_count
		or int(transfer.uncompressed_size) != uncompressed_size
	):
		_abort_eos_payload("EOS SENT INCONSISTENT FLIGHT DATA.")
		return
	var chunks: Array = transfer.chunks
	if chunks[chunk_index] != null:
		return
	var next_receive_bytes := int(transfer.received_bytes) + chunk.size()
	if next_receive_bytes > NETWORK_MAX_SNAPSHOT_BYTES or network_payload_receive_bytes + chunk.size() > NETWORK_MAX_SNAPSHOT_BYTES * 2:
		_abort_eos_payload("EOS FLIGHT DATA EXCEEDS THE SAFE SIZE LIMIT.")
		return
	chunks[chunk_index] = chunk
	transfer.chunks = chunks
	transfer.received_count = int(transfer.received_count) + 1
	transfer.received_bytes = next_receive_bytes
	network_payload_receive_bytes += chunk.size()
	network_payload_receivers[transfer_id] = transfer
	if int(transfer.received_count) != chunk_count:
		return

	var raw_bytes := PackedByteArray()
	for part in chunks:
		if not part is PackedByteArray:
			_abort_eos_payload("EOS FLIGHT DATA IS INCOMPLETE.")
			return
		raw_bytes.append_array(part)
	network_payload_receive_bytes -= int(transfer.received_bytes)
	network_payload_receivers.erase(transfer_id)
	var parsed := JSON.new()
	if parsed.parse(raw_bytes.get_string_from_utf8()) != OK or not parsed.data is Dictionary:
		_abort_eos_payload("EOS FLIGHT DATA IS NOT VALID JSON.")
		return
	var payload: Dictionary = parsed.data
	if payload_kind == NETWORK_PAYLOAD_SNAPSHOT:
		call("_receive_network_snapshot", payload)
	elif payload_kind == NETWORK_PAYLOAD_STATE:
		if payload.get("states") is Array and payload.get("active_vehicle") is String and payload.get("sequence") is int:
			call("_receive_network_state", payload.states, payload.active_vehicle, int(payload.sequence))
		else:
			_abort_eos_payload("EOS SENT AN INVALID FLIGHT UPDATE.")
	else:
		_abort_eos_payload("EOS SENT AN UNKNOWN FLIGHT DATA TYPE.")

func _expire_network_payloads() -> void:
	if network_payload_receivers.is_empty():
		return
	var now_msec := Time.get_ticks_msec()
	var expired: Array[int] = []
	for transfer_id in network_payload_receivers:
		var transfer: Dictionary = network_payload_receivers[transfer_id]
		if now_msec - int(transfer.started_at) >= NETWORK_EOS_TRANSFER_TIMEOUT_MSEC:
			expired.append(int(transfer_id))
	for transfer_id in expired:
		var transfer: Dictionary = network_payload_receivers[transfer_id]
		network_payload_receive_bytes -= int(transfer.received_bytes)
		network_payload_receivers.erase(transfer_id)
	if not expired.is_empty():
		_abort_eos_payload("EOS FLIGHT DATA TRANSFER TIMED OUT.")

func _abort_eos_payload(message: String) -> void:
	_set_network_status(message)
	_leave_network_session()

@rpc("authority", "call_remote", "reliable")
func _receive_network_snapshot(snapshot: Dictionary) -> void:
	if network_role != "joining" and network_role != "client":
		return
	var vehicles: Variant = snapshot.get("vehicles", null)
	var snapshot_json := JSON.stringify(snapshot)
	if snapshot.is_empty() or not vehicles is Array or vehicles.is_empty() or vehicles.size() > NETWORK_MAX_VEHICLES or snapshot_json.to_utf8_buffer().size() > NETWORK_MAX_SNAPSHOT_BYTES:
		_set_network_status("HOST SENT AN INVALID FLIGHT STATE")
		_leave_network_session()
		return
	var snapshot_path := "user://network_session_snapshot.json"
	var snapshot_file := FileAccess.open(snapshot_path, FileAccess.WRITE)
	if snapshot_file == null:
		_set_network_status("COULD NOT RECEIVE HOST FLIGHT STATE")
		return
	snapshot_file.store_string(JSON.stringify(snapshot))
	snapshot_file.flush()
	var write_error := snapshot_file.get_error()
	snapshot_file.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(snapshot_path))
		_set_network_status("COULD NOT WRITE HOST FLIGHT STATE")
		return
	if mode != "flight":
		_start_flight(false)
	_load_game_from_path(snapshot_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(snapshot_path))
	if mode != "flight" or fleet_sims.is_empty() or not is_instance_valid(sim):
		_set_network_status("HOST FLIGHT STATE COULD NOT BE LOADED")
		return
	network_role = "client"
	for vehicle in fleet_sims:
		vehicle.input_enabled = false
		vehicle.set_process(false)
		vehicle.set_physics_process(false)
	_set_network_status("JOINED HOST FLIGHT  •  W/S, A/D, SPACE, X, H")
	if is_instance_valid(status_label):
		status_label.text = "CONNECTED AS GUEST  •  HOST CONTROLS THE CAMPAIGN"

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _receive_network_state(states: Array, host_active_vehicle: String, sequence: int) -> void:
	if network_role != "client" or states.is_empty() or states.size() > NETWORK_MAX_VEHICLES or sequence < 0:
		return
	var seen_names: Dictionary = {}
	if states.size() != fleet_sims.size():
		return
	for state_variant in states:
		if not state_variant is Dictionary:
			return
		var state: Dictionary = state_variant
		var vehicle_name := str(state.get("name", ""))
		var vehicle := _find_vehicle_by_name(vehicle_name)
		var position: Variant = state.get("position", null)
		var velocity: Variant = state.get("velocity", null)
		if vehicle == null or seen_names.has(vehicle_name) or not position is Array or position.size() != 2 or not velocity is Array or velocity.size() != 2:
			return
		seen_names[vehicle_name] = true
		for component in position + velocity:
			if not (component is float or component is int) or not is_finite(float(component)):
				return
		if absf(float(position[0])) > 1.0e16 or absf(float(position[1])) > 1.0e16 or absf(float(velocity[0])) > 1.0e9 or absf(float(velocity[1])) > 1.0e9:
			return
		var max_stage_index := maxi(0, vehicle.rocket_stages.size() - 1)
		if not _network_number_in_range(state, "rotation_angle", -1000000.0, 1000000.0):
			return
		if not _network_number_in_range(state, "angular_velocity", -10000.0, 10000.0):
			return
		if not _network_number_in_range(state, "sim_time", -1.0e15, 1.0e15):
			return
		if not _network_number_in_range(state, "time_warp", 0.25, 1000000.0):
			return
		if not _network_number_in_range(state, "fuel", 0.0, 1.0e13):
			return
		if not _network_number_in_range(state, "stage_index", 0.0, float(max_stage_index)):
			return
		if not _network_number_in_range(state, "throttle", 0.0, 2.0):
			return
		if not state.get("thrust_key_down", null) is bool or not state.get("landed", null) is bool or not state.get("crashed", null) is bool or not state.get("paused", null) is bool:
			return
		if not state.get("status_message", null) is String or str(state.status_message).length() > 256:
			return
	if sequence >= 0:
		if sequence <= network_last_state_sequence:
			return
		network_last_state_sequence = sequence
	for state_variant in states:
		var state: Dictionary = state_variant
		var vehicle_name := str(state.get("name", ""))
		var vehicle := _find_vehicle_by_name(vehicle_name)
		network_interpolation.push_state(vehicle_name, state, Time.get_ticks_msec())
		vehicle.sim_time = float(state.get("sim_time", vehicle.sim_time))
		vehicle.time_warp = float(state.get("time_warp", vehicle.time_warp))
		vehicle.fuel = float(state.get("fuel", vehicle.fuel))
		vehicle.stage_index = clampi(int(state.get("stage_index", vehicle.stage_index)), 0, maxi(0, vehicle.rocket_stages.size() - 1))
		vehicle.thrust_key_down = bool(state.get("thrust_key_down", vehicle.thrust_key_down))
		vehicle.throttle = float(state.get("throttle", vehicle.throttle))
		vehicle.landed = bool(state.get("landed", vehicle.landed))
		vehicle.crashed = bool(state.get("crashed", vehicle.crashed))
		vehicle.paused = bool(state.get("paused", vehicle.paused))
		vehicle.status_message = str(state.get("status_message", vehicle.status_message))
		vehicle.queue_redraw()
	var active_index := -1
	var preferred_vehicle_name := network_local_vehicle_name if not network_local_vehicle_name.is_empty() else (network_spectator_vehicle_name if not network_spectator_vehicle_name.is_empty() else host_active_vehicle)
	for index in range(fleet_sims.size()):
		if str(fleet_sims[index].vehicle_name) == preferred_vehicle_name:
			active_index = index
			break
	if active_index >= 0 and active_index != active_vehicle_index:
		_switch_vehicle(active_index)
		for vehicle in fleet_sims:
			vehicle.input_enabled = false
			vehicle.set_process(false)
			vehicle.set_physics_process(false)
	_refresh_network_fleet_visuals()
	if is_instance_valid(status_label):
		status_label.text = "CONNECTED AS GUEST  •  HOST %s" % sim.status_message

func _update_network_interpolation() -> void:
	if network_role != "client" or not is_instance_valid(sim):
		return
	var now_msec := Time.get_ticks_msec()
	for vehicle in fleet_sims:
		var sample: Dictionary = network_interpolation.sample_at(str(vehicle.vehicle_name), now_msec)
		if sample.is_empty():
			continue
		var position: Vector2 = sample.get("position", vehicle.rocket_position)
		vehicle._set_rocket_position_components(position.x, position.y)
		vehicle.velocity = sample.get("velocity", vehicle.velocity)
		vehicle.rotation_angle = float(sample.get("rotation_angle", vehicle.rotation_angle))
		vehicle.angular_velocity = float(sample.get("angular_velocity", vehicle.angular_velocity))
		vehicle.queue_redraw()
	_refresh_network_fleet_visuals()

func _refresh_network_fleet_visuals() -> void:
	if not is_instance_valid(sim):
		return
	var remote_count := maxi(0, fleet_sims.size() - 1)
	var rebuild: bool = sim.fleet_visuals.size() != remote_count
	if not rebuild:
		var visual_index := 0
		for vehicle in fleet_sims:
			if vehicle == sim:
				continue
			if str(sim.fleet_visuals[visual_index].get("name", "")) != str(vehicle.vehicle_name):
				rebuild = true
				break
			visual_index += 1
	if rebuild:
		sim.fleet_visuals.clear()
		for vehicle in fleet_sims:
			if vehicle == sim:
				continue
			sim.fleet_visuals.append({
				"name": vehicle.vehicle_name,
				"position": vehicle.rocket_position,
				"rotation": vehicle.rotation_angle,
				"stage_index": vehicle.stage_index,
				"design": {
					"payload_mass": vehicle.payload_mass,
					"payload_type": vehicle.payload_type,
					"payload_visual": vehicle.payload_visual.duplicate(true),
					"stages": vehicle.rocket_stages
				},
				"crashed": vehicle.crashed
			})
	else:
		var visual_index := 0
		for vehicle in fleet_sims:
			if vehicle == sim:
				continue
			var visual: Dictionary = sim.fleet_visuals[visual_index]
			visual["position"] = vehicle.rocket_position
			visual["rotation"] = vehicle.rotation_angle
			visual["stage_index"] = vehicle.stage_index
			visual["crashed"] = vehicle.crashed
			sim.fleet_visuals[visual_index] = visual
			visual_index += 1
	sim.queue_redraw()

func _network_number_in_range(state: Dictionary, key: String, minimum: float, maximum: float) -> bool:
	var value: Variant = state.get(key, null)
	return (value is float or value is int) and is_finite(float(value)) and float(value) >= minimum and float(value) <= maximum

@rpc("any_peer", "call_remote", "reliable")
func _network_request_control(action: String, pressed: bool) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if network_role != "host" or sender_id == 0 or not network_authorized_peer_ids.has(sender_id):
		return
	if not multiplayer.get_peers().has(sender_id):
		return
	if _network_requires_player_vehicles() and not network_peer_vehicle_names.has(sender_id):
		return
	var now_msec := Time.get_ticks_msec()
	var window_start := int(network_control_windows.get(sender_id, 0))
	var request_count := int(network_control_counts.get(sender_id, 0))
	if now_msec - window_start >= 1000:
		window_start = now_msec
		request_count = 0
	if request_count >= NETWORK_MAX_CONTROL_REQUESTS_PER_SECOND:
		return
	network_control_windows[sender_id] = window_start
	network_control_counts[sender_id] = request_count + 1
	if not ["engine_toggle", "engine_cutoff", "stage_next", "stage_separation", "guidance_toggle", "rotate_left", "rotate_right", "fire_laser", "fire_gun", "fire_missile"].has(action):
		return
	match network_guest_role:
		"pilot":
			if action not in ["engine_toggle", "engine_cutoff", "stage_next", "stage_separation", "rotate_left", "rotate_right", "fire_laser", "fire_gun", "fire_missile"]:
				return
		"navigator":
			if action not in ["guidance_toggle", "rotate_left", "rotate_right"]:
				return
		"engineer":
			if action not in ["stage_next", "stage_separation", "engine_cutoff"]:
				return
		"mission_control":
			if action not in ["guidance_toggle", "stage_next", "engine_cutoff"]:
				return
	var controlled_vehicle := _network_vehicle_for_peer(sender_id)
	if controlled_vehicle == null or not is_instance_valid(controlled_vehicle):
		return
	if action in ["rotate_left", "rotate_right"]:
		var peer_controls: Dictionary = network_peer_rotation_controls.get(sender_id, {"rotate_left": false, "rotate_right": false})
		peer_controls[action] = pressed
		network_peer_rotation_controls[sender_id] = peer_controls
		_update_network_rotation_inputs()
		return
	if not pressed:
		return
	match action:
		"fire_laser":
			_fire_network_weapon(sender_id, CombatSystem.LASER)
		"fire_gun":
			_fire_network_weapon(sender_id, CombatSystem.GUN)
		"fire_missile":
			_fire_network_weapon(sender_id, CombatSystem.MISSILE)
		"engine_toggle":
			if controlled_vehicle.autopilot_enabled:
				controlled_vehicle.autopilot_enabled = false
				controlled_vehicle.guidance_enabled = false
			controlled_vehicle.thrust_key_down = true if controlled_vehicle.landed else not controlled_vehicle.thrust_key_down
		"engine_cutoff":
			controlled_vehicle.autopilot_enabled = false
			controlled_vehicle.guidance_enabled = false
			controlled_vehicle.thrust_key_down = false
		"stage_next":
			if _network_requires_player_vehicles():
				_execute_network_vehicle_staging_stage(controlled_vehicle)
			else:
				_execute_fleet_staging_stage()
		"stage_separation":
			controlled_vehicle._separate_stage()
		"guidance_toggle":
			controlled_vehicle.guidance_enabled = not controlled_vehicle.guidance_enabled
			if not controlled_vehicle.guidance_enabled:
				controlled_vehicle.autopilot_enabled = false
				controlled_vehicle.thrust_key_down = false

@rpc("any_peer", "call_remote", "reliable")
func _network_submit_vehicle_design(design: Dictionary) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if network_role != "host" or sender_id == 0 or not network_authorized_peer_ids.has(sender_id):
		return
	if not _network_requires_player_vehicles() or not network_peer_vehicle_names.has(sender_id):
		return
	if str(network_match.get("phase", "")) != "preparing":
		rpc_id(sender_id, "_receive_network_design_result", false, "The preparation period has ended.")
		return
	if design.size() > 32 or not design.get("stages", null) is Array:
		rpc_id(sender_id, "_receive_network_design_result", false, "Invalid spacecraft design data.")
		return
	var incoming_stages: Array = design.get("stages", [])
	if incoming_stages.size() > network_max_stages:
		rpc_id(sender_id, "_receive_network_design_result", false, "The host stage limit was exceeded.")
		return
	for incoming_stage in incoming_stages:
		if not incoming_stage is Dictionary:
			rpc_id(sender_id, "_receive_network_design_result", false, "Invalid spacecraft component layout.")
			return
		var incoming_components: Variant = incoming_stage.get("components", [])
		if not incoming_components is Array or incoming_components.size() > 64:
			rpc_id(sender_id, "_receive_network_design_result", false, "Invalid spacecraft component layout.")
			return
		for incoming_component in incoming_components:
			if not incoming_component is Dictionary:
				rpc_id(sender_id, "_receive_network_design_result", false, "Invalid spacecraft component data.")
				return
	var errors := RocketDesign.multiplayer_validation_errors(design, network_build_budget, network_max_stages, network_max_mass_kg, network_max_weapons)
	if not errors.is_empty():
		rpc_id(sender_id, "_receive_network_design_result", false, str(errors[0]))
		return
	var old_vehicle := _network_vehicle_for_peer(sender_id)
	if old_vehicle == null:
		rpc_id(sender_id, "_receive_network_design_result", false, "Your spacecraft is no longer available.")
		return
	var vehicle_name := str(old_vehicle.vehicle_name)
	var replacement_design := design.duplicate(true)
	replacement_design["name"] = vehicle_name
	var replacement := _create_vehicle(replacement_design, vehicle_name)
	if replacement == null:
		rpc_id(sender_id, "_receive_network_design_result", false, "The host could not construct that spacecraft.")
		return
	var position_components: PackedFloat64Array = old_vehicle.rocket_position_precise.duplicate()
	replacement._set_rocket_position_components(float(position_components[0]), float(position_components[1]))
	replacement.velocity = old_vehicle.velocity
	replacement.rotation_angle = old_vehicle.rotation_angle
	replacement.angular_velocity = 0.0
	replacement.sim_time = old_vehicle.sim_time
	replacement.launch_time = old_vehicle.launch_time
	replacement.time_warp = old_vehicle.time_warp
	var old_index := fleet_sims.find(old_vehicle)
	if old_index >= 0:
		fleet_sims[old_index] = replacement
	old_vehicle.queue_free()
	network_combat_states[str(sender_id)] = CombatSystem.new_match_state()
	_refresh_vehicle_selector()
	_refresh_network_fleet_visuals()
	_broadcast_network_snapshot()
	rpc_id(sender_id, "_receive_network_design_result", true, "Design accepted. Your spacecraft is ready.")

@rpc("authority", "call_remote", "reliable")
func _receive_network_design_result(accepted: bool, message: String) -> void:
	if network_role != "client":
		return
	if is_instance_valid(status_label):
		status_label.text = message
	if accepted and is_instance_valid(network_vehicle_builder_window):
		network_vehicle_builder_window.queue_free()
		network_vehicle_builder_window = null
		network_vehicle_builder = null

func _network_build_constraints() -> Dictionary:
	return {"budget": network_build_budget, "max_stages": network_max_stages, "max_mass_kg": network_max_mass_kg, "max_weapons": network_max_weapons}

func _show_network_vehicle_builder() -> void:
	if network_role != "client" or network_game_mode != MultiplayerGameModes.PHYSICS_VERSUS or is_instance_valid(network_vehicle_builder_window):
		return
	var window := Window.new()
	window.title = "DESIGN YOUR VERSUS SPACECRAFT"
	window.size = Vector2i(1440, 900)
	window.min_size = Vector2i(900, 620)
	window.transient = true
	window.exclusive = true
	window.close_requested.connect(func():
		if is_instance_valid(status_label):
			status_label.text = "SPACECRAFT DESIGN CLOSED"
		if is_instance_valid(network_vehicle_builder):
			network_vehicle_builder = null
		window.queue_free()
	)
	add_child(window)
	var builder := RocketBuilder.new()
	builder.configure(RocketDesign.create_blank(), 0, _network_build_constraints())
	network_vehicle_builder = builder
	network_vehicle_builder_window = window
	builder.design_changed.connect(func(updated_design: Dictionary): rocket_design = updated_design.duplicate(true))
	builder.launch_requested.connect(func():
		var errors := RocketDesign.multiplayer_validation_errors(rocket_design, network_build_budget, network_max_stages, network_max_mass_kg, network_max_weapons)
		if errors.is_empty():
			rpc_id(1, "_network_submit_vehicle_design", rocket_design.duplicate(true))
		elif is_instance_valid(status_label):
			status_label.text = str(errors[0])
	)
	builder.back_requested.connect(func():
		if is_instance_valid(status_label):
			status_label.text = "A spacecraft design is required to enter Versus."
	)
	builder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(builder)
	window.popup_centered()

func _update_network_rotation_inputs() -> void:
	var shared_rotation := 0.0
	for peer_id in network_peer_rotation_controls:
		var controls: Dictionary = network_peer_rotation_controls[peer_id]
		var rotation_input := float(bool(controls.get("rotate_right", false))) - float(bool(controls.get("rotate_left", false)))
		var vehicle := _network_vehicle_for_peer(int(peer_id))
		if vehicle == null:
			continue
		if vehicle == sim:
			shared_rotation += rotation_input
		else:
			vehicle.remote_rotation_input = rotation_input
	if is_instance_valid(sim):
		sim.remote_rotation_input = clampf(shared_rotation, -1.0, 1.0)

func _broadcast_network_state() -> void:
	if network_role != "host" or network_authorized_peer_ids.is_empty() or fleet_sims.is_empty():
		return
	var states: Array[Dictionary] = []
	for vehicle in fleet_sims:
		states.append({
			"name": vehicle.vehicle_name,
			"position": [vehicle.rocket_position_precise[0], vehicle.rocket_position_precise[1]],
			"velocity": [vehicle.velocity.x, vehicle.velocity.y],
			"rotation_angle": vehicle.rotation_angle,
			"angular_velocity": vehicle.angular_velocity,
			"sim_time": vehicle.sim_time,
			"time_warp": vehicle.time_warp,
			"fuel": vehicle.fuel,
			"stage_index": vehicle.stage_index,
			"thrust_key_down": vehicle.thrust_key_down,
			"throttle": vehicle.throttle,
			"landed": vehicle.landed,
			"crashed": vehicle.crashed,
			"paused": vehicle.paused,
			"status_message": vehicle.status_message
		})
	network_state_sequence += 1
	if network_transport == "eos":
		for peer_id in network_authorized_peer_ids:
			_send_eos_payload(peer_id, NETWORK_PAYLOAD_STATE, {
				"states": states,
				"active_vehicle": sim.vehicle_name,
				"sequence": network_state_sequence
			})
	else:
		for peer_id in network_authorized_peer_ids:
			rpc_id(peer_id, "_receive_network_state", states, sim.vehicle_name, network_state_sequence)

func _show_multiplayer_dialog_window(selected_mode: String = "") -> void:
	var viewport_size := get_viewport_rect().size
	var window := Control.new()
	window.name = "MultiplayerSetupScreen"
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(window)
	var surface := PanelContainer.new()
	surface.theme = theme
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(surface)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	surface.add_child(margin)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)
	var heading := Label.new()
	heading.text = "Play together"
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
	layout.add_child(heading)
	var description := Label.new()
	description.text = "Choose a mode and host rules. In Physics Versus, every player builds and controls an independent spacecraft."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color", Color(0.62, 0.74, 0.86))
	layout.add_child(description)

	var stacked_pages := viewport_size.x < 920.0
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.add_theme_constant_override("separation", 14)
	layout.add_child(pages)
	var host_scroll := ScrollContainer.new()
	host_scroll.custom_minimum_size = Vector2(0, 0)
	host_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pages.add_child(host_scroll)
	var host_page := VBoxContainer.new()
	host_page.name = "Host settings"
	host_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_page.add_theme_constant_override("separation", 10)
	host_scroll.add_child(host_page)
	var host_heading := Label.new()
	host_heading.text = "HOST GAME"
	host_page.add_child(host_heading)
	var join_scroll := ScrollContainer.new()
	join_scroll.custom_minimum_size = Vector2(0, 280) if stacked_pages else Vector2(360, 0)
	join_scroll.visible = false
	join_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	join_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pages.add_child(join_scroll)
	var join_page := VBoxContainer.new()
	join_page.name = "Join game"
	join_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_page.add_theme_constant_override("separation", 10)
	join_scroll.add_child(join_page)
	var join_heading := Label.new()
	join_heading.text = "JOIN GAME"
	join_page.add_child(join_heading)

	var host_transport := OptionButton.new()
	host_transport.add_item("EOS Internet")
	host_transport.set_item_metadata(0, "eos")
	host_transport.add_item("LAN / private VPN")
	host_transport.set_item_metadata(1, "lan")
	host_transport.select(0)
	host_page.add_child(host_transport)
	_add_option_cards(host_transport, host_page)

	network_eos_account_button = Button.new()
	network_eos_account_button.text = "Set local username"
	network_eos_account_button.pressed.connect(func(): _show_local_player_dialog())
	host_page.add_child(network_eos_account_button)


	var bind_row := VBoxContainer.new()
	bind_row.add_theme_constant_override("separation", 4)
	host_page.add_child(bind_row)
	var bind_label := Label.new()
	bind_label.text = "Private network interface"
	bind_row.add_child(bind_label)
	var bind_selector := OptionButton.new()
	bind_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for bind_address in _private_ipv4_addresses():
		bind_selector.add_item(bind_address)
		bind_selector.set_item_metadata(bind_selector.item_count - 1, bind_address)
	if bind_selector.item_count > 0:
		bind_selector.select(0)
	bind_row.add_child(bind_selector)
	var port_row := HBoxContainer.new()
	host_page.add_child(port_row)
	var port_label := Label.new()
	port_label.text = "Port"
	port_label.custom_minimum_size.x = 80
	port_row.add_child(port_label)
	var port := SpinBox.new()
	port.min_value = 1024
	port.max_value = 65535
	port.value = 24565
	port.step = 1
	port.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	port_row.add_child(port)
	_attach_numeric_slider(port)

	var host_code_row := VBoxContainer.new()
	host_code_row.add_theme_constant_override("separation", 4)
	host_code_row.visible = false
	host_page.add_child(host_code_row)
	var host_code_label := Label.new()
	host_code_label.text = "Lobby code"
	host_code_row.add_child(host_code_label)
	var host_code_controls := HBoxContainer.new()
	host_code_row.add_child(host_code_controls)
	var host_code_field := LineEdit.new()
	host_code_field.editable = false
	host_code_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_code_controls.add_child(host_code_field)
	network_host_code_field = host_code_field
	var host_copy_button := Button.new()
	host_copy_button.text = "Copy"
	host_copy_button.pressed.connect(func():
		if not host_code_field.text.is_empty():
			DisplayServer.clipboard_set(host_code_field.text)
			_set_network_status("Lobby code copied.")
	)
	host_code_controls.add_child(host_copy_button)
	network_host_privacy = OptionButton.new()
	network_host_privacy.add_item("Private lobby")
	network_host_privacy.set_item_metadata(0, false)
	network_host_privacy.add_item("Public lobby")
	network_host_privacy.set_item_metadata(1, true)
	network_host_privacy.select(0)
	host_page.add_child(network_host_privacy)
	_add_option_cards(network_host_privacy, host_page)

	var requested_mode := selected_mode if not selected_mode.is_empty() else network_game_mode
	if requested_mode.is_empty():
		requested_mode = MultiplayerGameModes.PHYSICS_VERSUS
	network_game_mode = requested_mode

	var challenge_selector := OptionButton.new()
	for challenge_option in MultiplayerGameModes.challenge_options():
		challenge_selector.add_item(str(challenge_option.label))
		challenge_selector.set_item_metadata(challenge_selector.item_count - 1, str(challenge_option.id))
	challenge_selector.select(0)
	challenge_selector.visible = requested_mode in [MultiplayerGameModes.CHALLENGE_COOP, MultiplayerGameModes.COOP_CAMPAIGN]
	host_page.add_child(challenge_selector)
	_add_option_cards(challenge_selector, host_page)
	var versus_settings := VBoxContainer.new()
	versus_settings.add_theme_constant_override("separation", 5)
	versus_settings.visible = requested_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING]
	host_page.add_child(versus_settings)
	var versus_heading := Label.new()
	versus_heading.text = "VERSUS MATCH SETTINGS"
	versus_settings.add_child(versus_heading)
	network_host_scale_selector = OptionButton.new()
	network_host_scale_selector.add_item("Compact system  •  0.01×")
	network_host_scale_selector.set_item_metadata(0, "Multiplayer 0.01x")
	network_host_scale_selector.add_item("Wider system  •  0.05×")
	network_host_scale_selector.set_item_metadata(1, "Multiplayer 0.05x")
	network_host_scale_selector.select(0)
	versus_settings.add_child(network_host_scale_selector)
	_add_option_cards(network_host_scale_selector, versus_settings)
	var budget_row := HBoxContainer.new()
	versus_settings.add_child(budget_row)
	var budget_label := Label.new()
	budget_label.text = "Build budget"
	budget_label.custom_minimum_size.x = 120
	budget_row.add_child(budget_label)
	network_host_budget_input = SpinBox.new()
	network_host_budget_input.min_value = 1000000
	network_host_budget_input.max_value = 2000000000
	network_host_budget_input.step = 1000000
	network_host_budget_input.value = network_build_budget
	network_host_budget_input.suffix = " credits"
	network_host_budget_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	budget_row.add_child(network_host_budget_input)
	_attach_numeric_slider(network_host_budget_input)
	var restriction_row := HBoxContainer.new()
	versus_settings.add_child(restriction_row)
	var stages_label := Label.new()
	stages_label.text = "Max stages"
	stages_label.custom_minimum_size.x = 120
	restriction_row.add_child(stages_label)
	network_host_stages_input = SpinBox.new()
	network_host_stages_input.min_value = 1
	network_host_stages_input.max_value = 12
	network_host_stages_input.value = network_max_stages
	network_host_stages_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restriction_row.add_child(network_host_stages_input)
	_attach_numeric_slider(network_host_stages_input)
	var mass_row := HBoxContainer.new()
	versus_settings.add_child(mass_row)
	var mass_label := Label.new()
	mass_label.text = "Max mass"
	mass_label.custom_minimum_size.x = 120
	mass_row.add_child(mass_label)
	network_host_mass_input = SpinBox.new()
	network_host_mass_input.min_value = 1000
	network_host_mass_input.max_value = 10000000
	network_host_mass_input.step = 1000
	network_host_mass_input.value = network_max_mass_kg
	network_host_mass_input.suffix = " kg"
	network_host_mass_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mass_row.add_child(network_host_mass_input)
	_attach_numeric_slider(network_host_mass_input)
	var weapons_row := HBoxContainer.new()
	versus_settings.add_child(weapons_row)
	var weapons_label := Label.new()
	weapons_label.text = "Max weapons"
	weapons_label.custom_minimum_size.x = 120
	weapons_row.add_child(weapons_label)
	network_host_weapons_input = SpinBox.new()
	network_host_weapons_input.min_value = 0
	network_host_weapons_input.max_value = 16
	network_host_weapons_input.value = network_max_weapons
	network_host_weapons_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapons_row.add_child(network_host_weapons_input)
	_attach_numeric_slider(network_host_weapons_input)

	var preparation_row := HBoxContainer.new()
	versus_settings.add_child(preparation_row)
	var preparation_label := Label.new()
	preparation_label.text = "Preparation time"
	preparation_label.custom_minimum_size.x = 120
	preparation_row.add_child(preparation_label)
	var preparation_input := SpinBox.new()
	preparation_input.min_value = 0
	preparation_input.max_value = 900
	preparation_input.step = 15
	preparation_input.value = network_preparation_seconds
	preparation_input.suffix = " seconds"
	preparation_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preparation_row.add_child(preparation_input)
	_attach_numeric_slider(preparation_input)

	var join_transport := OptionButton.new()
	join_transport.add_item("EOS Internet")
	join_transport.set_item_metadata(0, "eos")
	join_transport.add_item("LAN / private VPN")
	join_transport.set_item_metadata(1, "lan")
	join_transport.select(0)
	join_page.add_child(join_transport)
	_add_option_cards(join_transport, join_page)
	var join_name_button := Button.new()
	join_name_button.text = "Set local username"
	join_name_button.pressed.connect(func(): _show_local_player_dialog())
	join_page.add_child(join_name_button)
	network_join_account_button = join_name_button
	_refresh_eos_account_button()
	var address := LineEdit.new()
	address.placeholder_text = "6-character lobby code"
	address.max_length = 6
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address.text_changed.connect(func(text: String):
		var upper_text := _normalize_eos_lobby_code(text)
		if text != upper_text:
			address.text = upper_text
			address.caret_column = upper_text.length()
	)
	join_page.add_child(address)
	network_invite_code_field = address
	var join_port_row := HBoxContainer.new()
	join_page.add_child(join_port_row)
	var join_port_label := Label.new()
	join_port_label.text = "Port"
	join_port_label.custom_minimum_size.x = 80
	join_port_row.add_child(join_port_label)
	var join_port := SpinBox.new()
	join_port.min_value = 1024
	join_port.max_value = 65535
	join_port.value = 24565
	join_port.step = 1
	join_port.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_port_row.add_child(join_port)
	_attach_numeric_slider(join_port)

	network_join_lobby_mode = OptionButton.new()
	network_join_lobby_mode.add_item("Private lobby code")
	network_join_lobby_mode.set_item_metadata(0, "private")
	network_join_lobby_mode.add_item("Public lobby list")
	network_join_lobby_mode.set_item_metadata(1, "public")
	network_join_lobby_mode.select(0)
	join_page.add_child(network_join_lobby_mode)
	_add_option_cards(network_join_lobby_mode, join_page)
	network_public_lobby_row = VBoxContainer.new()
	network_public_lobby_row.visible = false
	join_page.add_child(network_public_lobby_row)
	network_public_lobby_selector = OptionButton.new()
	network_public_lobby_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	network_public_lobby_row.add_child(network_public_lobby_selector)
	var refresh_public_button := Button.new()
	refresh_public_button.text = "Refresh public lobbies"
	network_public_lobby_row.add_child(refresh_public_button)
	var host_update_fields := func(selected: int) -> void:
		var eos_selected := str(host_transport.get_item_metadata(selected)) == "eos"
		network_eos_account_button.visible = eos_selected
		_refresh_eos_account_button()
		bind_row.visible = not eos_selected
		port_row.visible = not eos_selected
	host_transport.item_selected.connect(host_update_fields)
	host_update_fields.call(host_transport.selected)

	var join_update_fields := func(selected: int) -> void:
		var eos_selected := str(join_transport.get_item_metadata(selected)) == "eos"
		join_name_button.visible = eos_selected
		address.placeholder_text = "6-character lobby code" if eos_selected else "Host private IPv4 address"
		join_port_row.visible = not eos_selected
	join_transport.item_selected.connect(join_update_fields)
	join_update_fields.call(join_transport.selected)
	_refresh_eos_account_button()

	network_dialog_status = Label.new()
	network_dialog_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	network_dialog_status.text = "EOS Internet is recommended."
	layout.add_child(network_dialog_status)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	layout.add_child(actions)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(window.queue_free)
	actions.add_child(close_button)
	network_leave_button = Button.new()
	network_leave_button.text = "LEAVE SESSION"
	network_leave_button.visible = not network_role.is_empty()
	network_leave_button.pressed.connect(func():
		_leave_network_session()
		_set_network_status("LEFT MULTIPLAYER SESSION.")
	)
	actions.add_child(network_leave_button)
	var join_button := Button.new()
	join_button.text = "Join"
	join_button.visible = false
	join_button.pressed.connect(func():
		if str(join_transport.get_item_metadata(join_transport.selected)) == "eos":
			_join_eos_session(address.text)
		else:
			_join_lan_session(address.text, int(join_port.value))
	)
	actions.add_child(join_button)
	var host_button := Button.new()
	host_button.text = "HOST GAME"
	host_button.disabled = false
	host_button.pressed.connect(func():
		network_host_is_public = bool(network_host_privacy.get_item_metadata(network_host_privacy.selected))
		network_challenge = str(challenge_selector.get_item_metadata(challenge_selector.selected))
		network_preparation_seconds = clampf(float(preparation_input.value), 0.0, 900.0)
		if network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING]:
			network_world_scale = str(network_host_scale_selector.get_item_metadata(network_host_scale_selector.selected))
			network_build_budget = network_host_budget_input.value
			network_max_stages = int(network_host_stages_input.value)
			network_max_mass_kg = network_host_mass_input.value
			network_max_weapons = int(network_host_weapons_input.value)
		if str(host_transport.get_item_metadata(host_transport.selected)) == "eos":
			_host_eos_session()
		else:
			var bind_address := str(bind_selector.get_item_metadata(bind_selector.selected))
			if _start_lan_host(int(port.value), bind_address):
				window.queue_free()
	)
	actions.add_child(host_button)
	var refresh_availability := func() -> void:
		var eos_host := str(host_transport.get_item_metadata(host_transport.selected)) == "eos"
		var eos_join := str(join_transport.get_item_metadata(join_transport.selected)) == "eos"
		host_button.disabled = (
			not network_role.is_empty()
			or (eos_host and _eos_multiplayer_service() == null)
			or (not eos_host and bind_selector.item_count == 0)
		)
		join_button.disabled = (
			not network_role.is_empty()
			or (eos_join and _eos_multiplayer_service() == null)
		)
	host_transport.item_selected.connect(func(_index: int): refresh_availability.call())
	join_transport.item_selected.connect(func(_index: int): refresh_availability.call())
	refresh_availability.call()
	if network_role == "host" and network_transport == "eos":
		var eos_multiplayer := _eos_multiplayer_service()
		var lobby: Variant = eos_multiplayer.get("lobby") if eos_multiplayer != null else null
		if lobby is Object and is_instance_valid(lobby):
			address.text = str(lobby.get("lobby_id"))
			address.select_all()
			_set_network_status("EOS LOBBY CODE. SHARE IT ONLY WITH YOUR FRIEND.")

func _show_multiplayer_dialog() -> void:
	_show_multiplayer_mode_menu()
func _private_ipv4_addresses() -> Array[String]:
	var addresses: Array[String] = []
	for address in IP.get_local_addresses():
		var candidate := str(address)
		if candidate != "127.0.0.1" and _is_private_multiplayer_address(candidate) and not addresses.has(candidate):
			addresses.append(candidate)
	return addresses

func _fit_windows_to_screen() -> void:
	var screen_size := get_viewport_rect().size
	var available := Vector2i(maxi(320, screen_size.x - 32), maxi(240, screen_size.y - 64))
	for child in get_tree().root.find_children("*", "Window", true, false):
		if not child is Window:
			continue
		var window := child as Window
		if child is PopupMenu or child is Popup:
			continue
		window.min_size = Vector2i(mini(window.min_size.x, available.x), mini(window.min_size.y, available.y))
		var target_size := Vector2i(mini(window.size.x, available.x), mini(window.size.y, available.y))
		if target_size != window.size:
			window.size = target_size
		if child is ConfirmationDialog or child is AcceptDialog:
			window.borderless = true
			window.unresizable = true
			window.transient = true
			window.exclusive = true
			var dialog_position := Vector2i(
				maxi(0, (screen_size.x - window.size.x) / 2),
				maxi(0, (screen_size.y - window.size.y) / 2)
			)
			if dialog_position != window.position:
				window.position = dialog_position
			continue
		var target_position: Vector2i
		if mode != "flight":
			window.borderless = true
			window.unresizable = true
			window.transient = true
			window.exclusive = true
			target_position = Vector2i(
				maxi(0, (screen_size.x - window.size.x) / 2),
				maxi(0, (screen_size.y - window.size.y) / 2)
			)
		else:
			window.borderless = false
			window.unresizable = false
			target_position = Vector2i(
				clampi(window.position.x, 0, maxi(0, screen_size.x - window.size.x)),
				clampi(window.position.y, 0, maxi(0, screen_size.y - window.size.y))
			)
		if target_position != window.position:
			window.position = target_position

func _advance_fleet(delta: float) -> void:
	if fleet_sims.is_empty() or not is_instance_valid(sim):
		return
	_update_passive_orbit_states()
	for vehicle in fleet_sims:
		vehicle.time_warp = sim.time_warp
		vehicle.paused = sim.paused
		if vehicle == sim and vehicle.show_predicted_trajectory:
			vehicle.prediction_timer += delta
			if vehicle.prediction_timer >= 0.35:
				vehicle.prediction_timer = 0.0
				vehicle._calculate_predicted_trajectory()
		vehicle.trail_timer += delta
		if vehicle.trail_timer >= 0.12:
			vehicle.trail_timer = 0.0
			vehicle.trail.append(vehicle.rocket_position)
			if vehicle.trail.size() > 450:
				vehicle.trail.pop_front()
	if not sim.paused:
		var requested_simulation_time := maxf(0.0, sim.time_warp * maxf(0.0, delta))
		var remaining_simulation_time := requested_simulation_time
		var processed_simulation_time := 0.0
		var iterations := 0
		var physics_budget_start_usec: int = Time.get_ticks_usec()
		_update_docked_masses()
		while remaining_simulation_time > 0.000001 and iterations < SimulationView.MAX_PHYSICS_STEPS_PER_FRAME and Time.get_ticks_usec() - physics_budget_start_usec < SimulationView.MAX_PHYSICS_BUDGET_USEC:
			var step_delta := remaining_simulation_time
			for vehicle in fleet_sims:
				if not _is_docked_child(vehicle.vehicle_name) and not vehicle.passive_orbit_active:
					step_delta = minf(step_delta, vehicle._adaptive_step_size())
				if vehicle.telescope_active and not vehicle.landed and not vehicle.crashed:
					var telescope_body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
					if not telescope_body.is_empty():
						var telescope_relative_position: Vector2 = telescope_body.get("relative_position", Vector2.ZERO)
						var telescope_relative_velocity: Vector2 = vehicle.velocity - Vector2(telescope_body.get("velocity", Vector2.ZERO))
						var telescope_orbit := FlightComputer.orbital_state(telescope_relative_position, telescope_relative_velocity, FlightComputer.G * float(telescope_body.get("mass", 0.0)))
						var telescope_period := float(telescope_orbit.get("period", INF))
						if bool(telescope_orbit.get("bound", false)) and telescope_period > 0.0 and is_finite(telescope_period):
							step_delta = minf(step_delta, telescope_period / 24.0)
			if step_delta <= 0.000001:
				break
			var positions_before: Dictionary = {}
			for vehicle in fleet_sims:
				positions_before[vehicle] = vehicle.rocket_position
			_apply_docking_assists(step_delta)
			for vehicle in fleet_sims:
				if not _is_docked_child(vehicle.vehicle_name) and not vehicle.passive_orbit_active:
					vehicle._physics_step(step_delta)
			for vehicle in fleet_sims:
				if vehicle.passive_orbit_active:
					_advance_passive_vehicle(vehicle, sim.sim_time)
			_resolve_spacecraft_collisions(positions_before)
			_sync_docked_vehicles()
			_update_rendezvous_launch_preparations()
			_scan_active_telescopes()
			remaining_simulation_time = maxf(0.0, remaining_simulation_time - step_delta)
			processed_simulation_time += step_delta
			iterations += 1
		fleet_time_backlog = 0.0
		var actual_warp: float = processed_simulation_time / delta if delta > 0.000001 else sim.time_warp
		for vehicle in fleet_sims:
			vehicle.actual_time_warp = actual_warp
	for vehicle in fleet_sims:
		vehicle._record_flight_sample()
	var separated_stages := pending_debris.duplicate(true)
	pending_debris.clear()
	for stage_data in separated_stages:
		_spawn_discarded_stage(stage_data)
	var removed_active_debris := false
	for index in range(fleet_sims.size() - 1, -1, -1):
		var vehicle: SimulationView = fleet_sims[index]
		if not vehicle.is_debris:
			continue
		var body := vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
		if body.is_empty() or float(body.get("distance", INF)) > float(body.get("radius", 0.0)) + 2.0:
			continue
		if vehicle == sim:
			removed_active_debris = true
		fleet_sims.remove_at(index)
		vehicle.queue_free()
	if removed_active_debris and not fleet_sims.is_empty():
		_switch_vehicle(0)
	elif removed_active_debris:
		sim = null
	_refresh_vehicle_selector()
	for vehicle in fleet_sims:
		vehicle.simulation_time_backlog = fleet_time_backlog
	if is_instance_valid(sim):
		sim.fleet_visuals.clear()
		for vehicle in fleet_sims:
			if vehicle == sim or _is_docked_child(vehicle.vehicle_name):
				continue
			var orbit_points := PackedVector2Array()
			if not vehicle.crashed and not vehicle.landed:
				var orbit_body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
				var orbit_relative_position: Vector2 = orbit_body.get("relative_position", Vector2.ZERO)
				var orbit_relative_velocity: Vector2 = vehicle.velocity - Vector2(orbit_body.get("velocity", Vector2.ZERO))
				var orbit_mu := FlightComputer.G * float(orbit_body.get("mass", 0.0))
				var orbit_state := FlightComputer.orbital_state(orbit_relative_position, orbit_relative_velocity, orbit_mu)
				if bool(orbit_state.get("bound", false)) and float(orbit_state.get("periapsis", 0.0)) > float(orbit_body.get("radius", 0.0)):
					var semi_major := -orbit_mu / (2.0 * (orbit_relative_velocity.length_squared() * 0.5 - orbit_mu / orbit_relative_position.length()))
					var eccentricity := float(orbit_state.get("eccentricity", 0.0))
					var angular_momentum := orbit_relative_position.cross(orbit_relative_velocity)
					var eccentricity_vector := Vector2(orbit_relative_velocity.y * angular_momentum, -orbit_relative_velocity.x * angular_momentum) / orbit_mu - orbit_relative_position.normalized()
					var direction := eccentricity_vector.angle() if eccentricity > 0.0001 else orbit_relative_position.angle()
					var host_position: Vector2 = vehicle.rocket_position - orbit_relative_position
					for point_index in range(97):
						var theta := TAU * float(point_index) / 96.0
						var orbit_radius := semi_major * (1.0 - eccentricity * eccentricity) / (1.0 + eccentricity * cos(theta))
						orbit_points.append(host_position + Vector2(cos(theta + direction), sin(theta + direction)) * orbit_radius)
			sim.fleet_visuals.append({
				"name": vehicle.vehicle_name,
				"position": vehicle.rocket_position,
				"rotation": vehicle.rotation_angle,
				"stage_index": vehicle.stage_index,
				"crashed": vehicle.crashed,
				"orbit_points": orbit_points,
				"design": {"name": vehicle.vehicle_name, "payload_mass": vehicle.payload_mass, "payload_type": vehicle.payload_type, "payload_visual": vehicle.payload_visual.duplicate(true), "stages": vehicle.rocket_stages.duplicate(true)}
			})
		_scan_active_telescopes()
		_update_discovery_state()
		_update_economy()
		_update_missions()
		sim.queue_redraw()

func _queue_fleet_simulation_time(delta: float) -> void:
	if not is_instance_valid(sim) or sim.paused:
		return
	var requested_delta := maxf(0.0, sim.time_warp * maxf(0.0, delta))
	var queued_time := fleet_time_backlog + requested_delta
	if not is_finite(queued_time):
		push_error("Fleet simulation time backlog exceeded the finite time range.")
		return
	fleet_time_backlog = queued_time

func _resolve_spacecraft_collisions(positions_before: Dictionary) -> void:
	for first_index in range(fleet_sims.size()):
		var first: SimulationView = fleet_sims[first_index]
		if first.landed or not positions_before.has(first):
			continue
		for second_index in range(first_index + 1, fleet_sims.size()):
			var second: SimulationView = fleet_sims[second_index]
			if second.landed or not positions_before.has(second) or (first.crashed and second.crashed):
				continue
			if _are_docked(first.vehicle_name, second.vehicle_name):
				continue
			if first.separation_grace_until > sim.sim_time and second.separation_parent_name == first.vehicle_name:
				continue
			if second.separation_grace_until > sim.sim_time and first.separation_parent_name == second.vehicle_name:
				continue
			var first_radius := RocketDesign.vehicle_collision_radius_m({"stages": first.rocket_stages}, first.stage_index)
			var second_radius := RocketDesign.vehicle_collision_radius_m({"stages": second.rocket_stages}, second.stage_index)
			var contact := SpaceObjectPhysics.swept_circle_contact(
				positions_before[first],
				first.rocket_position,
				first_radius,
				positions_before[second],
				second.rocket_position,
				second_radius
			)
			if contact.is_empty():
				continue
			var normal: Vector2 = contact.normal
			var midpoint: Vector2 = contact.impact_point
			var first_contact := midpoint + normal * first_radius
			var second_contact := midpoint - normal * second_radius
			first._set_rocket_position_components(first_contact.x, first_contact.y)
			second._set_rocket_position_components(second_contact.x, second_contact.y)
			first.crashed = true
			second.crashed = true
			first.input_enabled = false
			second.input_enabled = false
			first.passive_orbit_active = false
			second.passive_orbit_active = false
			first.passive_orbit_data.clear()
			second.passive_orbit_data.clear()
			if is_instance_valid(sim):
				var impact_speed := first.velocity.distance_to(second.velocity)
				sim.spawn_collision_effect(midpoint, clampf(impact_speed / 100.0, 0.7, 2.2))
			first.thrust_key_down = false
			second.thrust_key_down = false
			first.autopilot_enabled = false
			second.autopilot_enabled = false
			first.guidance_enabled = false
			second.guidance_enabled = false
			first.throttle = 0.0
			second.throttle = 0.0
			first.status_message = "COLLISION WITH %s" % second.vehicle_name.to_upper()
			second.status_message = "COLLISION WITH %s" % first.vehicle_name.to_upper()

func _docking_orbit_altitudes_compatible(first: SimulationView, second: SimulationView) -> bool:
	if first.landed or first.crashed or second.landed or second.crashed:
		return false
	var first_body: Dictionary = first._nearest_body_state(first.rocket_position, first.rocket_position_precise)
	var second_body: Dictionary = second._nearest_body_state(second.rocket_position, second.rocket_position_precise)
	var body_name := str(first_body.get("name", ""))
	if body_name.is_empty() or body_name != str(second_body.get("name", "")):
		return false
	var body_radius := float(first_body.get("radius", 0.0))
	var mu := FlightComputer.G * float(first_body.get("mass", 0.0))
	if mu <= 0.0 or float(first_body.get("distance", INF)) > float(first_body.get("soi", 0.0)) or float(second_body.get("distance", INF)) > float(second_body.get("soi", 0.0)):
		return false
	var first_velocity: Vector2 = first.velocity - Vector2(first_body.get("velocity", Vector2.ZERO))
	var second_velocity: Vector2 = second.velocity - Vector2(second_body.get("velocity", Vector2.ZERO))
	var first_orbit := FlightComputer.orbital_state(Vector2(first_body.get("relative_position", Vector2.ZERO)), first_velocity, mu)
	var second_orbit := FlightComputer.orbital_state(Vector2(second_body.get("relative_position", Vector2.ZERO)), second_velocity, mu)
	if not bool(first_orbit.get("bound", false)) or not bool(second_orbit.get("bound", false)):
		return false
	var first_low := maxf(0.0, float(first_orbit.get("periapsis", 0.0)) - body_radius)
	var first_high := maxf(first_low, float(first_orbit.get("apoapsis", 0.0)) - body_radius)
	var second_low := maxf(0.0, float(second_orbit.get("periapsis", 0.0)) - body_radius)
	var second_high := maxf(second_low, float(second_orbit.get("apoapsis", 0.0)) - body_radius)
	var tolerance := maxf(5000.0, maxf(first_high, second_high) * 0.05)
	return first_low <= second_high + tolerance and second_low <= first_high + tolerance

func _docking_assist_in_range(first: SimulationView, second: SimulationView) -> bool:
	return first.rocket_position.distance_to(second.rocket_position) <= DOCKING_ASSIST_MAX_RANGE or _docking_orbit_altitudes_compatible(first, second)

func _docking_orbit_approach(first: SimulationView, second: SimulationView) -> Dictionary:
	var body: Dictionary = first._nearest_body_state(first.rocket_position, first.rocket_position_precise)
	var first_position: Vector2 = Vector2(body.get("relative_position", Vector2.ZERO))
	var second_body: Dictionary = second._nearest_body_state(second.rocket_position, second.rocket_position_precise)
	var second_position: Vector2 = Vector2(second_body.get("relative_position", Vector2.ZERO))
	var relative_velocity: Vector2 = first.velocity - Vector2(body.get("velocity", Vector2.ZERO))
	var orbit := FlightComputer.orbital_state(first_position, relative_velocity, FlightComputer.G * float(body.get("mass", 0.0)))
	var orbit_direction := 1.0 if float(orbit.get("angular_momentum", 0.0)) >= 0.0 else -1.0
	var phase_delta := wrapf((second_position.angle() - first_position.angle()) * orbit_direction, -PI, PI)
	var tangent := Vector2(-first_position.normalized().y, first_position.normalized().x) * orbit_direction
	var approach_direction := tangent * signf(phase_delta)
	var arc_distance := absf(phase_delta) * (first_position.length() + second_position.length()) * 0.5
	return {
		"direction": approach_direction.normalized(),
		"distance": arc_distance,
		"orbital_velocity": relative_velocity + Vector2(body.get("velocity", Vector2.ZERO))
	}

func _docking_avoidance_velocity(vehicle: SimulationView, target: SimulationView, desired_velocity: Vector2) -> Vector2:
	var adjusted_velocity := desired_velocity
	for obstacle in fleet_sims:
		if obstacle == vehicle or obstacle == target or obstacle.landed or _are_docked(target.vehicle_name, obstacle.vehicle_name) or _are_docked(vehicle.vehicle_name, obstacle.vehicle_name):
			continue
		var relative_position: Vector2 = obstacle.rocket_position - vehicle.rocket_position
		var relative_velocity: Vector2 = obstacle.velocity - adjusted_velocity
		var relative_speed_squared := relative_velocity.length_squared()
		if relative_speed_squared < 0.0001:
			continue
		var closest_time := clampf(-relative_position.dot(relative_velocity) / relative_speed_squared, 0.0, 90.0)
		var closest_position := relative_position + relative_velocity * closest_time
		var closest_distance := closest_position.length()
		var vehicle_radius := RocketDesign.vehicle_collision_radius_m({"stages": vehicle.rocket_stages}, vehicle.stage_index)
		var obstacle_radius := RocketDesign.vehicle_collision_radius_m({"stages": obstacle.rocket_stages}, obstacle.stage_index)
		var safe_distance := maxf(2000.0, vehicle_radius + obstacle_radius + 1000.0)
		if closest_distance >= safe_distance:
			continue
		var avoidance_direction := -closest_position.normalized()
		if avoidance_direction.length_squared() < 0.5:
			avoidance_direction = Vector2(-relative_velocity.y, relative_velocity.x).normalized()
			if relative_position.cross(relative_velocity) < 0.0:
				avoidance_direction = -avoidance_direction
		var time_to_conflict := maxf(10.0, closest_time)
		var avoidance_speed := clampf((safe_distance - closest_distance) / time_to_conflict * 1.5, 2.0, 60.0)
		adjusted_velocity += avoidance_direction * avoidance_speed
	return adjusted_velocity

func _vehicle_collision_circles(vehicle: SimulationView) -> Array[Dictionary]:
	var circles: Array[Dictionary] = []
	var total_length := 0.0
	var geometries: Array[Dictionary] = []
	for index in range(vehicle.stage_index, vehicle.rocket_stages.size()):
		var geometry := RocketAssembly.stage_geometry(vehicle.rocket_stages[index])
		geometries.append(geometry)
		total_length += float(geometry.get("length", 1.0))
	var cursor := -total_length * 0.5
	for geometry in geometries:
		var stage: Dictionary = geometry.get("stage", {})
		var stage_center_y := cursor + float(geometry.get("length", 1.0)) * 0.5
		var components: Array = stage.get("components", [])
		var positions: Dictionary = geometry.get("component_positions", {})
		for component_index in range(components.size()):
			var component: Dictionary = components[component_index]
			var radius := maxf(float(component.get("collision_radius_m", 0.5)), float(component.get("length_m", 1.0)) * 0.55)
			for local_position in positions.get(component_index, []):
				var local_center: Vector2 = Vector2(local_position) + Vector2(0.0, stage_center_y)
				circles.append({
					"position": vehicle.rocket_position + local_center.rotated(vehicle.rotation_angle),
					"radius": radius,
					"part_uid": str(component.get("part_uid", ""))
				})
		cursor += float(geometry.get("length", 1.0))
	return circles

func _docking_path_clear(first: SimulationView, second: SimulationView, first_port: Dictionary, second_port: Dictionary) -> bool:
	var start: Vector2 = Vector2(first_port.position)
	var finish: Vector2 = Vector2(second_port.position)
	var segment := finish - start
	var segment_length_squared := segment.length_squared()
	if segment_length_squared <= 0.000001:
		return false
	var ignored_uids := [str(first_port.get("part_uid", "")), str(second_port.get("part_uid", ""))]
	for vehicle in [first, second]:
		for circle in _vehicle_collision_circles(vehicle):
			if str(circle.get("part_uid", "")) in ignored_uids:
				continue
			var center: Vector2 = Vector2(circle.position)
			var along := clampf((center - start).dot(segment) / segment_length_squared, 0.0, 1.0)
			if along <= 0.02 or along >= 0.98:
				continue
			var closest := start + segment * along
			if center.distance_to(closest) < float(circle.radius) + 2.0:
				return false
	return true

func _available_docking_port_pair(first: SimulationView, second: SimulationView, own_port_uid: String = "", target_port_uid: String = "", require_clear_path: bool = true) -> Dictionary:
	var first_used: Dictionary = {}
	var second_used: Dictionary = {}
	for link in docking_links:
		if str(link.get("parent_name", "")) == first.vehicle_name:
			first_used[str(link.get("port_a", ""))] = true
		elif str(link.get("child_name", "")) == first.vehicle_name:
			first_used[str(link.get("port_b", ""))] = true
		if str(link.get("parent_name", "")) == second.vehicle_name:
			second_used[str(link.get("port_a", ""))] = true
		elif str(link.get("child_name", "")) == second.vehicle_name:
			second_used[str(link.get("port_b", ""))] = true
	var best_pair: Dictionary = {}
	var best_score := INF
	for first_port in first.docking_port_world_states():
		var first_uid := str(first_port.get("part_uid", ""))
		if first_used.has(first_uid) or (not own_port_uid.is_empty() and first_uid != own_port_uid):
			continue
		for second_port in second.docking_port_world_states():
			var second_uid := str(second_port.get("part_uid", ""))
			if second_used.has(second_uid) or (not target_port_uid.is_empty() and second_uid != target_port_uid):
				continue
			var distance := Vector2(first_port.position).distance_to(Vector2(second_port.position))
			var clear_path := distance <= DOCKING_CAPTURE_DISTANCE or _docking_path_clear(first, second, first_port, second_port)
			if require_clear_path and not clear_path:
				continue
			var alignment := clampf(Vector2(first_port.normal).dot(Vector2(second_port.normal)), -1.0, 1.0)
			var score := distance + (1.0 + alignment) * 10000.0 + (0.0 if clear_path else 1000000000.0)
			if score < best_score:
				best_score = score
				best_pair = {"own": first_port, "target": second_port, "distance": distance, "alignment": alignment, "clear_path": clear_path}
	return best_pair

func _docking_approach_waypoint(vehicle: SimulationView, target: SimulationView, own_port: Dictionary, target_port: Dictionary) -> Vector2:
	var own_port_offset: Vector2 = Vector2(own_port.position) - vehicle.rocket_position
	var target_normal: Vector2 = Vector2(target_port.normal).normalized()
	var desired_center := Vector2(target_port.position) + target_normal * maxf(500.0, RocketDesign.vehicle_collision_radius_m({"stages": vehicle.rocket_stages}, vehicle.stage_index) + 250.0) - own_port_offset
	var desired_radial := (desired_center - target.rocket_position).normalized()
	var current_radial := (vehicle.rocket_position - target.rocket_position).normalized()
	if desired_radial.length_squared() < 0.5 or current_radial.length_squared() < 0.5:
		return desired_center
	var angular_difference := angle_difference(current_radial.angle(), desired_radial.angle())
	if absf(angular_difference) <= deg_to_rad(8.0):
		return desired_center
	var angular_step := signf(angular_difference) * minf(absf(angular_difference), deg_to_rad(12.0))
	var clearance_radius := maxf(
		desired_center.distance_to(target.rocket_position),
		RocketDesign.vehicle_collision_radius_m({"stages": target.rocket_stages}, target.stage_index) + RocketDesign.vehicle_collision_radius_m({"stages": vehicle.rocket_stages}, vehicle.stage_index) + 500.0
	)
	var waypoint_angle := current_radial.angle() + angular_step
	var waypoint_radius := clearance_radius / cos(absf(angular_step) * 0.5) + 50.0
	return target.rocket_position + Vector2.from_angle(waypoint_angle) * waypoint_radius

func _apply_docking_assists(delta: float) -> void:
	for vehicle_name_variant in docking_assists.keys():
		var vehicle_name := str(vehicle_name_variant)
		var target_name := str(docking_assists.get(vehicle_name, ""))
		var vehicle := _find_vehicle_by_name(vehicle_name)
		var target := _find_vehicle_by_name(target_name)
		if vehicle == null or target == null or vehicle == target or vehicle.landed or vehicle.crashed or target.landed or target.crashed or _is_vehicle_docked(vehicle_name) or _is_docked_child(target_name) or not vehicle.has_rcs_installed() or not target.has_rcs_installed() or vehicle.autopilot_enabled or not vehicle.has_docking_port() or not target.has_docking_port():
			docking_assists.erase(vehicle_name)
			docking_assist_modes.erase(vehicle_name)
			continue
		if vehicle.passive_orbit_active:
			vehicle.passive_orbit_active = false
			vehicle.passive_orbit_data.clear()
		var relative_position: Vector2 = target.rocket_position - vehicle.rocket_position
		var separation := relative_position.length()
		if (separation > DOCKING_ASSIST_MAX_RANGE and not _docking_orbit_altitudes_compatible(vehicle, target)) or separation < 0.001:
			docking_assists.erase(vehicle_name)
			docking_assist_modes.erase(vehicle_name)
			continue
		var approach_only := str(docking_assist_modes.get(vehicle_name, "automatic")) == "approach_only"
		var vehicle_radius := RocketDesign.vehicle_collision_radius_m({"stages": vehicle.rocket_stages}, vehicle.stage_index)
		var target_radius := RocketDesign.vehicle_collision_radius_m({"stages": target.rocket_stages}, target.stage_index)
		var safe_standoff := maxf(1000.0, vehicle_radius + target_radius + 500.0)
		var relative_speed := (target.velocity - vehicle.velocity).length()
		if approach_only and separation <= safe_standoff + 25.0 and relative_speed <= 0.5:
			docking_assists.erase(vehicle_name)
			docking_assist_modes.erase(vehicle_name)
			vehicle.thrust_key_down = false
			vehicle.status_message = "RENDEZVOUS COMPLETE  •  MANUAL DOCKING READY"
			continue
		var direction := relative_position / separation
		var approach_distance := separation
		var capture_distance := safe_standoff if approach_only else DOCKING_CAPTURE_DISTANCE
		var reference_velocity: Vector2 = target.velocity
		var selected_pair: Dictionary = {}
		if not approach_only and separation <= 50000.0:
			selected_pair = _available_docking_port_pair(vehicle, target, "", "", false)
			if selected_pair.is_empty():
				docking_assists.erase(vehicle_name)
				docking_assist_modes.erase(vehicle_name)
				vehicle.status_message = "DOCKING PAUSED  •  NO CLEAR PORT APPROACH"
				continue
			var own_port: Dictionary = selected_pair.own
			var target_port: Dictionary = selected_pair.target
			var port_delta: Vector2 = Vector2(target_port.position) - Vector2(own_port.position)
			approach_distance = port_delta.length()
			if bool(selected_pair.get("clear_path", false)):
				if approach_distance > 0.001:
					direction = port_delta / approach_distance
			else:
				var waypoint := _docking_approach_waypoint(vehicle, target, own_port, target_port)
				var waypoint_delta := waypoint - vehicle.rocket_position
				approach_distance = waypoint_delta.length()
				if approach_distance > 0.001:
					direction = waypoint_delta / approach_distance
			var own_local_normal: Vector2 = Vector2(own_port.normal).rotated(-vehicle.rotation_angle)
			var desired_normal: Vector2 = -Vector2(target_port.normal)
			var target_rotation := desired_normal.angle() - own_local_normal.angle()
			vehicle._autopilot_attitude_control(target_rotation, delta, false)
			var own_port_offset: Vector2 = Vector2(own_port.position) - vehicle.rocket_position
			var target_port_offset: Vector2 = Vector2(target_port.position) - target.rocket_position
			var own_port_rotation_velocity := Vector2(-own_port_offset.y, own_port_offset.x) * vehicle.angular_velocity
			var target_port_rotation_velocity := Vector2(-target_port_offset.y, target_port_offset.x) * target.angular_velocity
			reference_velocity = target.velocity + target_port_rotation_velocity - own_port_rotation_velocity
		elif separation > DOCKING_ASSIST_MAX_RANGE:
			var orbital_approach := _docking_orbit_approach(vehicle, target)
			direction = Vector2(orbital_approach.get("direction", direction))
			approach_distance = float(orbital_approach.get("distance", separation))
			reference_velocity = Vector2(orbital_approach.get("orbital_velocity", vehicle.velocity))
		if not approach_only and not selected_pair.is_empty() and bool(selected_pair.get("clear_path", false)) and approach_distance <= 1000.0 and _dock_vehicle(target_name, str(selected_pair.own.get("part_uid", "")), str(selected_pair.target.get("part_uid", "")), true):
			docking_assists.erase(vehicle_name)
			docking_assist_modes.erase(vehicle_name)
			continue
		var closing_limit := 3.0 if approach_only else DOCKING_ASSIST_MAX_CLOSING_SPEED
		var desired_closing_speed := minf(closing_limit, sqrt(2.0 * DOCKING_ASSIST_ACCELERATION * maxf(0.0, approach_distance - capture_distance)))
		var desired_velocity: Vector2 = reference_velocity + direction * desired_closing_speed
		desired_velocity = _docking_avoidance_velocity(vehicle, target, desired_velocity)
		var velocity_correction := (desired_velocity - vehicle.velocity).limit_length(DOCKING_ASSIST_ACCELERATION)
		var engine_controlled := separation > 50000.0 and vehicle.has_docking_engine() and velocity_correction.length() > 0.05
		if engine_controlled:
			if not vehicle.apply_docking_engine_control(velocity_correction.normalized(), delta):
				docking_assists.erase(vehicle_name)
				docking_assist_modes.erase(vehicle_name)
		else:
			vehicle.thrust_key_down = false
			if not vehicle.has_rcs() or not vehicle.apply_rcs_velocity_correction(velocity_correction, delta):
				docking_assists.erase(vehicle_name)
				docking_assist_modes.erase(vehicle_name)

func _launch_cost_for_design(design: Dictionary) -> float:
	return LAUNCH_BASE_COST + RocketDesign.total_initial_mass(design) * LAUNCH_COST_PER_KG

func _vehicle_in_stable_orbit(vehicle: SimulationView) -> bool:
	if vehicle.landed or vehicle.crashed:
		return false
	var body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
	if body.is_empty() or float(body.get("distance", INF)) > float(body.get("soi", 0.0)):
		return false
	var relative_position: Vector2 = body.relative_position
	var relative_velocity: Vector2 = vehicle.velocity - Vector2(body.get("velocity", Vector2.ZERO))
	var orbit := FlightComputer.orbital_state(relative_position, relative_velocity, FlightComputer.G * float(body.get("mass", 0.0)))
	if not bool(orbit.get("bound", false)):
		return false
	var body_radius := float(body.get("radius", 0.0))
	var minimum_altitude := FlightComputer.minimum_safe_orbit_altitude(str(body.get("name", "")), body_radius)
	var maximum_altitude := FlightComputer.maximum_stable_orbit_altitude(body_radius, float(body.get("soi", 0.0)))
	return float(orbit.get("periapsis", 0.0)) > body_radius + minimum_altitude and float(orbit.get("apoapsis", INF)) < body_radius + maximum_altitude

func _rendezvous_launch_profile(target: SimulationView) -> Dictionary:
	if target == null or target.landed or target.crashed or target.is_debris:
		return {"valid": false, "reason": "Choose an active spacecraft already in orbit."}
	var body: Dictionary = target._nearest_body_state(target.rocket_position, target.rocket_position_precise)
	var body_name := str(body.get("name", ""))
	var body_index := FlightComputer.target_id_for_body_name(body_name)
	if body.is_empty() or body_index == -999 or float(body.get("distance", INF)) > float(body.get("soi", 0.0)):
		return {"valid": false, "reason": "The target is not orbiting a supported launch body."}
	var relative_position: Vector2 = body.get("relative_position", Vector2.ZERO)
	var relative_velocity: Vector2 = target.velocity - Vector2(body.get("velocity", Vector2.ZERO))
	var orbit := FlightComputer.orbital_state(relative_position, relative_velocity, FlightComputer.G * float(body.get("mass", 0.0)))
	if not _vehicle_in_stable_orbit(target) or not bool(orbit.get("bound", false)):
		return {"valid": false, "reason": "The target needs a stable, safe orbit before launch preparation can be calculated."}
	var target_radius := float(orbit.get("semi_major_axis", 0.0))
	var target_altitude := target_radius - float(body.get("radius", 0.0))
	var mu := FlightComputer.G * float(body.get("mass", 0.0))
	var orbit_direction := signf(float(orbit.get("angular_momentum", 0.0)))
	var target_mean_motion := orbit_direction * sqrt(mu / pow(target_radius, 3.0)) if target_radius > 0.0 and mu > 0.0 else 0.0
	var launch_normal := Vector2.UP
	if is_instance_valid(sim) and sim.landed and sim.landed_body_name == body_name:
		launch_normal = sim.landed_surface_normal.normalized()
	var relative_phase := wrapf(relative_position.angle() - launch_normal.angle(), -PI, PI)
	var relative_phase_rate := target_mean_motion - float(body.get("rotation_rate", 0.0))
	var launch_window_wait := 0.0
	var launch_window_pass := 0.0
	var phase_locked_window := absf(relative_phase_rate) > 0.00000001
	if phase_locked_window:
		var phase_rate_magnitude := absf(relative_phase_rate)
		launch_window_pass = fposmod(-relative_phase, TAU) / relative_phase_rate if relative_phase_rate > 0.0 else fposmod(relative_phase, TAU) / phase_rate_magnitude
		var synodic_period := TAU / phase_rate_magnitude
		if launch_window_pass < RENDEZVOUS_ESTIMATED_ASCENT_TIME_S:
			launch_window_pass += synodic_period
		launch_window_wait = maxf(0.0, launch_window_pass - RENDEZVOUS_ESTIMATED_ASCENT_TIME_S)
	return {
		"valid": true,
		"target_name": target.vehicle_name,
		"body_name": body_name,
		"body_index": body_index,
		"target_altitude_m": target_altitude,
		"target_period_s": TAU * sqrt(pow(target_radius, 3.0) / mu) if mu > 0.0 and target_radius > 0.0 else 0.0,
		"target_eccentricity": float(orbit.get("eccentricity", 0.0)),
		"launch_window_wait_s": launch_window_wait,
		"launch_window_pass_s": launch_window_pass,
		"phase_locked_window": phase_locked_window
	}

func _update_rendezvous_launch_preparations() -> void:
	for vehicle_name_variant in rendezvous_launch_preparations.keys():
		var vehicle_name := str(vehicle_name_variant)
		var preparation: Dictionary = rendezvous_launch_preparations.get(vehicle_name, {})
		var mode_name := str(preparation.get("mode", "manual"))
		if mode_name == "manual" or str(preparation.get("phase", "")) in ["INSERTED", "ASSISTING"]:
			continue
		var vehicle := _find_vehicle_by_name(vehicle_name)
		var target := _find_vehicle_by_name(str(preparation.get("target_name", "")))
		if vehicle == null or target == null or vehicle.crashed:
			rendezvous_launch_preparations.erase(vehicle_name)
			continue
		if str(preparation.get("phase", "")) == "WAIT_WINDOW":
			if not vehicle.landed:
				preparation["phase"] = "MANUAL"
				vehicle.status_message = "MANUAL LAUNCH  •  RENDEZVOUS ASSIST AVAILABLE AFTER ORBIT INSERTION"
				rendezvous_launch_preparations[vehicle_name] = preparation
				if vehicle == sim and is_instance_valid(status_label):
					status_label.text = vehicle.status_message
				continue
			if vehicle.sim_time < float(preparation.get("launch_time", INF)):
				var remaining_window := float(preparation.get("launch_time", vehicle.sim_time)) - vehicle.sim_time
				var countdown_message := "RENDEZVOUS WINDOW  •  LAUNCH IN %.1f MIN  •  %s" % [remaining_window / 60.0, target.vehicle_name.to_upper()]
				if vehicle.status_message != countdown_message:
					vehicle.status_message = countdown_message
					if vehicle == sim and is_instance_valid(status_label):
						status_label.text = countdown_message
				continue
			_engage_rendezvous_ascent(vehicle, preparation)
			preparation["phase"] = "ASCENT"
			rendezvous_launch_preparations[vehicle_name] = preparation
			continue
		if not vehicle.autopilot_complete or not _vehicle_in_stable_orbit(vehicle):
			continue
		vehicle.autopilot_enabled = false
		vehicle.thrust_key_down = false
		vehicle.guidance_enabled = false
		preparation["phase"] = "INSERTED"
		vehicle.status_message = "RENDEZVOUS ORBIT INSERTED  •  %s  •  %.0f KM" % [
			target.vehicle_name.to_upper(),
			float(preparation.get("target_altitude_m", 0.0)) / 1000.0
		]
		if mode_name == "assisted":
			docking_assists[vehicle_name] = target.vehicle_name
			docking_assist_modes[vehicle_name] = "automatic"
			preparation["phase"] = "ASSISTING"
			vehicle.status_message = "RENDEZVOUS ASSIST ACTIVE  •  %s" % target.vehicle_name.to_upper()
		if vehicle == sim and is_instance_valid(status_label):
			status_label.text = vehicle.status_message
		rendezvous_launch_preparations[vehicle_name] = preparation

func _engage_rendezvous_ascent(vehicle: SimulationView, preparation: Dictionary) -> void:
	vehicle.autopilot_enabled = true
	vehicle.autopilot_complete = false
	vehicle.autopilot_target_mode = "ORBIT"
	vehicle.autopilot_planet_index = int(preparation.get("body_index", -2))
	vehicle.autopilot_target_altitude = float(preparation.get("target_altitude_m", 200000.0))
	vehicle.autopilot_phase = "ASCENT"
	vehicle.guidance_enabled = true
	vehicle.thrust_key_down = true
	vehicle.status_message = "RENDEZVOUS WINDOW OPEN  •  AUTOPILOT INSERTION TO %.0f KM" % (vehicle.autopilot_target_altitude / 1000.0)
	if vehicle == sim and is_instance_valid(status_label):
		status_label.text = vehicle.status_message

func _update_economy() -> void:
	if not is_instance_valid(sim):
		return
	var previous_time := economy_last_sim_time
	var current_time: float = sim.sim_time
	var elapsed_seconds := maxf(0.0, current_time - previous_time)
	economy_last_sim_time = current_time
	if not career_enabled or elapsed_seconds <= 0.0:
		_refresh_economy_display()
		return
	for vehicle in fleet_sims:
		var profile: Dictionary = vehicle.payload_visual
		var role := str(profile.get("satellite_role", ""))
		var lifetime_days := float(profile.get("operational_lifetime_days", 0.0))
		if role.is_empty() or lifetime_days <= 0.0 or not _vehicle_in_stable_orbit(vehicle):
			continue
		var age_at_start: float = (previous_time - vehicle.launch_time) / 86400.0
		var age_at_end: float = (current_time - vehicle.launch_time) / 86400.0
		var active_days := maxf(0.0, minf(age_at_end, lifetime_days) - maxf(age_at_start, 0.0))
		if active_days <= 0.0:
			continue
		var revenue := maxf(0.0, float(profile.get("revenue_per_day", 0.0)))
		var operating_cost := maxf(0.0, float(profile.get("operating_cost_per_day", 0.0)))
		funds += (revenue - operating_cost) * active_days
		total_revenue_earned += revenue * active_days
		total_operating_costs += operating_cost * active_days
	_refresh_economy_display()

func _refresh_economy_display() -> void:
	if not is_instance_valid(funds_label):
		return
	funds_label.visible = career_enabled
	if career_enabled:
		funds_label.text = "FUNDS  •  %.1f M CREDITS" % (funds / 1000000.0)

func _update_missions() -> void:
	if game_mode == "Simulator":
		return
	var planet_names: Array[String] = []
	for planet in PlanetarySystem.PLANETS:
		var planet_name := str(planet.get("name", ""))
		if planet_name != "Earth":
			planet_names.append(planet_name)
	var operational_satellites := 0
	for vehicle in fleet_sims:
		var profile: Dictionary = vehicle.payload_visual
		var role := str(profile.get("satellite_role", ""))
		var lifetime_days := float(profile.get("operational_lifetime_days", 0.0))
		var age_days := maxf(0.0, (sim.sim_time - vehicle.launch_time) / 86400.0)
		if not role.is_empty() and (lifetime_days <= 0.0 or age_days < lifetime_days) and _vehicle_in_stable_orbit(vehicle):
			operational_satellites += 1
	var completed_now := MissionSystem.evaluate(MissionSystem.definitions(), mission_state, discovery_state, orbited_body_names, planet_names, operational_satellites)
	for mission in completed_now:
		var reward := maxf(0.0, float(mission.get("reward", 0.0)))
		if career_enabled:
			funds += reward
		if is_instance_valid(status_label):
			status_label.text = "CONTRACT COMPLETE  •  %s%s" % [str(mission.get("title", "MISSION")).to_upper(), "  •  +%.1f M CREDITS" % (reward / 1000000.0) if career_enabled else ""]
	if not completed_now.is_empty():
		_refresh_economy_display()

func _show_missions_panel() -> void:
	var window := Window.new()
	window.title = "MISSIONS AND CONTRACTS"
	window.size = Vector2i(680, 560)
	window.min_size = Vector2i(500, 380)
	window.transient = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "EXPLORATION CONTRACTS  •  %d / %d COMPLETE" % [mission_state.get("completed", {}).size(), MissionSystem.definitions().size()]
	heading.add_theme_color_override("font_color", Color(0.45, 0.78, 1.0))
	layout.add_child(heading)
	if not network_role.is_empty():
		var multiplayer_card := VBoxContainer.new()
		layout.add_child(multiplayer_card)
		var multiplayer_heading := Label.new()
		multiplayer_heading.text = "MULTIPLAYER  •  %s" % MultiplayerGameModes.mode_label(str(network_match.mode))
		multiplayer_card.add_child(multiplayer_heading)
		var multiplayer_detail := Label.new()
		multiplayer_detail.text = "%s\nHost: %s  •  Guest: %s" % [
			str(network_match.objective),
			MultiplayerGameModes.role_label(str(network_match.host_role)),
			MultiplayerGameModes.role_label(str(network_match.guest_role))
		]
		multiplayer_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		multiplayer_card.add_child(multiplayer_detail)
	if not career_enabled:
		var note := Label.new()
		note.text = "CAREER REWARDS ARE DISABLED IN THIS GAME MODE"
		layout.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation", 10)
	scroll.add_child(entries)
	var planet_names: Array[String] = []
	for planet in PlanetarySystem.PLANETS:
		var planet_name := str(planet.get("name", ""))
		if planet_name != "Earth":
			planet_names.append(planet_name)
	var operational_satellites := 0
	for vehicle in fleet_sims:
		var profile: Dictionary = vehicle.payload_visual
		var lifetime_days := float(profile.get("operational_lifetime_days", 0.0))
		var age_days := maxf(0.0, (sim.sim_time - vehicle.launch_time) / 86400.0)
		if not str(profile.get("satellite_role", "")).is_empty() and (lifetime_days <= 0.0 or age_days < lifetime_days) and _vehicle_in_stable_orbit(vehicle):
			operational_satellites += 1
	for mission in MissionSystem.definitions():
		var mission_id := str(mission.get("id", ""))
		var progress := MissionSystem.progress(mission, discovery_state, orbited_body_names, planet_names, operational_satellites)
		var completed := bool(mission_state.get("completed", {}).get(mission_id, false))
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 3)
		entries.add_child(card)
		var title_label := Label.new()
		title_label.text = "%s  •  %s" % ["COMPLETE" if completed else "AVAILABLE", str(mission.get("title", mission_id)).to_upper()]
		card.add_child(title_label)
		var description := Label.new()
		description.text = str(mission.get("description", ""))
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(description)
		var reward_text := "%.1f M CREDITS" % (float(mission.get("reward", 0.0)) / 1000000.0)
		var progress_text := "COMPLETE" if completed else "%d / %d" % [int(progress.current), int(progress.target)]
		var detail := Label.new()
		detail.text = "%s  •  %s" % [progress_text, reward_text]
		card.add_child(detail)
	_add_button(layout, "CLOSE", func(): window.queue_free())
	window.popup_centered()

func _update_discovery_state() -> void:
	if fleet_sims.is_empty() or not is_instance_valid(sim):
		return
	var ephemeris := PlanetarySystem.gravity_body_states(sim.sim_time)
	var heliocentric_bodies: Array = ephemeris.get("heliocentric_bodies", [])
	var earth_position: Vector2 = ephemeris.get("earth_heliocentric_position", Vector2.ZERO)
	var newly_discovered: Array[String] = []
	for vehicle in fleet_sims:
		if vehicle.landed:
			var landed_name := str(vehicle.landed_body_name)
			if SpaceDiscovery.mark_spotted(discovery_state, landed_name) and not newly_discovered.has(landed_name):
				newly_discovered.append(landed_name)
			continue
		var body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
		if body.is_empty() or float(body.get("distance", INF)) > float(body.get("soi", 0.0)):
			continue
		var body_name := str(body.get("name", ""))
		if SpaceDiscovery.mark_spotted(discovery_state, body_name) and not newly_discovered.has(body_name):
			newly_discovered.append(body_name)
		if vehicle.crashed:
			continue
		var relative_position: Vector2 = body.relative_position
		var relative_velocity: Vector2 = vehicle.velocity - Vector2(body.get("velocity", Vector2.ZERO))
		var orbit := FlightComputer.orbital_state(relative_position, relative_velocity, FlightComputer.G * float(body.get("mass", 0.0)))
		if not bool(orbit.get("bound", false)):
			continue
		var body_radius := float(body.get("radius", 0.0))
		var minimum_altitude := FlightComputer.minimum_safe_orbit_altitude(body_name, body_radius)
		var maximum_altitude := FlightComputer.maximum_stable_orbit_altitude(body_radius, float(body.get("soi", 0.0)))
		var stable_orbit := float(orbit.get("periapsis", 0.0)) > body_radius + minimum_altitude and float(orbit.get("apoapsis", INF)) < body_radius + maximum_altitude
		if stable_orbit:
			orbited_body_names[body_name] = true
		if stable_orbit and SpaceDiscovery.mark_visited(discovery_state, body_name) and not newly_discovered.has(body_name):
			newly_discovered.append(body_name)
	var spotted := SpaceDiscovery.spotted_names(discovery_state)
	var visited := SpaceDiscovery.visited_names(discovery_state)
	for vehicle in fleet_sims:
		vehicle.discovered_body_names = spotted.duplicate()
		vehicle.visited_body_names = visited.duplicate()
	if not newly_discovered.is_empty() and is_instance_valid(status_label):
		status_label.text = "NEW DISCOVERY  •  " + ", ".join(newly_discovered).to_upper()
	_refresh_telescope_control()

func _scan_active_telescopes() -> void:
	if fleet_sims.is_empty() or not is_instance_valid(sim):
		return
	var has_active_telescope := false
	for vehicle in fleet_sims:
		if vehicle.telescope_active and not vehicle.crashed and not vehicle.landed:
			has_active_telescope = true
			break
	if not has_active_telescope:
		return
	var ephemeris := PlanetarySystem.gravity_body_states(sim.sim_time)
	var heliocentric_bodies: Array = ephemeris.get("heliocentric_bodies", [])
	var earth_position: Vector2 = ephemeris.get("earth_heliocentric_position", Vector2.ZERO)
	for vehicle in fleet_sims:
		if not vehicle.telescope_active or vehicle.crashed or vehicle.landed or str(vehicle.payload_visual.get("visual_type", "")) != "satellite":
			continue
		var telescope_range_au := float(vehicle.payload_visual.get("telescope_range_au", 0.0))
		var lifetime_days := float(vehicle.payload_visual.get("operational_lifetime_days", 0.0))
		var operational := lifetime_days <= 0.0 or maxf(0.0, (sim.sim_time - vehicle.launch_time) / 86400.0) < lifetime_days
		if telescope_range_au <= 0.0 or not operational:
			continue
		var body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
		if body.is_empty() or float(body.get("distance", INF)) > float(body.get("soi", 0.0)):
			continue
		var relative_position: Vector2 = body.get("relative_position", Vector2.ZERO)
		var relative_velocity: Vector2 = vehicle.velocity - Vector2(body.get("velocity", Vector2.ZERO))
		var orbit := FlightComputer.orbital_state(relative_position, relative_velocity, FlightComputer.G * float(body.get("mass", 0.0)))
		if not bool(orbit.get("bound", false)):
			continue
		var body_name := str(body.get("name", ""))
		var body_radius := float(body.get("radius", 0.0))
		var minimum_altitude := FlightComputer.minimum_safe_orbit_altitude(body_name, body_radius)
		var maximum_altitude := FlightComputer.maximum_stable_orbit_altitude(body_radius, float(body.get("soi", 0.0)))
		if float(orbit.get("periapsis", 0.0)) <= body_radius + minimum_altitude or float(orbit.get("apoapsis", INF)) >= body_radius + maximum_altitude:
			continue
		var host_heliocentric_position := earth_position
		for heliocentric_body in heliocentric_bodies:
			if str(heliocentric_body.get("name", "")) == body_name:
				host_heliocentric_position = Vector2(heliocentric_body.get("position", earth_position))
				break
		var telescope_position: Vector2 = host_heliocentric_position + (vehicle.rocket_position - relative_position)
		vehicle.telescope_direction_angle = relative_velocity.angle()
		var discoveries := SpaceDiscovery.scan_telescope(discovery_state, telescope_position, telescope_range_au * PlanetarySystem.ASTRONOMICAL_UNIT, heliocentric_bodies, vehicle.telescope_direction_angle, vehicle.telescope_field_of_view)
		if not discoveries.is_empty() and is_instance_valid(status_label):
			status_label.text = "NEW DISCOVERY  •  " + ", ".join(discoveries).to_upper()

func _update_passive_orbit_states() -> void:
	for vehicle in fleet_sims:
		if vehicle == sim or _is_docked_child(vehicle.vehicle_name) or vehicle.passive_orbit_forced or vehicle.landed or vehicle.autopilot_enabled or vehicle.thrust_key_down or vehicle.throttle > 0.001 or vehicle.manual_burn_tracking_enabled:
			vehicle.passive_orbit_active = false
			vehicle.passive_orbit_data.clear()
			continue
		if vehicle.passive_orbit_active:
			if _passive_orbit_near_active_vehicle(vehicle):
				vehicle.passive_orbit_active = false
				vehicle.passive_orbit_data.clear()
			continue
		var body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
		if body.is_empty() or float(body.get("distance", INF)) > float(body.get("soi", 0.0)):
			continue
		var relative_position: Vector2 = body.relative_position
		var relative_velocity: Vector2 = vehicle.velocity - Vector2(body.get("velocity", Vector2.ZERO))
		var mu := FlightComputer.G * float(body.get("mass", 0.0))
		var orbit := FlightComputer.orbital_state(relative_position, relative_velocity, mu)
		if not bool(orbit.get("bound", false)):
			continue
		var body_radius := float(body.get("radius", 0.0))
		var minimum_altitude := FlightComputer.minimum_safe_orbit_altitude(str(body.get("name", "")), body_radius)
		var maximum_altitude := FlightComputer.maximum_stable_orbit_altitude(body_radius, float(body.get("soi", 0.0)))
		if float(orbit.get("periapsis", 0.0)) <= body_radius + minimum_altitude or float(orbit.get("apoapsis", INF)) >= body_radius + maximum_altitude:
			continue
		var elements := OrbitalPropagator.elements_from_state(relative_position, relative_velocity, mu, vehicle.sim_time)
		if elements.is_empty():
			continue
		vehicle.passive_orbit_data = {"host_body_name": str(body.get("name", "")), "elements": elements}
		vehicle.passive_orbit_active = true

func _passive_orbit_near_active_vehicle(vehicle: SimulationView) -> bool:
	return vehicle.rocket_position.distance_to(sim.rocket_position) <= 20000000.0

func _advance_passive_vehicle(vehicle: SimulationView, target_time: float) -> void:
	var host_name := str(vehicle.passive_orbit_data.get("host_body_name", ""))
	var elements: Dictionary = vehicle.passive_orbit_data.get("elements", {})
	if host_name.is_empty() or elements.is_empty():
		vehicle.passive_orbit_active = false
		vehicle.passive_orbit_data.clear()
		return
	vehicle.sim_time = target_time
	var host := vehicle._surface_body_state(host_name)
	var local_state := OrbitalPropagator.propagate(elements, target_time)
	if host.is_empty() or local_state.is_empty():
		vehicle.passive_orbit_active = false
		vehicle.passive_orbit_data.clear()
		return
	var host_components: PackedFloat64Array = vehicle._body_position_components(host)
	var local_position: Vector2 = local_state.position
	vehicle._set_rocket_position_components(host_components[0] + local_position.x, host_components[1] + local_position.y)
	vehicle.velocity = Vector2(host.get("velocity", Vector2.ZERO)) + Vector2(local_state.velocity)
	vehicle.rotation_angle = local_position.angle() + PI * 0.5

func _set_selected_vehicle_full_simulation() -> void:
	if not is_instance_valid(sim):
		return
	sim.passive_orbit_forced = not sim.passive_orbit_forced
	if sim.passive_orbit_forced:
		sim.passive_orbit_active = false
		sim.passive_orbit_data.clear()
		if status_label:
			status_label.text = "FULL SIMULATION FORCED  •  %s" % sim.vehicle_name.to_upper()
	else:
		if status_label:
			status_label.text = "AUTOMATIC ORBIT SIMULATION ENABLED  •  %s" % sim.vehicle_name.to_upper()

func _show_time_skip_dialog() -> void:
	if not is_instance_valid(sim) or sim.paused:
		return
	var window := Window.new()
	window.title = "JUMP AHEAD"
	window.size = Vector2i(620, 300)
	window.min_size = Vector2i(520, 260)
	window.transient = true
	window.exclusive = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	window.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)
	var description := Label.new()
	description.text = "Jump ahead when every active spacecraft can be safely predicted. Burns, unsafe autopilot phases, close encounters and unstable trajectories block the jump. Safe autopilot waits stop five seconds before the next event."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(description)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 8)
	layout.add_child(options)
	for option in [{"label": "1 DAY", "seconds": 86400.0}, {"label": "7 DAYS", "seconds": 604800.0}, {"label": "30 DAYS", "seconds": 2592000.0}, {"label": "1 YEAR", "seconds": 31557600.0}, {"label": "5 YEARS", "seconds": 157788000.0}]:
		var button := Button.new()
		button.text = str(option.label)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func():
			if _fast_forward_simulation(float(option.seconds)):
				window.queue_free()
			else:
				description.text = "Jump blocked: an active burn, unsafe autopilot phase, nearby spacecraft, or an orbit that cannot be safely propagated prevents this jump."
		)
		options.add_child(button)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(window.queue_free)
	layout.add_child(close)
	window.popup_centered()


func _fast_forward_simulation(seconds: float) -> bool:
	if not is_instance_valid(sim) or seconds <= 0.0:
		return false
	return _fast_forward_to_time(float(sim.sim_time) + seconds)


func _fast_forward_to_time(target_time: float) -> bool:
	if not is_instance_valid(sim) or sim.paused or target_time <= sim.sim_time + 1.0 or target_time - sim.sim_time > 157788000.0:
		return false
	if not docking_assists.is_empty():
		return false
	if is_instance_valid(active_route_planner):
		var planner_nodes: Array = active_route_planner.get("nodes")
		var planner_reference_time := float(active_route_planner.get("node_reference_time"))
		var guided_node_index := int(active_route_planner.get("manual_guidance_node_index"))
		var guided_start_time := float(active_route_planner.get("manual_guidance_start_time"))
		var next_planner_event_time := INF
		for node_index in range(planner_nodes.size()):
			var node_variant: Variant = planner_nodes[node_index]
			if not node_variant is Dictionary:
				continue
			var planner_base_time := guided_start_time if node_index == guided_node_index else planner_reference_time
			var node_time := planner_base_time + maxf(0.0, float(node_variant.get("time_offset", 0.0)))
			if node_time > sim.sim_time + 1.0:
				next_planner_event_time = minf(next_planner_event_time, node_time)
		if next_planner_event_time < INF and target_time > next_planner_event_time - 5.0:
			return false
	var orbit_data: Dictionary = {}
	for vehicle in fleet_sims:
		if vehicle.crashed or _is_docked_child(vehicle.vehicle_name):
			continue
		if vehicle.thrust_key_down or vehicle.throttle > 0.001 or vehicle.manual_burn_tracking_enabled or vehicle.guidance_enabled:
			return false
		if vehicle.autopilot_enabled:
			if vehicle.landed or str(vehicle.autopilot_phase) not in ["WAIT_WINDOW", "ROUTE_COAST"]:
				return false
			var autopilot_event_time := float(vehicle.call("next_autopilot_event_time"))
			if autopilot_event_time <= vehicle.sim_time + 1.0 or target_time > autopilot_event_time - 5.0:
				return false
		var manual_plan: Dictionary = vehicle.manual_flight_plan
		if not manual_plan.is_empty() and bool(manual_plan.get("active", false)):
			if str(manual_plan.get("phase", "")) != "WAIT_DEPARTURE":
				return false
			var departure_time := float(manual_plan.get("departure_time", -1.0))
			if departure_time <= vehicle.sim_time + 1.0 or target_time > departure_time - 5.0:
				return false
		if vehicle.landed:
			continue
		var body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
		if body.is_empty() or float(body.get("distance", INF)) > float(body.get("soi", 0.0)):
			return false
		var relative_position: Vector2 = body.get("relative_position", Vector2.ZERO)
		var relative_velocity: Vector2 = vehicle.velocity - Vector2(body.get("velocity", Vector2.ZERO))
		var mu := FlightComputer.G * float(body.get("mass", 0.0))
		var orbit := FlightComputer.orbital_state(relative_position, relative_velocity, mu)
		if not bool(orbit.get("bound", false)):
			return false
		var body_radius := float(body.get("radius", 0.0))
		var minimum_altitude := FlightComputer.minimum_safe_orbit_altitude(str(body.get("name", "")), body_radius)
		var maximum_altitude := FlightComputer.maximum_stable_orbit_altitude(body_radius, float(body.get("soi", 0.0)))
		if float(orbit.get("periapsis", 0.0)) <= body_radius + minimum_altitude or float(orbit.get("apoapsis", INF)) >= body_radius + maximum_altitude:
			return false
		var elements := OrbitalPropagator.elements_from_state(relative_position, relative_velocity, mu, vehicle.sim_time)
		if elements.is_empty():
			return false
		orbit_data[vehicle] = {"host_body_name": str(body.get("name", "")), "elements": elements}
	for first_index in range(fleet_sims.size()):
		if _is_docked_child(fleet_sims[first_index].vehicle_name):
			continue
		for second_index in range(first_index + 1, fleet_sims.size()):
			if _is_docked_child(fleet_sims[second_index].vehicle_name) or _are_docked(fleet_sims[first_index].vehicle_name, fleet_sims[second_index].vehicle_name):
				continue
			if fleet_sims[first_index].rocket_position.distance_to(fleet_sims[second_index].rocket_position) < 20000000.0:
				return false
	var start_time: float = float(sim.sim_time)
	var seconds := target_time - start_time
	var has_active_telescope := false
	for vehicle in fleet_sims:
		if vehicle.telescope_active and not vehicle.crashed and not vehicle.landed:
			has_active_telescope = true
			break
	if has_active_telescope:
		var scan_samples := mini(25000, maxi(1, ceili(seconds / 7200.0)))
		var scan_step := seconds / float(scan_samples)
		for sample_index in range(1, scan_samples + 1):
			var sample_time: float = start_time + scan_step * float(sample_index)
			sim.sim_time = sample_time
			for vehicle in fleet_sims:
				if _is_docked_child(vehicle.vehicle_name) or vehicle.crashed or vehicle.landed or not orbit_data.has(vehicle):
					continue
				vehicle.passive_orbit_data = orbit_data[vehicle]
				vehicle.passive_orbit_active = true
				_advance_passive_vehicle(vehicle, sample_time)
			_sync_docked_vehicles()
			_scan_active_telescopes()
	fleet_time_backlog = 0.0
	for vehicle in fleet_sims:
		vehicle.simulation_time_backlog = 0.0
		if _is_docked_child(vehicle.vehicle_name):
			continue
		vehicle.ephemeris_cache_time = -INF
		vehicle.ephemeris_output_cache_time = -INF
		if vehicle.crashed:
			vehicle.sim_time = target_time
		elif vehicle.landed:
			vehicle._physics_step(seconds)
		else:
			vehicle.passive_orbit_data = orbit_data[vehicle]
			vehicle.passive_orbit_active = true
			_advance_passive_vehicle(vehicle, target_time)
		vehicle.sim_time = target_time
		vehicle.ephemeris_cache_time = -INF
		vehicle.ephemeris_output_cache_time = -INF
	sim.sim_time = target_time
	_update_docked_masses()
	_sync_docked_vehicles()
	_scan_active_telescopes()
	_update_discovery_state()
	_update_economy()
	_update_missions()
	_refresh_vehicle_selector()
	if status_label:
		status_label.text = "TIME JUMPED  •  %s" % sim._format_time(sim.sim_time)
	sim.queue_redraw()
	return true


func _on_flight_computer_jump_requested(target_time: float, planner: RoutePlanner) -> void:
	if _fast_forward_to_time(target_time):
		if is_instance_valid(planner.manual_guidance_report):
			planner.manual_guidance_report.text = "TIME JUMPED  •  ARRIVED FIVE SECONDS BEFORE MANOEUVRE NODE %d." % (planner.selected_node_index + 1)
	else:
		if is_instance_valid(planner.manual_guidance_report):
			planner.manual_guidance_report.text = "JUMP BLOCKED  •  THE CURRENT FLIGHT STATE CANNOT BE SAFELY PREDICTED TO THAT NODE."


func _jump_to_next_autopilot_event(report: Label) -> void:
	var event_time := float(sim.call("next_autopilot_event_time"))
	if event_time <= sim.sim_time + 1.0:
		report.text = "NO SAFELY PREDICTABLE AUTOPILOT EVENT IS AVAILABLE IN THIS PHASE."
		return
	if _fast_forward_to_time(event_time - 5.0):
		report.text = "TIME JUMPED  •  ARRIVED FIVE SECONDS BEFORE THE NEXT AUTOPILOT EVENT."
	else:
		report.text = "JUMP BLOCKED  •  THIS PHASE OR TRAJECTORY CANNOT BE SAFELY PREDICTED WITHOUT SKIPPING AN EVENT."


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		for child_index in range(get_child_count() - 1, -1, -1):
			var child := get_child(child_index)
			if child is Window and child.visible:
				child.queue_free()
				get_viewport().set_input_as_handled()
				return
		if mode == "flight":
			if network_role.is_empty() or network_game_mode != MultiplayerGameModes.PHYSICS_VERSUS:
				_pause_simulation()
			get_viewport().set_input_as_handled()
		return
	if mode != "flight":
		return
	if event.keycode == KEY_F5:
		_save_game(false)
	elif event.keycode == KEY_F9:
		_load_game()
	elif event.is_action_pressed("pause_game"):
		if network_role.is_empty() or network_game_mode != MultiplayerGameModes.PHYSICS_VERSUS:
			_pause_simulation()
	elif event.keycode == KEY_J:
		_show_time_skip_dialog()

func _build_menu() -> void:
	if not network_role.is_empty():
		_leave_network_session()
	mode = "menu"
	fleet_sims.clear()
	sim = null
	vehicle_selector = null
	fleet_time_backlog = 0.0
	docking_links.clear()
	docking_assists.clear()
	docking_assist_modes.clear()
	rendezvous_launch_preparations.clear()
	rebinding_action = ""
	rebinding_button = null
	_show_main_menu()

func _show_main_menu() -> void:
	_clear_menu_screen("menu")
	var viewport_size := get_viewport_rect().size
	var root_control := Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_control)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(minf(76.0, viewport_size.x * 0.06)))
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	root_control.add_child(margin)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(column)
	var panel := _create_menu_panel(Vector2(400, 540))
	column.add_child(panel)
	var root := _menu_panel_content(panel)
	_add_menu_heading(root, "GRAVITY", "SPACEFLIGHT SIMULATION")
	_add_spacer(root, 14)
	_add_menu_action(root, "SOLO", "Simulation and campaign", _show_solo_menu)
	_add_menu_action(root, "MULTIPLAYER", "Versus modes and online lobbies", _show_multiplayer_mode_menu)
	_add_menu_action(root, "SETTINGS", "Display, simulation and controls", _show_settings)
	_add_spacer(root, 8)
	_add_menu_action(root, "QUIT", "", _quit_game)

func _show_play_menu() -> void:
	_show_main_menu()

func _show_solo_menu() -> void:
	_clear_menu_screen("solo_menu")
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := _create_menu_panel(Vector2(600, 520))
	center.add_child(panel)
	var root := _menu_panel_content(panel)
	_add_menu_heading(root, "SOLO", "Choose your experience")
	_add_menu_action(root, "SIMULATION", "Set up a flight scenario and build a spacecraft", _begin_simulation)
	_add_menu_action(root, "CAMPAIGN", "Manage a persistent space programme", _show_campaign_menu)
	_add_button(root, "BACK", _show_main_menu)

func _show_campaign_menu() -> void:
	_clear_menu_screen("campaign_menu")
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := _create_menu_panel(Vector2(600, 520))
	center.add_child(panel)
	var root := _menu_panel_content(panel)
	_add_menu_heading(root, "CAMPAIGN", "Persistent progress and saved spacecraft")
	var continue_button := _add_button(root, "CONTINUE", _continue_game)
	continue_button.disabled = _latest_save_slot() <= 0
	_add_menu_action(root, "NEW CAMPAIGN", "Start a new programme and design its first spacecraft", _begin_campaign)
	_add_menu_action(root, "LOAD CAMPAIGN", "Open saved campaigns and recovery history", _show_game_load)
	_add_button(root, "BACK", _show_solo_menu)

func _begin_campaign() -> void:
	game_mode = "Career"
	_begin_new_game()

func _begin_simulation() -> void:
	game_mode = "Simulator"
	_begin_new_game()

func _show_multiplayer_mode_menu() -> void:
	_clear_menu_screen("multiplayer_menu")
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := _create_menu_panel(Vector2(680, 680))
	center.add_child(panel)
	var panel_content := _menu_panel_content(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel_content.add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	scroll.add_child(root)
	_add_menu_heading(root, "MULTIPLAYER", "Choose a mode, then host or join")
	var mode_groups := [
		{"title": "VERSUS", "ids": [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING, MultiplayerGameModes.ASYMMETRIC]},
		{"title": "CO-OP", "ids": [MultiplayerGameModes.COOP_CAMPAIGN, MultiplayerGameModes.CHALLENGE_COOP]}
	]
	for group in mode_groups:
		var group_heading := Label.new()
		group_heading.text = str(group.title)
		group_heading.add_theme_font_size_override("font_size", 15)
		group_heading.add_theme_color_override("font_color", Color(0.48, 0.72, 0.9))
		root.add_child(group_heading)
		for option in MultiplayerGameModes.mode_options():
			var mode_id := str(option.id)
			if mode_id not in group.ids:
				continue
			_add_menu_action(root, str(option.label).to_upper(), str(option.description), func(): _show_multiplayer_mode_lobby(mode_id))
	_add_button(root, "BACK", _show_main_menu)

func _show_multiplayer_mode_lobby(mode_id: String) -> void:
	network_game_mode = mode_id
	_clear_menu_screen("multiplayer_lobbies")
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := _create_menu_panel(Vector2(1180, 760))
	center.add_child(panel)
	var root := _menu_panel_content(panel)
	var header := HBoxContainer.new()
	root.add_child(header)
	var heading := Label.new()
	heading.text = MultiplayerGameModes.mode_label(mode_id).to_upper()
	heading.add_theme_font_size_override("font_size", 28)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	_add_button(header, "BACK", _show_multiplayer_mode_menu)
	var description := Label.new()
	description.text = "Choose an available public lobby, enter a private join code, or host a new session."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color", Color(0.62, 0.74, 0.86))
	root.add_child(description)
	var stacked_columns := get_viewport_rect().size.x < 930.0
	var columns: BoxContainer = VBoxContainer.new() if stacked_columns else HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 14)
	root.add_child(columns)
	var list_panel := PanelContainer.new()
	list_panel.custom_minimum_size = Vector2(0, 300) if stacked_columns else Vector2(430, 0)
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(list_panel)
	var list_margin := MarginContainer.new()
	list_margin.add_theme_constant_override("margin_left", 12)
	list_margin.add_theme_constant_override("margin_right", 12)
	list_margin.add_theme_constant_override("margin_top", 12)
	list_margin.add_theme_constant_override("margin_bottom", 12)
	list_panel.add_child(list_margin)
	var list_layout := VBoxContainer.new()
	list_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_layout.add_theme_constant_override("separation", 8)
	list_margin.add_child(list_layout)
	var list_heading := Label.new()
	list_heading.text = "PUBLIC AVAILABLE GAMES"
	list_heading.add_theme_font_size_override("font_size", 17)
	list_layout.add_child(list_heading)
	var lobby_scroll := ScrollContainer.new()
	lobby_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lobby_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_layout.add_child(lobby_scroll)
	var lobby_list := VBoxContainer.new()
	lobby_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_list.add_theme_constant_override("separation", 6)
	lobby_scroll.add_child(lobby_list)
	var refresh_button := Button.new()
	refresh_button.text = "REFRESH PUBLIC GAMES"
	list_layout.add_child(refresh_button)
	var info_panel := PanelContainer.new()
	info_panel.custom_minimum_size = Vector2(0, 390) if stacked_columns else Vector2(390, 0)
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(info_panel)
	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_left", 16)
	info_margin.add_theme_constant_override("margin_right", 16)
	info_margin.add_theme_constant_override("margin_top", 14)
	info_margin.add_theme_constant_override("margin_bottom", 14)
	info_panel.add_child(info_margin)
	var info_layout := VBoxContainer.new()
	info_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_layout.add_theme_constant_override("separation", 9)
	info_margin.add_child(info_layout)
	var info_heading := Label.new()
	info_heading.text = "LOBBY INFORMATION"
	info_heading.add_theme_font_size_override("font_size", 19)
	info_layout.add_child(info_heading)
	var info_status := Label.new()
	info_status.text = "Select a public lobby to view its available information."
	info_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_layout.add_child(info_status)
	var info_host := Label.new()
	info_layout.add_child(info_host)
	var info_players := Label.new()
	info_layout.add_child(info_players)
	var info_code := Label.new()
	info_layout.add_child(info_code)
	var info_settings := Label.new()
	info_settings.text = "Match settings will be displayed here when the host publishes them."
	info_settings.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_settings.add_theme_color_override("font_color", Color(0.58, 0.68, 0.8))
	info_layout.add_child(info_settings)
	var selected_lobby: Dictionary = {}
	var join_selected := Button.new()
	join_selected.text = "JOIN SELECTED GAME"
	join_selected.disabled = true
	join_selected.pressed.connect(func():
		if selected_lobby.is_empty():
			return
		_join_eos_session(str(selected_lobby.get("lobby_id", "")))
	)
	info_layout.add_spacer(false)
	info_layout.add_child(join_selected)
	var code_heading := Label.new()
	code_heading.text = "JOIN WITH CODE"
	info_layout.add_child(code_heading)
	var code_input := LineEdit.new()
	code_input.placeholder_text = "6-character private lobby code"
	code_input.max_length = 6
	code_input.text_changed.connect(func(value: String):
		var normalized := _normalize_eos_lobby_code(value)
		if value != normalized:
			code_input.text = normalized
			code_input.caret_column = normalized.length()
	)
	info_layout.add_child(code_input)
	var join_code_button := Button.new()
	join_code_button.text = "JOIN WITH CODE"
	join_code_button.pressed.connect(func(): _join_eos_session(code_input.text))
	info_layout.add_child(join_code_button)
	var host_button := Button.new()
	host_button.text = "HOST GAME"
	host_button.custom_minimum_size.y = 46
	host_button.pressed.connect(func(): _show_multiplayer_dialog_window(mode_id))
	info_layout.add_child(host_button)
	var refresh_lobbies := func() -> void:
		for child in lobby_list.get_children():
			child.queue_free()
		selected_lobby.clear()
		join_selected.disabled = true
		info_status.text = "Searching for public games..."
		info_host.text = ""
		info_players.text = ""
		info_code.text = ""
		var eos_multiplayer := _eos_multiplayer_service()
		if eos_multiplayer == null:
			info_status.text = "EOS multiplayer services are unavailable."
			return
		var bucket := "%s-%s" % [EOS_MULTIPLAYER_BUCKET_ID, mode_id]
		var lobbies: Array = await eos_multiplayer.call("list_public_lobbies_async", bucket)
		for lobby_data in lobbies:
			if not lobby_data is Dictionary:
				continue
			var lobby_id := str(lobby_data.get("lobby_id", ""))
			if lobby_id.is_empty():
				continue
			var max_members := maxi(0, int(lobby_data.get("max_members", 0)))
			var available_slots := maxi(0, int(lobby_data.get("available_slots", 0)))
			var player_count := maxi(0, max_members - available_slots)
			var lobby_attributes: Variant = lobby_data.get("attributes", [])
			var attribute_map: Dictionary = {}
			if lobby_attributes is Array:
				for attribute in lobby_attributes:
					if attribute is Dictionary:
						attribute_map[str(attribute.get("key", ""))] = attribute.get("value", "")
			var public_host_name := str(attribute_map.get("gravity_host_name", "Host"))
			var lobby_button := Button.new()
			lobby_button.text = "%s   •   %d/%d players" % [public_host_name, player_count, max_members]
			lobby_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lobby_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var lobby_pressed := func(data: Dictionary, attrs: Dictionary, host_name: String) -> void:
				selected_lobby = data.duplicate(true)
				var selected_max := maxi(0, int(data.get("max_members", 0)))
				var selected_available := maxi(0, int(data.get("available_slots", 0)))
				info_status.text = "PUBLIC LOBBY"
				info_host.text = "Host: %s" % host_name
				info_players.text = "Players: %d / %d" % [maxi(0, selected_max - selected_available), selected_max]
				info_code.text = "Lobby ID: %s" % str(data.get("lobby_id", ""))
				var settings_lines: Array[String] = []
				var setting_labels := {
					"gravity_game_mode": "Game mode",
					"gravity_preparation_seconds": "Preparation time",
					"gravity_challenge": "Challenge",
					"gravity_world_scale": "World scale",
					"gravity_build_budget": "Build budget",
					"gravity_max_stages": "Maximum stages",
					"gravity_max_mass_kg": "Maximum vehicle mass"
				}
				for attribute_key in setting_labels:
					if attrs.has(attribute_key):
						var value := str(attrs[attribute_key])
						if attribute_key == "gravity_game_mode":
							value = MultiplayerGameModes.mode_label(value)
						settings_lines.append("%s: %s" % [str(setting_labels[attribute_key]), value])
				if settings_lines.is_empty():
					info_settings.text = "The host has not published the lobby settings yet."
				else:
					info_settings.text = "MATCH SETTINGS\n" + "\n".join(settings_lines)
				join_selected.disabled = selected_available <= 0
			lobby_button.pressed.connect(lobby_pressed.bind(lobby_data, attribute_map, public_host_name))
			lobby_list.add_child(lobby_button)
		info_status.text = "%d public game(s) found." % lobby_list.get_child_count()
		if lobby_list.get_child_count() == 0:
			var empty_label := Label.new()
			empty_label.text = "No public games are currently available."
			empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lobby_list.add_child(empty_label)
	refresh_button.pressed.connect(func(): refresh_lobbies.call())
	refresh_lobbies.call()

func _show_network_wait_screen() -> void:
	_clear_menu_screen("network_waiting")
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 18)
	root.add_theme_constant_override("margin_left", 48)
	root.add_theme_constant_override("margin_right", 48)
	root.add_theme_constant_override("margin_top", 36)
	root.add_theme_constant_override("margin_bottom", 36)
	add_child(root)
	var heading := Label.new()
	heading.text = "MULTIPLAYER LOBBY"
	heading.add_theme_font_size_override("font_size", 34)
	root.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = MultiplayerGameModes.mode_label(network_game_mode) + "  •  " + ("HOST" if network_role == "host" else "PLAYER")
	subtitle.add_theme_font_size_override("font_size", 18)
	root.add_child(subtitle)
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 10)
	root.add_child(code_row)
	var code_label := Label.new()
	code_label.name = "NetworkWaitingCode"
	code_label.text = "LOBBY CODE  " + (network_lobby_code if not network_lobby_code.is_empty() else "CONNECTING...")
	code_label.add_theme_font_size_override("font_size", 24)
	code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_row.add_child(code_label)
	var status := Label.new()
	status.name = "NetworkWaitingStatus"
	status.text = "Waiting for players and host approval..."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(status)
	var settings_label := Label.new()
	settings_label.name = "NetworkWaitingSettings"
	settings_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings_label.add_theme_font_size_override("font_size", 16)
	root.add_child(settings_label)
	var roster := RichTextLabel.new()
	roster.name = "NetworkWaitingRoster"
	roster.fit_content = false
	roster.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster.add_theme_font_size_override("normal_font_size", 19)
	root.add_child(roster)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	root.add_child(actions)
	var test_button := Button.new()
	test_button.text = "TEST ROCKET"
	test_button.custom_minimum_size = Vector2(220, 56)
	test_button.pressed.connect(_enter_network_flight)
	actions.add_child(test_button)
	var leave_button := Button.new()
	leave_button.text = "LEAVE LOBBY"
	leave_button.custom_minimum_size = Vector2(180, 56)
	leave_button.pressed.connect(func():
		_leave_network_session()
		_build_menu()
	)
	actions.add_child(leave_button)
	_refresh_network_wait_screen()

func _refresh_network_wait_screen() -> void:
	var code_label := find_child("NetworkWaitingCode", true, false) as Label
	if is_instance_valid(code_label):
		code_label.text = "LOBBY CODE  " + (network_lobby_code if not network_lobby_code.is_empty() else "CONNECTING...")
	var status := find_child("NetworkWaitingStatus", true, false) as Label
	if is_instance_valid(status):
		status.text = "HOSTING LOBBY" if network_role == "host" else ("CONNECTED TO LOBBY" if network_role == "client" else "CONNECTING...")
	var settings_label := find_child("NetworkWaitingSettings", true, false) as Label
	if is_instance_valid(settings_label):
		settings_label.text = "PREPARATION: %.0f SEC   •   BUILD BUDGET: %.0f   •   MAX STAGES: %d   •   MAX MASS: %.0f KG   •   WORLD SCALE: %s" % [network_preparation_seconds, network_build_budget, network_max_stages, network_max_mass_kg, network_world_scale]
	var roster := find_child("NetworkWaitingRoster", true, false) as RichTextLabel
	if not is_instance_valid(roster):
		return
	roster.clear()
	var entries := _build_network_player_roster()
	if entries.is_empty():
		roster.append_text("Waiting for players to connect...")
		return
	for product_user_id in entries:
		var entry: Dictionary = entries[product_user_id]
		roster.append_text("%s    %s\n" % [str(entry.get("username", "Player")), str(entry.get("status", "CONNECTED"))])

func _enter_network_flight() -> void:
	if network_role.is_empty() or mode == "flight":
		return
	if network_role == "host":
		game_mode = "Sandbox"
		career_enabled = false
		if rocket_design.is_empty():
			rocket_design = RocketDesign.create_default()
	_start_flight(false)
	if network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS and is_instance_valid(sim):
		var design_errors := RocketDesign.multiplayer_validation_errors(sim.launch_design, network_build_budget, network_max_stages, network_max_mass_kg, network_max_weapons)
		if not design_errors.is_empty():
			_set_network_status("ROCKET DOES NOT MEET MULTIPLAYER RULES: %s" % str(design_errors[0]))
			return
	if network_role == "host":
		network_host_vehicle_name = str(sim.vehicle_name)
		for peer_key in network_authorized_peer_ids.keys():
			var peer_id := int(peer_key)
			if not bool(network_peer_flight_ready.get(peer_id, false)):
				continue
			var account: Dictionary = network_peer_accounts.get(peer_id, {})
			var product_user_id := str(account.get("product_user_id", ""))
			if not _restore_network_player_slot(peer_id, product_user_id) and not _spawn_network_player_vehicle(peer_id):
				_reject_network_peer(peer_id)
				continue
			_send_network_snapshot(peer_id)
			_send_network_match_config(peer_id)
		_broadcast_network_match_state()
	elif network_role in ["client", "joining"]:
		rpc_id(1, "_network_request_initial_state")

@rpc("any_peer", "call_remote", "reliable")
func _network_request_initial_state() -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if network_role != "host" or sender_id == 0 or not network_authorized_peer_ids.has(sender_id):
		return
	network_peer_flight_ready[sender_id] = true
	if not is_instance_valid(sim):
		return
	var account: Dictionary = network_peer_accounts.get(sender_id, {})
	var product_user_id := str(account.get("product_user_id", ""))
	var phase := str(network_match.get("phase", "waiting"))
	var reconnecting_existing_slot := not product_user_id.is_empty() and network_player_roster.has(product_user_id)
	if phase in ["waiting", "preparing"] or reconnecting_existing_slot:
		if not _restore_network_player_slot(sender_id, product_user_id) and not _spawn_network_player_vehicle(sender_id):
			_reject_network_peer(sender_id)
			return
	_send_network_snapshot(sender_id)
	_send_network_match_config(sender_id)
	_broadcast_network_match_state()

func _clear_menu_screen(next_mode: String) -> void:
	mode = next_mode
	for child in get_children():
		child.hide()
		child.queue_free()
	var bg := MenuBackdrop.new()
	bg.name = "MenuBackdrop"
	add_child(bg)

func _create_menu_panel(minimum_size: Vector2) -> PanelContainer:
	var viewport_size := get_viewport_rect().size
	var horizontal_margin := 28.0 if viewport_size.x < 1000.0 else 48.0
	var vertical_margin := 20.0 if viewport_size.y < 700.0 else 36.0
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(
		minf(minimum_size.x, maxf(280.0, viewport_size.x - horizontal_margin * 2.0)),
		minf(minimum_size.y, maxf(220.0, viewport_size.y - vertical_margin * 2.0))
	)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.name = "MenuContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	return panel

func _menu_panel_content(panel: PanelContainer) -> VBoxContainer:
	var margin := panel.get_child(0) as MarginContainer
	return margin.get_child(0) as VBoxContainer

func _add_menu_heading(parent: VBoxContainer, heading_text: String, subtitle_text: String) -> void:
	var heading := Label.new()
	heading.text = heading_text
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
	parent.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = subtitle_text
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.56, 0.70, 0.82))
	parent.add_child(subtitle)
func _add_menu_action(parent: VBoxContainer, title: String, description: String, callback: Callable) -> void:
	var action := VBoxContainer.new()
	action.add_theme_constant_override("separation", 4)
	parent.add_child(action)
	var button := Button.new()
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 16)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(callback)
	action.add_child(button)
	if not description.is_empty():
		var detail := Label.new()
		detail.text = description
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_theme_font_size_override("font_size", 12)
		detail.add_theme_color_override("font_color", Color(0.62, 0.68, 0.72))
		action.add_child(detail)

func _show_vehicle_editor() -> void:
	for child in get_children():
		if child == sim or child == hud_root:
			child.visible = false
			child.set_process(false)
			child.set_physics_process(false)
		else:
			child.queue_free()
	mode = "editor"
	_show_vehicle_component_editor(0)


func _show_vehicle_component_editor(stage_index: int) -> void:
	if is_instance_valid(active_builder):
		active_builder.free()
		active_builder = null
	if stage_index < 0 or stage_index >= rocket_design.get("stages", []).size():
		return
	var builder := RocketBuilder.new()
	builder.name = "RocketBuilder"
	active_builder = builder
	builder.tree_exited.connect(func():
		if active_builder == builder:
			active_builder = null
	)
	var builder_constraints := _network_build_constraints() if not pending_network_host_transport.is_empty() and network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS else {}
	builder.configure(rocket_design, stage_index, builder_constraints)
	builder.design_changed.connect(func(updated_design: Dictionary):
		rocket_design = updated_design.duplicate(true)
		_update_design_stats()
	)
	builder.save_requested.connect(_save_rocket_design)
	builder.load_requested.connect(_load_rocket_design)
	builder.payload_edit_requested.connect(_show_payload_editor)
	builder.launch_requested.connect(func():
		if is_instance_valid(active_builder):
			active_builder.queue_free()
			active_builder = null
		_launch_designed_vehicle()
	)
	builder.back_requested.connect(func():
		if is_instance_valid(active_builder):
			active_builder.queue_free()
			active_builder = null
		_show_new_game_setup()
	)
	builder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(builder)

func _begin_new_game_for_network(transport: String, port: int, bind_address: String) -> void:
	_begin_new_game()
	pending_network_host_transport = transport
	pending_network_host_port = port
	pending_network_host_bind_address = bind_address

func _start_pending_network_host() -> void:
	if pending_network_host_transport.is_empty():
		return
	var host_transport := pending_network_host_transport
	var host_port := pending_network_host_port
	var host_address := pending_network_host_bind_address
	pending_network_host_transport = ""
	pending_network_host_port = 24565
	pending_network_host_bind_address = "127.0.0.1"
	if host_transport == "eos":
		_host_eos_session()
	elif host_transport == "lan":
		_start_lan_host(host_port, host_address)


func _duplicate_stage(stage_index: int) -> void:
	if stage_index < 0 or stage_index >= rocket_design["stages"].size():
		return
	var duplicate: Dictionary = rocket_design["stages"][stage_index].duplicate(true)
	rocket_design["stages"].insert(stage_index + 1, duplicate)
	_show_vehicle_editor()


func _show_payload_editor() -> void:
	var visual: Dictionary = rocket_design.get("payload_visual", {}).duplicate(true)
	var visual_type := str(visual.get("visual_type", rocket_design.get("payload_type", "probe")))
	if not ["probe", "crew", "satellite", "cargo"].has(visual_type):
		visual_type = "probe"
	var window := Window.new()
	window.title = "EDIT PAYLOAD APPEARANCE"
	window.size = Vector2i(560, 440)
	window.min_size = Vector2i(480, 390)
	window.transient = true
	window.exclusive = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	window.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	margin.add_child(content)
	var intro := Label.new()
	intro.text = "Change the payload silhouette independently of its physical mass."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(intro)
	var type_row := HBoxContainer.new()
	var type_label := Label.new()
	type_label.text = "Payload shape"
	type_label.custom_minimum_size.x = 150
	type_row.add_child(type_label)
	var type_selector := OptionButton.new()
	type_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option in ["probe", "crew", "satellite", "cargo"]:
		type_selector.add_item(option.capitalize())
		type_selector.set_item_metadata(type_selector.item_count - 1, option)
	var selected_type_index := ["probe", "crew", "satellite", "cargo"].find(visual_type)
	type_selector.select(maxi(0, selected_type_index))
	type_row.add_child(type_selector)
	content.add_child(type_row)
	var color: Variant = visual.get("visual_color_rgb", [0.82, 0.87, 0.93])
	if not color is Array or color.size() != 3:
		color = [0.82, 0.87, 0.93]
	var fields := [
		{"key": "visual_width_factor", "label": "Width multiplier", "step": 0.05, "minimum": 0.25, "maximum": 4.0, "default_value": float(visual.get("visual_width_factor", 1.0))},
		{"key": "visual_height_factor", "label": "Height multiplier", "step": 0.05, "minimum": 0.25, "maximum": 4.0, "default_value": float(visual.get("visual_height_factor", 1.0))},
		{"key": "visual_color_r", "label": "Body colour · red", "step": 0.01, "minimum": 0.0, "maximum": 1.0, "default_value": float(color[0])},
		{"key": "visual_color_g", "label": "Body colour · green", "step": 0.01, "minimum": 0.0, "maximum": 1.0, "default_value": float(color[1])},
		{"key": "visual_color_b", "label": "Body colour · blue", "step": 0.01, "minimum": 0.0, "maximum": 1.0, "default_value": float(color[2])}
	]
	var inputs: Dictionary = {}
	for field in fields:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = str(field.label)
		label.custom_minimum_size.x = 150
		row.add_child(label)
		var input := SpinBox.new()
		input.min_value = float(field.minimum)
		input.max_value = float(field.maximum)
		input.step = float(field.step)
		input.value = float(field.default_value)
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		input.tooltip_text = str(field.key)
		row.add_child(input)
		_attach_numeric_slider(input)
		content.add_child(row)
		inputs[str(field.key)] = input
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(buttons)
	var cancel_button := Button.new()
	cancel_button.text = "CANCEL"
	cancel_button.pressed.connect(window.queue_free)
	buttons.add_child(cancel_button)
	var apply_button := Button.new()
	apply_button.text = "APPLY"
	apply_button.pressed.connect(func():
		var values: Dictionary = {"visual_type": str(type_selector.get_item_metadata(type_selector.selected))}
		for key in inputs:
			values[key] = inputs[key].value
		_apply_payload_editor_values(values)
		window.queue_free()
	)
	buttons.add_child(apply_button)
	window.popup_centered()

func _apply_payload_editor_values(values: Dictionary) -> void:
	var visual: Dictionary = rocket_design.get("payload_visual", {}).duplicate(true)
	var visual_type := str(values.get("visual_type", visual.get("visual_type", rocket_design.get("payload_type", "probe"))))
	if not ["probe", "crew", "satellite", "cargo"].has(visual_type):
		return
	visual["visual_type"] = visual_type
	for key in ["visual_width_factor", "visual_height_factor"]:
		if values.has(key):
			visual[key] = clampf(float(values[key]), 0.25, 4.0)
	var color: Variant = visual.get("visual_color_rgb", [0.82, 0.87, 0.93])
	if not color is Array or color.size() != 3:
		color = [0.82, 0.87, 0.93]
	color = color.duplicate()
	for channel in range(3):
		var key: String = ["visual_color_r", "visual_color_g", "visual_color_b"][channel]
		if values.has(key):
			color[channel] = clampf(float(values[key]), 0.0, 1.0)
	visual["visual_color_rgb"] = color
	rocket_design["payload_visual"] = visual
	if is_instance_valid(active_builder) and active_builder is RocketBuilder:
		active_builder.design = rocket_design.duplicate(true)
		active_builder._changed()
	_update_design_stats()


func _show_booster_editor(stage_index: int) -> void:
	if stage_index < 0 or stage_index >= rocket_design.get("stages", []).size():
		return
	var window := Window.new()
	window.title = "STAGE %02d BOOSTER MODULES" % (stage_index + 1)
	window.size = Vector2i(520, 390)
	window.min_size = Vector2i(440, 300)
	window.transient = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	window.add_child(layout)
	var stage: Dictionary = rocket_design["stages"][stage_index]
	var boosters: Array = stage.get("boosters", [])
	var heading := Label.new()
	heading.text = "ATTACHED PAIRS  •  %d" % boosters.size()
	layout.add_child(heading)
	var entries_scroll := ScrollContainer.new()
	entries_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	entries_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(entries_scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries_scroll.add_child(entries)
	for booster_index in range(boosters.size()):
		var booster_entry: Dictionary = boosters[booster_index]
		var definition := RocketDesign.booster_definition_for_entry(booster_entry)
		var row := HBoxContainer.new()
		var details := Label.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.text = "%s  •  %.0f t dry  •  %.0f t propellant  •  %.2f MN thrust" % [
			str(definition.get("label", booster_entry.get("id", "Unknown booster"))),
			RocketDesign.stage_booster_stats({"boosters": [booster_entry]}).dry_mass / 1000.0,
			RocketDesign.stage_booster_stats({"boosters": [booster_entry]}).fuel_capacity / 1000.0,
			RocketDesign.stage_booster_stats({"boosters": [booster_entry]}).thrust / 1000000.0
		]
		row.add_child(details)
		var remove_button := Button.new()
		remove_button.text = "REMOVE"
		remove_button.pressed.connect(func():
			RocketDesign.remove_booster_pair(rocket_design, stage_index, booster_index)
			_update_design_stats()
			window.queue_free()
			_show_booster_editor(stage_index)
		)
		row.add_child(remove_button)
		entries.add_child(row)
	var add_row := HBoxContainer.new()
	var booster_selector := OptionButton.new()
	booster_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var options := RocketDesign.booster_options()
	for option in options:
		booster_selector.add_item(str(option.get("label", option.get("id", "Booster"))))
		booster_selector.set_item_metadata(booster_selector.item_count - 1, str(option.get("id", "")))
	if booster_selector.item_count > 0:
		booster_selector.select(0)
	add_row.add_child(booster_selector)
	var add_button := Button.new()
	add_button.text = "ADD PAIR"
	add_button.disabled = options.is_empty()
	add_button.pressed.connect(func():
		if RocketDesign.add_booster_pair(rocket_design, stage_index, str(booster_selector.get_selected_metadata())):
			_update_design_stats()
			window.queue_free()
			_show_booster_editor(stage_index)
	)
	add_row.add_child(add_button)
	layout.add_child(add_row)
	_add_button(layout, "CLOSE", func(): window.queue_free())
	window.popup_centered()

func _show_stage_editor(stage_index: int) -> void:
	if stage_index < 0 or stage_index >= rocket_design["stages"].size():
		return
	var stage: Dictionary = rocket_design["stages"][stage_index].duplicate(true)
	var dialog := ConfirmationDialog.new()
	dialog.title = "EDIT STAGE %02d" % (stage_index + 1)
	dialog.dialog_text = "Physical values are per engine. Visual factors change the workshop and flight model."
	var screen_size := get_viewport_rect().size
	dialog.min_size = Vector2i(mini(520, screen_size.x - 40), mini(480, screen_size.y - 80))
	var content_scroll := ScrollContainer.new()
	content_scroll.custom_minimum_size = Vector2(0, mini(390, screen_size.y - 190))
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(content_scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_scroll.add_child(content)
	var name_row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = "Stage name"
	name_label.custom_minimum_size.x = 220
	name_row.add_child(name_label)
	var name_input := LineEdit.new()
	name_input.text = str(stage.get("name", "CUSTOM STAGE"))
	name_input.placeholder_text = "Stage name"
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.tooltip_text = "stage_name"
	name_row.add_child(name_input)
	content.add_child(name_row)
	var layout_row := HBoxContainer.new()
	var layout_label := Label.new()
	layout_label.text = "Engine arrangement"
	layout_label.custom_minimum_size.x = 220
	layout_row.add_child(layout_label)
	var engine_layout_selector := OptionButton.new()
	var engine_layout := str(stage.get("engine_layout", "linear"))
	if not ["linear", "cluster", "radial"].has(engine_layout):
		engine_layout = "linear"
	for layout_option in ["linear", "cluster", "radial"]:
		engine_layout_selector.add_item(layout_option.capitalize())
		engine_layout_selector.set_item_metadata(engine_layout_selector.item_count - 1, layout_option)
	engine_layout_selector.select(["linear", "cluster", "radial"].find(engine_layout))
	layout_row.add_child(engine_layout_selector)
	content.add_child(layout_row)
	var default_color := [0.35, 0.57, 0.71] if stage_index % 2 == 0 else [0.43, 0.63, 0.75]
	var stage_color: Variant = stage.get("visual_color_rgb", default_color)
	if not stage_color is Array or stage_color.size() != 3:
		stage_color = default_color
	var fields := [
		{"key": "dry_mass", "label": "Dry mass (kg)", "step": 1.0},
		{"key": "fuel_capacity", "label": "Propellant capacity (kg)", "step": 1.0},
		{"key": "thrust", "label": "Sea-level thrust per engine (N)", "step": 100.0},
		{"key": "vacuum_thrust", "label": "Vacuum thrust per engine (N)", "step": 100.0},
		{"key": "flow", "label": "Fuel flow per engine (kg/s)", "step": 0.1},
		{"key": "visual_length_factor", "label": "Visual length multiplier", "step": 0.05, "minimum": 0.25, "maximum": 100.0},
		{"key": "visual_diameter_factor", "label": "Visual diameter multiplier", "step": 0.05, "minimum": 0.25, "maximum": 100.0},
		{"key": "visual_color_r", "label": "Body colour · red", "step": 0.01, "minimum": 0.0, "maximum": 1.0, "default_value": float(stage_color[0])},
		{"key": "visual_color_g", "label": "Body colour · green", "step": 0.01, "minimum": 0.0, "maximum": 1.0, "default_value": float(stage_color[1])},
		{"key": "visual_color_b", "label": "Body colour · blue", "step": 0.01, "minimum": 0.0, "maximum": 1.0, "default_value": float(stage_color[2])}
	]
	var inputs: Dictionary = {}
	for field in fields:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = str(field.label)
		label.custom_minimum_size.x = 220
		row.add_child(label)
		var input := SpinBox.new()
		input.min_value = float(field.get("minimum", 0.001))
		input.max_value = float(field.get("maximum", 1.0e300))
		input.step = float(field.step)
		input.value = float(field.get("default_value", stage.get(str(field.key), 1.0)))
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		input.tooltip_text = str(field.key)
		row.add_child(input)
		_attach_numeric_slider(input)
		content.add_child(row)
		inputs[str(field.key)] = input
	dialog.get_ok_button().text = "APPLY"
	dialog.get_cancel_button().text = "CANCEL"
	dialog.confirmed.connect(func():
		var values: Dictionary = {"name": name_input.text.strip_edges(), "engine_layout": str(engine_layout_selector.get_item_metadata(engine_layout_selector.selected))}
		for key in inputs:
			values[key] = inputs[key].value
		_apply_stage_editor_values(stage_index, values)
		dialog.queue_free()
	)
	dialog.canceled.connect(func():
		dialog.queue_free()
	)
	dialog.close_requested.connect(func():
		dialog.queue_free()
	)
	add_child(dialog)
	if is_inside_tree():
		dialog.popup_centered()

func _apply_stage_editor_values(stage_index: int, values: Dictionary) -> void:
	if stage_index < 0 or stage_index >= rocket_design["stages"].size():
		return
	var updated_stage: Dictionary = rocket_design["stages"][stage_index].duplicate(true)
	if values.has("name"):
		var stage_name := str(values["name"]).strip_edges()
		updated_stage["name"] = stage_name if not stage_name.is_empty() else "CUSTOM STAGE"
	if values.has("engine_layout"):
		updated_stage["engine_layout"] = str(values["engine_layout"])
	for key in ["dry_mass", "fuel_capacity", "thrust", "vacuum_thrust", "flow", "visual_length_factor", "visual_diameter_factor"]:
		if values.has(key):
			updated_stage[key] = float(values[key])
	var color_keys := ["visual_color_r", "visual_color_g", "visual_color_b"]
	var has_color_value := false
	var color: Variant = updated_stage.get("visual_color_rgb", [0.35, 0.57, 0.71] if stage_index % 2 == 0 else [0.43, 0.63, 0.75])
	if not color is Array or color.size() != 3:
		color = [0.35, 0.57, 0.71] if stage_index % 2 == 0 else [0.43, 0.63, 0.75]
	color = color.duplicate()
	for channel in range(color_keys.size()):
		if values.has(color_keys[channel]):
			color[channel] = clampf(float(values[color_keys[channel]]), 0.0, 1.0)
			has_color_value = true
	if has_color_value:
		updated_stage["visual_color_rgb"] = color
	rocket_design["stages"][stage_index] = updated_stage
	_update_design_stats()


func _update_design_stats() -> void:
	if not is_instance_valid(design_stats_label) or not is_instance_valid(design_error_label):
		return
	var errors := RocketDesign.validation_errors(rocket_design)
	var total_mass := RocketDesign.total_initial_mass(rocket_design)
	var delta_v := RocketDesign.total_delta_v(rocket_design)
	var stages: Array = rocket_design["stages"]
	var first: Dictionary = stages[0]
	var initial_twr := RocketDesign.stage_total_thrust(first) / maxf(1.0, total_mass * 9.80665)
	var engine_report := PackedStringArray()
	for i in range(stages.size()):
		var stage: Dictionary = stages[i]
		var sea_isp := RocketDesign.stage_specific_impulse(stage, false)
		var vacuum_isp := RocketDesign.stage_specific_impulse(stage, true)
		var ignition_mass := RocketDesign.stage_ignition_mass(rocket_design, i)
		var stage_thrust := RocketDesign.stage_total_thrust(stage, i != 0)
		var stage_twr := stage_thrust / maxf(1.0, ignition_mass * 9.80665)
		engine_report.append("STAGE %d  •  Isp %.0f / %.0f s  •  TWR %.2f" % [i + 1, sea_isp, vacuum_isp, stage_twr])
	design_stats_label.text = "INITIAL MASS\n%.1f tonnes\n\nIDEAL ΔV\n%.2f km/s\n\nPAD TWR\n%.2f\n\n%s" % [total_mass / 1000.0, delta_v / 1000.0, initial_twr, "\n".join(engine_report)]
	design_error_label.text = "\n".join(errors) if not errors.is_empty() else "DESIGN VALID"
	if is_instance_valid(design_preview):
		design_preview.design = rocket_design
		design_preview.queue_redraw()

func _design_library_directory() -> String:
	return "user://rocket_designs"


func _design_library_files() -> PackedStringArray:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_design_library_directory()))
	var files := PackedStringArray()
	var directory := DirAccess.open(_design_library_directory())
	if directory == null:
		return files
	directory.list_dir_begin()
	var filename := directory.get_next()
	while not filename.is_empty():
		if not directory.current_is_dir() and filename.get_extension().to_lower() == "json":
			files.append(filename)
		filename = directory.get_next()
	directory.list_dir_end()
	files.sort()
	if files.is_empty() and FileAccess.file_exists("user://rocket_design.json"):
		var legacy_file := FileAccess.open("user://rocket_design.json", FileAccess.READ)
		if legacy_file != null:
			var legacy_design: Variant = JSON.parse_string(legacy_file.get_as_text())
			legacy_file.close()
			if legacy_design is Dictionary and RocketDesign.validation_errors(legacy_design).is_empty():
				var legacy_name := str(legacy_design.get("name", "Imported Design"))
				var safe_name := legacy_name.to_lower().replace(" ", "_")
				var safe_chars := ""
				for character in safe_name:
					if character.is_valid_identifier() or character in ["-", "_"]:
						safe_chars += character
				if safe_chars.is_empty():
					safe_chars = "imported_design"
				var migrated := FileAccess.open("%s/%s.json" % [_design_library_directory(), safe_chars], FileAccess.WRITE)
				if migrated != null:
					migrated.store_string(JSON.stringify(legacy_design, "\t"))
					migrated.close()
					files.append("%s.json" % safe_chars)
	return files


func _save_rocket_design() -> void:
	var errors := RocketDesign.validation_errors(rocket_design)
	if not errors.is_empty():
		_update_design_stats()
		return
	var window := Window.new()
	window.title = "SAVE VEHICLE DESIGN"
	window.size = Vector2i(520, 190)
	window.min_size = Vector2i(440, 170)
	window.transient = true
	window.exclusive = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 10)
	layout.add_theme_constant_override("margin_left", 16)
	layout.add_theme_constant_override("margin_right", 16)
	layout.add_theme_constant_override("margin_top", 14)
	layout.add_theme_constant_override("margin_bottom", 14)
	window.add_child(layout)
	var name_input := LineEdit.new()
	name_input.text = str(rocket_design.get("name", "Custom Vehicle"))
	name_input.placeholder_text = "Design name"
	layout.add_child(name_input)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	layout.add_child(actions)
	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.pressed.connect(window.queue_free)
	actions.add_child(cancel)
	var save := Button.new()
	save.text = "SAVE TO LIBRARY"
	save.pressed.connect(func():
		var design_name := name_input.text.strip_edges()
		if design_name.is_empty():
			return
		var safe_name := design_name.to_lower().replace(" ", "_")
		var safe_chars := ""
		for character in safe_name:
			if character.is_valid_identifier() or character in ["-", "_"]:
				safe_chars += character
		if safe_chars.is_empty():
			return
		var saved_design := rocket_design.duplicate(true)
		saved_design["name"] = design_name
		var path := "%s/%s.json" % [_design_library_directory(), safe_chars]
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return
		file.store_string(JSON.stringify(saved_design, "\t"))
		file.close()
		rocket_design = saved_design
		if is_instance_valid(active_builder) and active_builder is RocketBuilder:
			active_builder.load_design(saved_design)
		if is_instance_valid(design_error_label):
			design_error_label.text = "DESIGN SAVED TO LIBRARY"
		window.queue_free()
	)
	actions.add_child(save)
	window.popup_centered()


func _load_rocket_design() -> void:
	var files := _design_library_files()
	if files.is_empty():
		if is_instance_valid(design_error_label):
			design_error_label.text = "NO DESIGNS IN LIBRARY"
		return
	var window := Window.new()
	window.title = "ROCKET DESIGN LIBRARY"
	window.size = Vector2i(620, 420)
	window.min_size = Vector2i(500, 320)
	window.transient = true
	window.exclusive = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	window.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)
	var selector := OptionButton.new()
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for filename in files:
		var path := "%s/%s" % [_design_library_directory(), filename]
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if parsed is Dictionary and RocketDesign.validation_errors(parsed).is_empty():
			selector.add_item(str(parsed.get("name", filename.get_basename())))
			selector.set_item_metadata(selector.item_count - 1, filename)
	layout.add_child(selector)
	var info := Label.new()
	info.text = "Saved designs are stored locally and remain available between sessions."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(info)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	layout.add_child(actions)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(window.queue_free)
	actions.add_child(close)
	var delete := Button.new()
	delete.text = "DELETE"
	delete.disabled = selector.item_count == 0
	delete.pressed.connect(func():
		if selector.item_count == 0:
			return
		var filename := str(selector.get_item_metadata(selector.selected))
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%s" % [_design_library_directory(), filename]))
		window.queue_free()
		_load_rocket_design()
	)
	actions.add_child(delete)
	var load := Button.new()
	load.text = "LOAD DESIGN"
	load.disabled = selector.item_count == 0
	load.pressed.connect(func():
		if selector.item_count == 0:
			return
		var filename := str(selector.get_item_metadata(selector.selected))
		var path := "%s/%s" % [_design_library_directory(), filename]
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if parsed is Dictionary and RocketDesign.validation_errors(parsed).is_empty():
			rocket_design = parsed.duplicate(true)
			if is_instance_valid(active_builder) and active_builder is RocketBuilder:
				active_builder.load_design(rocket_design)
			else:
				_show_vehicle_editor()
			window.queue_free()
	)
	actions.add_child(load)
	window.popup_centered()

func _launch_designed_vehicle() -> void:
	var errors := RocketDesign.multiplayer_validation_errors(rocket_design, network_build_budget, network_max_stages, network_max_mass_kg, network_max_weapons) if not pending_network_host_transport.is_empty() and network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS else RocketDesign.validation_errors(rocket_design)
	if not errors.is_empty():
		_update_design_stats()
		return
	_start_flight()
	_start_pending_network_host()

func _begin_new_game() -> void:
	pending_network_host_transport = ""
	pending_network_host_port = 24565
	pending_network_host_bind_address = "127.0.0.1"
	discovery_state = SpaceDiscovery.new_campaign_state()
	funds = STARTING_FUNDS
	economy_last_sim_time = 0.0
	total_revenue_earned = 0.0
	total_operating_costs = 0.0
	mission_state = MissionSystem.new_state()
	orbited_body_names.clear()
	rocket_design = RocketDesign.create_blank()
	infinite_weightless_fuel = false
	new_game_slot = 1
	for slot in range(1, 9):
		if not _save_exists(slot):
			new_game_slot = slot
			break
	_show_new_game_setup()

func _confirm_new_game_slot() -> void:
	if _save_exists(new_game_slot):
		var confirmation := ConfirmationDialog.new()
		confirmation.title = "OVERWRITE SAVE?"
		confirmation.dialog_text = "SLOT %02d already contains a game. Starting here will replace that save. Its previous state will be kept in save history." % new_game_slot
		confirmation.ok_button_text = "OVERWRITE SLOT %02d" % new_game_slot
		confirmation.confirmed.connect(func():
			save_slot = new_game_slot
			_show_vehicle_editor()
		)
		add_child(confirmation)
		confirmation.popup_centered()
		return
	save_slot = new_game_slot
	_show_vehicle_editor()

func _show_new_game_setup() -> void:
	for child in get_children():
		child.queue_free()
	mode = "new_game_setup"
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.018, 0.035)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var screen_size := get_viewport_rect().size
	var setup_width := minf(560.0, maxf(280.0, screen_size.x - 48.0))
	var setup_height := minf(720.0, maxf(240.0, screen_size.y - 48.0))
	var setup_panel := _create_menu_panel(Vector2(setup_width, setup_height))
	center.add_child(setup_panel)
	var panel_root := _menu_panel_content(setup_panel)
	var setup_scroll := ScrollContainer.new()
	setup_scroll.custom_minimum_size = Vector2(maxf(240.0, setup_width - 48.0), maxf(200.0, setup_height - 48.0))
	setup_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	setup_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	setup_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	setup_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	panel_root.add_child(setup_scroll)
	var root := VBoxContainer.new()
	root.custom_minimum_size = Vector2(maxf(240.0, setup_width - 48.0), 0)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	setup_scroll.add_child(root)
	var heading := Label.new()
	heading.text = "NEW GAME SETUP"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	heading.add_theme_color_override("font_color", Color(0.78, 0.9, 1.0))
	root.add_child(heading)
	_add_setting_label(root, "SAVE SLOT")
	var slot_picker := OptionButton.new()
	for slot in range(1, 9):
		var slot_status := "EMPTY" if not _save_exists(slot) else "EXISTING SAVE  •  OVERWRITE"
		slot_picker.add_item("SLOT %02d  •  %s" % [slot, slot_status])
	slot_picker.select(new_game_slot - 1)
	slot_picker.item_selected.connect(func(index: int): new_game_slot = index + 1)
	root.add_child(slot_picker)
	_add_setting_label(root, "PHYSICS PRESET")
	var physics := OptionButton.new()
	for option in ["Arcade", "Standard", "Realistic", "Hardcore"]:
		physics.add_item(option)
	physics.select(["Arcade", "Standard", "Realistic", "Hardcore"].find(realism))
	physics.item_selected.connect(func(index: int): realism = physics.get_item_text(index))
	root.add_child(physics)
	_add_option_cards(physics, root, 4)
	_add_setting_label(root, "SOLAR SYSTEM SCALE")
	var scale := OptionButton.new()
	for option in ["Compressed", "Balanced", "Realistic distances"]:
		scale.add_item(option)
	scale.select(["Compressed", "Balanced", "Realistic distances"].find(world_scale))
	scale.item_selected.connect(func(index: int): world_scale = scale.get_item_text(index))
	root.add_child(scale)
	_add_option_cards(scale, root, 3)
	var scale_note := Label.new()
	scale_note.text = "Compressed: 10% of real orbital distances. Balanced: 35%. Realistic: 100%. Lower scales shorten orbital paths and orbital periods."
	scale_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scale_note.add_theme_color_override("font_color", Color(0.58, 0.68, 0.8))
	root.add_child(scale_note)
	_add_setting_label(root, "GAME MODE")
	var game_mode_selector := OptionButton.new()
	for option in ["Simulator", "Sandbox", "Career"]:
		game_mode_selector.add_item(option)
	game_mode_selector.select(maxi(0, ["Simulator", "Sandbox", "Career"].find(game_mode)))
	root.add_child(game_mode_selector)
	_add_option_cards(game_mode_selector, root, 3)
	var scenario_panel := VBoxContainer.new()
	scenario_panel.add_theme_constant_override("separation", 8)
	scenario_panel.visible = game_mode == "Simulator"
	root.add_child(scenario_panel)
	_add_setting_label(scenario_panel, "SIMULATOR START STATE")
	var scenario_note := Label.new()
	scenario_note.text = "Choose a modeled body and body-relative altitude and velocity. Positive radial speed points outward; positive tangential speed is prograde."
	scenario_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scenario_note.add_theme_color_override("font_color", Color(0.58, 0.68, 0.8))
	scenario_panel.add_child(scenario_note)
	var orbit_preview := OrbitPreviewControl.new()
	orbit_preview.custom_minimum_size = Vector2(setup_width - 32.0, 220.0)
	orbit_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scenario_panel.add_child(orbit_preview)
	var body_names := ScenarioLab.body_names()
	var body_selector := OptionButton.new()
	for body_name in body_names:
		body_selector.add_item(body_name)
		body_selector.set_item_metadata(body_selector.item_count - 1, body_name)
	var selected_body_index := body_names.find(str(simulator_scenario.get("body", "Earth")))
	body_selector.select(maxi(0, selected_body_index))
	scenario_panel.add_child(body_selector)
	_add_setting_label(scenario_panel, "STARTING ORBIT PRESET")
	var preset_selector := OptionButton.new()
	for preset_name in ScenarioLab.preset_names():
		preset_selector.add_item(preset_name)
	scenario_panel.add_child(preset_selector)
	var altitude_input := _add_scenario_spinbox(scenario_panel, "Altitude (km)", 0.0, 1000000000.0, 1.0, float(simulator_scenario.get("altitude_km", 200.0)))
	var radial_speed_input := _add_scenario_spinbox(scenario_panel, "Radial speed (m/s)", -100000000.0, 100000000.0, 1.0, float(simulator_scenario.get("radial_speed_m_s", 0.0)))
	var tangential_speed_input := _add_scenario_spinbox(scenario_panel, "Tangential speed (m/s)", -100000000.0, 100000000.0, 1.0, float(simulator_scenario.get("tangential_speed_m_s", 7784.0)))
	var scenario_preview := Label.new()
	scenario_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scenario_preview.add_theme_color_override("font_color", Color(0.7, 0.82, 0.95))
	scenario_panel.add_child(scenario_preview)
	var refresh_scenario_preview := func() -> void:
		var body_name := str(body_selector.get_item_metadata(body_selector.selected))
		var body_state := ScenarioLab.body_state(body_name)
		if body_state.is_empty():
			scenario_preview.text = "No ephemeris data is available for %s." % body_name
			return
		var state := ScenarioLab.create_state(body_state, altitude_input.value * 1000.0, radial_speed_input.value, tangential_speed_input.value)
		if not bool(state.get("valid", false)):
			scenario_preview.text = str(state.get("reason", "Invalid starting state."))
			return
		var orbit: Dictionary = state.orbit
		var classification := "BOUND ORBIT" if bool(orbit.get("bound", false)) else "UNBOUND TRAJECTORY"
		var periapsis := float(orbit.get("periapsis", 0.0))
		var apoapsis := float(orbit.get("apoapsis", 0.0))
		orbit_preview.set_orbit(
			bool(orbit.get("bound", false)),
			float(orbit.get("eccentricity", 0.0)),
			periapsis,
			apoapsis
		)
		if periapsis <= float(body_state.radius):
			classification = "BODY-INTERSECTING ORBIT" if bool(orbit.get("bound", false)) else "BODY-INTERSECTING ESCAPE"
		var circularisation := float(FlightComputer.circularisation_burn(
			state.relative_position, state.relative_velocity, true, FlightComputer.G * float(body_state.mass)
		).get("delta_v", 0.0))
		var vehicle_delta_v := RocketDesign.total_delta_v(rocket_design)
		var vehicle_delta_v_line := "Vehicle ideal Δv: %.2f km/s (before finite-burn and steering losses)" % (vehicle_delta_v / 1000.0) if vehicle_delta_v > 0.01 else "Vehicle Δv estimate: build a vehicle to see its ideal capability."
		var rendezvous_note := "\nA target craft starts 5 km ahead in a matching circular orbit." if preset_selector.get_item_text(preset_selector.selected) == "Rendezvous orbit" else ""
		scenario_preview.text = "%s  •  %s\nPeriapsis: %s   Apoapsis: %s\nIdeal impulsive Δv to circularize here: %.2f km/s\n%s%s" % [
			body_name,
			classification,
			_format_scenario_distance(periapsis),
			_format_scenario_distance(apoapsis) if bool(orbit.get("bound", false)) else "not bound",
			circularisation / 1000.0,
			vehicle_delta_v_line,
			rendezvous_note
		]
	var apply_starting_preset := func(preset_name: String) -> void:
		if preset_name == "Custom":
			refresh_scenario_preview.call()
			return
		var body_name := str(body_selector.get_item_metadata(body_selector.selected))
		var body_state := ScenarioLab.body_state(body_name)
		var state := ScenarioLab.create_preset_state(body_state, altitude_input.value * 1000.0, preset_name)
		if not bool(state.get("valid", false)):
			scenario_preview.text = str(state.get("reason", "Invalid starting-state preset."))
			return
		radial_speed_input.set_value_no_signal(float(state.relative_velocity.x))
		tangential_speed_input.set_value_no_signal(float(state.relative_velocity.y))
		refresh_scenario_preview.call()
	preset_selector.item_selected.connect(func(index: int):
		apply_starting_preset.call(preset_selector.get_item_text(index))
	)
	body_selector.item_selected.connect(func(index: int):
		if preset_selector.selected == 0:
			preset_selector.select(1)
		apply_starting_preset.call(preset_selector.get_item_text(preset_selector.selected))
	)
	altitude_input.value_changed.connect(func(_value: float):
		if preset_selector.selected != 0:
			apply_starting_preset.call(preset_selector.get_item_text(preset_selector.selected))
		else:
			refresh_scenario_preview.call()
	)
	var select_custom_preset := func(_value: float) -> void:
		if preset_selector.selected != 0:
			preset_selector.select(0)
		refresh_scenario_preview.call()
	radial_speed_input.value_changed.connect(select_custom_preset)
	tangential_speed_input.value_changed.connect(select_custom_preset)
	var saved_preset_index := ScenarioLab.preset_names().find(str(simulator_scenario.get("preset", "Custom")))
	preset_selector.select(maxi(0, saved_preset_index))
	if preset_selector.selected != 0:
		apply_starting_preset.call(preset_selector.get_item_text(preset_selector.selected))
	else:
		refresh_scenario_preview.call()
	game_mode_selector.item_selected.connect(func(index: int):
		scenario_panel.visible = game_mode_selector.get_item_text(index) == "Simulator"
	)
	var infinite_fuel := CheckButton.new()
	infinite_fuel.text = "Infinite propellant (fuel mass retained)"
	infinite_fuel.button_pressed = infinite_weightless_fuel
	infinite_fuel.toggled.connect(func(value: bool): infinite_weightless_fuel = value)
	root.add_child(infinite_fuel)
	var note := Label.new()
	note.text = "These choices are stored with this new save and remain separate from global game settings."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", Color(0.58, 0.68, 0.8))
	root.add_child(note)
	var continue_button := Button.new()
	continue_button.text = "CONTINUE TO ROCKET BUILDER"
	continue_button.custom_minimum_size = Vector2(0, 48)
	continue_button.add_theme_font_size_override("font_size", 15)
	continue_button.pressed.connect(func():
		game_mode = game_mode_selector.get_item_text(game_mode_selector.selected)
		career_enabled = game_mode == "Career"
		simulator_scenario = {
			"body": str(body_selector.get_item_metadata(body_selector.selected)),
			"altitude_km": altitude_input.value,
			"radial_speed_m_s": radial_speed_input.value,
			"tangential_speed_m_s": tangential_speed_input.value,
			"preset": preset_selector.get_item_text(preset_selector.selected),
			"rendezvous_target": preset_selector.get_item_text(preset_selector.selected) == "Rendezvous orbit"
		}
		_confirm_new_game_slot()
	)
	root.add_child(continue_button)
	_add_button(root, "BACK", _show_solo_menu)

func _save_exists(slot: int) -> bool:
	return FileAccess.file_exists("%s/slot_%02d.json" % [SAVE_DIR, slot])

func _latest_save_slot() -> int:
	var latest_slot := 0
	var latest_time := -1
	for slot in range(1, 9):
		var path := "%s/slot_%02d.json" % [SAVE_DIR, slot]
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if not (parsed is Dictionary):
			continue
		var modified := FileAccess.get_modified_time(path)
		if modified > latest_time:
			latest_time = modified
			latest_slot = slot
	return latest_slot

func _continue_game() -> void:
	save_slot = _latest_save_slot()
	if save_slot <= 0:
		_build_menu()
		return
	_start_flight(false)
	_load_game()

func _load_menu_slot(slot: int) -> void:
	save_slot = slot
	_start_flight(false)
	_load_game()

func _show_game_load() -> void:
	for child in get_children():
		child.queue_free()
	mode = "load_menu"
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.018, 0.035)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var load_panel := _create_menu_panel(Vector2(680, 700))
	center.add_child(load_panel)
	var layout := _menu_panel_content(load_panel)
	layout.add_theme_constant_override("separation", 12)
	var heading := Label.new()
	heading.text = "LOAD CAMPAIGN"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	layout.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(maxf(240.0, minf(620.0, get_viewport_rect().size.x - 96.0)), maxf(180.0, minf(560.0, get_viewport_rect().size.y - 260.0)))
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 7)
	scroll.add_child(root)
	for slot in range(1, 9):
		var path := "%s/slot_%02d.json" % [SAVE_DIR, slot]
		if FileAccess.file_exists(path):
			var file := FileAccess.open(path, FileAccess.READ)
			var parsed: Variant = null
			if file:
				parsed = JSON.parse_string(file.get_as_text())
				file.close()
			var slot_row := HBoxContainer.new()
			slot_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			root.add_child(slot_row)
			if parsed is Dictionary:
				var vehicle_count: int = 1
				var saved_vehicles: Variant = parsed.get("vehicles", [])
				if saved_vehicles is Array:
					vehicle_count = saved_vehicles.size()
				var saved_at := int(parsed.get("saved_at_unix", FileAccess.get_modified_time(path)))
				var saved_text := Time.get_datetime_string_from_unix_time(saved_at, true)
				var save_name := str(parsed.get("save_name", "Unnamed campaign"))
				var label := "SLOT %02d  •  %s  •  %d VEHICLES  •  %s" % [slot, save_name, vehicle_count, saved_text]
				var load_button := Button.new()
				load_button.text = label
				load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				load_button.pressed.connect(_load_menu_slot.bind(slot))
				slot_row.add_child(load_button)
			else:
				var corrupt_label := Label.new()
				corrupt_label.text = "SLOT %02d  •  INVALID SAVE" % slot
				corrupt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				slot_row.add_child(corrupt_label)
			_add_button(slot_row, "DELETE", _confirm_delete_save.bind(slot, path, "SLOT %02d" % slot))
		else:
			var empty_label := Label.new()
			empty_label.text = "SLOT %02d  •  EMPTY" % slot
			root.add_child(empty_label)
		var history_paths: Array[String] = _autosave_history_paths(slot)
		for history_path in history_paths:
			var history_time: int = FileAccess.get_modified_time(history_path)
			var history_kind := "MANUAL BACKUP" if history_path.get_file().begins_with("manual_") else "AUTOSAVE"
			var history_label := "↳ %s  •  %s" % [history_kind, Time.get_datetime_string_from_unix_time(history_time, true)]
			var history_row := HBoxContainer.new()
			history_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			root.add_child(history_row)
			var restore_button := Button.new()
			restore_button.text = history_label
			restore_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			restore_button.pressed.connect(_load_menu_path.bind(slot, history_path))
			history_row.add_child(restore_button)
			_add_button(history_row, "DELETE", _confirm_delete_save.bind(slot, history_path, history_kind))
	_add_button(layout, "BACK", _show_campaign_menu)

func _confirm_delete_save(slot: int, path: String, description: String) -> void:
	var confirmation := ConfirmationDialog.new()
	confirmation.title = "DELETE SAVE?"
	confirmation.dialog_text = "Permanently delete %s? This cannot be undone." % description
	confirmation.ok_button_text = "DELETE"
	add_child(confirmation)
	confirmation.confirmed.connect(func():
		var absolute_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			var error := DirAccess.remove_absolute(absolute_path)
			if error != OK:
				push_error("Could not delete save file: %s" % path)
			confirmation.queue_free()
			_show_game_load()
	)
	confirmation.canceled.connect(confirmation.queue_free)
	confirmation.popup_centered()

func _show_settings() -> void:
	for child in get_children():
		child.queue_free()
	mode = "settings"
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.018, 0.035)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var screen_size := get_viewport_rect().size
	var settings_width := minf(520.0, maxf(280.0, screen_size.x - 48.0))
	var settings_height := minf(720.0, maxf(240.0, screen_size.y - 48.0))
	var settings_panel := _create_menu_panel(Vector2(settings_width, settings_height))
	center.add_child(settings_panel)
	var panel_root := _menu_panel_content(settings_panel)
	var settings_scroll := ScrollContainer.new()
	settings_scroll.custom_minimum_size = Vector2(maxf(240.0, settings_width - 48.0), maxf(200.0, settings_height - 48.0))
	settings_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	settings_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	panel_root.add_child(settings_scroll)
	settings_root = VBoxContainer.new()
	settings_root.custom_minimum_size = Vector2(maxf(240.0, settings_width - 48.0), 0)
	settings_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_root.add_theme_constant_override("separation", 14)
	settings_scroll.add_child(settings_root)
	var heading := Label.new()
	heading.text = "GAME SETTINGS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	settings_root.add_child(heading)
	var fullscreen := CheckButton.new()
	fullscreen.text = "Fullscreen"
	fullscreen.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen.toggled.connect(func(enabled: bool):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)
		_save_general_settings()
	)
	settings_root.add_child(fullscreen)
	var autosave := CheckButton.new()
	autosave.text = "Automatic saving every 60 seconds"
	autosave.button_pressed = autosave_enabled
	autosave.toggled.connect(func(enabled: bool):
		autosave_enabled = enabled
		_save_general_settings()
	)
	settings_root.add_child(autosave)
	var belt_collisions := CheckButton.new()
	belt_collisions.text = "Enable small-body collision simulation"
	belt_collisions.button_pressed = simulate_belt_collisions
	belt_collisions.toggled.connect(func(enabled: bool):
		simulate_belt_collisions = enabled
		_save_general_settings()
	)
	settings_root.add_child(belt_collisions)
	var belt_collisions_note := Label.new()
	belt_collisions_note.text = "Belt objects follow independent, massless Sun-orbit paths and can impact the spacecraft. Mutual asteroid gravity is not modeled."
	belt_collisions_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	belt_collisions_note.add_theme_color_override("font_color", Color(0.58, 0.68, 0.8))
	settings_root.add_child(belt_collisions_note)
	_add_setting_label(settings_root, "FLIGHT UNITS")
	var speed_row := HBoxContainer.new()
	var speed_label := Label.new()
	speed_label.text = "Speed"
	speed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_row.add_child(speed_label)
	var speed_picker := OptionButton.new()
	for unit in ["m/s", "km/h", "km/s"]:
		speed_picker.add_item(unit)
		if unit == speed_unit:
			speed_picker.select(speed_picker.item_count - 1)
	speed_picker.item_selected.connect(func(index: int):
		speed_unit = speed_picker.get_item_text(index)
		_save_general_settings()
	)
	speed_row.add_child(speed_picker)
	settings_root.add_child(speed_row)
	var altitude_row := HBoxContainer.new()
	var altitude_label := Label.new()
	altitude_label.text = "Altitude"
	altitude_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	altitude_row.add_child(altitude_label)
	var altitude_picker := OptionButton.new()
	for unit in ["m", "km", "ft", "mi"]:
		altitude_picker.add_item(unit)
		if unit == altitude_unit:
			altitude_picker.select(altitude_picker.item_count - 1)
	altitude_picker.item_selected.connect(func(index: int):
		altitude_unit = altitude_picker.get_item_text(index)
		_save_general_settings()
	)
	altitude_row.add_child(altitude_picker)
	settings_root.add_child(altitude_row)
	_add_setting_label(settings_root, "KEYBOARD CONTROLS")
	for action in CONTROL_BINDINGS:
		_add_rebind_button(settings_root, action)
	var controls_note := Label.new()
	controls_note.text = "Physics, universe scale and career are selected when creating a new game. Key bindings are saved globally."
	controls_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_note.add_theme_color_override("font_color", Color(0.58, 0.68, 0.8))
	settings_root.add_child(controls_note)
	_add_button(settings_root, "BACK", _build_menu)

func _create_vehicle(design: Dictionary, name: String, saved_state: Dictionary = {}) -> SimulationView:
	PlanetarySystem.set_world_scale(world_scale)
	FlightComputer.set_world_scale(world_scale)
	var vehicle := SimulationView.new()
	vehicle.vehicle_name = name
	vehicle.realism = realism
	vehicle.world_scale = world_scale
	vehicle.career_enabled = career_enabled
	vehicle.infinite_weightless_fuel = infinite_weightless_fuel
	vehicle.allow_time_warp_input = not (network_role != "" and network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS)
	vehicle.simulate_belt_collisions = simulate_belt_collisions
	vehicle.input_enabled = false
	vehicle.visible = false
	vehicle.z_index = -1
	vehicle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vehicle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vehicle.set_rocket_design(design)
	vehicle.stage_separated.connect(_queue_discarded_stage)
	add_child(vehicle)
	vehicle.set_process(false)
	if not saved_state.is_empty() and not vehicle.load_save_data(saved_state):
		vehicle.queue_free()
		return null
	vehicle.input_enabled = false
	vehicle.visible = false
	vehicle.set_process(false)
	return vehicle

func _queue_discarded_stage(stage_data: Dictionary) -> void:
	pending_debris.append(stage_data.duplicate(true))

func _spawn_discarded_stage(stage_data: Dictionary) -> void:
	var stages: Array = stage_data.get("stages", [])
	if stages.is_empty():
		var stage: Variant = stage_data.get("stage", {})
		if not stage is Dictionary or stage.is_empty():
			return
		stages = [stage.duplicate(true)]
	debris_sequence += 1
	var dockable_module := bool(stage_data.get("dockable_module", false))
	var debris_name := ("Module " if dockable_module else "Debris ") + "%04d" % debris_sequence
	var remaining_fuel := maxf(0.0, float(stage_data.get("fuel", 0.0)))
	var design := {
		"name": debris_name,
		"preserve_part_uids": true,
		"payload_mass": maxf(0.001, float(stage_data.get("payload_mass", 0.001))),
		"payload_type": str(stage_data.get("payload_type", "debris")),
		"payload_visual": stage_data.get("payload_visual", {}).duplicate(true),
		"stages": stages.duplicate(true)
	}
	var debris := _create_vehicle(design, debris_name)
	if debris == null:
		return
	var saved_stage_fuel: Variant = stage_data.get("stage_fuel_remaining", [])
	if saved_stage_fuel is Array and saved_stage_fuel.size() == debris.stage_fuel_remaining.size():
		debris.stage_fuel_remaining.clear()
		for amount in saved_stage_fuel:
			debris.stage_fuel_remaining.append(maxf(0.0, float(amount)))
	elif not debris.stage_fuel_remaining.is_empty():
		debris.stage_fuel_remaining[0] = minf(remaining_fuel, RocketDesign.stage_total_fuel_capacity(stages[0]))
	debris.fuel = debris.stage_fuel_remaining[0] if not debris.stage_fuel_remaining.is_empty() else remaining_fuel
	debris.rcs_propellant_remaining = clampf(float(stage_data.get("rcs_fuel", 0.0)), 0.0, debris._remaining_rcs_propellant_capacity())
	var module_tanks: Variant = stage_data.get("resource_tanks", [])
	if module_tanks is Array:
		debris.resource_tanks = module_tanks.duplicate(true)
		for tank_index in range(debris.resource_tanks.size()):
			var tank: Dictionary = debris.resource_tanks[tank_index]
			tank["stage_index"] = clampi(int(tank.get("stage_index", 0)), 0, maxi(0, debris.rocket_stages.size() - 1))
			tank["module_id"] = debris_name
			debris.resource_tanks[tank_index] = tank
		debris._sync_legacy_fuel_from_tanks()
		if not debris.stage_fuel_remaining.is_empty():
			debris.fuel = debris.stage_fuel_remaining[0]
	debris.infinite_fuel_stage_remaining = debris.fuel
	var position_components: Variant = stage_data.get("position_components", PackedFloat64Array([0.0, 0.0]))
	if position_components is PackedFloat64Array and position_components.size() >= 2:
		debris._set_rocket_position_components(float(position_components[0]), float(position_components[1]))
	elif position_components is Array and position_components.size() >= 2:
		debris._set_rocket_position_components(float(position_components[0]), float(position_components[1]))
	debris.velocity = stage_data.get("velocity", Vector2.ZERO)
	debris.separation_parent_name = str(stage_data.get("parent_vehicle_name", ""))
	debris.rotation_angle = float(stage_data.get("rotation_angle", 0.0))
	debris.angular_velocity = float(stage_data.get("angular_velocity", 0.0))
	debris.sim_time = float(stage_data.get("sim_time", sim.sim_time if is_instance_valid(sim) else 0.0))
	debris.launch_time = float(stage_data.get("launch_time", debris.sim_time))
	debris.time_warp = sim.time_warp if is_instance_valid(sim) else 1.0
	debris.is_debris = not dockable_module
	debris.input_enabled = dockable_module
	debris.infinite_weightless_fuel = false
	debris.thrust_key_down = false
	debris.guidance_enabled = false
	debris.autopilot_enabled = false
	debris.throttle = 0.0
	if dockable_module:
		debris.status_message = "DETACHED MODULE  •  RCS AND DOCKING READY"
	debris.landed = false
	debris.crashed = false
	fleet_sims.append(debris)
	_refresh_vehicle_selector()

func _start_flight(apply_initial_scenario: bool = true) -> void:
	PlanetarySystem.set_world_scale(world_scale)
	FlightComputer.set_world_scale(world_scale)
	var scenario_body: Dictionary = {}
	var scenario_state: Dictionary = {}
	if apply_initial_scenario and game_mode == "Simulator":
		var body_name := str(simulator_scenario.get("body", ""))
		scenario_body = ScenarioLab.body_state(body_name)
		scenario_state = ScenarioLab.create_state(
			scenario_body,
			float(simulator_scenario.get("altitude_km", 0.0)) * 1000.0,
			float(simulator_scenario.get("radial_speed_m_s", 0.0)),
			float(simulator_scenario.get("tangential_speed_m_s", 0.0))
		)
		if not bool(scenario_state.get("valid", false)):
			push_error("Could not start simulator scenario: %s" % str(scenario_state.get("reason", "Invalid initial state.")))
			return
	if is_instance_valid(active_builder):
		active_builder.free()
		active_builder = null
	for child in get_children():
		child.queue_free()
	fleet_sims.clear()
	rendezvous_launch_preparations.clear()
	active_vehicle_index = 0
	fleet_time_backlog = 0.0
	docking_links.clear()
	vehicle_selector = null
	mode = "flight"
	autosave_elapsed = 0.0
	var first_vehicle := _create_vehicle(rocket_design, "Vehicle 1")
	if apply_initial_scenario and game_mode == "Simulator":
		var relative_position: Vector2 = scenario_state.relative_position
		var relative_velocity: Vector2 = scenario_state.relative_velocity
		first_vehicle._set_rocket_position_relative_to_body(scenario_body, relative_position)
		first_vehicle.velocity = Vector2(scenario_body.get("velocity", Vector2.ZERO)) + relative_velocity
		first_vehicle.landed = false
		first_vehicle.crashed = false
		if relative_velocity.length_squared() > 0.000001:
			first_vehicle.rotation_angle = relative_velocity.angle() - Vector2.UP.angle()
		first_vehicle.status_message = "SIMULATOR SCENARIO  •  %s  •  ALT %.1f KM" % [str(scenario_state.body_name).to_upper(), float(scenario_state.altitude_m) / 1000.0]
	fleet_sims.append(first_vehicle)
	if apply_initial_scenario and game_mode == "Simulator" and bool(simulator_scenario.get("rendezvous_target", false)):
		var target_design := RocketAssembly.add_preset_hardware(RocketDesign.create_default())
		var target_vehicle := _create_vehicle(target_design, "Rendezvous Target")
		var target_radius: float = scenario_state.relative_position.length()
		var target_angle := 5000.0 / maxf(1.0, target_radius)
		var target_radial: Vector2 = scenario_state.relative_position.normalized().rotated(target_angle)
		var target_position := target_radial * target_radius
		var target_velocity := Vector2(-target_radial.y, target_radial.x) * FlightComputer.circular_orbit_speed(
			target_radius, FlightComputer.G * float(scenario_body.get("mass", 0.0))
		)
		target_vehicle.sim_time = first_vehicle.sim_time
		target_vehicle.launch_time = first_vehicle.launch_time
		target_vehicle._set_rocket_position_relative_to_body(scenario_body, target_position)
		target_vehicle.velocity = Vector2(scenario_body.get("velocity", Vector2.ZERO)) + target_velocity
		target_vehicle.rotation_angle = target_velocity.angle() - Vector2.UP.angle()
		target_vehicle.landed = false
		target_vehicle.crashed = false
		target_vehicle.status_message = "RENDEZVOUS TARGET  •  5 KM AHEAD"
		fleet_sims.append(target_vehicle)
	_build_flight_hud()
	_switch_vehicle(0)

func _add_new_vehicle() -> void:
	if not is_instance_valid(sim):
		return
	var design: Dictionary = sim.launch_design.duplicate(true)
	_launch_vehicle_design(design)

func _launch_vehicle_design(design: Dictionary, preparation: Dictionary = {}) -> bool:
	if fleet_sims.is_empty():
		if status_label:
			status_label.text = "LAUNCH A FIRST VEHICLE BEFORE ADDING ANOTHER"
		return false
	var errors := RocketDesign.validation_errors(design)
	if not errors.is_empty():
		if status_label:
			status_label.text = "VEHICLE DESIGN IS INVALID"
		return false
	var prepared_target: SimulationView
	var target_profile: Dictionary = {}
	var launch_preparation: Dictionary = {}
	var launch_mode := str(preparation.get("mode", "manual"))
	if not preparation.is_empty():
		prepared_target = _find_vehicle_by_name(str(preparation.get("target_name", "")))
		target_profile = _rendezvous_launch_profile(prepared_target)
		if not bool(target_profile.get("valid", false)):
			if status_label:
				status_label.text = "RENDEZVOUS PREPARATION FAILED  •  %s" % str(target_profile.get("reason", "Target unavailable."))
			return false
		if launch_mode not in ["manual", "guided", "assisted"]:
			if status_label:
				status_label.text = "RENDEZVOUS PREPARATION FAILED  •  INVALID GUIDANCE MODE"
			return false
	var launch_cost := _launch_cost_for_design(design)
	if career_enabled and funds < launch_cost:
		if status_label:
			status_label.text = "INSUFFICIENT FUNDS  •  NEED %.1f M CREDITS" % (launch_cost / 1000000.0)
		return false
	var new_name := "Vehicle %d" % (fleet_sims.size() + 1)
	var vehicle := _create_vehicle(design, new_name)
	if vehicle == null:
		if status_label:
			status_label.text = "VEHICLE COULD NOT BE CREATED"
		return false
	vehicle.sim_time = sim.sim_time
	vehicle.launch_time = sim.sim_time
	vehicle.time_warp = sim.time_warp
	if not preparation.is_empty():
		var body_name := str(target_profile.get("body_name", ""))
		var surface_state := vehicle._surface_body_state(body_name)
		if surface_state.is_empty() or not bool(surface_state.get("solid", false)):
			vehicle.queue_free()
			if status_label:
				status_label.text = "RENDEZVOUS PREPARATION FAILED  •  NO SOLID LAUNCH SITE ON %s" % body_name.to_upper()
			return false
		if launch_mode == "assisted" and (
			not vehicle.has_rcs_installed() or not vehicle.has_docking_port() or not (vehicle.has_rcs() or vehicle.has_docking_engine())
			or not prepared_target.has_rcs_installed() or not prepared_target.has_docking_port()
		):
			vehicle.queue_free()
			if status_label:
				status_label.text = "ASSISTED ASSEMBLY REQUIRES DOCKING PORTS AND RCS ON BOTH CRAFT"
			return false
		var launch_normal := Vector2.UP
		if sim.landed and sim.landed_body_name == body_name:
			launch_normal = sim.landed_surface_normal.normalized()
		vehicle.landed_body_name = body_name
		vehicle.landed_surface_normal = launch_normal
		vehicle.launch_pad_normal = launch_normal
		vehicle.launch_pad_reference_time = sim.sim_time
		vehicle._set_rocket_position_relative_to_body(surface_state, launch_normal * (float(surface_state.get("radius", 0.0)) + 0.5))
		vehicle.velocity = Vector2(surface_state.get("velocity", Vector2.ZERO)) + Vector2(-launch_normal.y, launch_normal.x) * float(surface_state.get("radius", 0.0)) * float(surface_state.get("rotation_rate", 0.0))
		launch_preparation = target_profile.duplicate(true)
		launch_preparation["mode"] = launch_mode
		var launch_window_wait := float(target_profile.get("launch_window_wait_s", 0.0))
		launch_preparation["phase"] = "MANUAL" if launch_mode == "manual" else ("WAIT_WINDOW" if launch_window_wait > 1.0 else "ASCENT")
		launch_preparation["launch_time"] = sim.sim_time + launch_window_wait
		rendezvous_launch_preparations[new_name] = launch_preparation
		if launch_mode in ["guided", "assisted"]:
			if launch_window_wait > 1.0:
				vehicle.status_message = "RENDEZVOUS WINDOW  •  LAUNCH IN %.1f MIN" % (launch_window_wait / 60.0)
			else:
				_engage_rendezvous_ascent(vehicle, launch_preparation)
	if career_enabled:
		funds -= launch_cost
	_refresh_economy_display()
	fleet_sims.append(vehicle)
	_refresh_vehicle_selector()
	_switch_vehicle(fleet_sims.size() - 1)
	if not preparation.is_empty() and is_instance_valid(status_label):
		var mode_text := "MANUAL" if launch_mode == "manual" else ("GUIDED INSERTION" if launch_mode == "guided" else "ASSISTED ASSEMBLY")
		if str(launch_preparation.get("phase", "")) == "WAIT_WINDOW":
			status_label.text = vehicle.status_message
		else:
			status_label.text = "RENDEZVOUS PREP  •  %s  •  %s  •  %.0f KM TARGET ORBIT" % [
				mode_text,
				str(target_profile.get("target_name", "")).to_upper(),
				float(target_profile.get("target_altitude_m", 0.0)) / 1000.0
			]
	return true

func _show_new_vehicle_dialog() -> void:
	if not is_instance_valid(sim):
		return
	var options: Array[Dictionary] = []
	var current_design: Dictionary = sim.launch_design.duplicate(true)
	options.append({
		"id": "current",
		"label": "Current vehicle design",
		"description": "Launch another copy of the currently selected spacecraft.",
		"design": current_design
	})
	for preset in RocketDesign.preset_options():
		var preset_id := str(preset.get("id", ""))
		var preset_design := RocketAssembly.add_preset_hardware(RocketDesign.create_preset(preset_id))
		if RocketDesign.validation_errors(preset_design).is_empty():
			options.append({
				"id": preset_id,
				"label": str(preset.get("label", preset_id)),
				"description": RocketDesign.preset_description(preset_id),
				"design": preset_design
			})
	var saved_design_path := "user://rocket_design.json"
	if FileAccess.file_exists(saved_design_path):
		var saved_file := FileAccess.open(saved_design_path, FileAccess.READ)
		if saved_file != null:
			var saved_design: Variant = JSON.parse_string(saved_file.get_as_text())
			saved_file.close()
			if saved_design is Dictionary and RocketDesign.validation_errors(saved_design).is_empty():
				options.append({
					"id": "saved",
					"label": "Saved custom design",
					"description": "Launch the custom vehicle saved in the workshop.",
					"design": saved_design
				})
	var window := Window.new()
	window.title = "BUILD OR SELECT A VEHICLE"
	window.size = Vector2i(560, 560)
	window.min_size = Vector2i(440, 460)
	window.transient = true
	window.exclusive = true
	add_child(window)
	window.close_requested.connect(window.queue_free)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 12)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "SELECT A VEHICLE DESIGN"
	heading.add_theme_color_override("font_color", Color(0.45, 0.78, 1))
	layout.add_child(heading)
	var selector := OptionButton.new()
	selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option in options:
		selector.add_item(str(option.label))
		selector.set_item_metadata(selector.item_count - 1, option)
	layout.add_child(selector)
	var description := Label.new()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(description)
	var target_heading := Label.new()
	target_heading.text = "ORBITAL ASSEMBLY / RENDEZVOUS PREP"
	target_heading.add_theme_color_override("font_color", Color(0.45, 0.78, 1))
	layout.add_child(target_heading)
	var target_selector := OptionButton.new()
	target_selector.name = "RendezvousTargetSelector"
	target_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_selector.add_item("Launch normally (no rendezvous target)")
	target_selector.set_item_metadata(0, "")
	for vehicle in fleet_sims:
		if vehicle == sim or vehicle.is_debris or _is_docked_child(vehicle.vehicle_name):
			continue
		target_selector.add_item("Rendezvous with %s" % vehicle.vehicle_name)
		target_selector.set_item_metadata(target_selector.item_count - 1, vehicle.vehicle_name)
	layout.add_child(target_selector)
	var launch_mode_selector := OptionButton.new()
	launch_mode_selector.add_item("Manual launch and rendezvous")
	launch_mode_selector.set_item_metadata(0, "manual")
	launch_mode_selector.add_item("Guided insertion to target orbit")
	launch_mode_selector.set_item_metadata(1, "guided")
	launch_mode_selector.add_item("Assisted launch and automatic docking")
	launch_mode_selector.set_item_metadata(2, "assisted")
	launch_mode_selector.select(1)
	layout.add_child(launch_mode_selector)
	var rendezvous_summary := Label.new()
	rendezvous_summary.name = "RendezvousLaunchSummary"
	rendezvous_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rendezvous_summary.custom_minimum_size.y = 56
	layout.add_child(rendezvous_summary)
	var launch_preparation: Dictionary = {}
	var refresh_rendezvous_summary := func() -> void:
		launch_preparation.clear()
		var target_name := str(target_selector.get_item_metadata(target_selector.selected))
		launch_mode_selector.disabled = target_name.is_empty()
		if target_name.is_empty():
			rendezvous_summary.text = "Optional: match an existing spacecraft's stable orbit for modular assembly. Manual mode leaves all flight control to you."
			return
		var target := _find_vehicle_by_name(target_name)
		var profile := _rendezvous_launch_profile(target)
		if not bool(profile.get("valid", false)):
			rendezvous_summary.text = str(profile.get("reason", "Rendezvous target is unavailable."))
			return
		profile["mode"] = str(launch_mode_selector.get_item_metadata(launch_mode_selector.selected))
		launch_preparation.merge(profile, true)
		var orbit_shape := "near-circular" if float(profile.get("target_eccentricity", 0.0)) < 0.02 else "elliptical; insertion targets its mean orbital altitude"
		var window_text := "next approximate launch window in %.1f min (assumes a 6-minute ascent)" % (float(profile.get("launch_window_wait_s", 0.0)) / 60.0) if bool(profile.get("phase_locked_window", false)) else "no distinct overflight window; launch now and rendezvous assist will handle phase differences"
		rendezvous_summary.text = "%s orbit around %s  •  target altitude %.0f km  •  period %.1f min\n%s. %s. Guided modes hold for the window, then insert into the target orbit; assisted assembly hands off to docking automation. Assisted assembly requires RCS and docking ports on both craft." % [
			str(target_name).to_upper(),
			str(profile.get("body_name", "")),
			float(profile.get("target_altitude_m", 0.0)) / 1000.0,
			float(profile.get("target_period_s", 0.0)) / 60.0,
			orbit_shape,
			window_text
		]
	target_selector.item_selected.connect(func(_index: int): refresh_rendezvous_summary.call())
	launch_mode_selector.item_selected.connect(func(_index: int): refresh_rendezvous_summary.call())
	refresh_rendezvous_summary.call()
	var custom_button := Button.new()
	custom_button.text = "BUILD A CUSTOM ROCKET"
	custom_button.custom_minimum_size.y = 40
	custom_button.pressed.connect(func():
		window.queue_free()
		_show_fleet_custom_builder(launch_preparation.duplicate(true))
	)
	layout.add_child(custom_button)
	var launch_button := Button.new()
	launch_button.text = "LAUNCH SELECTED VEHICLE"
	launch_button.custom_minimum_size.y = 44
	layout.add_child(launch_button)
	selector.item_selected.connect(func(index: int):
		var selected: Dictionary = selector.get_item_metadata(index)
		description.text = str(selected.get("description", ""))
	)
	launch_button.pressed.connect(func():
		if selector.item_count == 0:
			return
		var selected: Dictionary = selector.get_item_metadata(selector.selected)
		var selected_design: Dictionary = selected.get("design", {}).duplicate(true)
		if _launch_vehicle_design(selected_design, launch_preparation.duplicate(true)):
			window.queue_free()
	)
	if not options.is_empty():
		selector.select(0)
		description.text = str(options[0].get("description", ""))
	else:
		launch_button.disabled = true
	if is_inside_tree():
		window.call_deferred("popup_centered")

func _show_fleet_custom_builder(preparation: Dictionary = {}) -> void:
	rocket_design = RocketDesign.create_blank()
	var window := Window.new()
	window.title = "CUSTOM VEHICLE WORKSHOP"
	window.size = Vector2i(1440, 900)
	window.min_size = Vector2i(900, 620)
	window.transient = true
	window.exclusive = true
	window.close_requested.connect(func():
		if active_builder is RocketBuilder:
			active_builder = null
		window.queue_free()
	)
	add_child(window)
	var builder := RocketBuilder.new()
	builder.configure(rocket_design, 0)
	active_builder = builder
	builder.tree_exited.connect(func():
		if active_builder == builder:
			active_builder = null
	)
	builder.design_changed.connect(func(updated_design: Dictionary):
		rocket_design = updated_design.duplicate(true)
	)
	builder.save_requested.connect(_save_rocket_design)
	builder.load_requested.connect(func():
		_load_rocket_design()
	)
	builder.payload_edit_requested.connect(_show_payload_editor)
	builder.launch_requested.connect(func():
		var errors := RocketDesign.validation_errors(rocket_design)
		if not errors.is_empty():
			return
		if _launch_vehicle_design(rocket_design.duplicate(true), preparation):
			if active_builder == builder:
				active_builder = null
			window.queue_free()
	)
	builder.back_requested.connect(func():
		if active_builder == builder:
			active_builder = null
		window.queue_free()
	)
	builder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(builder)
	window.popup_centered()

func _populate_fleet_builder_stages(stage_list: VBoxContainer, design: Dictionary, window: Window) -> void:
	for child in stage_list.get_children():
		child.queue_free()
	var part_options := RocketDesign.stage_part_options()
	var engine_options := RocketDesign.engine_count_options()
	var tank_options := RocketDesign.tank_scale_options()
	for stage_index in range(design.get("stages", []).size()):
		var stage: Dictionary = design["stages"][stage_index]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		stage_list.add_child(row)
		var controls := HBoxContainer.new()
		row.add_child(controls)
		var part_selector := OptionButton.new()
		part_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var selected_part := 0
		for i in range(part_options.size()):
			part_selector.add_item(str(part_options[i].get("label", part_options[i].get("id", "Stage"))))
			part_selector.set_item_metadata(i, str(part_options[i].get("id", "")))
			if str(stage.get("part_id", "")) == str(part_options[i].get("id", "")):
				selected_part = i
		if part_selector.item_count > 0:
			part_selector.select(selected_part)
		part_selector.item_selected.connect(func(option_index: int):
			var replacement := RocketDesign.configure_stage(str(part_selector.get_item_metadata(option_index)), int(stage.get("engine_count", 1)), float(stage.get("tank_scale", 1.0)))
			if not replacement.is_empty():
				design["stages"][stage_index] = replacement
				_populate_fleet_builder_stages(stage_list, design, window)
		)
		controls.add_child(part_selector)
		var edit_stage_button := Button.new()
		edit_stage_button.text = "EDIT"
		edit_stage_button.pressed.connect(func(): _show_stage_editor(stage_index))
		controls.add_child(edit_stage_button)
		var engine_selector := OptionButton.new()
		for count in engine_options:
			engine_selector.add_item("%d engines" % int(count))
			engine_selector.set_item_metadata(engine_selector.item_count - 1, int(count))
		var current_engine := int(stage.get("engine_count", 1))
		var engine_index := engine_options.find(current_engine)
		if engine_index >= 0:
			engine_selector.select(engine_index)
		engine_selector.item_selected.connect(func(option_index: int):
			var configured := RocketDesign.reconfigure_stage(design["stages"][stage_index], int(engine_selector.get_item_metadata(option_index)), float(stage.get("tank_scale", 1.0)))
			if not configured.is_empty():
				design["stages"][stage_index] = configured
				_populate_fleet_builder_stages(stage_list, design, window)
		)
		controls.add_child(engine_selector)
		var tank_selector := OptionButton.new()
		var tank_index := 0
		for i in range(tank_options.size()):
			tank_selector.add_item(str(tank_options[i].get("label", "Tank")))
			tank_selector.set_item_metadata(i, float(tank_options[i].get("scale", 1.0)))
			if is_equal_approx(float(stage.get("tank_scale", 1.0)), float(tank_options[i].get("scale", 1.0))):
				tank_index = i
		if tank_selector.item_count > 0:
			tank_selector.select(tank_index)
		tank_selector.item_selected.connect(func(option_index: int):
			var configured := RocketDesign.reconfigure_stage(design["stages"][stage_index], int(stage.get("engine_count", 1)), float(tank_selector.get_item_metadata(option_index)))
			if not configured.is_empty():
				design["stages"][stage_index] = configured
				_populate_fleet_builder_stages(stage_list, design, window)
		)
		controls.add_child(tank_selector)
		var booster_button := Button.new()
		booster_button.text = "BOOSTERS (%d)" % stage.get("boosters", []).size()
		booster_button.pressed.connect(func():
			rocket_design = design
			_show_booster_editor(stage_index)
		)
		controls.add_child(booster_button)
		var remove_button := Button.new()
		remove_button.text = "REMOVE"
		remove_button.disabled = design["stages"].size() <= RocketDesign.MIN_STAGES
		remove_button.pressed.connect(func():
			design["stages"].remove_at(stage_index)
			_populate_fleet_builder_stages(stage_list, design, window)
		)
		controls.add_child(remove_button)
		var stage_name := Label.new()
		stage_name.text = "STAGE %02d  •  %s" % [stage_index + 1, str(stage.get("name", "CUSTOM STAGE"))]
		row.add_child(stage_name)


func _switch_vehicle(index: int) -> void:
	if index < 0 or index >= fleet_sims.size():
		return
	var requested_name: String = str(fleet_sims[index].vehicle_name)
	if network_role == "client" and network_local_vehicle_name.is_empty():
		network_spectator_vehicle_name = requested_name
	if network_role == "host" and _network_requires_player_vehicles():
		for peer_id in network_peer_vehicle_names:
			if str(network_peer_vehicle_names[peer_id]) == requested_name:
				return
	for link in docking_links:
		if str(link.get("child_name", "")) == requested_name:
			for parent_index in range(fleet_sims.size()):
				if fleet_sims[parent_index].vehicle_name == str(link.get("parent_name", "")):
					index = parent_index
					break
			break
	if is_instance_valid(sim):
		if not sim.autopilot_enabled:
			sim.thrust_key_down = false
		sim.input_enabled = false
		sim.visible = false
	active_vehicle_index = index
	sim = fleet_sims[index]
	if not sim.staging_changed.is_connected(_refresh_stage_manager):
		sim.staging_changed.connect(_refresh_stage_manager)
	if not sim.staging_stage_requested.is_connected(_execute_fleet_staging_stage):
		sim.staging_stage_requested.connect(_execute_fleet_staging_stage)
	if not sim.part_selected.is_connected(_show_part_actions):
		sim.part_selected.connect(_show_part_actions)
	sim.discovered_body_names = SpaceDiscovery.spotted_names(discovery_state)
	sim.visited_body_names = SpaceDiscovery.visited_names(discovery_state)
	sim.input_enabled = network_role != "client" and not _is_docked_child(sim.vehicle_name) and not sim.crashed
	sim.visible = true
	sim.time_warp = fleet_sims[0].time_warp
	if sim.show_predicted_trajectory:
		sim._calculate_predicted_trajectory()
	rocket_design = {
		"name": sim.vehicle_name,
		"payload_mass": sim.payload_mass,
		"payload_type": sim.payload_type,
		"payload_visual": sim.payload_visual.duplicate(true),
		"stages": sim.rocket_stages.duplicate(true)
	}
	_refresh_vehicle_selector()
	_refresh_telescope_control()
	_refresh_stage_manager()
	_refresh_network_weapon_hud()
	if status_label:
		if _is_docked_child(sim.vehicle_name):
			for link in docking_links:
				if str(link.get("child_name", "")) == sim.vehicle_name:
					status_label.text = "%s  •  DOCKED TO %s" % [sim.vehicle_name.to_upper(), str(link.get("parent_name", "")).to_upper()]
					return
		status_label.text = "%s  •  %s" % [sim.vehicle_name.to_upper(), sim.status_message]

func _refresh_network_weapon_hud() -> void:
	if network_weapon_buttons.is_empty():
		return
	for weapon_key in network_weapon_buttons:
		var button: Button = network_weapon_buttons[weapon_key]
		if not is_instance_valid(button):
			continue
		var weapon_def: Dictionary = CombatSystem.weapon_definition(str(weapon_key))
		var weapon_location := _network_weapon_component(sim, str(weapon_key)) if is_instance_valid(sim) else {}
		if weapon_location.is_empty():
			button.disabled = true
			button.text = "%s  •  NOT INSTALLED" % str(weapon_def.get("label", weapon_key))
		elif bool(weapon_location.get("destroyed", false)):
			button.disabled = true
			button.text = "%s  •  DESTROYED" % str(weapon_def.get("label", weapon_key))
		elif int(weapon_location.get("ammo_remaining", 0)) <= 0:
			button.disabled = true
			button.text = "%s  •  EMPTY" % str(weapon_def.get("label", weapon_key))
		else:
			button.disabled = false
			button.text = "%s  •  %d" % [str(weapon_def.get("label", weapon_key)), int(weapon_location.get("ammo_remaining", 0))]

func _refresh_telescope_control() -> void:
	if not is_instance_valid(telescope_button) or not is_instance_valid(sim):
		return
	var available := str(sim.payload_visual.get("visual_type", "")) == "satellite" and float(sim.payload_visual.get("telescope_range_au", 0.0)) > 0.0
	telescope_button.disabled = not available
	telescope_button.text = "TELESCOPE ACTIVE  [T]" if sim.telescope_active else "ACTIVATE TELESCOPE  [T]"
	if available:
		telescope_button.tooltip_text = "Continuously scans a 30-degree field in the direction of orbital travel while in stable orbit."
	else:
		telescope_button.tooltip_text = "Select a satellite equipped with a telescope."

func _refresh_vehicle_selector() -> void:
	if not is_instance_valid(vehicle_selector):
		return
	vehicle_selector.clear()
	for index in range(fleet_sims.size()):
		var vehicle: SimulationView = fleet_sims[index]
		vehicle_selector.add_item("%02d  •  %s" % [index + 1, vehicle.vehicle_name])
	vehicle_selector.select(active_vehicle_index)

func _execute_actions_on_module(module: SimulationView, actions: Array) -> void:
	if module == null:
		return
	var inventory_owner := _resource_inventory_owner(module)
	if inventory_owner == null or inventory_owner == module:
		module.execute_staging_actions(actions)
		return
	module.resource_tanks = ResourceNetwork.tank_states_for_module(inventory_owner.resource_tanks, module.vehicle_name)
	inventory_owner.resource_tanks = ResourceNetwork.tank_states_without_module(inventory_owner.resource_tanks, module.vehicle_name)
	module.resource_inventory_external = false
	module._sync_legacy_fuel_from_tanks()
	var previous_rcs := float(inventory_owner.docked_rcs_propellant.get(module.vehicle_name, module.rcs_propellant_remaining))
	module.rcs_propellant_remaining = previous_rcs
	module.execute_staging_actions(actions)
	var remaining_rcs := module.rcs_propellant_remaining
	inventory_owner.rcs_propellant_remaining = maxf(0.0, inventory_owner.rcs_propellant_remaining - previous_rcs + remaining_rcs)
	inventory_owner.docked_rcs_propellant[module.vehicle_name] = remaining_rcs
	inventory_owner.resource_tanks = ResourceNetwork.merge_tank_states(inventory_owner.resource_tanks, module.resource_tanks)
	module.resource_tanks.clear()
	module.resource_inventory_external = true
	module.fuel = 0.0
	module.rcs_propellant_remaining = remaining_rcs
	module._sync_legacy_fuel_from_external_tanks(inventory_owner.resource_tanks)
	inventory_owner._sync_legacy_fuel_from_tanks()

func _prune_module_staging_actions(module: SimulationView) -> void:
	if module == null or not is_instance_valid(sim):
		return
	var attached_parts: Dictionary = {}
	for index in range(module.stage_index, module.rocket_stages.size()):
		for component in module.rocket_stages[index].get("components", []):
			attached_parts[str(component.get("part_uid", ""))] = true
	for stage_index_value in range(sim.staging_plan.size()):
		var stage: Dictionary = sim.staging_plan[stage_index_value]
		var actions: Array = []
		for action in stage.get("actions", []):
			if not action is Dictionary:
				continue
			if str(action.get("module_id", sim.vehicle_name)) != module.vehicle_name or str(action.get("part_id", "")).is_empty() or attached_parts.has(str(action.get("part_id", ""))):
				actions.append(action)
		stage["actions"] = actions
		sim.staging_plan[stage_index_value] = stage

func _execute_fleet_staging_stage() -> void:
	if not is_instance_valid(sim) or sim.action_stage_index < 0 or sim.action_stage_index >= sim.staging_plan.size():
		return
	var stage_index_value: int = int(sim.action_stage_index)
	var stage: Dictionary = sim.staging_plan[stage_index_value]
	var actions_by_module: Dictionary = {}
	for action in stage.get("actions", []):
		if not action is Dictionary or bool(action.get("completed", false)):
			continue
		var module_id := str(action.get("module_id", sim.vehicle_name))
		if not actions_by_module.has(module_id):
			actions_by_module[module_id] = []
		(actions_by_module[module_id] as Array).append(action.duplicate(true))
	var engine_action_seen := false
	for module_id in actions_by_module:
		var module := _find_vehicle_by_name(str(module_id))
		if module == null:
			continue
		_execute_actions_on_module(module, actions_by_module[module_id])
		_prune_module_staging_actions(module)
		for action in actions_by_module[module_id]:
			var action_name := str(action.get("action", ""))
			if action_name in ["activate_engine", "deactivate_engine"]:
				engine_action_seen = true
			if action_name in ["enable_fuel_supply", "disable_fuel_supply"]:
				var owner := _resource_inventory_owner(module)
				if owner != null:
					for tank_index in range(owner.resource_tanks.size()):
						var tank: Dictionary = owner.resource_tanks[tank_index]
						if str(tank.get("part_uid", "")) == str(action.get("part_id", "")):
							tank["fuel_supply_enabled"] = action_name == "enable_fuel_supply"
							owner.resource_tanks[tank_index] = tank
					owner._sync_legacy_fuel_from_tanks()
	if engine_action_seen:
		var any_module_thrust := false
		for module in fleet_sims:
			if _resource_inventory_owner(module) == sim and module.thrust_key_down:
				any_module_thrust = true
		sim.thrust_key_down = any_module_thrust
	_sync_docked_vehicles()
	sim.staging_plan = StagingSystem.mark_stage_completed(sim.staging_plan, stage_index_value)
	if stage_index_value + 1 < sim.staging_plan.size():
		sim.action_stage_index += 1
	for module_id in actions_by_module:
		var module := _find_vehicle_by_name(str(module_id))
		if module != null:
			module.action_stage_index = sim.action_stage_index
	sim.staging_changed.emit()

func _rearm_fleet_action_stage() -> void:
	if not is_instance_valid(sim) or sim.action_stage_index < 0 or sim.action_stage_index >= sim.staging_plan.size():
		return
	var stage: Dictionary = sim.staging_plan[sim.action_stage_index].duplicate(true)
	var actions: Array = stage.get("actions", []).duplicate(true)
	for index in range(actions.size()):
		var action: Dictionary = actions[index]
		var module_id := str(action.get("module_id", sim.vehicle_name))
		var module := _find_vehicle_by_name(module_id)
		if module == null:
			continue
		var result := StagingSystem.rearm_stage([{"actions":[action]}], 0, module._current_staging_part_states())
		actions[index] = result[0].actions[0]
	stage["actions"] = actions
	sim.staging_plan[sim.action_stage_index] = stage
	for module in fleet_sims:
		if _resource_inventory_owner(module) == sim:
			module.action_stage_index = sim.action_stage_index
	sim.staging_changed.emit()

func _refresh_stage_manager() -> void:
	if not is_instance_valid(stage_manager_picker) or not is_instance_valid(stage_manager_status) or not is_instance_valid(sim):
		return
	stage_manager_picker.clear()
	for index in range(sim.staging_plan.size()):
		var stage: Dictionary = sim.staging_plan[index]
		var actions: Array = stage.get("actions", [])
		var completed_count := 0
		for action in actions:
			if action is Dictionary and bool(action.get("completed", false)):
				completed_count += 1
		stage_manager_picker.add_item("STAGE %02d  •  %d/%d" % [index + 1, completed_count, actions.size()])
	if not sim.staging_plan.is_empty():
		stage_manager_picker.select(clampi(sim.action_stage_index, 0, sim.staging_plan.size() - 1))
		var stage: Dictionary = sim.staging_plan[sim.action_stage_index]
		var action_names: PackedStringArray = []
		for action in stage.get("actions", []):
			if action is Dictionary:
				var state := "DONE" if bool(action.get("completed", false)) else "READY"
				action_names.append("%s  %s" % [state, str(action.get("action", "ACTION")).replace("_", " ").to_upper()])
		stage_manager_status.text = "\n".join(action_names) if not action_names.is_empty() else "No actions assigned to this stage."
	else:
		stage_manager_status.text = "No staging actions configured."

func _find_vehicle_by_name(vehicle_name: String) -> SimulationView:
	for vehicle in fleet_sims:
		if vehicle.vehicle_name == vehicle_name:
			return vehicle
	return null

func _rename_vehicle(vehicle_name: String, requested_name: String) -> bool:
	var vehicle := _find_vehicle_by_name(vehicle_name)
	var clean_name := requested_name.strip_edges()
	if vehicle == null or clean_name.is_empty() or clean_name.length() > 32:
		return false
	for other in fleet_sims:
		if other != vehicle and other.vehicle_name.to_lower() == clean_name.to_lower():
			return false
	var previous_name := vehicle.vehicle_name
	vehicle.vehicle_name = clean_name
	for owner in fleet_sims:
		for tank_index in range(owner.resource_tanks.size()):
			var tank: Dictionary = owner.resource_tanks[tank_index]
			if str(tank.get("module_id", "")) == previous_name:
				tank["module_id"] = clean_name
				owner.resource_tanks[tank_index] = tank
		if owner.docked_rcs_propellant.has(previous_name):
			owner.docked_rcs_propellant[clean_name] = owner.docked_rcs_propellant[previous_name]
			owner.docked_rcs_propellant.erase(previous_name)
		for stage_index_value in range(owner.staging_plan.size()):
			var stage: Dictionary = owner.staging_plan[stage_index_value]
			var actions: Array = stage.get("actions", []).duplicate(true)
			for action_index in range(actions.size()):
				if str(actions[action_index].get("module_id", "")) == previous_name:
					actions[action_index]["module_id"] = clean_name
			stage["actions"] = actions
			owner.staging_plan[stage_index_value] = stage
	if docking_assists.has(previous_name):
		docking_assists[clean_name] = docking_assists[previous_name]
		docking_assists.erase(previous_name)
	if docking_assist_modes.has(previous_name):
		docking_assist_modes[clean_name] = docking_assist_modes[previous_name]
		docking_assist_modes.erase(previous_name)
	for assist_vehicle in docking_assists.keys():
		if str(docking_assists[assist_vehicle]) == previous_name:
			docking_assists[assist_vehicle] = clean_name
	for link in docking_links:
		if str(link.get("parent_name", "")) == previous_name:
			link["parent_name"] = clean_name
		if str(link.get("child_name", "")) == previous_name:
			link["child_name"] = clean_name
	var renamed_preparation: Dictionary = rendezvous_launch_preparations.get(previous_name, {})
	if not renamed_preparation.is_empty():
		rendezvous_launch_preparations.erase(previous_name)
		renamed_preparation["target_name"] = clean_name if str(renamed_preparation.get("target_name", "")) == previous_name else str(renamed_preparation.get("target_name", ""))
		rendezvous_launch_preparations[clean_name] = renamed_preparation
	for preparation_vehicle in rendezvous_launch_preparations.keys():
		var preparation: Dictionary = rendezvous_launch_preparations[preparation_vehicle]
		if str(preparation.get("target_name", "")) == previous_name:
			preparation["target_name"] = clean_name
			rendezvous_launch_preparations[preparation_vehicle] = preparation
	_refresh_vehicle_selector()
	_sync_docked_vehicles()
	if vehicle == sim and is_instance_valid(status_label):
		status_label.text = "%s  •  %s" % [vehicle.vehicle_name.to_upper(), vehicle.status_message]
	return true

func _show_rename_vehicle_dialog(vehicle: SimulationView) -> void:
	var window := Window.new()
	window.title = "RENAME SPACECRAFT"
	window.size = Vector2i(380, 150)
	window.min_size = Vector2i(320, 130)
	window.transient = true
	window.exclusive = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	window.add_child(layout)
	var name_input := LineEdit.new()
	name_input.text = vehicle.vehicle_name
	name_input.max_length = 32
	name_input.placeholder_text = "Spacecraft name"
	layout.add_child(name_input)
	var save_button := Button.new()
	save_button.text = "SAVE NAME"
	layout.add_child(save_button)
	var message := Label.new()
	message.text = "Names must be unique and contain 1–32 characters."
	layout.add_child(message)
	save_button.pressed.connect(func():
		if _rename_vehicle(vehicle.vehicle_name, name_input.text):
			window.queue_free()
		else:
			message.text = "That name is invalid or already in use."
	)
	name_input.text_submitted.connect(func(_value: String):
		if _rename_vehicle(vehicle.vehicle_name, name_input.text):
			window.queue_free()
	)
	window.popup_centered()

func _show_fleet_management_panel() -> void:
	var window := Window.new()
	window.title = "SPACECRAFT FLEET"
	window.size = Vector2i(650, 520)
	window.min_size = Vector2i(480, 360)
	window.transient = true
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "FLEET OVERVIEW  •  %d SPACECRAFT" % fleet_sims.size()
	heading.add_theme_color_override("font_color", Color(0.45, 0.78, 1.0))
	layout.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation", 6)
	scroll.add_child(entries)
	for index in range(fleet_sims.size()):
		var vehicle: SimulationView = fleet_sims[index]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		entries.add_child(row)
		var body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position)
		var altitude := maxf(0.0, float(body.get("distance", 0.0)) - float(body.get("radius", 0.0)))
		var fuel_capacity := vehicle.total_propellant_capacity()
		var fuel_percent := 100.0 * vehicle.total_propellant_remaining() / maxf(1.0, fuel_capacity)
		var state := "DOCKED" if _is_vehicle_docked(vehicle.vehicle_name) else ("LANDED" if vehicle.landed else ("CRASHED" if vehicle.crashed else ("AUTOPILOT" if vehicle.autopilot_enabled else "MANUAL")))
		var simulation_state := "PASSIVE ORBIT" if vehicle.passive_orbit_active else "FULL SIMULATION"
		var profile: Dictionary = vehicle.payload_visual
		var role := str(profile.get("satellite_role", ""))
		var lifetime_days := float(profile.get("operational_lifetime_days", 0.0))
		var age_days := maxf(0.0, (sim.sim_time - vehicle.launch_time) / 86400.0)
		var operation_state := ""
		if not role.is_empty():
			operation_state = "SATELLITE  •  %s  •  %s" % [role.to_upper(), "EXPIRED" if lifetime_days > 0.0 and age_days >= lifetime_days else "OPERATIONAL"]
		else:
			operation_state = "GENERAL SPACECRAFT"
			if lifetime_days > 0.0:
				operation_state += "  •  %.1f YEARS LEFT" % (maxf(0.0, lifetime_days - age_days) / 365.25)
			var telescope_range := float(profile.get("telescope_range_au", 0.0))
			if telescope_range > 0.0:
				operation_state += "  •  %.1f AU TELESCOPE" % telescope_range
		var details := Label.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.text = "%s\n%s  •  %s  •  %.0f km altitude  •  %.0f%% fuel\n%s  •  %s" % [vehicle.vehicle_name, state, str(body.get("name", "Deep space")), altitude / 1000.0, fuel_percent, simulation_state, operation_state]
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(details)
		var select_button := Button.new()
		select_button.text = "SELECT"
		select_button.pressed.connect(func():
			_switch_vehicle(index)
			window.queue_free()
		)
		row.add_child(select_button)
		var rename_button := Button.new()
		rename_button.text = "RENAME"
		rename_button.pressed.connect(_show_rename_vehicle_dialog.bind(vehicle))
		row.add_child(rename_button)
		var remove_button := Button.new()
		remove_button.text = "DECOMMISSION"
		remove_button.disabled = fleet_sims.size() <= 1 or _is_vehicle_docked(vehicle.vehicle_name)
		remove_button.pressed.connect(_show_decommission_vehicle_dialog.bind(vehicle, window))
		row.add_child(remove_button)
	_add_button(layout, "CLOSE", func(): window.queue_free())
	window.popup_centered()


func _show_decommission_vehicle_dialog(vehicle: SimulationView, fleet_window: Window) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "DECOMMISSION SPACECRAFT"
	dialog.dialog_text = "Permanently remove %s from the active fleet?" % vehicle.vehicle_name
	dialog.confirmed.connect(func():
		if _decommission_vehicle(vehicle):
			fleet_window.queue_free()
			_show_fleet_management_panel()
		dialog.queue_free()
	)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()

func _decommission_vehicle(vehicle: SimulationView) -> bool:
	if fleet_sims.size() <= 1 or _is_vehicle_docked(vehicle.vehicle_name):
		return false
	var index := fleet_sims.find(vehicle)
	if index < 0:
		return false
	if index == active_vehicle_index:
		var replacement_index := -1
		for candidate_index in range(fleet_sims.size()):
			if candidate_index != index and not _is_docked_child(fleet_sims[candidate_index].vehicle_name):
				replacement_index = candidate_index
				break
		if replacement_index < 0:
			return false
		_switch_vehicle(replacement_index)
		if index < active_vehicle_index:
			active_vehicle_index -= 1
	elif index < active_vehicle_index:
		active_vehicle_index -= 1
	fleet_sims.remove_at(index)
	rendezvous_launch_preparations.erase(vehicle.vehicle_name)
	docking_assists.erase(vehicle.vehicle_name)
	docking_assist_modes.erase(vehicle.vehicle_name)
	for preparation_vehicle in rendezvous_launch_preparations.keys():
		var preparation: Dictionary = rendezvous_launch_preparations[preparation_vehicle]
		if str(preparation.get("target_name", "")) == vehicle.vehicle_name:
			rendezvous_launch_preparations.erase(preparation_vehicle)
	vehicle.queue_free()
	active_vehicle_index = clampi(active_vehicle_index, 0, fleet_sims.size() - 1)
	_refresh_vehicle_selector()
	_switch_vehicle(active_vehicle_index)
	return true

func _is_docked_child(vehicle_name: String) -> bool:
	for link in docking_links:
		if bool(link.get("structural", true)) and str(link.get("child_name", "")) == vehicle_name:
			return true
	return false

func _is_vehicle_docked(vehicle_name: String) -> bool:
	for link in docking_links:
		if str(link.get("parent_name", "")) == vehicle_name or str(link.get("child_name", "")) == vehicle_name:
			return true
	return false

func _are_docked(first_name: String, second_name: String) -> bool:
	if first_name == second_name:
		return false
	var graph := _current_module_graph()
	return ModuleGraph.connected_to(graph, first_name).has(second_name)

func _update_docked_masses() -> void:
	for vehicle in fleet_sims:
		vehicle.docked_mass = 0.0
	for vehicle in fleet_sims:
		vehicle.docked_mass = _calculate_docked_descendant_mass(vehicle.vehicle_name, {})


func _calculate_docked_descendant_mass(parent_name: String, visited: Dictionary) -> float:
	if visited.has(parent_name):
		return 0.0
	visited[parent_name] = true
	var total_mass := 0.0
	for link in docking_links:
		if not bool(link.get("structural", true)) or str(link.get("parent_name", "")) != parent_name:
			continue
		var child_name := str(link.get("child_name", ""))
		if visited.has(child_name):
			continue
		var child := _find_vehicle_by_name(child_name)
		if child == null:
			continue
		total_mass += maxf(0.0, child._current_vehicle_mass() - child.docked_mass)
		total_mass += _calculate_docked_descendant_mass(child_name, visited)
	return total_mass

func _sync_docked_vehicles() -> void:
	for vehicle in fleet_sims:
		vehicle.docked_visuals.clear()
	for sync_pass in range(maxi(1, fleet_sims.size())):
		for link in docking_links:
			if not bool(link.get("structural", true)):
				continue
			var parent := _find_vehicle_by_name(str(link.get("parent_name", "")))
			var child := _find_vehicle_by_name(str(link.get("child_name", "")))
			if parent == null or child == null:
				continue
			var local_offset := Vector2(float(link.get("offset_x", 0.0)), float(link.get("offset_y", 0.0)))
			var world_offset := local_offset.rotated(parent.rotation_angle)
			child.rocket_position = parent.rocket_position + world_offset
			child.velocity = parent.velocity
			child.rotation_angle = parent.rotation_angle + float(link.get("rotation_offset", 0.0))
			child.angular_velocity = parent.angular_velocity
			child.sim_time = parent.sim_time
			var inventory_owner := _resource_inventory_owner(parent)
			if inventory_owner != null:
				child._sync_legacy_fuel_from_external_tanks(inventory_owner.resource_tanks)
				child.rcs_propellant_remaining = float(inventory_owner.docked_rcs_propellant.get(child.vehicle_name, child.rcs_propellant_remaining))
			child.landed = parent.landed
			child.crashed = parent.crashed
			child.landed_body_name = parent.landed_body_name
			child.landed_surface_normal = parent.landed_surface_normal
			child.autopilot_enabled = false
			child.guidance_enabled = false
			child.thrust_key_down = false
			child.docked_mass = 0.0
	var visited: Dictionary = {}
	for vehicle in fleet_sims:
		if not _is_docked_child(vehicle.vehicle_name):
			_build_docked_visuals_recursive(vehicle, visited)

func _build_docked_visuals_recursive(parent: SimulationView, visited: Dictionary) -> void:
	if parent == null or visited.has(parent.vehicle_name):
		return
	visited[parent.vehicle_name] = true
	for link in docking_links:
		if not bool(link.get("structural", true)) or str(link.get("parent_name", "")) != parent.vehicle_name:
			continue
		var child := _find_vehicle_by_name(str(link.get("child_name", "")))
		if child == null or visited.has(child.vehicle_name):
			continue
		_build_docked_visuals_recursive(child, visited)
		var local_offset := Vector2(float(link.get("offset_x", 0.0)), float(link.get("offset_y", 0.0)))
		var world_offset := local_offset.rotated(parent.rotation_angle)
		var child_mass_properties := child._vehicle_mass_properties()
		var relative_rotation := float(link.get("rotation_offset", 0.0))
		parent.docked_visuals.append({
			"name": child.vehicle_name,
			"direction": world_offset.normalized(),
			"offset": local_offset,
			"mass": float(child_mass_properties.get("mass", child._current_vehicle_mass())),
			"center_of_mass": Vector2(child_mass_properties.get("center_of_mass", Vector2.ZERO)).rotated(relative_rotation),
			"moment_of_inertia": float(child_mass_properties.get("moment_of_inertia", 0.0)),
			"rotation": parent.rotation_angle + relative_rotation,
			"design": {"name": child.vehicle_name, "payload_mass": child.payload_mass, "payload_type": child.payload_type, "payload_visual": child.payload_visual.duplicate(true), "stages": child.rocket_stages},
			"stage_index": child.stage_index
		})

func _current_module_graph() -> Dictionary:
	var module_ids: Array = []
	for vehicle in fleet_sims:
		module_ids.append(vehicle.vehicle_name)
	var graph := ModuleGraph.create(module_ids)
	for link in docking_links:
		var result := ModuleGraph.connect_modules(graph, str(link.get("parent_name", "")), str(link.get("child_name", "")), str(link.get("port_a", "")), str(link.get("port_b", "")))
		if bool(result.get("valid", false)):
			graph = result.graph
	return graph

func _dock_vehicle(target_name: String, own_port_uid: String = "", target_port_uid: String = "", require_clear_path: bool = false) -> bool:
	var target := _find_vehicle_by_name(target_name)
	if target == null or sim == null or target == sim:
		return false
	if sim.landed or sim.crashed or target.landed or target.crashed:
		return false
	var graph := _current_module_graph()
	var graph_members := ModuleGraph.connected_to(graph, sim.vehicle_name)
	var same_assembly := graph_members.has(target.vehicle_name)
	if not same_assembly and (_is_docked_child(sim.vehicle_name) or _is_docked_child(target.vehicle_name)):
		return false
	if not sim.has_rcs_installed() or not target.has_rcs_installed() or not sim.has_docking_port() or not target.has_docking_port():
		return false
	if not ModuleGraph.validate(graph).is_empty():
		return false
	var selected_pair := _available_docking_port_pair(sim, target, own_port_uid, target_port_uid, require_clear_path)
	if selected_pair.is_empty():
		return false
	var own_port: Dictionary = selected_pair.own
	var target_port: Dictionary = selected_pair.target
	var separation: float = Vector2(target_port.position).distance_to(Vector2(own_port.position))
	var relative_speed: float = (target.velocity - sim.velocity).length()
	var ports_aligned := Vector2(own_port.normal).dot(Vector2(target_port.normal)) <= -0.94
	if separation > DOCKING_CAPTURE_DISTANCE or relative_speed > DOCKING_CAPTURE_SPEED or not ports_aligned:
		return false
	var local_offset: Vector2 = (target.rocket_position - sim.rocket_position).rotated(-sim.rotation_angle)
	if not ModuleGraph.can_connect(graph, sim.vehicle_name, target.vehicle_name, str(own_port.get("part_uid", "")), str(target_port.get("part_uid", ""))):
		return false
	var child_staging_plan: Array = []
	if not same_assembly:
		child_staging_plan = target.staging_plan.duplicate(true)
		for tank_index in range(sim.resource_tanks.size()):
			var parent_tank: Dictionary = sim.resource_tanks[tank_index]
			if str(parent_tank.get("module_id", "")).is_empty():
				parent_tank["module_id"] = sim.vehicle_name
				sim.resource_tanks[tank_index] = parent_tank
		for tank_index in range(target.resource_tanks.size()):
			var tank: Dictionary = target.resource_tanks[tank_index]
			if str(tank.get("module_id", "")).is_empty():
				tank["module_id"] = target.vehicle_name
			target.resource_tanks[tank_index] = tank
		sim.resource_tanks = ResourceNetwork.merge_tank_states(sim.resource_tanks, target.resource_tanks)
		sim._sync_legacy_fuel_from_tanks()
		target.resource_tanks.clear()
		target.resource_inventory_external = true
		target.fuel = 0.0
		sim.docked_rcs_propellant[target.vehicle_name] = target.rcs_propellant_remaining
		for nested_module in target.docked_rcs_propellant:
			sim.docked_rcs_propellant[nested_module] = float(target.docked_rcs_propellant[nested_module])
		sim.rcs_propellant_remaining += target.rcs_propellant_remaining
		target.rcs_propellant_remaining = 0.0
		target.docked_rcs_propellant.clear()
	docking_links.append({
		"parent_name": sim.vehicle_name,
		"child_name": target.vehicle_name,
		"offset_x": local_offset.x,
		"offset_y": local_offset.y,
		"rotation_offset": target.rotation_angle - sim.rotation_angle,
		"port_a": str(own_port.get("part_uid", "")),
		"port_b": str(target_port.get("part_uid", "")),
		"child_staging_plan": child_staging_plan,
		"structural": not same_assembly
	})
	if not same_assembly:
		sim.staging_plan = StagingSystem.merge_plans(sim.staging_plan, child_staging_plan)
		target.staging_plan = []
	docking_assists.erase(sim.vehicle_name)
	docking_assists.erase(target.vehicle_name)
	docking_assist_modes.erase(sim.vehicle_name)
	docking_assist_modes.erase(target.vehicle_name)
	for assist_vehicle in docking_assists.keys():
		if str(docking_assists[assist_vehicle]) == target.vehicle_name:
			docking_assists.erase(assist_vehicle)
	target.autopilot_enabled = false
	target.guidance_enabled = false
	target.thrust_key_down = false
	target.input_enabled = false
	_update_docked_masses()
	_sync_docked_vehicles()
	return true


func _rebuild_docking_spanning_tree(root_name: String) -> void:
	var graph := _current_module_graph()
	var module_group := ModuleGraph.connected_to(graph, root_name)
	if module_group.size() <= 1:
		return
	var visited: Dictionary = {root_name: true}
	var tree_connections: Dictionary = {}
	var queue: Array = [root_name]
	while not queue.is_empty():
		var current := str(queue.pop_front())
		for connection in graph.get("connections", []):
			if not connection is Dictionary:
				continue
			var first := str(connection.get("a", ""))
			var second := str(connection.get("b", ""))
			var neighbour := second if first == current else (first if second == current else "")
			if neighbour.is_empty() or visited.has(neighbour):
				continue
			visited[neighbour] = true
			queue.append(neighbour)
			var connection_id := str(connection.get("id", ""))
			tree_connections[connection_id] = true
			var parent := _find_vehicle_by_name(current)
			var child := _find_vehicle_by_name(neighbour)
			if parent == null or child == null:
				continue
			for link_index in range(docking_links.size()):
				var link: Dictionary = docking_links[link_index]
				var link_id := str(link.get("port_a", "")) + "|" + str(link.get("port_b", ""))
				var reverse_id := str(link.get("port_b", "")) + "|" + str(link.get("port_a", ""))
				if link_id != connection_id and reverse_id != connection_id:
					continue
				if str(link.get("parent_name", "")) != current:
					link["parent_name"] = current
					link["child_name"] = neighbour
					var old_port_a := str(link.get("port_a", ""))
					link["port_a"] = str(link.get("port_b", ""))
					link["port_b"] = old_port_a
				link["structural"] = true
				var offset := (child.rocket_position - parent.rocket_position).rotated(-parent.rotation_angle)
				link["offset_x"] = offset.x
				link["offset_y"] = offset.y
				link["rotation_offset"] = child.rotation_angle - parent.rotation_angle
				docking_links[link_index] = link
				break
	for link_index in range(docking_links.size()):
		var link: Dictionary = docking_links[link_index]
		if not module_group.has(str(link.get("parent_name", ""))) or not module_group.has(str(link.get("child_name", ""))):
			continue
		var link_id := str(link.get("port_a", "")) + "|" + str(link.get("port_b", ""))
		var reverse_id := str(link.get("port_b", "")) + "|" + str(link.get("port_a", ""))
		link["structural"] = tree_connections.has(link_id) or tree_connections.has(reverse_id)
		docking_links[link_index] = link


func _undock_vehicle(target_name: String, port_uid: String = "") -> bool:
	for index in range(docking_links.size()):
		var link: Dictionary = docking_links[index]
		if not ((str(link.parent_name) == sim.vehicle_name and str(link.child_name) == target_name) or (str(link.parent_name) == target_name and str(link.child_name) == sim.vehicle_name)):
			continue
		if not port_uid.is_empty() and port_uid not in [str(link.get("port_a", "")), str(link.get("port_b", ""))]:
			continue
		var parent_name := str(link.get("parent_name", ""))
		var child_name := str(link.get("child_name", ""))
		docking_links.remove_at(index)
		var remaining_graph := _current_module_graph()
		var remaining_group := ModuleGraph.connected_to(remaining_graph, parent_name)
		if remaining_group.has(child_name):
			if bool(link.get("structural", true)):
				var assembly_root := _resource_inventory_owner(_find_vehicle_by_name(parent_name))
				if assembly_root != null:
					_rebuild_docking_spanning_tree(assembly_root.vehicle_name)
			_update_docked_masses()
			_sync_docked_vehicles()
			return true
		var parent := _find_vehicle_by_name(parent_name)
		var child := _find_vehicle_by_name(child_name)
		if parent == null or child == null:
			return false
		var child_group := ModuleGraph.connected_to(remaining_graph, child_name)
		var child_modules: Dictionary = {}
		for module_name in child_group:
			child_modules[str(module_name)] = true
		var inventory_owner := _resource_inventory_owner(parent)
		if inventory_owner == null:
			return false
		var retained_tanks: Array = []
		child.resource_tanks.clear()
		for tank_variant in inventory_owner.resource_tanks:
			if not tank_variant is Dictionary:
				continue
			var tank: Dictionary = tank_variant
			if child_modules.has(str(tank.get("module_id", ""))):
				child.resource_tanks.append(tank.duplicate(true))
			else:
				retained_tanks.append(tank.duplicate(true))
		inventory_owner.resource_tanks = retained_tanks
		child.resource_inventory_external = false
		child._sync_legacy_fuel_from_tanks()
		var retained_rcs: Dictionary = {}
		child.docked_rcs_propellant.clear()
		for module_name in inventory_owner.docked_rcs_propellant:
			if child_modules.has(str(module_name)):
				if str(module_name) == child_name:
					child.rcs_propellant_remaining = float(inventory_owner.docked_rcs_propellant[module_name])
				else:
					child.docked_rcs_propellant[str(module_name)] = float(inventory_owner.docked_rcs_propellant[module_name])
			else:
				retained_rcs[str(module_name)] = float(inventory_owner.docked_rcs_propellant[module_name])
		inventory_owner.docked_rcs_propellant = retained_rcs
		inventory_owner.rcs_propellant_remaining = maxf(0.0, inventory_owner.rcs_propellant_remaining - child.rcs_propellant_remaining)
		inventory_owner._sync_legacy_fuel_from_tanks()
		child.staging_plan = StagingSystem.filter_module_plan_members(inventory_owner.staging_plan, child_modules)
		inventory_owner.staging_plan = StagingSystem.remove_module_plan_members(inventory_owner.staging_plan, child_modules)
		child.action_stage_index = clampi(child.action_stage_index, 0, maxi(0, child.staging_plan.size() - 1))
		inventory_owner.staging_changed.emit()
		child.input_enabled = child == sim
		var separation_axis := Vector2(float(link.get("offset_x", 1.0)), float(link.get("offset_y", 0.0))).rotated(parent.rotation_angle).normalized()
		if separation_axis.length_squared() > 0.0:
			var parent_mass := maxf(1.0, inventory_owner._current_vehicle_mass())
			var child_mass := maxf(1.0, child._current_vehicle_mass())
			var separation_speed := 0.5
			inventory_owner.velocity -= separation_axis * separation_speed * child_mass / (parent_mass + child_mass)
			child.velocity += separation_axis * separation_speed * parent_mass / (parent_mass + child_mass)
		_update_docked_masses()
		_sync_docked_vehicles()
		return true
	return false

func _resource_inventory_owner(vehicle: SimulationView) -> SimulationView:
	if vehicle == null:
		return null
	var current := vehicle
	var visited: Dictionary = {}
	while not visited.has(current.vehicle_name):
		visited[current.vehicle_name] = true
		var parent_name := ""
		for link in docking_links:
			if bool(link.get("structural", true)) and str(link.get("child_name", "")) == current.vehicle_name:
				parent_name = str(link.get("parent_name", ""))
				break
		if parent_name.is_empty():
			return current
		var parent := _find_vehicle_by_name(parent_name)
		if parent == null:
			return current
		current = parent
	return current

func _module_rcs_propellant_capacity(vehicle: SimulationView) -> float:
	if vehicle == null:
		return 0.0
	var capacity := 0.0
	for index in range(vehicle.stage_index, vehicle.rocket_stages.size()):
		capacity += RocketDesign.stage_rcs_propellant_capacity(vehicle.rocket_stages[index])
	return capacity


func _module_rcs_propellant_amount(inventory_owner: SimulationView, vehicle: SimulationView) -> float:
	if inventory_owner == null or vehicle == null:
		return 0.0
	if vehicle == inventory_owner:
		var attached_amount := 0.0
		for module_name in inventory_owner.docked_rcs_propellant:
			attached_amount += maxf(0.0, float(inventory_owner.docked_rcs_propellant[module_name]))
		return maxf(0.0, inventory_owner.rcs_propellant_remaining - attached_amount)
	return maxf(0.0, float(inventory_owner.docked_rcs_propellant.get(vehicle.vehicle_name, vehicle.rcs_propellant_remaining)))


func _transfer_rcs_propellant_between_modules(source_vehicle: SimulationView, destination_vehicle: SimulationView, amount: float) -> float:
	if source_vehicle == null or destination_vehicle == null or source_vehicle == destination_vehicle:
		return 0.0
	if not _are_docked(source_vehicle.vehicle_name, destination_vehicle.vehicle_name):
		return 0.0
	var inventory_owner := _resource_inventory_owner(source_vehicle)
	if inventory_owner == null or inventory_owner != _resource_inventory_owner(destination_vehicle):
		return 0.0
	var source_amount := _module_rcs_propellant_amount(inventory_owner, source_vehicle)
	var destination_amount := _module_rcs_propellant_amount(inventory_owner, destination_vehicle)
	var destination_room := maxf(0.0, _module_rcs_propellant_capacity(destination_vehicle) - destination_amount)
	var transferred := minf(maxf(0.0, amount), minf(source_amount, destination_room))
	if transferred <= 0.000001:
		return 0.0
	if source_vehicle != inventory_owner:
		inventory_owner.docked_rcs_propellant[source_vehicle.vehicle_name] = source_amount - transferred
	if destination_vehicle != inventory_owner:
		inventory_owner.docked_rcs_propellant[destination_vehicle.vehicle_name] = destination_amount + transferred
	_sync_docked_vehicles()
	_update_docked_masses()
	return transferred


func _transfer_between_tanks(source_vehicle_name: String, source_part_id: String, destination_vehicle_name: String, destination_part_id: String, resource: String, amount: float) -> float:
	var source_vehicle := _find_vehicle_by_name(source_vehicle_name)
	var destination_vehicle := _find_vehicle_by_name(destination_vehicle_name)
	if source_vehicle == null or destination_vehicle == null:
		return 0.0
	if resource == "rcs_propellant":
		if source_part_id != "__rcs_propellant__" or destination_part_id != "__rcs_propellant__":
			return 0.0
		return _transfer_rcs_propellant_between_modules(source_vehicle, destination_vehicle, amount)
	var connected := source_vehicle == destination_vehicle or _are_docked(source_vehicle_name, destination_vehicle_name)
	if not connected:
		return 0.0
	var inventory_owner := _resource_inventory_owner(source_vehicle)
	if inventory_owner == null or inventory_owner != _resource_inventory_owner(destination_vehicle):
		return 0.0
	for source_index in range(inventory_owner.resource_tanks.size()):
		if str(inventory_owner.resource_tanks[source_index].get("part_uid", "")) != source_part_id:
			continue
		for destination_index in range(inventory_owner.resource_tanks.size()):
			if str(inventory_owner.resource_tanks[destination_index].get("part_uid", "")) != destination_part_id:
				continue
			var source: Dictionary = inventory_owner.resource_tanks[source_index].duplicate(true)
			var destination: Dictionary = inventory_owner.resource_tanks[destination_index].duplicate(true)
			var transferred := ResourceNetwork.transfer_between_tanks(source, destination, resource, amount, true)
			inventory_owner.resource_tanks[source_index] = source
			inventory_owner.resource_tanks[destination_index] = destination
			inventory_owner._sync_legacy_fuel_from_tanks()
			if transferred > 0.0:
				_sync_docked_vehicles()
				_update_docked_masses()
			return transferred
	return 0.0

func _set_vehicle_component_state(vehicle: SimulationView, part_uid: String, property: String, value: Variant) -> void:
	if vehicle == null:
		return
	vehicle.set_component_state(part_uid, property, value)
	var owner := _resource_inventory_owner(vehicle)
	if property == "fuel_supply_enabled" and owner != null:
		for tank_index in range(owner.resource_tanks.size()):
			var tank: Dictionary = owner.resource_tanks[tank_index]
			if str(tank.get("part_uid", "")) == part_uid:
				tank["fuel_supply_enabled"] = bool(value)
				owner.resource_tanks[tank_index] = tank
		owner._sync_legacy_fuel_from_tanks()
	_sync_docked_vehicles()

func _show_part_actions(part_uid: String) -> void:
	if not is_instance_valid(sim):
		return
	var selected_component: Dictionary = {}
	var part_owner: SimulationView = sim
	for vehicle in fleet_sims:
		for stage in vehicle.rocket_stages:
			for component in stage.get("components", []):
				if str(component.get("part_uid", "")) == part_uid:
					selected_component = component
					part_owner = vehicle
					break
			if not selected_component.is_empty():
				break
		if not selected_component.is_empty():
			break
	if selected_component.is_empty():
		return
	var kind := str(selected_component.get("kind", ""))
	var window := Window.new()
	window.title = str(selected_component.get("label", selected_component.get("id", "SPACECRAFT PART"))).to_upper()
	window.size = Vector2i(340, 260)
	window.min_size = Vector2i(300, 220)
	window.transient = true
	window.exclusive = true
	add_child(window)
	window.close_requested.connect(window.queue_free)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	layout.add_theme_constant_override("margin_left", 12)
	layout.add_theme_constant_override("margin_right", 12)
	layout.add_theme_constant_override("margin_top", 12)
	layout.add_theme_constant_override("margin_bottom", 12)
	window.add_child(layout)
	var detail := Label.new()
	detail.text = "%s  •  %.0f kg" % [kind.replace("_", " ").to_upper(), float(selected_component.get("dry_mass", 0.0))]
	layout.add_child(detail)
	if bool(selected_component.get("solid_motor", false)):
		var ignition_button := Button.new()
		ignition_button.text = "IGNITE SOLID MOTOR" if not bool(selected_component.get("ignited", false)) else "SOLID MOTOR IGNITED"
		ignition_button.disabled = bool(selected_component.get("ignited", false))
		ignition_button.pressed.connect(func():
			_set_vehicle_component_state(part_owner, part_uid, "ignited", true)
			window.queue_free()
		)
		layout.add_child(ignition_button)
	if bool(selected_component.get("deployable", false)):
		var deploy_button := Button.new()
		deploy_button.text = "RETRACT" if bool(selected_component.get("deployed", false)) else "DEPLOY"
		deploy_button.pressed.connect(func():
			_set_vehicle_component_state(part_owner, part_uid, "deployed", not bool(selected_component.get("deployed", false)))
			window.queue_free()
		)
		layout.add_child(deploy_button)
	if kind in ["engine", "radial"]:
		var engine_button := Button.new()
		engine_button.text = "SHUT DOWN ENGINE" if bool(selected_component.get("engine_enabled", true)) else "ACTIVATE ENGINE"
		engine_button.pressed.connect(func():
			_set_vehicle_component_state(part_owner, part_uid, "engine_enabled", not bool(selected_component.get("engine_enabled", true)))
			window.queue_free()
		)
		layout.add_child(engine_button)
	elif kind == "rcs":
		var rcs_button := Button.new()
		rcs_button.text = "DISABLE RCS" if bool(selected_component.get("rcs_enabled", true)) else "ENABLE RCS"
		rcs_button.pressed.connect(func():
			_set_vehicle_component_state(part_owner, part_uid, "rcs_enabled", not bool(selected_component.get("rcs_enabled", true)))
			window.queue_free()
		)
		layout.add_child(rcs_button)
	elif kind == "tank":
		if float(selected_component.get("rcs_propellant_capacity", 0.0)) > 0.0:
			var rcs_capacity := Label.new()
			rcs_capacity.text = "RCS PROPELLANT CAPACITY  •  %.0f kg" % float(selected_component.get("rcs_propellant_capacity", 0.0))
			layout.add_child(rcs_capacity)
		else:
			var fuel_button := Button.new()
			fuel_button.text = "DISABLE FUEL SUPPLY" if bool(selected_component.get("fuel_supply_enabled", true)) else "ENABLE FUEL SUPPLY"
			fuel_button.pressed.connect(func():
				_set_vehicle_component_state(part_owner, part_uid, "fuel_supply_enabled", not bool(selected_component.get("fuel_supply_enabled", true)))
				window.queue_free()
			)
			layout.add_child(fuel_button)
	if kind == "docking_port":
		var docking_button := Button.new()
		docking_button.text = "DOCK / UNDOCK AT THIS CONNECTOR"
		docking_button.pressed.connect(func():
			window.queue_free()
			_show_docking_panel(part_uid)
		)
		layout.add_child(docking_button)
	window.popup_centered()

func _show_tank_transfer_panel() -> void:
	var window := Window.new()
	window.title = "INDIVIDUAL TANK TRANSFER"
	window.size = Vector2i(460, 520)
	window.min_size = Vector2i(400, 440)
	window.transient = true
	window.exclusive = true
	add_child(window)
	window.close_requested.connect(window.queue_free)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 10)
	layout.add_theme_constant_override("margin_left", 14)
	layout.add_theme_constant_override("margin_right", 14)
	layout.add_theme_constant_override("margin_top", 14)
	layout.add_theme_constant_override("margin_bottom", 14)
	window.add_child(layout)
	var source_label := Label.new()
	source_label.text = "SOURCE SPACECRAFT / TANK"
	layout.add_child(source_label)
	var source_vehicle := OptionButton.new()
	layout.add_child(source_vehicle)
	var source_tank := OptionButton.new()
	layout.add_child(source_tank)
	var destination_label := Label.new()
	destination_label.text = "DESTINATION SPACECRAFT / TANK"
	layout.add_child(destination_label)
	var destination_vehicle := OptionButton.new()
	layout.add_child(destination_vehicle)
	var destination_tank := OptionButton.new()
	layout.add_child(destination_tank)
	var resource_selector := OptionButton.new()
	layout.add_child(resource_selector)
	var amount_input := SpinBox.new()
	amount_input.min_value = 0.001
	amount_input.max_value = 100000000000.0
	amount_input.step = 1.0
	amount_input.value = 100.0
	amount_input.suffix = " units"
	layout.add_child(amount_input)
	_attach_numeric_slider(amount_input)
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 48
	layout.add_child(status)
	var transfer_button := Button.new()
	transfer_button.text = "TRANSFER BETWEEN TANKS"
	transfer_button.custom_minimum_size.y = 42
	layout.add_child(transfer_button)
	for vehicle in fleet_sims:
		source_vehicle.add_item(vehicle.vehicle_name)
		destination_vehicle.add_item(vehicle.vehicle_name)
		if vehicle == sim:
			source_vehicle.select(source_vehicle.item_count - 1)
			destination_vehicle.select(destination_vehicle.item_count - 1)
	var refresh_tanks := func(vehicle_picker: OptionButton, tank_picker: OptionButton) -> void:
		tank_picker.clear()
		if vehicle_picker.item_count == 0:
			return
		var vehicle := _find_vehicle_by_name(vehicle_picker.get_item_text(vehicle_picker.selected))
		if vehicle == null:
			return
		var inventory_owner := _resource_inventory_owner(vehicle)
		if inventory_owner == null:
			return
		for tank in inventory_owner.resource_tanks:
			if str(tank.get("module_id", vehicle.vehicle_name)) != vehicle.vehicle_name:
				continue
			var capacities: Dictionary = tank.get("resource_capacities", {})
			var resources: Dictionary = tank.get("resources", {})
			var resource_names: PackedStringArray = []
			for resource in capacities:
				if float(capacities[resource]) > 0.0:
					resource_names.append(str(resource))
			if resource_names.is_empty():
				continue
			tank_picker.add_item("%s  [%s]" % [str(tank.get("part_uid", "Tank")), ", ".join(resource_names)])
			tank_picker.set_item_metadata(tank_picker.item_count - 1, str(tank.get("part_uid", "")))
		if _module_rcs_propellant_capacity(vehicle) > 0.0:
			tank_picker.add_item("RCS PROPELLANT SYSTEM")
			tank_picker.set_item_metadata(tank_picker.item_count - 1, "__rcs_propellant__")
	var refresh_resources := func() -> void:
		resource_selector.clear()
		if source_tank.item_count == 0 or destination_tank.item_count == 0:
			return
		var source_vehicle_value := _find_vehicle_by_name(source_vehicle.get_item_text(source_vehicle.selected))
		var destination_vehicle_value := _find_vehicle_by_name(destination_vehicle.get_item_text(destination_vehicle.selected))
		if source_vehicle_value == null or destination_vehicle_value == null:
			return
		var source_owner := _resource_inventory_owner(source_vehicle_value)
		var destination_owner := _resource_inventory_owner(destination_vehicle_value)
		if source_owner == null or destination_owner != source_owner:
			return
		var source_part_id := str(source_tank.get_item_metadata(source_tank.selected))
		var destination_part_id := str(destination_tank.get_item_metadata(destination_tank.selected))
		var source_is_rcs := source_part_id == "__rcs_propellant__"
		var destination_is_rcs := destination_part_id == "__rcs_propellant__"
		if source_is_rcs or destination_is_rcs:
			var connected := source_vehicle_value != destination_vehicle_value and _are_docked(source_vehicle_value.vehicle_name, destination_vehicle_value.vehicle_name)
			if source_is_rcs and destination_is_rcs and _module_rcs_propellant_capacity(source_vehicle_value) > 0.0 and _module_rcs_propellant_capacity(destination_vehicle_value) > 0.0:
				resource_selector.add_item("RCS PROPELLANT")
				resource_selector.set_item_metadata(resource_selector.item_count - 1, "rcs_propellant")
			transfer_button.disabled = not connected or resource_selector.item_count == 0
			status.text = "Select a spacecraft with RCS capacity and a connected destination." if connected else "Spacecraft must be docked before propellant can be transferred."
			return
		var source_state: Dictionary = {}
		var destination_state: Dictionary = {}
		for tank in source_owner.resource_tanks:
			if str(tank.get("part_uid", "")) == str(source_tank.get_item_metadata(source_tank.selected)):
				source_state = tank
		for tank in source_owner.resource_tanks:
			if str(tank.get("part_uid", "")) == str(destination_tank.get_item_metadata(destination_tank.selected)):
				destination_state = tank
		var source_caps: Dictionary = source_state.get("resource_capacities", {})
		var destination_caps: Dictionary = destination_state.get("resource_capacities", {})
		for resource in source_caps:
			if destination_caps.has(resource) and str(resource) != "solid_propellant":
				resource_selector.add_item(str(resource).replace("_", " ").to_upper())
				resource_selector.set_item_metadata(resource_selector.item_count - 1, str(resource))
		var connected := source_vehicle_value == destination_vehicle_value or _are_docked(source_vehicle_value.vehicle_name, destination_vehicle_value.vehicle_name)
		transfer_button.disabled = not connected or resource_selector.item_count == 0
		status.text = "Tanks must belong to the same spacecraft or docked spacecraft. Solid motor propellant cannot be transferred." if not connected else "Select a shared resource type and amount."
	var refresh := func() -> void:
		refresh_tanks.call(source_vehicle, source_tank)
		refresh_tanks.call(destination_vehicle, destination_tank)
		refresh_resources.call()
	source_vehicle.item_selected.connect(func(_index: int): refresh.call())
	destination_vehicle.item_selected.connect(func(_index: int): refresh.call())
	source_tank.item_selected.connect(func(_index: int): refresh_resources.call())
	destination_tank.item_selected.connect(func(_index: int): refresh_resources.call())
	transfer_button.pressed.connect(func():
		if source_tank.item_count == 0 or destination_tank.item_count == 0 or resource_selector.item_count == 0:
			return
		var source_name := source_vehicle.get_item_text(source_vehicle.selected)
		var destination_name := destination_vehicle.get_item_text(destination_vehicle.selected)
		var amount := _transfer_between_tanks(source_name, str(source_tank.get_item_metadata(source_tank.selected)), destination_name, str(destination_tank.get_item_metadata(destination_tank.selected)), str(resource_selector.get_item_metadata(resource_selector.selected)), amount_input.value)
		status.text = "Transferred %.3f units." % amount if amount > 0.0 else "No transfer possible. Check supply, transfer valves and tank capacity."
		refresh_resources.call()
	)
	refresh.call()
	window.popup_centered()

func _sync_external_module_fuel(module: SimulationView, inventory_owner: SimulationView) -> void:
	if module == null or inventory_owner == null or not module.resource_inventory_external:
		return
	for stage_index_value in range(module.stage_fuel_remaining.size()):
		var tank_indices: Array[int] = []
		var capacity_total := 0.0
		for index in range(inventory_owner.resource_tanks.size()):
			var tank: Dictionary = inventory_owner.resource_tanks[index]
			if str(tank.get("module_id", "")) != module.vehicle_name or int(tank.get("stage_index", -1)) != stage_index_value:
				continue
			var capacity := float(tank.get("resource_capacities", {}).get("liquid_propellant", 0.0))
			if capacity > 0.0:
				tank_indices.append(index)
				capacity_total += capacity
		if capacity_total <= 0.0:
			continue
		var desired := clampf(float(module.stage_fuel_remaining[stage_index_value]), 0.0, capacity_total)
		for index in tank_indices:
			var tank: Dictionary = inventory_owner.resource_tanks[index]
			var resources: Dictionary = tank.get("resources", {}).duplicate(true)
			var capacity := float(tank.get("resource_capacities", {}).get("liquid_propellant", 0.0))
			resources["liquid_propellant"] = desired * capacity / capacity_total
			tank["resources"] = resources
			inventory_owner.resource_tanks[index] = tank

func _transfer_fuel(from_name: String, to_name: String) -> float:
	if from_name == to_name or not _are_docked(from_name, to_name):
		return 0.0
	var donor := _find_vehicle_by_name(from_name)
	var recipient := _find_vehicle_by_name(to_name)
	if donor == null or recipient == null or donor.infinite_weightless_fuel or recipient.infinite_weightless_fuel:
		return 0.0
	var inventory_owner := _resource_inventory_owner(donor)
	if inventory_owner == null or inventory_owner != _resource_inventory_owner(recipient):
		return 0.0
	if not inventory_owner.resource_inventory_external:
		inventory_owner._reconcile_legacy_fuel_inventory()
	else:
		inventory_owner._sync_legacy_fuel_from_tanks()
	_sync_external_module_fuel(donor, inventory_owner)
	_sync_external_module_fuel(recipient, inventory_owner)
	var available := 0.0
	var recipient_remaining := 0.0
	for amount in donor.stage_fuel_remaining:
		available += maxf(0.0, float(amount))
	for amount in recipient.stage_fuel_remaining:
		recipient_remaining += maxf(0.0, float(amount))
	var room := maxf(0.0, recipient.total_propellant_capacity() - recipient_remaining)
	var remaining := minf(available, room)
	var transferred := 0.0
	for source_index in range(inventory_owner.resource_tanks.size()):
		var source: Dictionary = inventory_owner.resource_tanks[source_index]
		if str(source.get("module_id", "")) != donor.vehicle_name:
			continue
		for destination_index in range(inventory_owner.resource_tanks.size()):
			var destination: Dictionary = inventory_owner.resource_tanks[destination_index]
			if str(destination.get("module_id", "")) != recipient.vehicle_name:
				continue
			var moved := ResourceNetwork.transfer_between_tanks(source, destination, "liquid_propellant", remaining, true)
			inventory_owner.resource_tanks[source_index] = source
			inventory_owner.resource_tanks[destination_index] = destination
			transferred += moved
			remaining -= moved
			if remaining <= 0.000001:
				break
		if remaining <= 0.000001:
			break
	for resource in ["xenon", "electricity"]:
		for source_index in range(inventory_owner.resource_tanks.size()):
			var source: Dictionary = inventory_owner.resource_tanks[source_index]
			if str(source.get("module_id", "")) != donor.vehicle_name or float(source.get("resources", {}).get(resource, 0.0)) <= 0.0:
				continue
			for destination_index in range(inventory_owner.resource_tanks.size()):
				var destination: Dictionary = inventory_owner.resource_tanks[destination_index]
				if str(destination.get("module_id", "")) != recipient.vehicle_name:
					continue
				if float(destination.get("resource_capacities", {}).get(resource, 0.0)) <= float(destination.get("resources", {}).get(resource, 0.0)):
					continue
				var moved := ResourceNetwork.transfer_between_tanks(source, destination, resource, INF, true)
				inventory_owner.resource_tanks[source_index] = source
				inventory_owner.resource_tanks[destination_index] = destination
				transferred += moved
				break
	inventory_owner._sync_legacy_fuel_from_tanks()
	_sync_docked_vehicles()
	_update_docked_masses()
	return transferred


func _build_flight_hud() -> void:
	mode = "flight"
	if is_instance_valid(hud_root):
		hud_root.queue_free()
	if is_instance_valid(sim):
		sim.visible = true
		sim.set_process(false)
		sim.set_physics_process(false)
	hud_root = Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(hud_root)

	var top := PanelContainer.new()
	top.custom_minimum_size = Vector2(0, 0)
	flight_hud_top = top
	hud_root.add_child(top)
	var info := VBoxContainer.new()
	top.add_child(info)
	var heading := Label.new()
	heading.text = "GRAVITY  /  FLIGHT SYSTEMS"
	heading.add_theme_color_override("font_color", Color(0.45, 0.78, 1))
	info.add_child(heading)
	status_label = Label.new()
	status_label.text = "READY  •  EARTH SYSTEM"
	info.add_child(status_label)
	network_lobby_code_label = Label.new()
	network_lobby_code_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	network_lobby_code_label.visible = not network_lobby_code.is_empty()
	if not network_lobby_code.is_empty():
		network_lobby_code_label.text = "LOBBY CODE  %s" % network_lobby_code
	info.add_child(network_lobby_code_label)
	network_match_label = Label.new()
	network_match_label.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	network_match_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	network_match_label.visible = not network_role.is_empty()
	info.add_child(network_match_label)
	network_roster_panel = VBoxContainer.new()
	network_roster_panel.name = "NetworkPlayerRoster"
	network_roster_panel.add_theme_constant_override("separation", 3)
	network_roster_panel.visible = not network_role.is_empty()
	info.add_child(network_roster_panel)
	if network_role == "host":
		var preparation_controls := HBoxContainer.new()
		preparation_controls.name = "NetworkPreparationControls"
		var preparation_label := Label.new()
		preparation_label.text = "PREPARATION (SECONDS)"
		preparation_controls.add_child(preparation_label)
		var preparation_input := SpinBox.new()
		preparation_input.min_value = 0
		preparation_input.max_value = 900
		preparation_input.step = 15
		preparation_input.value = network_preparation_seconds
		preparation_input.custom_minimum_size.x = 100
		preparation_input.value_changed.connect(_host_set_preparation_time)
		preparation_controls.add_child(preparation_input)
		_attach_numeric_slider(preparation_input)
		var start_match_button := Button.new()
		start_match_button.text = "START MATCH NOW"
		start_match_button.pressed.connect(_host_start_match_now)
		preparation_controls.add_child(start_match_button)
		info.add_child(preparation_controls)
		preparation_controls.visible = str(network_match.get("phase", "waiting")) in ["waiting", "preparing"]
	if network_role == "host" and network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING]:
		var competitive_controls := HBoxContainer.new()
		competitive_controls.name = "NetworkCompetitiveControls"
		var target_label := Label.new()
		target_label.text = "TARGET POINTS"
		competitive_controls.add_child(target_label)
		var target_input := SpinBox.new()
		target_input.min_value = 100
		target_input.max_value = 100000
		target_input.step = 100
		target_input.value = float(network_match.get("score_limit", 500))
		target_input.custom_minimum_size.x = 110
		target_input.visible = network_game_mode != MultiplayerGameModes.LAST_SPACECRAFT_STANDING
		competitive_controls.add_child(target_input)
		_attach_numeric_slider(target_input)
		var duration_label := Label.new()
		duration_label.text = "DURATION (MIN)"
		competitive_controls.add_child(duration_label)
		var duration_input := SpinBox.new()
		duration_input.min_value = 1
		duration_input.max_value = 120
		duration_input.step = 1
		duration_input.value = float(network_match.get("match_duration_seconds", 600.0)) / 60.0
		duration_input.custom_minimum_size.x = 90
		competitive_controls.add_child(duration_input)
		_attach_numeric_slider(duration_input)
		var condition_picker := OptionButton.new()
		condition_picker.add_item("First to target", 0)
		condition_picker.add_item("Highest at time", 1)
		condition_picker.select(1 if str(network_match.get("deathmatch_win_condition", "")) == "highest_at_time" else 0)
		condition_picker.visible = network_game_mode != MultiplayerGameModes.LAST_SPACECRAFT_STANDING
		competitive_controls.add_child(condition_picker)
		var apply_rules := func():
			_host_apply_competitive_controls(float(target_input.value), float(duration_input.value) * 60.0, "highest_at_time" if condition_picker.get_selected_id() == 1 else "first_to_points")
		target_input.value_changed.connect(func(_value: float): apply_rules.call())
		duration_input.value_changed.connect(func(_value: float): apply_rules.call())
		condition_picker.item_selected.connect(func(_index: int): apply_rules.call())
		info.add_child(competitive_controls)
		competitive_controls.visible = str(network_match.get("phase", "waiting")) in ["waiting", "preparing"]
	if network_role == "host":
		var moderation_row := HBoxContainer.new()
		moderation_row.name = "NetworkModerationControls"
		network_moderation_peer_picker = OptionButton.new()
		network_moderation_peer_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		moderation_row.add_child(network_moderation_peer_picker)
		network_kick_player_button = Button.new()
		network_kick_player_button.text = "KICK PLAYER"
		network_kick_player_button.pressed.connect(_host_kick_selected_player)
		moderation_row.add_child(network_kick_player_button)
		network_transfer_host_button = Button.new()
		network_transfer_host_button.text = "TRANSFER HOST"
		network_transfer_host_button.pressed.connect(_host_transfer_selected_player)
		network_transfer_host_button.visible = network_transport == "eos"
		moderation_row.add_child(network_transfer_host_button)
		info.add_child(moderation_row)
		_refresh_network_moderation_controls()
	if network_transport == "eos" and network_moderation_role in ["owner", "admin"]:
		var ban_panel := VBoxContainer.new()
		ban_panel.name = "NetworkGlobalModerationControls"
		var ban_heading := Label.new()
		ban_heading.text = "GLOBAL MODERATION"
		ban_panel.add_child(ban_heading)
		network_ban_target_picker = OptionButton.new()
		ban_panel.add_child(network_ban_target_picker)
		network_ban_reason_input = LineEdit.new()
		network_ban_reason_input.placeholder_text = "Reason for moderation action"
		ban_panel.add_child(network_ban_reason_input)
		network_permanent_ban_toggle = CheckBox.new()
		network_permanent_ban_toggle.text = "Permanent ban (owner only)"
		network_permanent_ban_toggle.visible = network_moderation_role == "owner"
		ban_panel.add_child(network_permanent_ban_toggle)
		var ban_actions := HBoxContainer.new()
		network_ban_button = Button.new()
		network_ban_button.text = "BAN"
		network_ban_button.pressed.connect(_moderation_issue_ban)
		ban_actions.add_child(network_ban_button)
		network_unban_button = Button.new()
		network_unban_button.text = "UNBAN"
		network_unban_button.pressed.connect(_moderation_unban)
		ban_actions.add_child(network_unban_button)
		if network_moderation_role == "owner":
			network_admin_button = Button.new()
			network_admin_button.text = "GRANT ADMIN"
			network_admin_button.pressed.connect(_moderation_grant_admin)
			ban_actions.add_child(network_admin_button)
			network_remove_admin_button = Button.new()
			network_remove_admin_button.text = "REMOVE ADMIN"
			network_remove_admin_button.pressed.connect(_moderation_remove_admin)
			ban_actions.add_child(network_remove_admin_button)
		network_view_bans_button = Button.new()
		network_view_bans_button.text = "VIEW BANS"
		network_view_bans_button.pressed.connect(_moderation_view_bans)
		ban_actions.add_child(network_view_bans_button)
		network_view_audit_button = Button.new()
		network_view_audit_button.text = "AUDIT LOG"
		network_view_audit_button.pressed.connect(_moderation_view_audit)
		ban_actions.add_child(network_view_audit_button)
		ban_panel.add_child(ban_actions)
		info.add_child(ban_panel)
		_refresh_network_moderation_controls()
	if network_game_mode in [MultiplayerGameModes.PHYSICS_VERSUS, MultiplayerGameModes.ASYMMETRIC, MultiplayerGameModes.SCORE_DEATHMATCH, MultiplayerGameModes.LAST_SPACECRAFT_STANDING]:
		var weapon_row := HBoxContainer.new()
		info.add_child(weapon_row)
		network_weapon_buttons.clear()
		for weapon in [CombatSystem.LASER, CombatSystem.GUN, CombatSystem.MISSILE]:
			var selected_weapon: String = str(weapon)
			var weapon_button := Button.new()
			var weapon_def: Dictionary = CombatSystem.weapon_definition(selected_weapon)
			weapon_button.text = str(weapon_def.label)
			network_weapon_buttons[selected_weapon] = weapon_button
			weapon_button.pressed.connect(func():
				network_selected_weapon = selected_weapon
				if network_role == "client":
					rpc_id(1, "_network_request_control", "fire_" + selected_weapon, true)
				elif network_role == "host":
					_fire_network_weapon(0, selected_weapon)
			)
			weapon_row.add_child(weapon_button)
	_refresh_network_match_label()
	funds_label = Label.new()
	funds_label.visible = career_enabled
	info.add_child(funds_label)
	_refresh_economy_display()

	var right_panel := PanelContainer.new()
	flight_hud_right_panel = right_panel
	hud_root.add_child(right_panel)
	var right_scroll := ScrollContainer.new()
	right_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right_scroll.offset_left = 8
	right_scroll.offset_right = -8
	right_scroll.offset_top = 8
	right_scroll.offset_bottom = -8
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	flight_hud_right_scroll = right_scroll
	right_panel.add_child(right_scroll)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 0
	flight_hud_right = right
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(right)

	var versus_mode := network_role != "" and network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS
	var slot_label := Label.new()
	slot_label.text = "SAVE SLOT"
	slot_label.visible = not versus_mode
	slot_label.add_theme_color_override("font_color", Color(0.45, 0.78, 1))
	right.add_child(slot_label)
	var slot_picker := OptionButton.new()
	for slot in range(1, 9):
		slot_picker.add_item("SLOT %02d" % slot)
	slot_picker.select(save_slot - 1)
	slot_picker.item_selected.connect(func(index: int): save_slot = index + 1)
	slot_picker.visible = not versus_mode
	right.add_child(slot_picker)

	var vehicle_label := Label.new()
	vehicle_label.text = "ACTIVE SPACECRAFT"
	vehicle_label.add_theme_color_override("font_color", Color(0.45, 0.78, 1))
	vehicle_label.visible = not versus_mode
	right.add_child(vehicle_label)
	vehicle_selector = OptionButton.new()
	vehicle_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vehicle_selector.item_selected.connect(_switch_vehicle)
	right.add_child(vehicle_selector)
	_refresh_vehicle_selector()
	vehicle_selector.visible = not versus_mode
	var stage_manager_heading := Label.new()
	stage_manager_heading.text = "STAGE MANAGER"
	stage_manager_heading.add_theme_color_override("font_color", Color(0.45, 0.78, 1))
	right.add_child(stage_manager_heading)
	stage_manager_picker = OptionButton.new()
	stage_manager_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_manager_picker.item_selected.connect(func(index: int):
		if is_instance_valid(sim):
			var previous_index: int = int(sim.action_stage_index)
			sim.select_action_stage(index)
			if index < previous_index:
				_rearm_fleet_action_stage()
			for module in fleet_sims:
				if _resource_inventory_owner(module) == sim:
					module.action_stage_index = index
			_refresh_stage_manager()
	)
	stage_manager_picker.visible = not versus_mode
	right.add_child(stage_manager_picker)
	stage_manager_status = Label.new()
	stage_manager_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_manager_status.visible = not versus_mode
	right.add_child(stage_manager_status)
	var stage_manager_actions := HBoxContainer.new()
	stage_manager_actions.visible = not versus_mode
	right.add_child(stage_manager_actions)
	var execute_stage_button := Button.new()
	execute_stage_button.text = "EXECUTE"
	execute_stage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	execute_stage_button.pressed.connect(func():
		if is_instance_valid(sim):
			_execute_fleet_staging_stage()
			_refresh_stage_manager()
	)
	stage_manager_actions.add_child(execute_stage_button)
	var skip_stage_button := Button.new()
	skip_stage_button.text = "SKIP"
	skip_stage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_stage_button.pressed.connect(func():
		if is_instance_valid(sim):
			sim.select_action_stage(sim.action_stage_index + 1)
			for module in fleet_sims:
				if _resource_inventory_owner(module) == sim:
					module.action_stage_index = sim.action_stage_index
			_refresh_stage_manager()
	)
	stage_manager_actions.add_child(skip_stage_button)
	var rearm_stage_button := Button.new()
	rearm_stage_button.text = "RE-ARM"
	rearm_stage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rearm_stage_button.pressed.connect(func():
		if is_instance_valid(sim):
			_rearm_fleet_action_stage()
			_refresh_stage_manager()
	)
	stage_manager_actions.add_child(rearm_stage_button)
	_refresh_stage_manager()
	_add_button(right, "TOGGLE FULL SIMULATION", _set_selected_vehicle_full_simulation).visible = not versus_mode
	_add_button(right, "BUILD / LAUNCH VEHICLE", _show_new_vehicle_dialog).visible = not versus_mode
	_add_button(right, "FLEET MANAGER", _show_fleet_management_panel).visible = not versus_mode
	_add_button(right, "DOCKING & FUEL", _show_docking_panel).visible = not versus_mode
	_add_button(right, "RENDEZVOUS / ASSEMBLY", _open_active_rendezvous_panel).visible = not versus_mode
	_add_button(right, "INDIVIDUAL TANK TRANSFER", _show_tank_transfer_panel).visible = not versus_mode
	telescope_button = Button.new()
	telescope_button.text = "ACTIVATE TELESCOPE  [T]"
	telescope_button.disabled = true
	telescope_button.pressed.connect(func():
		if not is_instance_valid(sim):
			return
		sim.telescope_active = not sim.telescope_active
		_refresh_telescope_control()
		if is_instance_valid(status_label):
			status_label.text = "TELESCOPE ACTIVE  •  PROGRADE SCANNING" if sim.telescope_active else "TELESCOPE STANDBY"
	)
	right.add_child(telescope_button)

	_add_button(right, "SOLAR SYSTEM VIEW  [M]", func(): sim.show_solar_system = not sim.show_solar_system)
	_add_button(right, "VELOCITY VECTOR  [V]", func(): sim.show_vectors = not sim.show_vectors)
	missions_button = Button.new()
	missions_button.text = "MISSIONS / CONTRACTS"
	missions_button.custom_minimum_size = Vector2(0, 48)
	missions_button.add_theme_font_size_override("font_size", 15)
	missions_button.visible = game_mode != "Simulator" and not versus_mode
	missions_button.pressed.connect(_show_missions_panel)
	right.add_child(missions_button)
	_add_button(right, "AUTOPILOT", _show_autopilot_panel)
	_add_button(right, "FLIGHT COMPUTER", _show_flight_computer)
	_add_button(right, "FLIGHT RECORDER / DEBRIEF", _show_flight_debrief)
	_add_button(right, "EXPORT FLIGHT DATA  [CSV]", _export_flight_recorder)
	_add_button(right, "PREDICTED PATH  [P]", func():
		sim.show_predicted_trajectory = not sim.show_predicted_trajectory
		if sim.show_predicted_trajectory:
			sim._calculate_predicted_trajectory()
	)
	_add_button(right, "SAVE  [F5]", func(): _save_game(false)).visible = not versus_mode
	_add_button(right, "LOAD  [F9]", _load_game).visible = not versus_mode
	_add_button(right, "AUTOSAVE HISTORY", _show_autosave_history).visible = not versus_mode
	_add_button(right, "PAUSE  [ESC]", _pause_simulation).visible = not versus_mode
	_add_button(right, "LEAVE MATCH", _confirm_menu)

	var bottom := Label.new()
	bottom.visible = false
	flight_hud_bottom = bottom
	hud_root.add_child(bottom)

	var instrument_panel := PanelContainer.new()
	instrument_panel.name = "FlightInstrumentPanel"
	instrument_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	instrument_panel.position = Vector2(18.0, -174.0)
	instrument_panel.custom_minimum_size = Vector2(570.0, 156.0)
	var instrument_display := FlightInstrumentDisplay.new()
	instrument_display.custom_minimum_size = Vector2(546.0, 132.0)
	instrument_display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flight_instruments = instrument_display
	instrument_panel.add_child(instrument_display)
	hud_root.add_child(instrument_panel)
	hud_root.resized.connect(_layout_flight_hud)
	_layout_flight_hud()
	_refresh_flight_instruments()

func _show_flight_debrief() -> void:
	if not is_instance_valid(sim):
		return
	var recording_vehicle: SimulationView = sim
	var recorder = recording_vehicle.flight_recorder
	if recorder.samples.is_empty():
		var empty_dialog := AcceptDialog.new()
		empty_dialog.title = "FLIGHT DEBRIEF"
		empty_dialog.dialog_text = "No flight telemetry has been recorded yet."
		add_child(empty_dialog)
		empty_dialog.confirmed.connect(empty_dialog.queue_free)
		empty_dialog.close_requested.connect(empty_dialog.queue_free)
		empty_dialog.popup_centered()
		return
	var samples: Array[Dictionary] = recorder.samples.duplicate(true)
	var summary: Dictionary = recorder.summary()
	var summary_text := "Outcome: %s  •  Samples: %d  •  Events: %d  •  Duration: %.1f minutes\nMax altitude: %.1f km  •  Max speed: %.2f km/s  •  Max-Q: %.1f kPa  •  Peak heat flux: %.2f MW/m²" % [
		str(summary.get("outcome", "UNKNOWN")),
		int(summary.get("sample_count", 0)),
		int(summary.get("event_count", 0)),
		float(summary.get("duration_seconds", 0.0)) / 60.0,
		float(summary.get("maximum_altitude_m", 0.0)) / 1000.0,
		float(summary.get("maximum_speed_m_s", 0.0)) / 1000.0,
		float(summary.get("maximum_dynamic_pressure_pa", 0.0)) / 1000.0,
		float(summary.get("maximum_heat_flux_mw", 0.0))
	]
	var window := Window.new()
	window.title = "FLIGHT DEBRIEF  •  %s" % recording_vehicle.vehicle_name.to_upper()
	window.size = Vector2i(1040, 760)
	window.min_size = Vector2i(720, 600)
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 10)
	window.add_child(layout)
	var summary_label := Label.new()
	summary_label.text = summary_text
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(summary_label)
	var plot := FlightRecorderPlot.new()
	plot.samples = samples
	plot.custom_minimum_size = Vector2(700, 410)
	plot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(plot)
	var sample_details := Label.new()
	sample_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(sample_details)
	var timeline := HSlider.new()
	timeline.min_value = 0.0
	timeline.max_value = float(samples.size() - 1)
	timeline.step = 1.0
	timeline.value = timeline.max_value
	layout.add_child(timeline)
	var actions := HBoxContainer.new()
	layout.add_child(actions)
	var playback_button := Button.new()
	playback_button.text = "PLAYBACK"
	playback_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(playback_button)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.pressed.connect(window.queue_free)
	actions.add_child(close_button)
	var playback_timer := Timer.new()
	playback_timer.wait_time = 0.12
	playback_timer.timeout.connect(func():
		if timeline.value >= timeline.max_value:
			playback_timer.stop()
			playback_button.text = "PLAYBACK"
		else:
			timeline.value += 1.0
	)
	window.add_child(playback_timer)
	playback_button.pressed.connect(func():
		if playback_timer.is_stopped():
			if timeline.value >= timeline.max_value:
				timeline.value = 0.0
			playback_button.text = "PAUSE PLAYBACK"
			playback_timer.start()
		else:
			playback_timer.stop()
			playback_button.text = "PLAYBACK"
	)
	timeline.value_changed.connect(func(value: float):
		var sample_index := clampi(roundi(value), 0, samples.size() - 1)
		plot.selected_index = sample_index
		plot.queue_redraw()
		var sample: Dictionary = samples[sample_index]
		sample_details.text = "%s  •  %s  •  %s  •  Altitude %.1f km  •  Speed %.2f km/s  •  Pe %s km  •  Ap %s km  •  Propellant %.1f t  •  Throttle %d%%  •  Stage %d  •  Max-Q %.1f kPa  •  Heat %.2f MW/m²  •  AP %s" % [
			recording_vehicle._format_time(float(sample.get("elapsed_time", 0.0))),
			str(sample.get("body_name", "Unknown")),
			str(sample.get("flight_state", "UNKNOWN")),
			float(sample.get("altitude_m", 0.0)) / 1000.0,
			float(sample.get("speed_m_s", 0.0)) / 1000.0,
			"%.1f" % (float(sample.get("periapsis_altitude_m", 0.0)) / 1000.0),
			"%.1f" % (float(sample.get("apoapsis_altitude_m", 0.0)) / 1000.0) if is_finite(float(sample.get("apoapsis_altitude_m", INF))) else "open",
			float(sample.get("fuel_kg", 0.0)) / 1000.0,
			roundi(float(sample.get("throttle", 0.0)) * 100.0),
			int(sample.get("stage_index", 0)) + 1,
			float(sample.get("dynamic_pressure_pa", 0.0)) / 1000.0,
			float(sample.get("heat_flux_mw", 0.0)),
			str(sample.get("autopilot_phase", "IDLE")).replace("_", " ")
		]
	)
	window.close_requested.connect(window.queue_free)
	window.popup_centered()
	timeline.value = timeline.max_value

func _export_flight_recorder() -> void:
	if not is_instance_valid(sim):
		return
	var dialog := FileDialog.new()
	dialog.title = "EXPORT FLIGHT RECORDER DATA"
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.add_filter("*.csv", "CSV telemetry")
	dialog.current_file = "%s_flight_data.csv" % sim.vehicle_name.to_snake_case()
	add_child(dialog)
	dialog.file_selected.connect(func(path: String):
		var error: Error = sim.flight_recorder.save_csv(path)
		if error == OK and is_instance_valid(status_label):
			status_label.text = "FLIGHT DATA EXPORTED  •  %s" % path.get_file()
		dialog.queue_free()
	)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(0.7)


func _refresh_flight_instruments() -> void:
	if not is_instance_valid(flight_instruments) or not is_instance_valid(sim):
		return
	var nearest_body: Dictionary = sim._nearest_body_state(sim.rocket_position, sim.rocket_position_precise)
	var body_radius := float(nearest_body.get("radius", 0.0))
	var altitude := maxf(0.0, float(nearest_body.get("distance", body_radius)) - body_radius)
	var body_velocity: Vector2 = nearest_body.get("velocity", Vector2.ZERO)
	var relative_velocity: Vector2 = sim.velocity - body_velocity
	var relative_position: Vector2 = nearest_body.get("relative_position", Vector2.UP)
	var vertical_speed := relative_velocity.dot(relative_position.normalized()) if relative_position.length_squared() > 0.000001 else 0.0
	var speed := relative_velocity.length()
	var fuel_capacity := float(sim.total_propellant_capacity()) if sim.has_method("total_propellant_capacity") else 0.0
	var fuel_remaining := float(sim.total_propellant_remaining()) if sim.has_method("total_propellant_remaining") else 0.0
	var rcs_capacity := float(sim._remaining_rcs_propellant_capacity()) if sim.has_method("_remaining_rcs_propellant_capacity") else 0.0
	var rcs_remaining := float(sim.rcs_propellant_remaining)
	var selected_warp := maxf(1.0, float(sim.time_warp))
	var achieved_warp := maxf(0.0, float(sim.actual_time_warp))
	var warp_text := "TIME WARP x%.0f" % selected_warp
	if achieved_warp < selected_warp * 0.97:
		warp_text += "  (actual x%.1f)" % achieved_warp
	var speed_value := speed
	match speed_unit:
		"km/h":
			speed_value = speed * 3.6
		"km/s":
			speed_value = speed / 1000.0
	var speed_text := "%.2f %s" % [speed_value, speed_unit]
	var altitude_value := altitude
	match altitude_unit:
		"km":
			altitude_value = altitude / 1000.0
		"ft":
			altitude_value = altitude * 3.280839895
		"mi":
			altitude_value = altitude / 1609.344
	var altitude_text := "%.1f %s" % [altitude_value, altitude_unit]
	var heading_degrees := fposmod(rad_to_deg(float(sim.rotation_angle)), 360.0)
	flight_instruments.set_telemetry({
		"speed": speed_text,
		"altitude": altitude_text,
		"vertical_speed": "%+.0f m/s" % vertical_speed,
		"heading": "%03.0f°" % heading_degrees,
		"fuel_fraction": fuel_remaining / fuel_capacity if fuel_capacity > 0.0 else 0.0,
		"rcs_fraction": rcs_remaining / rcs_capacity if rcs_capacity > 0.0 else 0.0,
		"throttle": float(sim.throttle),
		"warp": warp_text
	})

func _layout_flight_hud() -> void:
	if not is_instance_valid(hud_root) or not is_instance_valid(flight_hud_top) or not is_instance_valid(flight_hud_right_panel) or not is_instance_valid(flight_hud_right_scroll) or not is_instance_valid(flight_hud_bottom) or not is_instance_valid(flight_hud_right):
		return
	var viewport_size := hud_root.size
	var compact := viewport_size.x < 900.0 or viewport_size.y < 600.0
	if compact:
		flight_hud_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
		flight_hud_top.offset_left = 12
		flight_hud_top.offset_right = -12
		flight_hud_top.offset_top = 12
		flight_hud_top.offset_bottom = 104
		flight_hud_top.custom_minimum_size.x = 0
		flight_hud_right_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		flight_hud_right_panel.offset_left = 12
		flight_hud_right_panel.offset_right = -12
		flight_hud_right_panel.offset_top = -maxf(180.0, viewport_size.y * 0.48)
		flight_hud_right_panel.offset_bottom = -12
		flight_hud_right.custom_minimum_size.x = 0
		flight_hud_bottom.visible = false
		var compact_instruments := hud_root.get_node_or_null("FlightInstrumentPanel")
		if compact_instruments is Control:
			compact_instruments.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
			compact_instruments.position = Vector2(12.0, -166.0)
			compact_instruments.custom_minimum_size = Vector2(maxf(420.0, viewport_size.x - 24.0), 150.0)
	else:
		flight_hud_top.set_anchors_preset(Control.PRESET_TOP_LEFT)
		flight_hud_top.position = Vector2(18, 18)
		flight_hud_top.custom_minimum_size = Vector2(330, 0)
		flight_hud_right_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		flight_hud_right_panel.anchor_bottom = 1.0
		flight_hud_right_panel.offset_left = -286
		flight_hud_right_panel.offset_right = -18
		flight_hud_right_panel.offset_top = 18
		flight_hud_right_panel.offset_bottom = -78
		flight_hud_right.custom_minimum_size.x = 235
		flight_hud_bottom.visible = false
		var instrument_panel := hud_root.get_node_or_null("FlightInstrumentPanel")
		if instrument_panel is Control:
			instrument_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
			instrument_panel.position = Vector2(18.0, -174.0)
			instrument_panel.custom_minimum_size = Vector2(570.0, 156.0)

func _load_history_in_flight(path: String, window: Window) -> void:
	_load_game_from_path(path)
	window.queue_free()

func _show_autosave_history() -> void:
	var history_paths: Array[String] = _autosave_history_paths(save_slot)
	var window := Window.new()
	window.title = "AUTOSAVE HISTORY  •  SLOT %02d" % save_slot
	window.size = Vector2i(520, 520)
	window.min_size = Vector2i(420, 320)
	window.transient = true
	window.exclusive = true
	add_child(window)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	window.add_child(layout)
	var heading := Label.new()
	heading.text = "RESTORE A PREVIOUS AUTOSAVE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(entries)
	if history_paths.is_empty():
		var empty := Label.new()
		empty.text = "No autosave history is available for this slot yet."
		entries.add_child(empty)
	for history_path in history_paths:
		var history_time: int = FileAccess.get_modified_time(history_path)
		var history_kind := "MANUAL BACKUP" if history_path.get_file().begins_with("manual_") else "AUTOSAVE"
		var history_label := "LOAD  •  %s  •  %s" % [history_kind, Time.get_datetime_string_from_unix_time(history_time, true)]
		_add_button(entries, history_label, _load_history_in_flight.bind(history_path, window))
	_add_button(layout, "CLOSE", func(): window.queue_free())
	window.popup_centered()

func _show_autopilot_panel() -> void:
	var window := Window.new()
	window.title = "AUTOPILOT CONTROL"
	window.size = Vector2i(520, 720)
	window.min_size = Vector2i(460, 600)
	window.unresizable = false
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var panel_scroll := ScrollContainer.new()
	panel_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_scroll.offset_left = 12
	panel_scroll.offset_right = -12
	panel_scroll.offset_top = 12
	panel_scroll.offset_bottom = -12
	panel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(panel_scroll)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_scroll.add_child(root)
	var heading := Label.new()
	heading.text = "AUTOPILOT CONTROL"
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color(0.45, 0.78, 1.0))
	root.add_child(heading)
	var description := Label.new()
	description.text = "Choose a destination, configure automatic guidance and monitor fuel margins. Manual route design is available in the Flight Computer."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(description)
	var jump_status := Label.new()
	jump_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(jump_status)
	var jump_button := Button.new()
	jump_button.text = "JUMP TO NEXT SAFE AUTOPILOT EVENT"
	jump_button.pressed.connect(func():
		_jump_to_next_autopilot_event(jump_status)
	)
	root.add_child(jump_button)
	var calculate_simulated_transfer := false
	var priority_label := Label.new()
	var initial_priority_percent := roundi(sim.autopilot_speed_priority * 100.0)
	priority_label.text = "TRAJECTORY PRIORITY  •  " + ("FUEL" if initial_priority_percent < 35 else "SPEED" if initial_priority_percent > 65 else "BALANCED") + "  (%d%% SPEED)" % initial_priority_percent
	root.add_child(priority_label)
	var priority_slider := HSlider.new()
	priority_slider.min_value = 0.0
	priority_slider.max_value = 100.0
	priority_slider.step = 5.0
	priority_slider.value = sim.autopilot_speed_priority * 100.0
	priority_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	priority_slider.value_changed.connect(func(value: float):
		sim.autopilot_speed_priority = value / 100.0
		priority_label.text = "TRAJECTORY PRIORITY  •  " + ("FUEL" if value < 35.0 else "SPEED" if value > 65.0 else "BALANCED") + "  (%d%% SPEED)" % roundi(value)
		calculate_simulated_transfer = false
	)
	root.add_child(priority_slider)
	var safety_label := Label.new()
	safety_label.text = "FUEL RESERVE"
	root.add_child(safety_label)
	var safety := OptionButton.new()
	safety.add_item("Conservative · 20% reserve", 20)
	safety.add_item("Normal · 10% reserve", 10)
	safety.add_item("Aggressive · 3% reserve", 3)
	var safety_index := 1
	for option_index in range(safety.item_count):
		if safety.get_item_id(option_index) == roundi(sim.autopilot_safety_margin * 100.0):
			safety_index = option_index
	safety.select(safety_index)
	safety.item_selected.connect(func(index: int):
		sim.autopilot_safety_margin = float(safety.get_item_id(index)) / 100.0
		calculate_simulated_transfer = false
	)
	root.add_child(safety)
	var planet_label := Label.new()
	planet_label.text = "DESTINATION PLANET"
	root.add_child(planet_label)
	var planet_dropdown := OptionButton.new()
	planet_dropdown.add_item("Earth", -2)
	for planet_index in range(FlightComputer.PLANET_TARGETS.size()):
		var planet: Dictionary = FlightComputer.PLANET_TARGETS[planet_index]
		var planet_name := str(planet.get("name", "Unknown"))
		if SpaceDiscovery.is_spotted(discovery_state, planet_name):
			planet_dropdown.add_item(planet_name, planet_index)
			planet_dropdown.set_item_disabled(planet_dropdown.item_count - 1, not SpaceDiscovery.is_visited(discovery_state, planet_name))
	root.add_child(planet_dropdown)
	var moon_label := Label.new()
	moon_label.text = "MOON (OPTIONAL)"
	root.add_child(moon_label)
	var moon_dropdown := OptionButton.new()
	root.add_child(moon_dropdown)
	var rebuild_moon_options := func(parent_target_index: int) -> void:
		moon_dropdown.clear()
		moon_dropdown.add_item("Planet only", parent_target_index)
		if parent_target_index == -2:
			if SpaceDiscovery.is_spotted(discovery_state, "Moon"):
				moon_dropdown.add_item("Moon", -1)
				moon_dropdown.set_item_disabled(moon_dropdown.item_count - 1, not SpaceDiscovery.is_visited(discovery_state, "Moon"))
		else:
			var parent_name := FlightComputer.target_body_name(parent_target_index)
			for satellite in FlightComputer.satellite_targets_for_host(parent_name):
				var satellite_name := str(satellite.get("name", ""))
				if SpaceDiscovery.is_spotted(discovery_state, satellite_name):
					moon_dropdown.add_item(str(satellite.get("display_name", satellite.get("name", "Unknown"))), int(satellite.get("id", -1)))
					moon_dropdown.set_item_disabled(moon_dropdown.item_count - 1, not SpaceDiscovery.is_visited(discovery_state, satellite_name))
		moon_dropdown.select(0)
		moon_dropdown.disabled = moon_dropdown.item_count <= 1
	var selected_target_index := func() -> int:
		return moon_dropdown.get_selected_id()
	planet_dropdown.select(0)
	rebuild_moon_options.call(planet_dropdown.get_selected_id())
	var orbit_altitude_label := Label.new()
	orbit_altitude_label.text = "TARGET ORBIT ALTITUDE"
	root.add_child(orbit_altitude_label)
	var orbit_altitude := SpinBox.new()
	orbit_altitude.min_value = 1.0
	orbit_altitude.max_value = 1000000000.0
	orbit_altitude.step = 1.0
	orbit_altitude.value = 200.0
	orbit_altitude.suffix = " km"
	root.add_child(orbit_altitude)
	var selected_orbit_feasible := true
	var selected_minimum_altitude_km := 1.0
	var update_orbit_altitude_limits := func():
		var body_name := FlightComputer.target_body_name(selected_target_index.call())
		var target_body: Dictionary = sim._surface_body_state(body_name)
		if target_body.is_empty():
			selected_orbit_feasible = false
			return
		var body_radius := float(target_body.get("radius", 0.0))
		var minimum_altitude := FlightComputer.minimum_safe_orbit_altitude(body_name, body_radius)
		var maximum_altitude := FlightComputer.maximum_stable_orbit_altitude(body_radius, float(target_body.get("soi", 0.0)))
		selected_minimum_altitude_km = minimum_altitude / 1000.0
		selected_orbit_feasible = maximum_altitude >= minimum_altitude
		orbit_altitude.min_value = selected_minimum_altitude_km
		orbit_altitude.max_value = maxf(selected_minimum_altitude_km, maximum_altitude / 1000.0)
		orbit_altitude.editable = selected_orbit_feasible
		orbit_altitude.value = clampf(orbit_altitude.value, orbit_altitude.min_value, orbit_altitude.max_value)
	update_orbit_altitude_limits.call()
	_attach_numeric_slider(orbit_altitude)
	var report_scroll := ScrollContainer.new()
	report_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	report_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	report_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(report_scroll)
	var report := RichTextLabel.new()
	report.bbcode_enabled = false
	report.fit_content = true
	report.scroll_active = false
	report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	report_scroll.add_child(report)
	var calculate := Button.new()
	calculate.text = "CALCULATE FLIGHT PLAN"
	root.add_child(calculate)
	var launch_windows_button := Button.new()
	launch_windows_button.text = "SCAN NEXT 18 MONTHS FOR LAUNCH WINDOWS"
	root.add_child(launch_windows_button)
	var autopilot := Button.new()
	autopilot.text = "ENGAGE AUTOPILOT FOR SELECTED TARGET"
	root.add_child(autopilot)
	var landing := Button.new()
	landing.text = "ENGAGE POWERED LANDING"
	landing.pressed.connect(func():
		var selected_id: int = selected_target_index.call()
		var planet_index := selected_id
		var body_name := FlightComputer.target_body_name(planet_index)
		var current_body: Dictionary = sim._nearest_body_state(sim.rocket_position)
		if str(current_body.get("name", "")) != body_name:
			report.text += "\n\nLanding guidance requires you to be inside the selected body's sphere of influence."
			return
		if not bool(current_body.get("solid", false)):
			report.text += "\n\nGas giants have no solid landing surface in this simulation."
			return
		var relative_position: Vector2 = sim.rocket_position - current_body.position
		var relative_velocity: Vector2 = sim.velocity - current_body.velocity
		var local_orbit := FlightComputer.orbital_state(relative_position, relative_velocity, FlightComputer.G * float(current_body.mass))
		if not bool(local_orbit.get("bound", false)):
			report.text += "\n\nFirst establish a stable orbit around %s." % body_name
			return
		sim.autopilot_enabled = true
		sim.autopilot_complete = false
		sim.autopilot_target_mode = "LAND"
		sim.autopilot_planet_index = planet_index
		sim.autopilot_landing_request_id += 1
		sim.autopilot_landing_plan.clear()
		sim.autopilot_phase = "LANDING_DESCENT"
		sim.autopilot_burn_remaining = 0.0
		sim.autopilot_burn_direction = Vector2.ZERO
		sim.autopilot_throttle = 0.0
		sim.guidance_enabled = true
		sim.thrust_key_down = false
		report.text += "\n\nPowered landing guidance engaged for %s. It will manage braking and descent; touchdown still depends on available thrust and fuel." % body_name
	)
	root.add_child(landing)
	var cancel := Button.new()
	cancel.text = "CLOSE"
	cancel.pressed.connect(window.queue_free)
	root.add_child(cancel)
	var update_report := func() -> void:
		var selected_id: int = selected_target_index.call()
		var current_body: Dictionary = sim._nearest_body_state(sim.rocket_position)
		landing.disabled = sim.crashed
		autopilot.disabled = sim.crashed or not selected_orbit_feasible
		var current_position: Vector2 = sim.rocket_position - current_body.position
		var current_velocity: Vector2 = sim.velocity - current_body.velocity
		var state := FlightComputer.orbital_state(current_position, current_velocity, FlightComputer.G * float(current_body.mass))
		var current_altitude: float = float(current_body.distance) - float(current_body.radius)
		var text_lines := PackedStringArray()
		var remaining_delta_v := FlightComputer.INFINITE_FUEL_PLANNING_DELTA_V if sim.infinite_weightless_fuel else FlightComputer.available_delta_v(rocket_design, sim.stage_index, sim.fuel)
		var required_delta_v := 0.0
		var mission_valid := true
		var has_estimated_plan := false
		var within_current_sphere := float(current_body.get("distance", INF)) <= float(current_body.get("soi", 0.0))
		var current_minimum_safe_altitude := FlightComputer.minimum_safe_orbit_altitude(str(current_body.get("name", "")), float(current_body.get("radius", 0.0)))
		var stable_departure_state := not within_current_sphere or (bool(state.get("bound", false)) and float(state.get("periapsis", 0.0)) > float(current_body.radius) + current_minimum_safe_altitude)
		var destination_name := FlightComputer.target_body_name(selected_id)
		var destination_is_local := within_current_sphere and str(current_body.get("name", "")) == destination_name
		var target_altitude_m := orbit_altitude.value * 1000.0
		text_lines.append("CURRENT FLIGHT STATE")
		text_lines.append("Current body: %s" % str(current_body.name))
		text_lines.append("Altitude: %.1f km" % (current_altitude / 1000.0))
		text_lines.append("Speed: %.0f m/s" % current_velocity.length())
		text_lines.append("Apoapsis: %s" % ("UNBOUND" if not bool(state.get("bound", false)) else "%.1f km" % ((float(state.get("apoapsis", 0.0)) - float(current_body.radius)) / 1000.0)))
		text_lines.append("Periapsis: %.1f km" % ((float(state.get("periapsis", 0.0)) - float(current_body.radius)) / 1000.0))
		text_lines.append("")
		text_lines.append("TARGET ORBIT")
		text_lines.append("Body: %s" % destination_name)
		text_lines.append("Altitude: %.0f km" % (target_altitude_m / 1000.0))
		var target_body: Dictionary = sim._surface_body_state(destination_name)
		var target_radius := float(target_body.get("radius", 0.0)) + target_altitude_m
		text_lines.append("Circular speed: %.0f m/s" % FlightComputer.circular_orbit_speed(target_radius, FlightComputer.G * float(target_body.get("mass", 0.0))))
		if not selected_orbit_feasible:
			mission_valid = false
			text_lines.append("NO STABLE ORBIT FITS INSIDE THIS BODY'S SPHERE OF INFLUENCE.")
		if destination_is_local:
			if stable_departure_state:
				var local_orbit_plan := FlightComputer.target_radius_burn(current_position, current_velocity, target_radius, FlightComputer.G * float(current_body.mass))
				text_lines.append("Target-orbit transfer: %.0f m/s Δv" % float(local_orbit_plan.get("delta_v", 0.0)))
				required_delta_v = float(local_orbit_plan.get("delta_v", 0.0))
				has_estimated_plan = bool(local_orbit_plan.get("valid", false))
			else:
				text_lines.append("Autopilot will launch and insert into the selected orbit around the current body.")
		elif not stable_departure_state:
			var current_maximum_stable_altitude := FlightComputer.maximum_stable_orbit_altitude(float(current_body.get("radius", 0.0)), float(current_body.get("soi", 0.0)))
			if current_maximum_stable_altitude < current_minimum_safe_altitude:
				text_lines.append("This body has no stable parking orbit inside its sphere of influence; autopilot will use direct escape.")
			else:
				var parking_altitude := clampf(200000.0, current_minimum_safe_altitude, current_maximum_stable_altitude)
				text_lines.append("Autopilot will first establish a %.0f km parking orbit around %s." % [parking_altitude / 1000.0, str(current_body.get("name", "the current body"))])
				text_lines.append("Calculate a transfer after reaching that parking orbit for a trajectory estimate.")
		elif not calculate_simulated_transfer:
			text_lines.append("Press CALCULATE FLIGHT PLAN to simulate trajectories from the current orbit.")
		else:
			var available_for_transfer: float = remaining_delta_v * (1.0 - sim.autopilot_safety_margin)
			var simulated_plan := FlightComputer.simulated_transfer_search_precise(sim.rocket_position_precise, sim.velocity, sim.sim_time, selected_id, available_for_transfer, sim.autopilot_speed_priority, false, target_altitude_m)
			if bool(simulated_plan.get("valid", false)):
				text_lines.append("Departure manoeuvre: %.0f m/s Δv" % float(simulated_plan.get("departure_delta_v", 0.0)))
				text_lines.append("Arrival capture + circularisation: %.0f m/s Δv" % float(simulated_plan.get("capture_delta_v", 0.0)))
				text_lines.append("Total simulated Δv: %.0f m/s" % float(simulated_plan.get("total_delta_v", 0.0)))
				text_lines.append("Predicted flight time: %.1f days" % (float(simulated_plan.get("transfer_time", 0.0)) / 86400.0))
				text_lines.append("Closest approach: %.0f km" % (float(simulated_plan.get("closest_approach", 0.0)) / 1000.0))
				text_lines.append("Candidate trajectories simulated: %d" % int(simulated_plan.get("search_candidates", 0)))
				required_delta_v = float(simulated_plan.get("total_delta_v", 0.0))
				has_estimated_plan = true
			else:
				mission_valid = false
				text_lines.append("NO FEASIBLE TRAJECTORY FOUND")
				text_lines.append(str(simulated_plan.get("reason", "No candidate passed the trajectory and capture checks.")))
			text_lines.append("Search estimates use impulsive burns; finite engine-burn and atmospheric losses are not included.")
		text_lines.append("")
		text_lines.append("VEHICLE FUEL FEASIBILITY")
		text_lines.append("Remaining ideal vehicle Δv: %s" % ("UNLIMITED • MASSLESS FUEL" if sim.infinite_weightless_fuel else "%.2f km/s" % (remaining_delta_v / 1000.0)))
		var available_delta_v: float = remaining_delta_v * (1.0 - sim.autopilot_safety_margin)
		var margin: float = available_delta_v - required_delta_v
		if has_estimated_plan:
			text_lines.append("Estimated mission budget: %.2f km/s" % (required_delta_v / 1000.0))
			if not sim.infinite_weightless_fuel:
				text_lines.append("Selected fuel reserve: %.0f%%" % (sim.autopilot_safety_margin * 100.0))
				text_lines.append("Available Δv after reserve: %.2f km/s" % (available_delta_v / 1000.0))
				text_lines.append("Margin after reserve: %+.2f km/s" % (margin / 1000.0))
		if not mission_valid:
			text_lines.append("STATUS: NO VALID FLIGHT PLAN")
		elif sim.infinite_weightless_fuel:
			text_lines.append("STATUS: INFINITE MASSLESS PROPELLANT ENABLED")
		elif remaining_delta_v <= 0.0:
			text_lines.append("STATUS: NO USABLE PROPELLANT")
		elif not has_estimated_plan:
			text_lines.append("STATUS: AWAITING DEPARTURE ORBIT OR FLIGHT PLAN")
		elif margin >= 0.0:
			text_lines.append("STATUS: DELTA-V BUDGET PASSES")
		elif remaining_delta_v >= required_delta_v:
			text_lines.append("STATUS: MARGINAL - SELECTED RESERVE NOT MET")
		else:
			text_lines.append("STATUS: INSUFFICIENT DELTA-V")
		text_lines.append("Ideal rocket-equation estimate only. Real ascent, steering and correction losses can make a nominal pass fail.")
		report.text = "\n".join(text_lines)
	priority_slider.value_changed.connect(func(_value: float):
		calculate_simulated_transfer = false
		update_report.call()
	)
	safety.item_selected.connect(func(_index: int):
		calculate_simulated_transfer = false
		update_report.call()
	)
	calculate.pressed.connect(func():
		calculate_simulated_transfer = true
		update_report.call()
	)
	launch_windows_button.pressed.connect(func():
		var destination_index: int = selected_target_index.call()
		var body: Dictionary = sim._nearest_body_state(sim.rocket_position)
		var relative_position: Vector2 = sim.rocket_position - body.position
		var relative_velocity: Vector2 = sim.velocity - body.velocity
		var orbit_state := FlightComputer.orbital_state(relative_position, relative_velocity, FlightComputer.G * float(body.mass))
		var inside_body_soi := float(body.get("distance", INF)) <= float(body.get("soi", 0.0))
		var minimum_safe_altitude := FlightComputer.minimum_safe_orbit_altitude(str(body.get("name", "")), float(body.get("radius", 0.0)))
		var maximum_stable_altitude := FlightComputer.maximum_stable_orbit_altitude(float(body.get("radius", 0.0)), float(body.get("soi", 0.0)))
		var stable_parking_orbit := bool(orbit_state.get("bound", false)) and float(orbit_state.get("periapsis", 0.0)) > float(body.get("radius", 0.0)) + minimum_safe_altitude and float(orbit_state.get("apoapsis", INF)) < float(body.get("radius", 0.0)) + maximum_stable_altitude
		if sim.landed or (inside_body_soi and not stable_parking_orbit):
			report.text += "\n\nLaunch-window scanning requires a safe, stable parking orbit around the current body, or a spacecraft already in deep space."
			return
		launch_windows_button.disabled = true
		report.text = "SCANNING FUTURE DEPARTURE DATES...\nThis simulates coarse candidate transfers and may take a little while."
		await get_tree().process_frame
		var available: float = FlightComputer.INFINITE_FUEL_PLANNING_DELTA_V if sim.infinite_weightless_fuel else FlightComputer.available_delta_v(rocket_design, sim.stage_index, sim.fuel) * (1.0 - sim.autopilot_safety_margin)
		var windows := FlightComputer.scan_launch_windows(sim.rocket_position, sim.velocity, sim.sim_time, destination_index, available, sim.autopilot_speed_priority, 540, 30, orbit_altitude.value * 1000.0, sim.rocket_position_precise)
		launch_windows_button.disabled = false
		if not bool(windows.get("valid", false)):
			report.text = "NO FEASIBLE WINDOWS FOUND\n" + str(windows.get("reason", "No valid transfer was found."))
		else:
			var best: Dictionary = windows.best
			var destination := FlightComputer.target_body_name(destination_index)
			report.text = "LAUNCH WINDOW SEARCH: %s\nDates sampled: %d\nBest refined departure: in %.1f days\nDeparture Δv: %.0f m/s\nCapture Δv: %.0f m/s\nTotal Δv: %.0f m/s\nTransfer time: %.1f days\n\nThis is the best of the sampled dates and burn candidates, not a guaranteed global optimum. Use CALCULATE FLIGHT PLAN at the selected date for a higher-resolution search." % [destination, int(windows.dates_checked), float(best.departure_wait_days), float(best.departure_delta_v), float(best.capture_delta_v), float(best.total_delta_v), float(best.transfer_time) / 86400.0]
	)
	planet_dropdown.item_selected.connect(func(_index: int):
		rebuild_moon_options.call(planet_dropdown.get_selected_id())
		update_orbit_altitude_limits.call()
		calculate_simulated_transfer = false
		update_report.call()
	)
	moon_dropdown.item_selected.connect(func(_index: int):
		update_orbit_altitude_limits.call()
		calculate_simulated_transfer = false
		update_report.call()
	)
	orbit_altitude.value_changed.connect(func(_value: float):
		calculate_simulated_transfer = false
		update_report.call()
	)
	autopilot.pressed.connect(func():
		var selected_id: int = selected_target_index.call()
		sim.autopilot_enabled = true
		sim.autopilot_complete = false
		sim.autopilot_target_altitude = orbit_altitude.value * 1000.0
		sim.autopilot_target_mode = "ORBIT"
		sim.autopilot_planet_index = selected_id
		sim.autopilot_burn_remaining = 0.0
		sim.autopilot_apsis_correction_armed = true
		sim.autopilot_apsis_correction_angle = 0.0
		sim.autopilot_burn_direction = Vector2.ZERO
		sim.autopilot_transfer_corrections = 0
		var current_body: Dictionary = sim._nearest_body_state(sim.rocket_position)
		var relative_position: Vector2 = sim.rocket_position - current_body.position
		sim.autopilot_apsis_correction_angle = relative_position.angle()
		var relative_velocity: Vector2 = sim.velocity - current_body.velocity
		var current_orbit := FlightComputer.orbital_state(relative_position, relative_velocity, FlightComputer.G * float(current_body.mass))
		var target_state: Dictionary = sim._autopilot_target_state()
		var target_distance: float = sim._relative_position_to_body(target_state).length() if not target_state.is_empty() else INF
		var within_current_sphere := float(current_body.get("distance", INF)) <= float(current_body.get("soi", 0.0))
		var destination_is_local := within_current_sphere and str(current_body.get("name", "")) == FlightComputer.target_body_name(selected_id)
		var target_is_near: bool = not target_state.is_empty() and target_distance <= float(target_state.get("soi", 0.0)) and str(sim._nearest_body_state(sim.rocket_position).get("name", "")) == FlightComputer.target_body_name(selected_id)
		var current_altitude := float(current_body.distance) - float(current_body.radius)
		var current_minimum_safe_altitude := FlightComputer.minimum_safe_orbit_altitude(str(current_body.get("name", "")), float(current_body.get("radius", 0.0)))
		var stable_current_orbit := not within_current_sphere or (bool(current_orbit.get("bound", false)) and float(current_orbit.get("periapsis", 0.0)) > float(current_body.radius) + current_minimum_safe_altitude)
		if target_is_near and not sim.landed and not stable_current_orbit:
			sim.autopilot_phase = "ARRIVAL_APPROACH"
		elif sim.landed or (current_altitude < current_minimum_safe_altitude and not stable_current_orbit):
			sim.autopilot_phase = "ASCENT"
		elif destination_is_local:
			sim.autopilot_phase = "CIRCULARISE"
		else:
			sim.autopilot_phase = "PLAN_TRANSFER"
		sim.guidance_enabled = true
		sim.thrust_key_down = sim.landed or sim.autopilot_phase == "ASCENT"
		report.text += "\n\nAUTOPILOT ENGAGED. Target: %s orbit at %.0f km altitude. Departure and transfer phases will be selected from your current body and orbit." % [FlightComputer.target_body_name(selected_id), sim.autopilot_target_altitude / 1000.0]
	)
	update_report.call()
	window.popup_centered()

func _show_flight_computer() -> void:
	var planner = RoutePlanner.new()
	add_child(planner)
	active_route_planner = planner
	planner.tree_exited.connect(func():
		if active_route_planner == planner:
			active_route_planner = null
	)
	planner.configure(sim, rocket_design)
	planner.time_jump_requested.connect(_on_flight_computer_jump_requested.bind(planner))
	var screen_size := get_viewport_rect().size
	planner.size = Vector2i(mini(980, screen_size.x - 40), mini(820, screen_size.y - 80))
	planner.position = Vector2i(maxi(20, screen_size.x - planner.size.x - 24), 40)
	planner.popup()

func _open_active_rendezvous_panel() -> void:
	if not is_instance_valid(sim):
		return
	var preparation: Dictionary = rendezvous_launch_preparations.get(sim.vehicle_name, {})
	_show_docking_panel("", str(preparation.get("target_name", "")))

func _show_docking_panel(selected_port_uid: String = "", preferred_target_name: String = "") -> void:
	var window := Window.new()
	window.title = "DOCKING AND FUEL TRANSFER"
	window.size = Vector2i(500, 580)
	window.min_size = Vector2i(420, 480)
	window.transient = true
	window.exclusive = true
	add_child(window)
	window.close_requested.connect(window.queue_free)
	var panel_scroll := ScrollContainer.new()
	panel_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_scroll.offset_left = 12
	panel_scroll.offset_right = -12
	panel_scroll.offset_top = 12
	panel_scroll.offset_bottom = -12
	panel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(panel_scroll)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_scroll.add_child(layout)
	var intro := Label.new()
	intro.text = "Rendezvous assist can dock automatically or stop outside the spacecraft so you can complete the final approach manually. Automatic mode selects an available, unobstructed port pair."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(intro)
	var parent_name: String = str(sim.vehicle_name)
	var target_label := Label.new()
	target_label.text = "OTHER SPACECRAFT"
	target_label.add_theme_color_override("font_color", Color(0.45, 0.78, 1))
	layout.add_child(target_label)
	var target_selector := OptionButton.new()
	target_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var preferred_target_index := 0
	for vehicle in fleet_sims:
		if vehicle.vehicle_name != parent_name:
			target_selector.add_item(vehicle.vehicle_name)
			target_selector.set_item_metadata(target_selector.item_count - 1, vehicle.vehicle_name)
			if vehicle.vehicle_name == preferred_target_name:
				preferred_target_index = target_selector.item_count - 1
	if target_selector.item_count > 0:
		target_selector.select(preferred_target_index)
	layout.add_child(target_selector)
	var relative_readout := Label.new()
	relative_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relative_readout.custom_minimum_size.y = 42
	layout.add_child(relative_readout)
	var status := Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 72
	layout.add_child(status)
	var dock_button := Button.new()
	dock_button.text = "DOCK"
	dock_button.custom_minimum_size.y = 44
	layout.add_child(dock_button)
	var assist_mode_label := Label.new()
	assist_mode_label.text = "RENDEZVOUS FINISH"
	layout.add_child(assist_mode_label)
	var assist_mode_selector := OptionButton.new()
	assist_mode_selector.add_item("Automatic docking")
	assist_mode_selector.set_item_id(0, 0)
	assist_mode_selector.add_item("Stop short for manual docking")
	assist_mode_selector.set_item_id(1, 1)
	assist_mode_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(assist_mode_selector)
	var assist_button := Button.new()
	assist_button.text = "START RENDEZVOUS ASSIST"
	assist_button.custom_minimum_size.y = 44
	layout.add_child(assist_button)
	var undock_button := Button.new()
	undock_button.text = "UNDOCK THIS CONNECTOR" if not selected_port_uid.is_empty() else "UNDOCK"
	undock_button.custom_minimum_size.y = 44
	layout.add_child(undock_button)
	var fuel_heading := Label.new()
	fuel_heading.text = "FUEL TRANSFER"
	fuel_heading.add_theme_color_override("font_color", Color(0.45, 0.78, 1))
	layout.add_child(fuel_heading)
	var fuel_direction := OptionButton.new()
	fuel_direction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(fuel_direction)
	var transfer_button := Button.new()
	transfer_button.text = "TRANSFER AVAILABLE FUEL"
	transfer_button.custom_minimum_size.y = 44
	layout.add_child(transfer_button)
	var fuel_status := Label.new()
	fuel_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(fuel_status)
	var refresh_fuel_direction := func(target_name: String) -> void:
		fuel_direction.clear()
		fuel_direction.add_item("%s  →  %s" % [parent_name, target_name])
		fuel_direction.set_item_metadata(0, {"from": parent_name, "to": target_name})
		fuel_direction.add_item("%s  →  %s" % [target_name, parent_name])
		fuel_direction.set_item_metadata(1, {"from": target_name, "to": parent_name})
		fuel_direction.select(0)
	var refresh_panel := func() -> void:
		if sim.vehicle_name != parent_name:
			status.text = "The selected spacecraft changed. Close this panel and reopen it for the new vehicle."
			dock_button.disabled = true
			assist_button.disabled = true
			undock_button.disabled = true
			transfer_button.disabled = true
			fuel_direction.disabled = true
			return
		if target_selector.item_count == 0:
			status.text = "Launch another vehicle before attempting to dock."
			dock_button.disabled = true
			assist_button.disabled = true
			undock_button.disabled = true
			transfer_button.disabled = true
			fuel_direction.disabled = true
			return
		var target_name := str(target_selector.get_item_metadata(target_selector.selected))
		var target := _find_vehicle_by_name(target_name)
		if target == null:
			status.text = "The selected spacecraft is no longer available."
			relative_readout.text = "Relative navigation unavailable."
			dock_button.disabled = true
			assist_button.disabled = true
			undock_button.disabled = true
			transfer_button.disabled = true
			return
		var line_of_sight: Vector2 = target.rocket_position - sim.rocket_position
		var relative_velocity: Vector2 = target.velocity - sim.velocity
		var closing_speed := -relative_velocity.dot(line_of_sight.normalized()) if line_of_sight.length_squared() > 0.000001 else 0.0
		relative_readout.text = "RANGE %.2f km  •  CLOSING %+0.2f m/s  •  RELATIVE SPEED %.2f m/s\nTarget offset: X %+.2f km  •  Y %+.2f km" % [
			line_of_sight.length() / 1000.0,
			closing_speed,
			relative_velocity.length(),
			line_of_sight.x / 1000.0,
			line_of_sight.y / 1000.0
		]
		var selected_pair := _available_docking_port_pair(sim, target, selected_port_uid, "", false)
		var own_port: Dictionary = selected_pair.get("own", {})
		var target_port: Dictionary = selected_pair.get("target", {})
		var separation := float(selected_pair.get("distance", INF))
		var ports_aligned := not selected_pair.is_empty() and bool(selected_pair.get("clear_path", false)) and float(selected_pair.get("alignment", 1.0)) <= -0.94
		var relative_speed: float = (sim.velocity - target.velocity).length()
		var connected_assembly: bool = _are_docked(parent_name, target_name)
		var connector_connected := false
		for link in docking_links:
			if not ((str(link.get("parent_name", "")) == parent_name and str(link.get("child_name", "")) == target_name) or (str(link.get("parent_name", "")) == target_name and str(link.get("child_name", "")) == parent_name)):
				continue
			if selected_port_uid.is_empty() or selected_port_uid in [str(link.get("port_a", "")), str(link.get("port_b", ""))]:
				connector_connected = true
				break
		var assist_active := str(docking_assists.get(parent_name, "")) == target_name
		var assist_approach_only := str(docking_assist_modes.get(parent_name, "automatic")) == "approach_only"
		if assist_active:
			assist_mode_selector.select(1 if assist_approach_only else 0)
		var assembly_roots_available: bool = connected_assembly or (not _is_docked_child(parent_name) and not _is_docked_child(target_name))
		var assembly_operational: bool = assembly_roots_available and not sim.landed and not sim.crashed and not target.landed and not target.crashed
		var hardware_ready: bool = sim.has_docking_port() and target.has_docking_port() and sim.has_rcs_installed() and target.has_rcs_installed()
		var rcs_assist_ready: bool = sim.has_rcs() and target.has_rcs_installed()
		var engine_assist_ready: bool = sim.has_docking_engine()
		var available_to_dock: bool = not connector_connected and assembly_operational and hardware_ready and ports_aligned and separation <= DOCKING_CAPTURE_DISTANCE and relative_speed <= DOCKING_CAPTURE_SPEED
		var available_to_assist: bool = not connected_assembly and assembly_operational and hardware_ready and (rcs_assist_ready or engine_assist_ready) and _docking_assist_in_range(sim, target)
		if sim.landed or target.landed:
			status.text = "WAITING FOR ORBITAL RENDEZVOUS\nBoth spacecraft must be in space before docking assist can begin."
		elif connector_connected:
			status.text = "CONNECTED AT THIS PORT  •  %s\nUse UNDOCK to release this connector. Other connectors can keep the assembly joined." % target_name
		elif connected_assembly:
			status.text = "SAME CONNECTED ASSEMBLY  •  %s\nUnused docking ports can create another connection between modules." % target_name
		elif not sim.has_docking_port() or not target.has_docking_port():
			status.text = "DOCKING PORTS REQUIRED\nBoth spacecraft need a docking port. Only matching ports can connect."
		elif not sim.has_rcs_installed() or not target.has_rcs_installed():
			status.text = "RCS REQUIRED\nBoth spacecraft need RCS thruster hardware."
		elif not rcs_assist_ready and not engine_assist_ready:
			status.text = "RENDEZVOUS PROPULSION UNAVAILABLE\nLiquid engine fuel or RCS propellant is required."
		elif assist_active and assist_approach_only:
			status.text = "APPROACH-ONLY ASSIST ACTIVE\nThe spacecraft will stop outside the collision boundary and return control to you for final port alignment."
		elif selected_pair.is_empty():
			status.text = "NO AVAILABLE DOCKING PORT PAIR\nCheck that both spacecraft have unused ports."
		elif not bool(selected_pair.get("clear_path", false)):
			status.text = "PORT ON FAR SIDE\nRendezvous assist will move around the spacecraft before approaching this port."
		elif available_to_dock:
			status.text = "DOCKING CONDITIONS MET\nPort range: %.1f m  •  Relative speed: %.2f m/s" % [separation, relative_speed]
		elif assist_active:
			status.text = "AUTOMATIC RENDEZVOUS ACTIVE\nPort range: %.1f m  •  Relative speed: %.2f m/s\nEngines handle long-range rendezvous; RCS handles the final approach and port alignment." % [separation, relative_speed]
		elif not ports_aligned:
			status.text = "ALIGN DOCKING PORTS\nTheir port faces must point towards each other.\nPort range: %.1f m  •  Relative speed: %.2f m/s" % [separation, relative_speed]
		else:
			status.text = "Port range: %.1f m / %.0f m\nRelative speed: %.2f / %.2f m/s\nRCS rendezvous assist works within %.0f km." % [separation, DOCKING_CAPTURE_DISTANCE, relative_speed, DOCKING_CAPTURE_SPEED, DOCKING_ASSIST_MAX_RANGE / 1000.0]
		dock_button.disabled = not available_to_dock
		assist_button.disabled = not available_to_assist and not assist_active
		assist_button.text = "STOP RENDEZVOUS ASSIST" if assist_active else "START RENDEZVOUS ASSIST"
		assist_mode_selector.disabled = assist_active
		undock_button.disabled = not connector_connected
		fuel_direction.disabled = not connected_assembly
		transfer_button.disabled = not connected_assembly
		if connected_assembly and fuel_direction.item_count > 0:
			var direction: Dictionary = fuel_direction.get_item_metadata(fuel_direction.selected)
			var donor := _find_vehicle_by_name(str(direction.get("from", "")))
			var recipient := _find_vehicle_by_name(str(direction.get("to", "")))
			if donor == null or recipient == null:
				transfer_button.disabled = true
				fuel_status.text = "Fuel transfer unavailable."
			else:
				var available := donor.total_propellant_remaining()
				var room := maxf(0.0, recipient.total_propellant_capacity() - recipient.total_propellant_remaining())
				var amount := minf(available, room)
				transfer_button.disabled = amount <= 0.0 or donor.infinite_weightless_fuel or recipient.infinite_weightless_fuel
				fuel_status.text = "Available: %.0f kg  •  Receiver space: %.0f kg across remaining stages" % [available, room]
		else:
			fuel_status.text = "Connect spacecraft to enable transfer. Transfers fill the receiver's active tank first, then its later stages."
	var target_changed := func(_index: int) -> void:
		docking_assists.erase(parent_name)
		docking_assist_modes.erase(parent_name)
		var target_name := str(target_selector.get_item_metadata(target_selector.selected))
		refresh_fuel_direction.call(target_name)
		refresh_panel.call()
	target_selector.item_selected.connect(target_changed)
	fuel_direction.item_selected.connect(func(_index: int): refresh_panel.call())
	if target_selector.item_count > 0:
		refresh_fuel_direction.call(str(target_selector.get_item_metadata(target_selector.selected)))
	refresh_panel.call()
	dock_button.pressed.connect(func():
		if sim.vehicle_name != parent_name:
			refresh_panel.call()
			return
		var target_name := str(target_selector.get_item_metadata(target_selector.selected))
		if _dock_vehicle(target_name, selected_port_uid):
			fuel_status.text = "Docking complete."
		refresh_panel.call()
	)
	assist_button.pressed.connect(func():
		if sim.vehicle_name != parent_name or target_selector.item_count == 0:
			refresh_panel.call()
			return
		var target_name := str(target_selector.get_item_metadata(target_selector.selected))
		if str(docking_assists.get(parent_name, "")) == target_name:
			docking_assists.erase(parent_name)
			docking_assist_modes.erase(parent_name)
		else:
			docking_assists[parent_name] = target_name
			docking_assist_modes[parent_name] = "approach_only" if assist_mode_selector.get_selected_id() == 1 else "automatic"
		refresh_panel.call()
	)
	undock_button.pressed.connect(func():
		if sim.vehicle_name != parent_name:
			refresh_panel.call()
			return
		var target_name := str(target_selector.get_item_metadata(target_selector.selected))
		if _undock_vehicle(target_name, selected_port_uid):
			fuel_status.text = "Spacecraft undocked."
		refresh_panel.call()
	)
	transfer_button.pressed.connect(func():
		if sim.vehicle_name != parent_name:
			refresh_panel.call()
			return
		var direction: Dictionary = fuel_direction.get_item_metadata(fuel_direction.selected)
		var amount := _transfer_fuel(str(direction.get("from", "")), str(direction.get("to", "")))
		fuel_status.text = "Transferred %.0f kg of propellant." % amount if amount > 0.0 else "No fuel could be transferred."
		refresh_panel.call()
	)
	if target_selector.item_count > 0:
		target_selector.select(preferred_target_index)
		refresh_fuel_direction.call(str(target_selector.get_item_metadata(preferred_target_index)))
	else:
		fuel_direction.disabled = true
	refresh_panel.call()
	var refresh_timer := Timer.new()
	refresh_timer.wait_time = 0.25
	refresh_timer.timeout.connect(refresh_panel)
	window.add_child(refresh_timer)
	refresh_timer.start()
	window.popup_centered()

func _pause_simulation() -> void:
	if network_role != "" and network_game_mode == MultiplayerGameModes.PHYSICS_VERSUS:
		return
	if not is_instance_valid(sim):
		return
	var pause_state: bool = not sim.paused
	sim.paused = pause_state
	for vehicle in fleet_sims:
		vehicle.paused = pause_state
		vehicle.simulation_time_backlog = 0.0
	if status_label:
		status_label.text = "PAUSED" if pause_state else "FLIGHT ACTIVE"

func _confirm_menu() -> void:
	_save_game(true)
	_leave_network_session()
	_build_menu()

func _autosave_history_paths(slot: int) -> Array[String]:
	var directory := "%s/history/slot_%02d" % [SAVE_DIR, slot]
	var paths: Array[String] = []
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(directory)):
		return paths
	for filename in DirAccess.get_files_at(directory):
		if (filename.begins_with("auto_") or filename.begins_with("manual_")) and filename.ends_with(".json"):
			paths.append(directory.path_join(filename))
	paths.sort_custom(func(a: String, b: String) -> bool:
		return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b)
	)
	return paths

func _prune_autosave_history(slot: int, keep_count: int = 10) -> void:
	var paths: Array[String] = _autosave_history_paths(slot)
	var autosaves: Array[String] = []
	var manual_backups: Array[String] = []
	for path in paths:
		if path.get_file().begins_with("manual_"):
			manual_backups.append(path)
		else:
			autosaves.append(path)
	for i in range(keep_count, autosaves.size()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(autosaves[i]))
	for i in range(keep_count, manual_backups.size()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(manual_backups[i]))

func _write_save_file(path: String, data: Dictionary) -> bool:
	var absolute_path := ProjectSettings.globalize_path(path)
	var temporary_path := absolute_path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(temporary_path)
		return false
	if FileAccess.file_exists(path):
		var previous_path := absolute_path + ".previous"
		if FileAccess.file_exists(previous_path):
			DirAccess.remove_absolute(previous_path)
		var backup_error := DirAccess.rename_absolute(absolute_path, previous_path)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary_path)
			return false
		var replace_error := DirAccess.rename_absolute(temporary_path, absolute_path)
		if replace_error != OK:
			DirAccess.rename_absolute(previous_path, absolute_path)
			DirAccess.remove_absolute(temporary_path)
			return false
		DirAccess.remove_absolute(previous_path)
	else:
		var install_error := DirAccess.rename_absolute(temporary_path, absolute_path)
		if install_error != OK:
			DirAccess.remove_absolute(temporary_path)
			return false
	return true

func _save_game(automatic: bool) -> void:
	if network_role == "client":
		if is_instance_valid(status_label):
			status_label.text = "GUESTS CANNOT SAVE THE HOST CAMPAIGN"
		return
	if not sim or fleet_sims.is_empty():
		return
	var data := _build_save_data()
	var history_directory := "%s/history/slot_%02d" % [SAVE_DIR, save_slot]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(history_directory))
	var path := "%s/slot_%02d.json" % [SAVE_DIR, save_slot]
	if FileAccess.file_exists(path):
		var history_prefix := "auto" if automatic else "manual"
		var history_name := "%s_%d_%d.json" % [history_prefix, int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
		var history_path := history_directory.path_join(history_name)
		var current_file := FileAccess.open(path, FileAccess.READ)
		if current_file == null:
			if status_label:
				status_label.text = "EXISTING SAVE COULD NOT BE BACKED UP"
			return
		var current_data := current_file.get_as_text()
		current_file.close()
		var history_file := FileAccess.open(history_path, FileAccess.WRITE)
		if history_file == null:
			if status_label:
				status_label.text = "SAVE HISTORY COULD NOT BE WRITTEN"
			return
		history_file.store_string(current_data)
		history_file.flush()
		var history_error := history_file.get_error()
		history_file.close()
		if history_error != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(history_path))
			if status_label:
				status_label.text = "SAVE HISTORY COULD NOT BE WRITTEN"
			return
		_prune_autosave_history(save_slot)
	if not _write_save_file(path, data):
		if status_label:
			status_label.text = "SAVE COULD NOT BE WRITTEN  •  ORIGINAL PRESERVED"
		return
	if status_label:
		status_label.text = ("AUTOSAVED" if automatic else "SAVED") + "  •  SLOT %02d" % save_slot

func _build_save_data() -> Dictionary:
	if not is_instance_valid(sim) or fleet_sims.is_empty():
		return {}
	var data: Dictionary = sim.get_save_data()
	var saved_vehicles: Array[Dictionary] = []
	for vehicle in fleet_sims:
		saved_vehicles.append({
			"name": vehicle.vehicle_name,
			"state": vehicle.get_save_data()
		})
	data["vehicles"] = saved_vehicles
	data["active_vehicle_index"] = active_vehicle_index
	data["docking_links"] = docking_links.duplicate(true)
	data["docking_assists"] = docking_assists.duplicate(true)
	data["docking_assist_modes"] = docking_assist_modes.duplicate(true)
	data["rendezvous_launch_preparations"] = rendezvous_launch_preparations.duplicate(true)
	data["realism"] = realism
	data["world_scale"] = world_scale
	data["game_mode"] = game_mode
	data["career_enabled"] = career_enabled
	data["slot"] = save_slot
	data["save_version"] = 3
	data["saved_at_unix"] = int(Time.get_unix_time_from_system())
	data["save_name"] = str(sim.vehicle_name)
	data["discovery_state"] = discovery_state.duplicate(true)
	data["funds"] = funds
	data["total_revenue_earned"] = total_revenue_earned
	data["total_operating_costs"] = total_operating_costs
	data["mission_state"] = mission_state.duplicate(true)
	data["orbited_body_names"] = orbited_body_names.duplicate(true)
	return data

func _load_menu_path(slot: int, path: String) -> void:
	save_slot = slot
	_start_flight(false)
	_load_game_from_path(path)

func _load_game() -> void:
	var path := "%s/slot_%02d.json" % [SAVE_DIR, save_slot]
	_load_game_from_path(path)

func _load_game_from_path(path: String) -> void:
	if not FileAccess.file_exists(path):
		if status_label:
			status_label.text = "SAVE NOT FOUND"
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		if status_label:
			status_label.text = "SAVE COULD NOT BE OPENED"
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or not sim:
		if status_label:
			status_label.text = "SAVE DATA IS INVALID  •  SLOT %02d" % save_slot
		return
	var loaded_realism := str(parsed.get("realism", realism))
	var loaded_world_scale := str(parsed.get("world_scale", world_scale))
	PlanetarySystem.set_world_scale(loaded_world_scale)
	FlightComputer.set_world_scale(loaded_world_scale)
	var legacy_career := bool(parsed.get("career_enabled", career_enabled))
	var loaded_game_mode := str(parsed.get("game_mode", "Career" if legacy_career else "Sandbox"))
	if loaded_game_mode not in ["Simulator", "Sandbox", "Career"]:
		if status_label:
			status_label.text = "SAVE CONTAINS AN INVALID GAME MODE"
		return
	var loaded_career := loaded_game_mode == "Career"
	var saved_vehicles: Variant = parsed.get("vehicles", null)
	if saved_vehicles is Array and not saved_vehicles.is_empty():
		var loaded_fleet: Array = []
		for entry in saved_vehicles:
			if not entry is Dictionary or not entry.get("state", {}) is Dictionary:
				for vehicle in loaded_fleet:
					vehicle.queue_free()
				if status_label:
					status_label.text = "SAVE CONTAINS INVALID VEHICLE DATA"
				return
			var state: Dictionary = entry.state
			var saved_design: Variant = state.get("rocket_design", null)
			if not saved_design is Dictionary or not RocketDesign.validation_errors(saved_design).is_empty():
				for vehicle in loaded_fleet:
					vehicle.queue_free()
				if status_label:
					status_label.text = "SAVE CONTAINS AN INVALID VEHICLE DESIGN"
				return
			realism = loaded_realism
			world_scale = loaded_world_scale
			game_mode = loaded_game_mode
			career_enabled = loaded_career
			var vehicle := _create_vehicle(saved_design, str(entry.get("name", "Vehicle %d" % (loaded_fleet.size() + 1))), state)
			if vehicle == null:
				for loaded_vehicle in loaded_fleet:
					loaded_vehicle.queue_free()
				realism = str(parsed.get("realism", realism))
				world_scale = str(parsed.get("world_scale", world_scale))
				game_mode = loaded_game_mode
				career_enabled = loaded_career
				if status_label:
					status_label.text = "SAVE CONTAINS INVALID VEHICLE STATE"
				return
			loaded_fleet.append(vehicle)
		for vehicle in fleet_sims:
			vehicle.queue_free()
		fleet_sims = loaded_fleet
		active_vehicle_index = clampi(int(parsed.get("active_vehicle_index", 0)), 0, fleet_sims.size() - 1)
		realism = loaded_realism
		world_scale = loaded_world_scale
		game_mode = loaded_game_mode
		career_enabled = loaded_career
		fleet_time_backlog = 0.0
		_switch_vehicle(active_vehicle_index)
	else:
		var saved_design: Variant = parsed.get("rocket_design", null)
		if not saved_design is Dictionary or not RocketDesign.validation_errors(saved_design).is_empty():
			if status_label:
				status_label.text = "SAVE DATA IS INVALID  •  SLOT %02d" % save_slot
			return
		if not sim.load_save_data(parsed):
			if status_label:
				status_label.text = "SAVE DATA IS INVALID  •  SLOT %02d" % save_slot
			return
		realism = loaded_realism
		world_scale = loaded_world_scale
		game_mode = loaded_game_mode
		career_enabled = loaded_career
		rocket_design = saved_design
		sim.vehicle_name = str(parsed.get("vehicle_name", "Vehicle 1"))
		fleet_sims = [sim]
		active_vehicle_index = 0
		_switch_vehicle(0)
	funds = float(parsed.get("funds", STARTING_FUNDS))
	total_revenue_earned = maxf(0.0, float(parsed.get("total_revenue_earned", 0.0)))
	total_operating_costs = maxf(0.0, float(parsed.get("total_operating_costs", 0.0)))
	economy_last_sim_time = fleet_sims[active_vehicle_index].sim_time if not fleet_sims.is_empty() else 0.0
	_refresh_economy_display()
	discovery_state = SpaceDiscovery.sanitize_state(parsed.get("discovery_state", SpaceDiscovery.new_campaign_state()))
	mission_state = MissionSystem.sanitize_state(parsed.get("mission_state", MissionSystem.new_state()))
	var saved_orbited_bodies: Variant = parsed.get("orbited_body_names", {})
	orbited_body_names = saved_orbited_bodies.duplicate(true) if saved_orbited_bodies is Dictionary else {}
	for vehicle in fleet_sims:
		vehicle.discovered_body_names = SpaceDiscovery.spotted_names(discovery_state)
		vehicle.visited_body_names = SpaceDiscovery.visited_names(discovery_state)
	docking_links.clear()
	var saved_docking_links: Variant = parsed.get("docking_links", [])
	if saved_docking_links is Array:
		var module_ids: Array = []
		for vehicle in fleet_sims:
			module_ids.append(vehicle.vehicle_name)
		var loaded_graph := ModuleGraph.create(module_ids)
		for saved_link in saved_docking_links:
			if not saved_link is Dictionary:
				continue
			var parent_name := str(saved_link.get("parent_name", ""))
			var child_name := str(saved_link.get("child_name", ""))
			var offset_x: Variant = saved_link.get("offset_x", null)
			var offset_y: Variant = saved_link.get("offset_y", null)
			if parent_name.is_empty() or child_name.is_empty() or parent_name == child_name:
				continue
			var parent := _find_vehicle_by_name(parent_name)
			var child := _find_vehicle_by_name(child_name)
			if parent == null or child == null:
				continue
			if not (offset_x is float or offset_x is int) or not (offset_y is float or offset_y is int):
				continue
			if not is_finite(float(offset_x)) or not is_finite(float(offset_y)):
				continue
			var port_a := str(saved_link.get("port_a", ""))
			var port_b := str(saved_link.get("port_b", ""))
			if port_a.is_empty():
				for port in parent.docking_port_world_states():
					if ModuleGraph.connection_for_port(loaded_graph, str(port.get("part_uid", ""))).is_empty():
						port_a = str(port.get("part_uid", ""))
						break
			if port_b.is_empty():
				for port in child.docking_port_world_states():
					if ModuleGraph.connection_for_port(loaded_graph, str(port.get("part_uid", ""))).is_empty():
						port_b = str(port.get("part_uid", ""))
						break
			var connection_result := ModuleGraph.connect_modules(loaded_graph, parent_name, child_name, port_a, port_b)
			if not bool(connection_result.get("valid", false)):
				continue
			loaded_graph = connection_result.graph
			var saved_child_plan: Variant = saved_link.get("child_staging_plan", [])
			docking_links.append({
				"parent_name": parent_name,
				"child_name": child_name,
				"offset_x": float(offset_x),
				"offset_y": float(offset_y),
				"rotation_offset": float(saved_link.get("rotation_offset", 0.0)),
				"port_a": port_a,
				"port_b": port_b,
				"child_staging_plan": saved_child_plan.duplicate(true) if saved_child_plan is Array else [],
				"structural": bool(saved_link.get("structural", true))
			})

	var normalized_graph := _current_module_graph()
	var normalized_modules: Dictionary = {}
	for vehicle in fleet_sims:
		if normalized_modules.has(vehicle.vehicle_name):
			continue
		var connected_modules: Array = ModuleGraph.connected_to(normalized_graph, vehicle.vehicle_name)
		var root_name: String = str(vehicle.vehicle_name)
		for module_name in connected_modules:
			normalized_modules[str(module_name)] = true
		for module_name in connected_modules:
			if not _is_docked_child(str(module_name)):
				root_name = str(module_name)
				break
		_rebuild_docking_spanning_tree(root_name)
	_sync_docked_vehicles()
	_update_docked_masses()
	docking_assists.clear()
	docking_assist_modes.clear()
	rendezvous_launch_preparations.clear()
	var saved_preparations: Variant = parsed.get("rendezvous_launch_preparations", {})
	if saved_preparations is Dictionary:
		for vehicle_name_variant in saved_preparations:
			var vehicle_name := str(vehicle_name_variant)
			var preparation_variant: Variant = saved_preparations[vehicle_name_variant]
			if not preparation_variant is Dictionary:
				continue
			var preparation: Dictionary = preparation_variant.duplicate(true)
			var mode_name := str(preparation.get("mode", ""))
			if mode_name not in ["manual", "guided", "assisted"] or _find_vehicle_by_name(vehicle_name) == null or _find_vehicle_by_name(str(preparation.get("target_name", ""))) == null:
				continue
			rendezvous_launch_preparations[vehicle_name] = preparation
	var saved_modes: Variant = parsed.get("docking_assist_modes", {})
	if saved_modes is Dictionary:
		docking_assist_modes = saved_modes.duplicate(true)
	var saved_assists: Variant = parsed.get("docking_assists", {})
	if saved_assists is Dictionary:
		for vehicle_name_variant in saved_assists:
			var vehicle_name := str(vehicle_name_variant)
			var target_name := str(saved_assists[vehicle_name_variant])
			var vehicle := _find_vehicle_by_name(vehicle_name)
			var target := _find_vehicle_by_name(target_name)
			if vehicle != null and target != null and not vehicle.landed and not vehicle.crashed and not target.landed and not target.crashed and not _is_vehicle_docked(vehicle_name) and not _is_docked_child(target_name):
				docking_assists[vehicle_name] = target_name
				if not docking_assist_modes.has(vehicle_name):
					docking_assist_modes[vehicle_name] = "automatic"
	_switch_vehicle(active_vehicle_index)
	infinite_weightless_fuel = sim.infinite_weightless_fuel
	for vehicle in fleet_sims:
		vehicle.realism = realism
		vehicle.world_scale = world_scale
		vehicle.career_enabled = career_enabled
		vehicle.time_warp = sim.time_warp
	if is_instance_valid(missions_button):
		missions_button.visible = game_mode != "Simulator"
	if status_label:
		status_label.text = "LOADED  •  SLOT %02d  •  %d VEHICLES" % [save_slot, fleet_sims.size()]

func _add_option_cards(selector: OptionButton, parent: Node, columns: int = 2) -> void:
	if not is_instance_valid(selector) or not is_instance_valid(parent):
		return
	var index := selector.get_index()
	var cards := GridContainer.new()
	cards.columns = maxi(1, columns)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("h_separation", 8)
	cards.add_theme_constant_override("v_separation", 8)
	parent.remove_child(selector)
	parent.add_child(cards)
	parent.move_child(cards, index)
	selector.visible = false
	cards.add_child(selector)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	var buttons: Array[Button] = []
	for option_index in range(selector.item_count):
		var card := Button.new()
		card.text = selector.get_item_text(option_index)
		card.toggle_mode = true
		card.button_group = group
		card.custom_minimum_size = Vector2(0, 48)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_font_size_override("font_size", 14)
		card.button_pressed = option_index == selector.selected
		card.pressed.connect(_select_option_card.bind(selector, buttons, option_index))
		cards.add_child(card)
		buttons.append(card)
	selector.item_selected.connect(func(selected: int):
		for button_index in range(buttons.size()):
			buttons[button_index].button_pressed = button_index == selected
	)

func _select_option_card(selector: OptionButton, buttons: Array[Button], selected: int) -> void:
	selector.select(selected)
	selector.item_selected.emit(selected)
	for button_index in range(buttons.size()):
		buttons[button_index].button_pressed = button_index == selected

func _add_button(parent: Node, text_value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _add_setting_label(parent: Node, value: String) -> void:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", Color(0.4, 0.72, 0.94))
	parent.add_child(label)

func _attach_numeric_slider(input: SpinBox) -> void:
	var parent := input.get_parent()
	if not is_instance_valid(parent):
		return
	var index := input.get_index()
	parent.remove_child(input)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 3)
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(controls)
	parent.move_child(controls, index)
	var value_label := Label.new()
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.text = "%s%s%s" % [input.prefix, _format_numeric_slider_value(input.value, input.step), input.suffix]
	controls.add_child(value_label)
	var slider := HSlider.new()
	slider.min_value = input.min_value
	slider.max_value = input.max_value
	slider.step = input.step
	slider.value = input.value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 22.0
	slider.editable = input.editable
	controls.add_child(slider)
	input.visible = false
	controls.add_child(input)
	slider.value_changed.connect(func(value: float):
		if not is_equal_approx(input.value, value):
			input.value = value
		value_label.text = "%s%s%s" % [input.prefix, _format_numeric_slider_value(value, input.step), input.suffix]
	)
	input.value_changed.connect(func(value: float):
		if not is_equal_approx(slider.value, value):
			slider.value = value
		value_label.text = "%s%s%s" % [input.prefix, _format_numeric_slider_value(value, input.step), input.suffix]
	)

func _format_numeric_slider_value(value: float, step_value: float) -> String:
	if step_value >= 1.0:
		return str(int(round(value)))
	return str(snappedf(value, step_value))
func _add_scenario_spinbox(parent: Node, label_text: String, minimum: float, maximum: float, step_value: float, initial_value: float) -> SpinBox:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 170.0
	row.add_child(label)
	var input := SpinBox.new()
	input.min_value = minimum
	input.max_value = maximum
	input.step = step_value
	input.value = clampf(initial_value, minimum, maximum)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(input)
	_attach_numeric_slider(input)
	parent.add_child(row)
	return input

func _format_scenario_distance(distance_m: float) -> String:
	return "%.0f km" % (distance_m / 1000.0)

func _add_spacer(parent: Node, amount: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = amount
	parent.add_child(spacer)

func _quit_game() -> void:
	_show_quit_confirmation()

class RocketPreview:
	extends Control
	const RocketVisual = preload("res://scripts/rocket_visual.gd")
	var design: Dictionary = {}

	func _draw() -> void:
		if design.get("stages", []).is_empty():
			return
		var scale := minf(1.0, maxf(0.55, (size.y - 52.0) / 190.0))
		RocketVisual.draw_vehicle(self, design, Vector2(size.x * 0.5, size.y * 0.48), 0.0, scale, 0, 0.0, false, true)
		draw_string(ThemeDB.fallback_font, Vector2(12.0, size.y - 12.0), str(design.get("name", "CUSTOM VEHICLE")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.65, 0.8, 0.92))

class FlightRecorderPlot:
	extends Control

	var samples: Array[Dictionary] = []
	var selected_index := -1

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.04, 0.065))
		if samples.is_empty():
			draw_string(ThemeDB.fallback_font, Vector2(18, 30), "No flight samples", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.82, 0.9))
			return
		var padding := 12.0
		var plot_top := Rect2(Vector2(padding, padding), Vector2(size.x * 0.34 - padding * 1.5, size.y - padding * 2.0))
		var chart_left := plot_top.end.x + padding
		var chart_width := maxf(180.0, size.x - chart_left - padding)
		draw_trajectory(plot_top)
		var row_gap := 7.0
		var chart_height := (size.y - padding * 2.0 - row_gap * 3.0) / 4.0
		draw_chart(Rect2(chart_left, padding, chart_width, chart_height), "ALTITUDE / PERIAPSIS / APOAPSIS (km)", ["altitude_m", "periapsis_altitude_m", "apoapsis_altitude_m"], [Color(0.3, 0.82, 1.0), Color(0.45, 0.88, 0.55), Color(1.0, 0.72, 0.3)], 1000.0)
		draw_chart(Rect2(chart_left, padding + chart_height + row_gap, chart_width, chart_height), "INERTIAL SPEED (km/s)", ["speed_m_s"], [Color(0.75, 0.58, 1.0)], 1000.0)
		draw_chart(Rect2(chart_left, padding + (chart_height + row_gap) * 2.0, chart_width, chart_height), "PROPELLANT REMAINING (tonnes)", ["fuel_kg"], [Color(0.95, 0.78, 0.35)], 1000.0)
		draw_chart(Rect2(chart_left, padding + (chart_height + row_gap) * 3.0, chart_width, chart_height), "MAX-Q (kPa) / HEAT FLUX (MW/m²)", ["dynamic_pressure_pa", "heat_flux_mw"], [Color(1.0, 0.45, 0.35), Color(0.95, 0.64, 0.3)], 1000.0)

	func draw_trajectory(rect: Rect2) -> void:
		draw_rect(rect, Color(0.045, 0.07, 0.1))
		draw_rect(rect, Color(0.22, 0.34, 0.45), false, 1.0)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 18), "RECORDED 2D PATH", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.72, 0.82, 0.92))
		var origin_x := float(samples[0].get("position_x_m", 0.0))
		var origin_y := float(samples[0].get("position_y_m", 0.0))
		var x_values: Array[float] = []
		var y_values: Array[float] = []
		for sample in samples:
			x_values.append(float(sample.get("position_x_m", origin_x)) - origin_x)
			y_values.append(float(sample.get("position_y_m", origin_y)) - origin_y)
		var min_x: float = x_values.min()
		var max_x: float = x_values.max()
		var min_y: float = y_values.min()
		var max_y: float = y_values.max()
		var range_x := maxf(1.0, max_x - min_x)
		var range_y := maxf(1.0, max_y - min_y)
		var inner := Rect2(rect.position + Vector2(10, 28), rect.size - Vector2(20, 38))
		var points := PackedVector2Array()
		for index in range(samples.size()):
			points.append(Vector2(
				inner.position.x + (x_values[index] - min_x) / range_x * inner.size.x,
				inner.position.y + inner.size.y - (y_values[index] - min_y) / range_y * inner.size.y
			))
		if points.size() > 1:
			draw_polyline(points, Color(0.3, 0.82, 1.0, 0.9), 2.0, true)
		for index in range(samples.size()):
			if int(samples[index].get("stage_index", 0)) != int(samples[maxi(0, index - 1)].get("stage_index", 0)):
				draw_circle(points[index], 3.0, Color(1.0, 0.75, 0.28))
		var marker_index := clampi(selected_index, 0, points.size() - 1)
		draw_circle(points[marker_index], 5.0, Color(1.0, 0.42, 0.32))

	func draw_chart(rect: Rect2, title: String, keys: Array[String], colors: Array[Color], divisor: float) -> void:
		draw_rect(rect, Color(0.045, 0.07, 0.1))
		draw_rect(rect, Color(0.22, 0.34, 0.45), false, 1.0)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 16), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.72, 0.82, 0.92))
		var graph := Rect2(rect.position + Vector2(8, 22), Vector2(rect.size.x - 16, maxf(8.0, rect.size.y - 28)))
		for grid_index in range(1, 3):
			var grid_y := graph.position.y + graph.size.y * float(grid_index) / 3.0
			draw_line(Vector2(graph.position.x, grid_y), Vector2(graph.end.x, grid_y), Color(0.22, 0.32, 0.42, 0.65), 1.0)
		for series_index in range(keys.size()):
			var key := keys[series_index]
			var minimum := INF
			var maximum := -INF
			for sample in samples:
				var value := float(sample.get(key, 0.0)) / divisor
				if not is_finite(value):
					continue
				minimum = minf(minimum, value)
				maximum = maxf(maximum, value)
			if not is_finite(minimum) or not is_finite(maximum):
				continue
			var value_range := maxf(0.000001, maximum - minimum)
			var points := PackedVector2Array()
			for index in range(samples.size()):
				var value := float(samples[index].get(key, 0.0)) / divisor
				if not is_finite(value):
					continue
				var x_fraction := float(index) / float(maxi(1, samples.size() - 1))
				var y_fraction := (value - minimum) / value_range
				points.append(Vector2(graph.position.x + x_fraction * graph.size.x, graph.position.y + (1.0 - y_fraction) * graph.size.y))
			if points.size() > 1:
				draw_polyline(points, colors[series_index], 1.6, true)
		var selected_x := graph.position.x + float(clampi(selected_index, 0, samples.size() - 1)) / float(maxi(1, samples.size() - 1)) * graph.size.x
		draw_line(Vector2(selected_x, graph.position.y), Vector2(selected_x, graph.end.y), Color(1.0, 0.9, 0.55, 0.7), 1.0)


class Starfield:
	extends Control
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 918273
		for i in range(260):
			var p := Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y))
			var radius := rng.randf_range(0.5, 1.7)
			draw_circle(p, radius, Color(0.55, 0.72, 0.9, rng.randf_range(0.15, 0.7)))
	func _ready() -> void:
		queue_redraw()
