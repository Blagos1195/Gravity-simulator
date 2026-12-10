extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")
const FlightComputer = preload("res://scripts/flight_computer.gd")
const ScenarioLab = preload("res://scripts/scenario_lab.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Variant = MainScene.instantiate()
	root.add_child(main)
	await process_frame
	assert(main.mode == "menu")
	assert(main.menu_root != null)
	main._show_settings()
	await process_frame
	assert(main.mode == "settings")
	assert(main.settings_root != null)
	main._show_game_load()
	await process_frame
	assert(main.mode == "load_menu")
	main._begin_new_game()
	await process_frame
	assert(main.mode == "new_game_setup")
	main._show_vehicle_editor()
	await process_frame
	assert(main.mode == "editor")
	assert(main.active_builder != null)
	main.rocket_design = RocketAssembly.add_preset_hardware(RocketDesign.create_default())
	main.game_mode = "Simulator"
	var moon := ScenarioLab.body_state("Moon")
	var simulator_altitude := 100000.0
	var moon_radius := float(moon.radius) + simulator_altitude
	main.simulator_scenario = {
		"body": "Moon",
		"altitude_km": simulator_altitude / 1000.0,
		"radial_speed_m_s": 0.0,
		"tangential_speed_m_s": FlightComputer.circular_orbit_speed(moon_radius, FlightComputer.G * float(moon.mass))
	}
	main._start_flight()
	await process_frame
	assert(main.mode == "flight")
	assert(main.sim != null)
	assert(main.fleet_sims.size() == 1)
	assert(main.flight_hud_top != null)
	assert(main.flight_hud_right_panel != null)
	assert(main.flight_hud_bottom != null)
	var vehicle = main.sim
	assert(not vehicle.flight_recorder.samples.is_empty())
	var initial_body: Dictionary = vehicle._nearest_body_state(vehicle.rocket_position, vehicle.rocket_position_precise)
	assert(str(initial_body.get("name", "")) == "Moon")
	assert(absf(float(initial_body.get("distance", 0.0)) - float(initial_body.get("radius", 0.0)) - simulator_altitude) < 1.0)
	assert(not main.missions_button.visible)
	main.fleet_time_backlog = 0.0
	vehicle.time_warp = 100.0
	main._queue_fleet_simulation_time(1.0)
	assert(is_equal_approx(main.fleet_time_backlog, 100.0))
	vehicle.time_warp = 2.0
	main._queue_fleet_simulation_time(0.5)
	assert(is_equal_approx(main.fleet_time_backlog, 101.0))
	vehicle.paused = true
	main._queue_fleet_simulation_time(5.0)
	assert(is_equal_approx(main.fleet_time_backlog, 101.0))
	vehicle.paused = false
	main.fleet_time_backlog = 0.0
	vehicle.time_warp = 1.0
	main.game_mode = "Sandbox"
	vehicle.landed = true
	vehicle.landed_body_name = "Earth"
	vehicle.landed_surface_normal = Vector2.UP
	vehicle._set_rocket_position_components(0.0, -PlanetarySystem.EARTH_RADIUS - 0.5)
	vehicle.thrust_key_down = true
	var elapsed := 0.0
	while elapsed < 10.0 and not vehicle.crashed:
		var step: float = minf(vehicle._adaptive_step_size(), 10.0 - elapsed)
		assert(step > 0.000001)
		vehicle._physics_step(step)
		elapsed += step
	assert(not vehicle.crashed)
	assert(vehicle.velocity.length() > 10.0)
	main.game_mode = "Simulator"
	main.simulator_scenario = {
		"body": "Earth",
		"altitude_km": 200.0,
		"radial_speed_m_s": 0.0,
		"tangential_speed_m_s": FlightComputer.circular_orbit_speed(PlanetarySystem.EARTH_RADIUS + 200000.0),
		"preset": "Rendezvous orbit",
		"rendezvous_target": true
	}
	main._start_flight()
	await process_frame
	assert(main.fleet_sims.size() == 2)
	var rendezvous_vehicle = main.fleet_sims[0]
	var rendezvous_target = main.fleet_sims[1]
	assert(rendezvous_target.vehicle_name == "Rendezvous Target")
	var rendezvous_state: Dictionary = rendezvous_vehicle._nearest_body_state(rendezvous_vehicle.rocket_position, rendezvous_vehicle.rocket_position_precise)
	var target_state: Dictionary = rendezvous_target._nearest_body_state(rendezvous_target.rocket_position, rendezvous_target.rocket_position_precise)
	assert(absf((Vector2(target_state.relative_position) - Vector2(rendezvous_state.relative_position)).length() - 5000.0) < 1.0)
	var rendezvous_orbit := FlightComputer.orbital_state(rendezvous_state.relative_position, rendezvous_vehicle.velocity - Vector2(rendezvous_state.velocity), FlightComputer.G * float(rendezvous_state.mass))
	var target_orbit := FlightComputer.orbital_state(target_state.relative_position, rendezvous_target.velocity - Vector2(target_state.velocity), FlightComputer.G * float(target_state.mass))
	assert(bool(rendezvous_orbit.get("bound", false)))
	assert(bool(target_orbit.get("bound", false)))
	main.free()
	await process_frame
	print("Main menu, flight HUD and live vehicle runtime smoke tests passed.")
	quit()
