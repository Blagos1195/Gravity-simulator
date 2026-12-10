extends SceneTree

const FlightComputer = preload("res://scripts/flight_computer.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const SimulationView = preload("res://scripts/simulation_view.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var simulation: SimulationView = SimulationView.new()
	root.add_child(simulation)
	simulation.set_rocket_design(RocketDesign.create_default())
	simulation.landed = false
	var earth: Dictionary = simulation._surface_body_state("Earth")
	var body_velocity: Vector2 = earth.get("velocity", Vector2.ZERO)
	var earth_radius := float(earth.get("radius", PlanetarySystem.EARTH_RADIUS))
	var earth_mu := FlightComputer.G * float(earth.get("mass", PlanetarySystem.EARTH_MASS))
	var orbit_radius := earth_radius + 200000.0
	simulation._set_rocket_position_relative_to_body(earth, Vector2(orbit_radius, 0.0))
	simulation.velocity = body_velocity + Vector2(0.0, FlightComputer.circular_orbit_speed(orbit_radius, earth_mu))
	var start_usec := Time.get_ticks_usec()
	for _step_index in range(100):
		simulation._physics_step(0.5)
	var coast_usec := Time.get_ticks_usec() - start_usec
	print("PROFILE passive orbital coast: 100 x 0.5 s steps in %.2f ms" % (float(coast_usec) / 1000.0))

	simulation._set_rocket_position_relative_to_body(earth, Vector2(earth_radius + 30000.0, 0.0))
	simulation.velocity = body_velocity + Vector2(0.0, 6000.0)
	simulation.realism = "Realistic"
	start_usec = Time.get_ticks_usec()
	for _step_index in range(100):
		simulation._physics_step(0.02)
	var atmosphere_usec := Time.get_ticks_usec() - start_usec
	print("PROFILE atmospheric flight: 100 x 0.02 s steps in %.2f ms" % (float(atmosphere_usec) / 1000.0))

	simulation._set_rocket_position_relative_to_body(earth, Vector2(orbit_radius, 0.0))
	simulation.velocity = body_velocity + Vector2(0.0, FlightComputer.circular_orbit_speed(orbit_radius, earth_mu))
	simulation.sim_time = 0.0
	simulation.time_warp = 10000.0
	simulation.simulation_time_backlog = 0.0
	start_usec = Time.get_ticks_usec()
	simulation._advance_simulation_time(0.016)
	var warp_usec := Time.get_ticks_usec() - start_usec
	print("PROFILE high-warp coast: %.2f ms, %.2f simulated seconds advanced, %.2f seconds queued" % [
		float(warp_usec) / 1000.0,
		simulation.sim_time,
		simulation.simulation_time_backlog
	])

	var route_radius := earth_radius + 3000000.0
	var transfer_position := PackedFloat64Array([0.0, -route_radius])
	var transfer_velocity := Vector2(FlightComputer.circular_orbit_speed(route_radius, earth_mu), 0.0)
	start_usec = Time.get_ticks_usec()
	var transfer := FlightComputer.simulated_transfer_search_precise(
		transfer_position,
		transfer_velocity,
		0.0,
		-2,
		5000.0,
		0.0,
		false,
		3000000.0
	)
	var route_usec := Time.get_ticks_usec() - start_usec
	assert(bool(transfer.get("valid", false)), "Representative local route plan failed: %s" % str(transfer))
	print("PROFILE local route planning: %.2f ms (%d candidates)" % [
		float(route_usec) / 1000.0,
		int(transfer.get("search_candidates", 0))
	])
	simulation.free()
	print("Performance profile complete. Timings are diagnostic and intentionally have no hardware-specific pass threshold.")
	quit()
