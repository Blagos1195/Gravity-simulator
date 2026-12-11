extends SceneTree

const SimulationView = preload("res://scripts/simulation_view.gd")
const FlightComputer = preload("res://scripts/flight_computer.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")
const RoutePlanner = preload("res://scripts/route_planner.gd")

var test_failed := false

func _initialize() -> void:
	print("Body-agnostic check: starting catalogue orbits")
	_validate_catalogue_orbits()
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: catalogue orbits passed")
	print("Body-agnostic check: validating apsis sampling")
	_validate_target_apsis_step_resolution()
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: apsis sampling passed")
	print("Body-agnostic check: starting Earth-to-Moon transfer")
	_validate_earth_to_moon_transfer()
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: Earth-to-Moon transfer passed")
	print("Body-agnostic check: starting Moon arrival capture")
	_validate_moon_arrival_capture()
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: Moon arrival capture passed")
	print("Body-agnostic check: starting Moon local orbit")
	_validate_local_orbit_autopilot("Moon")
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: Moon local orbit passed")
	print("Body-agnostic check: starting Mars local orbit")
	_validate_local_orbit_autopilot("Mars")
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: Mars local orbit passed")
	print("Body-agnostic check: starting attitude-control feasibility")
	_validate_attitude_control_feasibility()
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: attitude-control feasibility passed")
	print("Body-agnostic check: starting unbound recovery")
	_validate_unbound_recovery_to_orbit()
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: unbound recovery passed")
	print("Body-agnostic check: starting radial high-speed recovery")
	_validate_radial_high_speed_recovery()
	if test_failed:
		quit(1)
		return
	print("Body-agnostic check: radial high-speed recovery passed")
	print("Body-agnostic orbital guidance tests passed.")
	quit(0)


func _expect(condition: bool, message: String = "Regression check failed") -> void:
	if condition:
		return
	test_failed = true
	push_error(message)


func _validate_catalogue_orbits() -> void:
	var simulation: Variant = SimulationView.new()
	var states: Dictionary = simulation._ephemeris_states_at(0.0)
	var body_lookup: Dictionary = {}
	var feasible_orbit_count := 0
	for body_variant in states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		var body_name := str(body.get("name", ""))
		body_lookup[body_name] = body
		var body_radius := float(body.get("radius", 0.0))
		var body_mass := float(body.get("mass", 0.0))
		var safe_altitude := FlightComputer.minimum_safe_orbit_altitude(body_name, body_radius)
		var maximum_altitude := FlightComputer.maximum_stable_orbit_altitude(body_radius, float(body.get("soi", 0.0)))
		_expect(safe_altitude > 0.0, "%s has no calculated minimum safe orbit altitude" % body_name)
		_expect(safe_altitude >= PlanetarySystem.planetary_atmosphere_height(body_name), "%s safe orbit is below its atmosphere" % body_name)
		if maximum_altitude < safe_altitude or body_mass <= 0.0:
			continue
		var target_altitude := safe_altitude + minf(50000.0, (maximum_altitude - safe_altitude) * 0.2)
		var apoapsis_offset := minf(25000.0, (maximum_altitude - target_altitude) * 0.5)
		if apoapsis_offset <= 1.0:
			continue
		var target_radius := body_radius + target_altitude
		var start_radius := target_radius + apoapsis_offset
		var body_mu := FlightComputer.G * body_mass
		var start_position := Vector2(start_radius, 0.0)
		var start_velocity := Vector2(0.0, FlightComputer.circular_orbit_speed(start_radius, body_mu))
		var transfer := FlightComputer.target_radius_burn(start_position, start_velocity, target_radius, body_mu)
		_expect(bool(transfer.get("valid", false)), "%s rejected a feasible target orbit" % body_name)
		var resulting_orbit := FlightComputer.orbital_state(start_position, Vector2(transfer.get("desired_velocity", Vector2.ZERO)), body_mu)
		_expect(bool(resulting_orbit.get("bound", false)), "%s target-orbit burn produced an unbound trajectory" % body_name)
		_expect(absf(float(resulting_orbit.get("periapsis", 0.0)) - target_radius) < FlightComputer.orbit_radius_tolerance(target_radius), "%s target-orbit burn missed its periapsis" % body_name)
		feasible_orbit_count += 1
	_expect(feasible_orbit_count >= 2, "Fewer than two catalogue bodies expose a usable stable-orbit region")
	_expect(body_lookup.has("Earth"))
	_expect(body_lookup.has("Moon"))

	var target_indices: Array[int] = [-2, -1]
	for planet_index in range(FlightComputer.PLANET_TARGETS.size()):
		target_indices.append(planet_index)
	for satellite in FlightComputer.SATELLITE_TARGETS:
		target_indices.append(int(satellite.get("id", -1)))
	for target_index in target_indices:
		var target_name := FlightComputer.target_body_name(target_index)
		_expect(not target_name.is_empty(), "A destination dropdown entry has no body name")
		_expect(body_lookup.has(target_name), "Destination %s is missing from the simulation ephemeris" % target_name)

	for planet in PlanetarySystem.PLANETS:
		var host_name := str(planet.get("name", ""))
		for satellite in FlightComputer.satellite_targets_for_host(host_name):
			var satellite_id := int(satellite.get("id", -1))
			_expect(satellite_id >= FlightComputer.SATELLITE_TARGET_INDEX_BASE)
			_expect(FlightComputer.target_body_name(satellite_id) == str(satellite.get("name", "")))
			_expect(body_lookup.has(FlightComputer.target_body_name(satellite_id)), "Moon dropdown entry is not a simulated body")
			_expect(str(satellite.get("host_name", "")) == host_name)
	simulation.free()


func _validate_target_apsis_step_resolution() -> void:
	var simulation: Variant = SimulationView.new()
	simulation.set_rocket_design(RocketDesign.create_default())
	simulation.landed = false
	var moon_state: Dictionary = simulation._surface_body_state("Moon")
	var body_radius := float(moon_state.get("radius", 0.0))
	var body_mu := FlightComputer.G * float(moon_state.get("mass", 0.0))
	var safe_altitude := FlightComputer.minimum_safe_orbit_altitude("Moon", body_radius)
	var target_altitude := safe_altitude + 20000.0
	var periapsis_radius := body_radius + safe_altitude + 1000.0
	var apoapsis_radius := body_radius + target_altitude + 100000.0
	var semi_major_axis := (periapsis_radius + apoapsis_radius) * 0.5
	var apoapsis_speed := sqrt(body_mu * (2.0 / apoapsis_radius - 1.0 / semi_major_axis))
	simulation._set_rocket_position_relative_to_body(moon_state, Vector2(apoapsis_radius, 0.0))
	simulation.velocity = Vector2(moon_state.get("velocity", Vector2.ZERO)) + Vector2(0.0, apoapsis_speed)
	simulation.autopilot_enabled = true
	simulation.autopilot_target_mode = "ORBIT"
	simulation.autopilot_target_altitude = target_altitude
	simulation.autopilot_planet_index = _target_index_for_body("Moon")
	simulation.autopilot_phase = "COAST_TO_TARGET"
	var orbit: Dictionary = FlightComputer.orbital_state(Vector2(apoapsis_radius, 0.0), Vector2(0.0, apoapsis_speed), body_mu)
	_expect(bool(orbit.get("bound", false)), "Moon apsis-resolution case did not start in a bound orbit")
	_expect(absf(apoapsis_radius - (body_radius + target_altitude)) > 5000.0, "Moon apsis-resolution case was too close to the target radius")
	var step: float = simulation._adaptive_step_size()
	_expect(step > 0.0 and step <= 0.05, "Moon autopilot timestep is too large to detect an apoapsis correction window: %.3f s" % step)
	simulation.free()


func _validate_earth_to_moon_transfer() -> void:
	var parking_radius := PlanetarySystem.EARTH_RADIUS + 200000.0
	var parking_speed := FlightComputer.circular_orbit_speed(parking_radius)
	var departure_time := 20.0 * 86400.0
	var coarse_plan := FlightComputer.simulated_transfer_search_precise(PackedFloat64Array([0.0, -parking_radius]), Vector2(parking_speed, 0.0), departure_time, -1, 15000.0, 0.0, true, 300000.0)
	_expect(bool(coarse_plan.get("valid", false)), "Earth-to-Moon coarse transfer search failed: %s" % str(coarse_plan))
	var plan := FlightComputer.simulated_transfer_search_precise(PackedFloat64Array([0.0, -parking_radius]), Vector2(parking_speed, 0.0), departure_time, -1, 15000.0, 0.0, false, 300000.0, coarse_plan)
	_expect(bool(plan.get("valid", false)), "Earth-to-Moon precision refinement failed: %s" % str(plan))
	_expect(float(plan.get("total_delta_v", INF)) <= 15000.0)
	var moon_state := FlightComputer._simulated_target_state(-1, departure_time + float(plan.get("transfer_time", 0.0)))
	var target_radius := float(moon_state.get("radius", 0.0)) + 300000.0
	_expect(float(plan.get("closest_approach", INF)) <= float(plan.get("target_soi", 0.0)))
	_expect(absf(float(plan.get("capture_periapsis", 0.0)) - target_radius) <= FlightComputer.orbit_radius_tolerance(target_radius), "Moon capture periapsis missed the requested altitude: %s" % str(plan))
	var expected_capture := FlightComputer.arrival_capture_burn(
		Vector2(plan.get("arrival_relative_position", Vector2.ZERO)),
		Vector2(plan.get("arrival_relative_velocity", Vector2.ZERO)),
		FlightComputer.G * float(moon_state.get("mass", 0.0)),
		float(moon_state.get("radius", 0.0)),
		300000.0
	)
	_expect(bool(expected_capture.get("valid", false)), "Planned Moon encounter has no valid capture solution")
	_expect(absf(float(plan.get("capture_delta_v", INF)) - float(expected_capture.get("delta_v", 0.0))) < 0.1, "Transfer executor burn includes the later periapsis circularisation cost")
	_expect(absf(float(plan.get("total_delta_v", 0.0)) - float(plan.get("departure_delta_v", 0.0)) - float(expected_capture.get("total_delta_v", 0.0))) < 0.1, "Transfer fuel budget omitted the later orbit circularisation cost")
	_expect(plan.get("arrival_relative_position", Vector2.ZERO).length() > target_radius)
	var impossible_plan := FlightComputer.simulated_transfer_search_precise(PackedFloat64Array([0.0, -parking_radius]), Vector2(parking_speed, 0.0), departure_time, -1, 1.0, 0.0, true, 300000.0)
	_expect(not bool(impossible_plan.get("valid", false)), "Transfer search accepted an impossible one-metre-per-second budget")
	_expect(int(impossible_plan.get("search_candidates", -1)) == 0, "Impossible transfer budget should be rejected before trajectory integration")
	_expect(float(impossible_plan.get("minimum_departure_delta_v", 0.0)) > 1.0, "Impossible transfer rejection omitted its energy lower bound")
	var impossible_window := FlightComputer.scan_launch_windows(Vector2(0.0, -parking_radius), Vector2(parking_speed, 0.0), departure_time, -1, 1.0, 0.0, 1, 1, 300000.0, PackedFloat64Array([0.0, -parking_radius]))
	_expect(not bool(impossible_window.get("valid", false)), "Launch-window search accepted an impossible delta-v budget")


func _validate_moon_arrival_capture() -> void:
	var simulation: Variant = SimulationView.new()
	simulation.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	simulation.realism = "Realistic"
	simulation.infinite_weightless_fuel = true
	simulation.landed = false
	simulation.autopilot_enabled = true
	simulation.guidance_enabled = true
	simulation.autopilot_target_mode = "ORBIT"
	simulation.autopilot_target_altitude = 200000.0
	simulation.autopilot_planet_index = -1
	simulation.autopilot_phase = "ARRIVAL_APPROACH"
	var moon_state: Dictionary = simulation._surface_body_state("Moon")
	var moon_radius := float(moon_state.get("radius", 0.0))
	var moon_mu := FlightComputer.G * float(moon_state.get("mass", 0.0))
	var moon_soi := float(moon_state.get("soi", 0.0))
	var relative_position := Vector2(moon_soi * 0.8, 0.0)
	var relative_velocity := Vector2(-1500.0, 200.0)
	simulation._set_rocket_position_relative_to_body(moon_state, relative_position)
	simulation.velocity = Vector2(moon_state.get("velocity", Vector2.ZERO)) + relative_velocity
	simulation._update_guidance(0.1)
	_expect(simulation.autopilot_phase == "ARRIVAL_CAPTURE_BURN", "Inbound Moon arrival did not start capture before periapsis: %s" % simulation.status_message)
	var safe_altitude := FlightComputer.minimum_safe_orbit_altitude("Moon", moon_radius)
	var capture := FlightComputer.arrival_capture_burn(relative_position, relative_velocity, moon_mu, moon_radius, 200000.0, safe_altitude)
	_expect(bool(capture.get("valid", false)), "Moon SOI arrival did not produce a valid capture burn")
	var captured_orbit := FlightComputer.orbital_state(relative_position, relative_velocity + Vector2(capture.get("burn_vector", Vector2.ZERO)), moon_mu)
	var target_radius := moon_radius + maxf(safe_altitude, 200000.0)
	_expect(bool(captured_orbit.get("bound", false)), "Moon arrival capture did not produce a bound orbit")
	_expect(absf(float(captured_orbit.get("periapsis", 0.0)) - target_radius) < FlightComputer.orbit_radius_tolerance(target_radius), "Moon arrival capture missed the requested periapsis")

	simulation.free()

	var missed_simulation: Variant = SimulationView.new()
	missed_simulation.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	missed_simulation.landed = false
	missed_simulation.autopilot_enabled = true
	missed_simulation.guidance_enabled = true
	missed_simulation.autopilot_target_mode = "ORBIT"
	missed_simulation.autopilot_target_altitude = 200000.0
	missed_simulation.autopilot_planet_index = -1
	missed_simulation.autopilot_phase = "ARRIVAL_APPROACH"
	var missed_moon_state: Dictionary = missed_simulation._surface_body_state("Moon")
	missed_simulation._set_rocket_position_relative_to_body(missed_moon_state, relative_position)
	missed_simulation.velocity = Vector2(missed_moon_state.get("velocity", Vector2.ZERO)) + Vector2(1500.0, 200.0)
	missed_simulation._update_guidance(0.1)
	_expect(missed_simulation.autopilot_phase == "FAILED", "Outbound Moon flyby was not identified as a missed capture")
	missed_simulation.autopilot_phase = "ARRIVAL_PENDING"
	missed_simulation._update_guidance(0.1)
	_expect(missed_simulation.autopilot_phase == "FAILED", "Missed arrival window did not terminate autopilot cleanly")
	missed_simulation.free()


func _validate_local_orbit_autopilot(body_name: String) -> void:
	var target_index := _target_index_for_body(body_name)
	_expect(target_index != -999999, "%s has no autopilot target identifier" % body_name)
	var simulation: Variant = SimulationView.new()
	simulation.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	simulation.realism = "Realistic"
	simulation.infinite_weightless_fuel = true
	simulation.landed = false
	simulation.sim_time = 0.0
	var body_state: Dictionary = simulation._surface_body_state(body_name)
	_expect(not body_state.is_empty(), "%s is missing from the surface-body ephemeris" % body_name)
	var body_radius := float(body_state.get("radius", 0.0))
	var body_mu := FlightComputer.G * float(body_state.get("mass", 0.0))
	var safe_altitude := FlightComputer.minimum_safe_orbit_altitude(body_name, body_radius)
	var maximum_altitude := FlightComputer.maximum_stable_orbit_altitude(body_radius, float(body_state.get("soi", 0.0)))
	_expect(maximum_altitude > safe_altitude + 30000.0, "%s has insufficient room for the autopilot mission test" % body_name)
	var target_altitude := safe_altitude + 20000.0
	var initial_altitude := target_altitude
	_expect(initial_altitude < maximum_altitude, "%s initial test orbit exceeds its stable region" % body_name)
	var target_radius := body_radius + target_altitude
	var initial_radius := body_radius + initial_altitude
	var semi_major_axis := initial_radius + 15000.0
	var initial_speed := sqrt(body_mu * (2.0 / initial_radius - 1.0 / semi_major_axis))
	var orbital_period := TAU * sqrt(pow(semi_major_axis, 3.0) / body_mu)
	simulation._set_rocket_position_relative_to_body(body_state, Vector2(initial_radius, 0.0))
	simulation.velocity = Vector2(body_state.get("velocity", Vector2.ZERO)) + Vector2(0.0, initial_speed)
	simulation.autopilot_enabled = true
	simulation.autopilot_complete = false
	simulation.guidance_enabled = true
	simulation.autopilot_target_mode = "ORBIT"
	simulation.autopilot_target_altitude = target_altitude
	simulation.autopilot_planet_index = target_index
	simulation.autopilot_burn_remaining = 0.0
	simulation.autopilot_phase = "CIRCULARISE"
	var elapsed := 0.0
	var iterations := 0
	var previous_phase: String = str(simulation.autopilot_phase)
	var phase_transitions: Array[String] = []
	while elapsed < orbital_period * 2.0 and not simulation.autopilot_complete and simulation.autopilot_phase != "FAILED" and not simulation.crashed:
		var step: float = simulation._adaptive_step_size()
		_expect(step > 0.000001, "%s autopilot produced a zero physics step" % body_name)
		step = minf(step, orbital_period * 2.0 - elapsed)
		simulation._physics_step(step)
		elapsed += step
		iterations += 1
		if simulation.autopilot_phase != previous_phase:
			if phase_transitions.size() < 30:
				var phase_body: Dictionary = simulation._nearest_body_state(simulation.rocket_position, simulation.rocket_position_precise)
				var phase_position: Vector2 = phase_body.relative_position
				var phase_velocity: Vector2 = simulation.velocity - Vector2(phase_body.velocity)
				var phase_orbit := FlightComputer.orbital_state(phase_position, phase_velocity, body_mu)
				phase_transitions.append("%.1f %s>%s alt=%.1f radial=%.3f peri=%.1f apo=%.1f burn=%.3f plan=%.1f/%.1f/%.2f/%.3f rotation=%.3f direction=%s" % [elapsed, previous_phase, simulation.autopilot_phase, float(phase_body.distance) - body_radius, float(phase_orbit.get("radial_speed", INF)), float(phase_orbit.get("periapsis", 0.0)) - body_radius, float(phase_orbit.get("apoapsis", INF)) - body_radius, simulation.autopilot_burn_remaining, simulation.autopilot_circularisation_predicted_periapsis - body_radius, simulation.autopilot_circularisation_predicted_apoapsis - body_radius, simulation.autopilot_circularisation_predicted_duration, simulation.autopilot_circularisation_predicted_delta_v, simulation.rotation_angle, str(simulation.autopilot_burn_direction)])
			elif phase_transitions.size() == 30:
				phase_transitions.append("Further phase transitions omitted")
			previous_phase = simulation.autopilot_phase
		_expect(iterations < 300000, "%s autopilot exceeded its step budget" % body_name)
	var diagnostic_body: Dictionary = simulation._nearest_body_state(simulation.rocket_position, simulation.rocket_position_precise)
	var diagnostic_position: Vector2 = diagnostic_body.relative_position
	var diagnostic_velocity: Vector2 = simulation.velocity - Vector2(diagnostic_body.velocity)
	var diagnostic_orbit := FlightComputer.orbital_state(diagnostic_position, diagnostic_velocity, body_mu)
	print("%s autopilot trace: phase=%s elapsed=%.1f alt=%.1f radial=%.3f peri=%.1f apo=%.1f burn=%.3f transitions=%s" % [body_name, simulation.autopilot_phase, elapsed, float(diagnostic_body.distance) - body_radius, float(diagnostic_orbit.get("radial_speed", INF)), float(diagnostic_orbit.get("periapsis", 0.0)) - body_radius, float(diagnostic_orbit.get("apoapsis", INF)) - body_radius, simulation.autopilot_burn_remaining, "; ".join(PackedStringArray(phase_transitions))])
	_expect(simulation.autopilot_complete, "%s local orbit autopilot failed: phase=%s status=%s altitude=%.1f fuel=%.1f" % [body_name, simulation.autopilot_phase, simulation.status_message, float(simulation._nearest_body_state(simulation.rocket_position).get("distance", 0.0)) - body_radius, simulation.fuel])
	if simulation.autopilot_complete:
		var verification_elapsed := 0.0
		while verification_elapsed < orbital_period and not simulation.crashed:
			var verification_step := minf(simulation._adaptive_step_size(), orbital_period - verification_elapsed)
			_expect(verification_step > 0.000001, "%s post-autopilot stability check produced a zero physics step" % body_name)
			simulation._physics_step(verification_step)
			verification_elapsed += verification_step
		_expect(not simulation.crashed, "%s autopilot orbit did not remain safe for one revolution" % body_name)
	var final_body: Dictionary = simulation._nearest_body_state(simulation.rocket_position, simulation.rocket_position_precise)
	_expect(str(final_body.get("name", "")) == body_name, "%s autopilot left its local reference body" % body_name)
	var final_position: Vector2 = final_body.relative_position
	var final_velocity: Vector2 = simulation.velocity - Vector2(final_body.velocity)
	var final_orbit := FlightComputer.orbital_state(final_position, final_velocity, body_mu)
	_expect(bool(final_orbit.get("bound", false)), "%s final orbit is unbound" % body_name)
	_expect(absf(float(final_orbit.get("periapsis", 0.0)) - target_radius) < maxf(5000.0, FlightComputer.orbit_radius_tolerance(target_radius) * 2.0), "%s periapsis missed its target" % body_name)
	_expect(absf(float(final_orbit.get("apoapsis", 0.0)) - target_radius) < maxf(5000.0, FlightComputer.orbit_radius_tolerance(target_radius) * 2.0), "%s apoapsis missed its target" % body_name)

	simulation.free()


func _validate_attitude_control_feasibility() -> void:
	var simulation: Variant = SimulationView.new()
	simulation.set_rocket_design(RocketDesign.create_default())
	simulation.realism = "Realistic"
	simulation.infinite_weightless_fuel = true
	simulation.landed = false
	var body_state: Dictionary = simulation._surface_body_state("Moon")
	var body_radius := float(body_state.get("radius", 0.0))
	var body_mu := FlightComputer.G * float(body_state.get("mass", 0.0))
	var target_altitude := FlightComputer.minimum_safe_orbit_altitude("Moon", body_radius) + 20000.0
	var initial_radius := body_radius + target_altitude
	var semi_major_axis := initial_radius + 15000.0
	var initial_speed := sqrt(body_mu * (2.0 / initial_radius - 1.0 / semi_major_axis))
	simulation._set_rocket_position_relative_to_body(body_state, Vector2(initial_radius, 0.0))
	simulation.velocity = Vector2(body_state.get("velocity", Vector2.ZERO)) + Vector2(0.0, initial_speed)
	simulation.autopilot_enabled = true
	simulation.guidance_enabled = true
	simulation.autopilot_target_mode = "ORBIT"
	simulation.autopilot_target_altitude = target_altitude
	simulation.autopilot_planet_index = _target_index_for_body("Moon")
	simulation.autopilot_phase = "CIRCULARISE"
	_expect(not simulation.has_rcs_installed(), "No-RCS feasibility case unexpectedly has attitude-control hardware")
	for _step_index in range(600):
		if simulation.autopilot_phase in ["FAILED", "COMPLETE"]:
			break
		simulation._physics_step(0.5)
	_expect(simulation.autopilot_phase == "FAILED", "Autopilot did not reject a burn requiring unavailable RCS torque")
	_expect(simulation.status_message.contains("ATTITUDE CONTROL REQUIRES RCS"), "Autopilot did not explain its attitude-control limitation")
	_wait_for_simulation_threads(simulation)
	simulation.free()


func _wait_for_simulation_threads(simulation: Variant) -> void:
	for thread_variant in [simulation.autopilot_transfer_thread, simulation.autopilot_circularisation_thread, simulation.autopilot_ascent_thread, simulation.autopilot_landing_thread]:
		if thread_variant != null and thread_variant.is_started():
			thread_variant.wait_to_finish()


func _validate_unbound_recovery_to_orbit() -> void:
	var simulation: Variant = SimulationView.new()
	var recovery_design := RocketAssembly.add_preset_hardware(RocketDesign.create_default())
	simulation.set_rocket_design(recovery_design)
	simulation.realism = "Realistic"
	simulation.infinite_weightless_fuel = true
	simulation.landed = false
	var body_state: Dictionary = simulation._surface_body_state("Earth")
	var body_radius := float(body_state.get("radius", 0.0))
	var body_mu := FlightComputer.G * float(body_state.get("mass", 0.0))
	var target_radius := body_radius + 300000.0
	var initial_radius := target_radius
	var initial_speed := FlightComputer.circular_orbit_speed(initial_radius, body_mu) * 1.5
	simulation._set_rocket_position_relative_to_body(body_state, Vector2.UP * initial_radius)
	simulation.velocity = Vector2(body_state.get("velocity", Vector2.ZERO)) + Vector2.RIGHT * initial_speed
	var initial_orbit := FlightComputer.orbital_state(Vector2.UP * initial_radius, Vector2.RIGHT * initial_speed, body_mu)
	_expect(not bool(initial_orbit.get("bound", true)), "Recovery mission did not start on an unbound trajectory")
	var planner: Window = RoutePlanner.new()
	root.add_child(planner)
	planner.configure(simulation, recovery_design)
	planner.navigation_planet_dropdown.select(0)
	planner._rebuild_navigation_moons(-2)
	planner.navigation_moon_dropdown.select(0)
	planner.navigation_altitude_input.value = 300.0
	planner._calculate_destination_plan()
	_expect(planner.navigation_plan_valid, "Unbound-to-Earth-orbit planning failed: %s" % planner.navigation_report.text)
	_expect(bool(planner.navigation_plan.get("needs_parking_orbit", false)), "Unbound local trajectory did not request recovery")
	planner._send_destination_to_autopilot()
	simulation.autopilot_apsis_correction_armed = true
	simulation._physics_step(0.1)
	_expect(simulation.autopilot_phase != "FAILED", "Recovery autopilot failed during initial powered guidance: %s" % simulation.status_message)
	_expect(not simulation.status_message.contains("THRUST TORQUE NEEDS RCS"), "Recovery guidance could not control thrust torque: %s" % simulation.status_message)
	_expect(simulation.autopilot_enabled, "Recovery autopilot was disabled during initial guidance")
	_expect(simulation.has_rcs_installed(), "Recovery vehicle has no attitude-control hardware")
	var rcs_capacity: float = simulation._remaining_rcs_propellant_capacity()
	var return_attitude_reserve: float = simulation._minimum_return_attitude_propellant()
	_expect(rcs_capacity > 0.0 and return_attitude_reserve > 0.0, "Recovery vehicle has no calculated RCS return reserve")
	_expect(simulation.rcs_propellant_remaining >= return_attitude_reserve, "Recovery setup consumed its calculated RCS return reserve")
	var recovery_state := FlightComputer.orbital_state(Vector2.UP * initial_radius, Vector2.RIGHT * initial_speed, body_mu)
	_expect(not bool(recovery_state.get("bound", true)), "Recovery setup unexpectedly began in a bound orbit")
	if not test_failed:
		print("Unbound recovery planning and autopilot handoff passed with assembled RCS hardware.")
	planner.free()
	_wait_for_simulation_threads(simulation)
	simulation.free()

func _validate_radial_high_speed_recovery() -> void:
	var simulation: Variant = SimulationView.new()
	var recovery_design := RocketAssembly.add_preset_hardware(RocketDesign.create_default())
	simulation.set_rocket_design(recovery_design)
	simulation.realism = "Realistic"
	simulation.infinite_weightless_fuel = true
	simulation.landed = false
	var body_state: Dictionary = simulation._surface_body_state("Earth")
	var body_radius := float(body_state.get("radius", 0.0))
	var body_mu := FlightComputer.G * float(body_state.get("mass", 0.0))
	var target_altitude := 300000.0
	var initial_radius := body_radius + target_altitude
	var radial_speed := FlightComputer.circular_orbit_speed(initial_radius, body_mu) * 1.7
	var initial_position := Vector2.UP * initial_radius
	simulation._set_rocket_position_relative_to_body(body_state, initial_position)
	simulation.velocity = Vector2(body_state.get("velocity", Vector2.ZERO)) + Vector2.UP * radial_speed
	var initial_orbit := FlightComputer.orbital_state(initial_position, Vector2.UP * radial_speed, body_mu)
	_expect(not bool(initial_orbit.get("bound", true)), "Radial high-speed recovery did not start on an unbound trajectory")
	var planner: Window = RoutePlanner.new()
	root.add_child(planner)
	planner.configure(simulation, recovery_design)
	planner.navigation_planet_dropdown.select(0)
	planner._rebuild_navigation_moons(-2)
	planner.navigation_moon_dropdown.select(0)
	planner.navigation_altitude_input.value = target_altitude / 1000.0
	planner._calculate_destination_plan()
	_expect(planner.navigation_plan_valid, "Radial high-speed recovery planning failed: %s" % planner.navigation_report.text)
	if not planner.navigation_plan_valid:
		planner.free()
		simulation.free()
		return
	_expect(bool(planner.navigation_plan.get("needs_parking_orbit", false)), "Radial high-speed trajectory did not request a safe parking orbit")
	planner._send_destination_to_autopilot()
	simulation.autopilot_apsis_correction_armed = true
	simulation._physics_step(0.1)
	_expect(simulation.autopilot_enabled, "Radial recovery autopilot was disabled during initial guidance")
	_expect(simulation.autopilot_phase != "FAILED", "Radial recovery autopilot failed at handoff: %s" % simulation.status_message)
	_wait_for_simulation_threads(simulation)
	planner.free()
	simulation.free()


func _target_index_for_body(body_name: String) -> int:
	if body_name == "Earth":
		return -2
	if body_name == "Moon":
		return -1
	for planet_index in range(FlightComputer.PLANET_TARGETS.size()):
		if FlightComputer.target_body_name(planet_index) == body_name:
			return planet_index
	for satellite in FlightComputer.SATELLITE_TARGETS:
		var satellite_id := int(satellite.get("id", -1))
		if FlightComputer.target_body_name(satellite_id) == body_name:
			return satellite_id
	return -999999
