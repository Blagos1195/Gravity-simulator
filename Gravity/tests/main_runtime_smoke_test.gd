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
	var launch_profile: Dictionary = main._rendezvous_launch_profile(rendezvous_target)
	assert(bool(launch_profile.get("valid", false)))
	assert(str(launch_profile.get("body_name", "")) == "Earth")
	assert(absf(float(launch_profile.get("target_altitude_m", 0.0)) - 200000.0) < 5.0)
	assert(float(launch_profile.get("target_period_s", 0.0)) > 0.0)
	assert(bool(launch_profile.get("phase_locked_window", false)))
	assert(float(launch_profile.get("launch_window_wait_s", 0.0)) > 0.0)
	main._show_new_vehicle_dialog()
	await process_frame
	var launch_window: Window
	for child in main.get_children():
		if child is Window and child.title == "BUILD OR SELECT A VEHICLE":
			launch_window = child
			break
	assert(launch_window != null)
	var rendezvous_target_selector := launch_window.find_child("RendezvousTargetSelector", true, false) as OptionButton
	var rendezvous_summary := launch_window.find_child("RendezvousLaunchSummary", true, false) as Label
	assert(rendezvous_target_selector != null)
	assert(rendezvous_summary != null)
	assert(rendezvous_target_selector.item_count >= 1)
	assert(str(rendezvous_target_selector.get_item_metadata(1)) == rendezvous_target.vehicle_name)
	rendezvous_target_selector.select(1)
	rendezvous_target_selector.item_selected.emit(1)
	assert(rendezvous_summary.text.contains("RENDEZVOUS TARGET"))
	assert(rendezvous_summary.text.contains("launch window"))
	launch_window.queue_free()
	await process_frame
	var module_design := RocketAssembly.add_preset_hardware(RocketDesign.create_default())
	assert(main._launch_vehicle_design(module_design, {"target_name": "Rendezvous Target", "mode": "manual"}))
	assert(main.sim.landed)
	assert(main.sim.landed_body_name == "Earth")
	assert(not main.sim.autopilot_enabled)
	assert(main._launch_vehicle_design(module_design, {"target_name": "Rendezvous Target", "mode": "guided"}))
	assert(not main.sim.autopilot_enabled)
	assert(str(main.rendezvous_launch_preparations[main.sim.vehicle_name].get("phase", "")) == "WAIT_WINDOW")
	var guided_preparation: Dictionary = main.rendezvous_launch_preparations[main.sim.vehicle_name]
	guided_preparation["launch_time"] = main.sim.sim_time
	main.rendezvous_launch_preparations[main.sim.vehicle_name] = guided_preparation
	main._update_rendezvous_launch_preparations()
	assert(main.sim.autopilot_enabled)
	assert(main.sim.autopilot_phase == "ASCENT")
	assert(absf(main.sim.autopilot_target_altitude - 200000.0) < 5.0)
	assert(main._launch_vehicle_design(module_design, {"target_name": "Rendezvous Target", "mode": "assisted"}))
	assert(not main.sim.autopilot_enabled)
	var assisted_preparation: Dictionary = main.rendezvous_launch_preparations[main.sim.vehicle_name]
	assisted_preparation["launch_time"] = main.sim.sim_time
	main.rendezvous_launch_preparations[main.sim.vehicle_name] = assisted_preparation
	main._update_rendezvous_launch_preparations()
	assert(main.sim.autopilot_enabled)
	assert(main.rendezvous_launch_preparations.has(main.sim.vehicle_name))
	var assisted_vehicle = main.sim
	var assisted_body: Dictionary = assisted_vehicle._surface_body_state("Earth")
	var target_relative_position: Vector2 = target_state.relative_position.rotated(0.02)
	var target_mu := FlightComputer.G * float(assisted_body.get("mass", 0.0))
	var target_tangent := Vector2(-target_relative_position.y, target_relative_position.x).normalized()
	assisted_vehicle._set_rocket_position_relative_to_body(assisted_body, target_relative_position)
	assisted_vehicle.velocity = Vector2(assisted_body.get("velocity", Vector2.ZERO)) + target_tangent * FlightComputer.circular_orbit_speed(target_relative_position.length(), target_mu)
	assisted_vehicle.landed = false
	assisted_vehicle.autopilot_complete = true
	main._update_rendezvous_launch_preparations()
	assert(not assisted_vehicle.autopilot_enabled)
	assert(str(main.docking_assists.get(assisted_vehicle.vehicle_name, "")) == rendezvous_target.vehicle_name)
	assert(str(main.rendezvous_launch_preparations[assisted_vehicle.vehicle_name].get("phase", "")) == "ASSISTING")
	main.free()
	await process_frame
	print("Main menu, flight HUD and live vehicle runtime smoke tests passed.")
	quit()
