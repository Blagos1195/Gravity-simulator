extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const MultiplayerGameModes = preload("res://scripts/multiplayer_game_modes.gd")
const CombatSystem = preload("res://scripts/combat_system.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")
const TEST_PORT := 24567

class MockEOSPlatform extends Node:
	var platform_ready := false
	var flags := 0
	var last_result := "Success"

	func is_ready() -> bool:
		return platform_ready

	func setup_eos_async(_credentials: Variant) -> bool:
		platform_ready = true
		return true


class MockEOSAuth extends Node:
	var signed_in := false
	var epic_account := false
	var portal_succeeds := true
	var portal_attempts := 0
	var anonymous_attempts := 0
	var anonymous_succeeds := true
	var logout_attempts := 0
	var display_name := ""
	var last_result := "Success"
	var epic_account_id := ""
	var product_user_id := ""

	func is_logged_in() -> bool:
		return signed_in

	func has_epic_account() -> bool:
		return epic_account

	func login_account_portal_async() -> bool:
		portal_attempts += 1
		signed_in = portal_succeeds
		epic_account = portal_succeeds
		epic_account_id = "test-epic-id" if portal_succeeds else ""
		product_user_id = "test-product-user-id" if portal_succeeds else ""
		last_result = "Success" if portal_succeeds else "UserCanceled"
		return portal_succeeds

	func login_anonymous_async(p_display_name: String) -> bool:
		anonymous_attempts += 1
		if not anonymous_succeeds:
			return false
		display_name = p_display_name
		signed_in = true
		product_user_id = "test-device-product-user-id"
		return true

	func logout_async() -> int:
		logout_attempts += 1
		signed_in = false
		epic_account = false
		epic_account_id = ""
		product_user_id = ""
		return 0


class MockEOSMultiplayer extends Node:
	var active := false

	func is_active() -> bool:
		return active


func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var role := str(arguments[0]) if not arguments.is_empty() else "ui"
	var main = MainScene.instantiate()
	root.add_child(main)
	await process_frame
	main._show_multiplayer_dialog()
	await process_frame
	var multiplayer_window: Control
	for child in main.get_children():
		if str(child.name) == "MultiplayerOverlay":
			multiplayer_window = child
			break
	assert(multiplayer_window != null)
	var modal_panels := multiplayer_window.find_children("*", "PanelContainer", true, false)
	assert(modal_panels.size() >= 1)
	var option_buttons := multiplayer_window.find_children("*", "OptionButton", true, false)
	assert(option_buttons.size() >= 2)
	var transport_selector: OptionButton
	for option_button in option_buttons:
		var candidate := option_button as OptionButton
		if candidate.item_count == 2 and candidate.get_item_text(0) == "EOS Internet" and candidate.get_item_text(1) == "LAN / private VPN":
			transport_selector = candidate
	assert(transport_selector != null)
	transport_selector.select(0)
	transport_selector.item_selected.emit(0)
	var address_input: LineEdit = main.network_invite_code_field
	assert(address_input != null)
	assert(address_input.placeholder_text == "6-character lobby code")
	transport_selector.select(1)
	transport_selector.item_selected.emit(1)
	assert(address_input.placeholder_text == "Host private IPv4 address")
	if not main._eos_services_available():
		var profile := root.get_node("LocalPlayer")
		assert(profile.call("set_username", "Test Pilot"))
		assert(not await main._ensure_eos_online_ready())
		assert(main.network_dialog_status.text.begins_with("EOSG IS NOT INSTALLED."))
		transport_selector.select(0)
		transport_selector.item_selected.emit(0)
		assert(main.network_eos_account_button.visible)
		await _validate_eos_account_login(main)
	multiplayer_window.queue_free()
	await process_frame
	assert(main._is_private_multiplayer_address("10.2.3.4"))
	assert(main._is_private_multiplayer_address("172.31.0.5"))
	assert(main._is_private_multiplayer_address("192.168.1.20"))
	assert(main._is_private_multiplayer_address("100.100.2.3"))
	assert(main._is_private_multiplayer_address("127.0.0.1"))
	assert(not main._is_private_multiplayer_address("8.8.8.8"))
	assert(not main._is_private_multiplayer_address("203.0.113.10"))
	assert(not main._is_private_multiplayer_address("example.com"))
	assert(main._is_valid_eos_lobby_id("A7K9M2"))
	assert(not main._is_valid_eos_lobby_id(""))
	assert(not main._is_valid_eos_lobby_id("A7K9M"))
	assert(not main._is_valid_eos_lobby_id("A7K9M20"))
	assert(not main._is_valid_eos_lobby_id("A7K0M2"))
	assert(MultiplayerGameModes.mode_options().size() == 6)
	assert(MultiplayerGameModes.role_options().size() == 4)
	assert(MultiplayerGameModes.challenge_options().size() == 4)
	var configurable_match := MultiplayerGameModes.new_match(MultiplayerGameModes.SCORE_DEATHMATCH, "pilot", "engineer", "earth_orbit", 90.0)
	configurable_match = MultiplayerGameModes.configure_competitive_rules(configurable_match, {"score_limit": 700, "match_duration_seconds": 900.0, "deathmatch_win_condition": "highest_at_time"})
	assert(int(configurable_match.score_limit) == 700)
	assert(is_equal_approx(float(configurable_match.match_duration_seconds), 900.0))
	configurable_match = MultiplayerGameModes.begin_preparation(configurable_match, 1000)
	configurable_match = MultiplayerGameModes.set_preparation_seconds(configurable_match, 120.0)
	assert(is_equal_approx(float(configurable_match.preparation_seconds), 90.0))
	configurable_match = MultiplayerGameModes.start_match(configurable_match, 2000)
	assert(str(configurable_match.phase) == "in_progress")
	var competitive_states := {
		"0": {"kills": 2, "deaths": 1, "crashed": false},
		"7": {"kills": 6, "deaths": 0, "crashed": false}
	}
	configurable_match = MultiplayerGameModes.update_competitive_match(configurable_match, competitive_states, 10.0)
	assert(int(configurable_match.leaderboard[0].peer_id) == 7)
	assert(int(configurable_match.leaderboard[0].points) == 600)
	var last_standing := MultiplayerGameModes.new_match(MultiplayerGameModes.LAST_SPACECRAFT_STANDING)
	last_standing = MultiplayerGameModes.configure_competitive_rules(last_standing, {"last_spacecraft_duration_seconds": 60.0})
	last_standing = MultiplayerGameModes.update_competitive_match(last_standing, {
		"0": {"kills": 2, "deaths": 1, "crashed": false},
		"7": {"kills": 3, "deaths": 1, "crashed": true}
	}, 10.0)
	assert(not bool(last_standing.completed))
	assert(int(last_standing.leaderboard[0].peer_id) == 7)
	PlanetarySystem.set_world_scale("Realistic distances")
	var normal_earth_orbital_speed := Vector2(PlanetarySystem.gravity_body_states(0.0).earth_heliocentric_velocity).length()
	PlanetarySystem.set_world_scale("Multiplayer 0.01x")
	assert(is_equal_approx(PlanetarySystem.distance_scale(), 0.01))
	assert(PlanetarySystem.MOON_ORBIT_RADIUS * (1.0 - PlanetarySystem.MOON_ORBIT_ECCENTRICITY) > PlanetarySystem.EARTH_RADIUS + PlanetarySystem.MOON_RADIUS)
	var compressed_bodies: Dictionary = PlanetarySystem.gravity_body_states(0.0)
	var compressed_earth_orbital_speed := Vector2(compressed_bodies.earth_heliocentric_velocity).length()
	assert(absf(compressed_earth_orbital_speed / normal_earth_orbital_speed - 10.0) < 0.2)
	for body in compressed_bodies.heliocentric_bodies:
		if str(body.get("name", "")) == "Mercury":
			assert(Vector2(body.position).length() > PlanetarySystem.SUN_RADIUS + float(body.radius))
	for planet in PlanetarySystem.get_planet_catalog():
		for satellite in planet.get("satellites", []):
			if float(satellite.get("semi_major_axis_m", 0.0)) > 0.0 and float(satellite.get("orbital_period_s", 0.0)) > 0.0:
				var satellite_orbit: Dictionary = PlanetarySystem._satellite_orbit_state(satellite, 0.0, float(planet.mass), float(planet.radius))
				assert(float(satellite_orbit.radius) > float(planet.radius) + float(satellite.get("radius_m", 0.0)))
	PlanetarySystem.set_world_scale("Multiplayer 0.05x")
	assert(is_equal_approx(PlanetarySystem.distance_scale(), 0.05))
	PlanetarySystem.set_world_scale("Realistic distances")
	var default_versus_design := RocketDesign.create_default()
	assert(RocketDesign.multiplayer_build_cost(default_versus_design) > 0.0)
	assert(RocketDesign.multiplayer_validation_errors(default_versus_design, 2000000000.0, 12, 10000000.0, 16).is_empty())
	assert(not RocketDesign.multiplayer_validation_errors(default_versus_design, 1.0, 12, 10000000.0, 16).is_empty())
	assert(not main._join_lan_session("8.8.8.8", TEST_PORT))
	assert(not main._start_lan_host(TEST_PORT, "0.0.0.0"))
	if role == "ui":
		var versus_design: Dictionary = RocketDesign.create_default()
		var weapon_stage: Dictionary = RocketAssembly.add_component(versus_design.stages[0], "pulse_laser_cannon")
		assert(not weapon_stage.is_empty())
		versus_design["stages"][0] = weapon_stage
		main.rocket_design = versus_design
		main._start_flight(false)
		main.network_game_mode = MultiplayerGameModes.PHYSICS_VERSUS
		main._prepare_network_session("host", "lan")
		assert(main.network_world_scale == "Multiplayer 0.01x")
		assert(not main.sim.allow_time_warp_input)
		assert(is_equal_approx(main.sim.time_warp, 1.0))
		var versus_hud_buttons: Array = main.hud_root.find_children("*", "Button", true, false)
		var has_pause_control := false
		var has_autopilot_control := false
		var has_flight_computer_control := false
		for button in versus_hud_buttons:
			has_pause_control = has_pause_control or (button.visible and str(button.text).begins_with("PAUSE"))
			has_autopilot_control = has_autopilot_control or str(button.text) == "AUTOPILOT"
			has_flight_computer_control = has_flight_computer_control or str(button.text) == "FLIGHT COMPUTER"
		assert(not has_pause_control)
		assert(has_autopilot_control and has_flight_computer_control)
		var host_vehicle = main.sim
		assert(main._place_network_vehicle_in_orbit(host_vehicle, 0.0))
		assert(main._spawn_network_player_vehicle(7))
		var player_vehicle = main._network_vehicle_for_peer(7)
		assert(player_vehicle != null and player_vehicle != host_vehicle)
		assert(main.fleet_sims.size() == 2)
		assert(main._network_peer_id_for_vehicle(player_vehicle) == 7)
		var player_weapon_stage: Dictionary = RocketAssembly.add_component(player_vehicle.rocket_stages[0], "pulse_laser_cannon")
		player_vehicle.rocket_stages[0] = player_weapon_stage
		player_vehicle.launch_design["stages"][0] = player_weapon_stage.duplicate(true)
		player_vehicle.rotation_angle = (host_vehicle.rocket_position - player_vehicle.rocket_position).angle() - Vector2.UP.angle()
		main.network_weapon_cooldowns["7"] = -100000
		main._fire_network_weapon(7, CombatSystem.LASER)
		assert(float(main.network_combat_states["0"].shields) < 50.0)
		var host_component_damaged := false
		for stage in host_vehicle.rocket_stages:
			for component in stage.get("components", []):
				if float(component.get("component_health", 100.0)) < 100.0:
					host_component_damaged = true
		assert(host_component_damaged)
		main._damage_network_weapon_component(host_vehicle, 200.0)
		assert(bool(main._network_weapon_component(host_vehicle, CombatSystem.LASER).destroyed))
		var player_weapon_ammo := -1
		for component in player_vehicle.rocket_stages[0].get("components", []):
			if str(component.get("id", "")) == "pulse_laser_cannon":
				player_weapon_ammo = int(component.get("ammo_remaining", -1))
		assert(player_weapon_ammo == 119)
		assert(main._spawn_network_player_vehicle(8))
		assert(main._spawn_network_player_vehicle(9))
		var second_player_vehicle = main._network_vehicle_for_peer(8)
		var third_player_vehicle = main._network_vehicle_for_peer(9)
		assert(main.fleet_sims.size() == 4)
		assert(second_player_vehicle != player_vehicle and third_player_vehicle != player_vehicle and third_player_vehicle != second_player_vehicle)
		main.network_peer_rotation_controls[7] = {"rotate_left": true, "rotate_right": false}
		main.network_peer_rotation_controls[8] = {"rotate_left": false, "rotate_right": true}
		main._update_network_rotation_inputs()
		assert(is_equal_approx(player_vehicle.remote_rotation_input, -1.0))
		assert(is_equal_approx(second_player_vehicle.remote_rotation_input, 1.0))
		assert(is_equal_approx(third_player_vehicle.remote_rotation_input, 0.0))
		main._remove_network_player_vehicle(7)
		main._remove_network_player_vehicle(8)
		main._remove_network_player_vehicle(9)
		assert(main.fleet_sims.size() == 1)
		assert(main.network_peer_vehicle_names.is_empty())
		print("Versus players receive separate spacecraft and combat damage is applied to the correct player.")
	elif role == "host":
		var host_design: Dictionary = RocketDesign.create_default()
		var host_weapon_stage: Dictionary = RocketAssembly.add_component(host_design.stages[0], "pulse_laser_cannon")
		assert(not host_weapon_stage.is_empty())
		host_design["stages"][0] = host_weapon_stage
		main.rocket_design = host_design
		main.network_game_mode = MultiplayerGameModes.PHYSICS_VERSUS
		main.network_guest_role = "pilot"
		main._start_flight(false)
		assert(main._start_lan_host(TEST_PORT))
		var elapsed := 0.0
		while elapsed < 8.0 and main.multiplayer.get_peers().is_empty():
			await create_timer(0.05).timeout
			elapsed += 0.05
		assert(not main.multiplayer.get_peers().is_empty())
		assert(main._network_peer_has_private_source(int(main.multiplayer.get_peers()[0])))
		await create_timer(0.35).timeout
		assert(not main.sim.thrust_key_down)
		assert(is_instance_valid(main.network_approval_timer))
		assert(is_equal_approx(main.network_approval_timer.wait_time, 30.0))
		var approval_dialog: ConfirmationDialog
		for child in main.get_children():
			if child is ConfirmationDialog and child.title == "ALLOW PRIVATE-NETWORK GUEST?":
				approval_dialog = child
				break
		assert(approval_dialog != null)
		approval_dialog.confirmed.emit()
		var remote_peer_id := int(main.multiplayer.get_peers()[0])
		var remote_vehicle = main._network_vehicle_for_peer(remote_peer_id)
		assert(remote_vehicle != null and remote_vehicle != main.sim)
		elapsed = 0.0
		while elapsed < 8.0:
			remote_vehicle = main._network_vehicle_for_peer(remote_peer_id)
			if remote_vehicle != null and remote_vehicle.thrust_key_down:
				break
			await create_timer(0.05).timeout
			elapsed += 0.05
		assert(remote_vehicle != null and remote_vehicle.thrust_key_down)
		assert(not main._network_weapon_component(remote_vehicle, CombatSystem.LASER).is_empty())
		assert(not main.sim.thrust_key_down)
		print("LAN host approved the guest and routed controls to the guest's independent spacecraft.")
		await create_timer(2.0).timeout
	elif role == "client":
		assert(main._join_lan_session("127.0.0.1", TEST_PORT))
		var elapsed := 0.0
		while elapsed < 8.0 and main.multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
			await create_timer(0.05).timeout
			elapsed += 0.05
		assert(main.multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED)
		main.rpc_id(1, "_network_request_control", "engine_toggle", true)
		elapsed = 0.0
		while elapsed < 8.0 and (main.network_role != "client" or main.fleet_sims.is_empty() or main.network_local_vehicle_name.is_empty() or main.sim.vehicle_name != main.network_local_vehicle_name):
			await create_timer(0.05).timeout
			elapsed += 0.05
		assert(main.network_role == "client")
		assert(not main.fleet_sims.is_empty())
		assert(main.sim != null)
		assert(not main.network_local_vehicle_name.is_empty())
		assert(main.sim.vehicle_name == main.network_local_vehicle_name)
		assert(main.network_weapon_buttons.size() == 3)
		assert(is_instance_valid(main.network_vehicle_builder_window))
		assert(main.network_vehicle_builder != null)
		var submitted_design: Dictionary = RocketDesign.create_default()
		var submitted_weapon_stage: Dictionary = RocketAssembly.add_component(submitted_design.stages[0], "pulse_laser_cannon")
		submitted_design["stages"][0] = submitted_weapon_stage
		main.rocket_design = submitted_design.duplicate(true)
		main.rpc_id(1, "_network_submit_vehicle_design", submitted_design)
		elapsed = 0.0
		while elapsed < 5.0 and is_instance_valid(main.network_vehicle_builder_window):
			await create_timer(0.05).timeout
			elapsed += 0.05
		assert(not is_instance_valid(main.network_vehicle_builder_window))
		assert(main.status_label.text == "Design accepted. Your spacecraft is ready.")
		elapsed = 0.0
		while elapsed < 5.0 and main.network_weapon_buttons[CombatSystem.LASER].disabled:
			await create_timer(0.05).timeout
			elapsed += 0.05
		assert(not main.network_weapon_buttons[CombatSystem.LASER].disabled)
		main.rpc_id(1, "_network_request_control", "engine_toggle", true)
		elapsed = 0.0
		while elapsed < 3.0 and not main.sim.thrust_key_down:
			await create_timer(0.05).timeout
			elapsed += 0.05
		assert(main.sim.thrust_key_down)
		print("LAN guest joined, received the approved host flight, and controlled the host vehicle.")
	else:
		push_error("Pass `host` or `client` as the multiplayer test role.")
		quit(1)
		return
	main._leave_network_session()
	quit(0)


func _validate_eos_account_login(main: Variant) -> void:
	main.eos_credentials_factory = func(_values: Dictionary): return RefCounted.new()
	var profile := root.get_node("LocalPlayer")
	var previous_username := str(profile.get("username"))
	assert(profile.call("set_username", "Test Pilot"))
	var test_credentials := {
		"eosg/credentials/product_id": "test-product-id",
		"eosg/credentials/sandbox_id": "test-sandbox-id",
		"eosg/credentials/deployment_id": "test-deployment-id",
		"eosg/credentials/client_id": "test-client-id",
		"eosg/credentials/client_secret": "test-client-secret"
	}
	var previous_credentials: Dictionary = {}
	for setting_name in test_credentials:
		previous_credentials[setting_name] = ProjectSettings.get_setting(setting_name, "")
		ProjectSettings.set_setting(setting_name, test_credentials[setting_name])
	var platform := MockEOSPlatform.new()
	var auth := MockEOSAuth.new()
	platform.name = "HPlatform"
	auth.name = "HAuth"
	root.add_child(platform)
	root.add_child(auth)
	assert(await main._ensure_eos_online_ready())
	assert(auth.anonymous_attempts == 1)
	assert(auth.portal_attempts == 0)
	assert(auth.epic_account_id.is_empty())
	assert(not auth.product_user_id.is_empty())
	assert(main.network_eos_account_button.text == "PLAYER: Test Pilot")
	assert(main.network_dialog_status.text.begins_with("LOCAL USERNAME READY"))
	assert(profile.call("set_username", "Second Pilot"))
	assert(await main._ensure_eos_online_ready())
	assert(auth.logout_attempts == 1)
	assert(auth.anonymous_attempts == 2)
	auth.product_user_id = ""
	auth.display_name = ""
	auth.anonymous_succeeds = false
	assert(not await main._ensure_eos_online_ready())
	assert(main.network_dialog_status.text.contains("EOS DEVICE SIGN-IN FAILED"))
	root.remove_child(auth)
	root.remove_child(platform)
	auth.free()
	platform.free()
	if previous_username.is_empty():
		profile.call("clear_profile")
	else:
		profile.call("set_username", previous_username)
	for setting_name in previous_credentials:
		ProjectSettings.set_setting(setting_name, previous_credentials[setting_name])
