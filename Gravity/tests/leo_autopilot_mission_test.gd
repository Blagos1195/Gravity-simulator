extends SceneTree

const SimulationView = preload("res://scripts/simulation_view.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")
const FlightComputer = preload("res://scripts/flight_computer.gd")
const DIAGNOSTIC_PRESETS := ["SMALL_SAT", "LEO_CARGO", "HEAVY_LIFT"]

func _yield_for_planning(simulation: Variant) -> void:
	if simulation.autopilot_phase in ["PLANNING_ASCENT", "PLANNING_CIRCULARISATION", "PLANNING_TRANSFER"]:
		OS.delay_msec(2)


func _release_simulation(simulation: Variant) -> void:
	for thread in [simulation.autopilot_ascent_thread, simulation.autopilot_circularisation_thread, simulation.autopilot_transfer_thread]:
		if thread != null and thread.is_started():
			while thread.is_alive():
				OS.delay_msec(1)
			thread.wait_to_finish()
	simulation.free()


func _safe_leo_acquired(simulation: Variant, target_radius: float) -> bool:
	var body: Dictionary = simulation._surface_body_state("Earth")
	var position: Vector2 = simulation._relative_position_to_body(body)
	var velocity: Vector2 = simulation.velocity - Vector2(body.velocity)
	var orbit: Dictionary = FlightComputer.orbital_state(position, velocity, PlanetarySystem.G * PlanetarySystem.EARTH_MASS)
	var periapsis := float(orbit.get("periapsis", 0.0))
	var apoapsis := float(orbit.get("apoapsis", INF))
	var minimum_safe_altitude := FlightComputer.minimum_safe_orbit_altitude("Earth", PlanetarySystem.EARTH_RADIUS)
	var maximum_stable_altitude := FlightComputer.maximum_stable_orbit_altitude(PlanetarySystem.EARTH_RADIUS, float(PlanetarySystem.EARTH_SOI_RADIUS))
	return bool(orbit.get("bound", false)) and periapsis > PlanetarySystem.EARTH_RADIUS + minimum_safe_altitude and apoapsis < PlanetarySystem.EARTH_RADIUS + maximum_stable_altitude and periapsis >= target_radius - 50000.0 and absf(apoapsis - target_radius) <= 50000.0


func _initialize() -> void:
	if not _validate_all_preset_leo_missions():
		quit(1)
		return
	if not _validate_leo_autopilot_mission(false):
		quit(1)
		return
	if not _validate_leo_autopilot_mission(true):
		quit(1)
		return
	print("LEO autopilot missions and one-revolution stability checks passed with finite and infinite propellant.")
	quit(0)


func _validate_all_preset_leo_missions() -> bool:
	var all_passed := true
	for preset in RocketDesign.preset_options():
		var preset_id := str(preset.get("id", ""))
		if not DIAGNOSTIC_PRESETS.has(preset_id):
			continue
		var simulation: Variant = SimulationView.new()
		var design := RocketAssembly.add_preset_hardware(RocketDesign.create_preset(preset_id))
		simulation.set_rocket_design(design)
		simulation.realism = "Realistic"
		simulation.landed = true
		simulation.landed_body_name = "Earth"
		simulation.landed_surface_normal = Vector2.UP
		simulation._set_rocket_position_components(0.0, -PlanetarySystem.EARTH_RADIUS - 0.5)
		simulation.autopilot_enabled = true
		simulation.guidance_enabled = true
		simulation.autopilot_target_altitude = 200000.0
		simulation.autopilot_target_mode = "ORBIT"
		simulation.autopilot_planet_index = -2
		simulation.autopilot_phase = "ASCENT"
		simulation.thrust_key_down = true
		var target_radius: float = PlanetarySystem.EARTH_RADIUS + simulation.autopilot_target_altitude
		var target_period: float = TAU * sqrt(pow(target_radius, 3.0) / (PlanetarySystem.G * PlanetarySystem.EARTH_MASS))
		var elapsed := 0.0
		var iterations := 0
		var next_trace := 10.0
		while elapsed < minf(target_period * 1.5, 1200.0) and not simulation.autopilot_complete and simulation.autopilot_phase != "FAILED" and not simulation.crashed:
			var step: float = simulation._adaptive_step_size()
			if step <= 0.000001:
				break
			simulation._physics_step(step)
			_yield_for_planning(simulation)
			elapsed += step
			iterations += 1
			if iterations % 10 == 0 and _safe_leo_acquired(simulation, target_radius):
				break
			if elapsed >= next_trace and preset_id in ["SMALL_SAT", "LEO_CARGO", "HEAVY_LIFT"]:
				var trace_body: Dictionary = simulation._nearest_body_state(simulation.rocket_position, simulation.rocket_position_precise)
				var trace_position: Vector2 = simulation._relative_position_to_body(trace_body)
				var trace_velocity: Vector2 = simulation.velocity - Vector2(trace_body.velocity)
				var trace_radial: Vector2 = trace_position.normalized()
				var trace_tangent := Vector2(-trace_radial.y, trace_radial.x)
				var trace_altitude: float = maxf(0.0, float(trace_body.distance) - float(trace_body.radius))
				var trace_tangential_speed: float = absf(trace_velocity.dot(trace_tangent))
				var trace_target_radius: float = float(trace_body.radius) + simulation.autopilot_target_altitude
				var trace_target_speed: float = FlightComputer.circular_orbit_speed(trace_target_radius, PlanetarySystem.G * float(trace_body.mass))
				var trace_gravity: float = PlanetarySystem.G * float(trace_body.mass) / pow(maxf(1.0, trace_position.length()), 2.0)
				var trace_twr: float = simulation._engine_thrust(trace_altitude) / maxf(1.0, simulation._current_vehicle_mass() * trace_gravity)
				var trace_pitch: float = simulation._ascent_pitch_above_horizon(trace_altitude, maxf(30000.0, simulation.autopilot_target_altitude * 0.5), trace_tangential_speed, absf(float(trace_body.get("rotation_rate", 0.0))) * float(trace_body.radius), trace_target_speed, trace_twr)
				var trace_direction := trace_radial * sin(deg_to_rad(trace_pitch)) + trace_tangent * cos(deg_to_rad(trace_pitch))
				var trace_target_rotation := trace_direction.angle() - Vector2.UP.angle()
				print("PRESET TRACE %s t=%.0f alt=%.1fkm speed=%.0fm/s vt=%.0fm/s pitch=%.1f rot=%.1f err=%.1f TWR=%.2f fuel=%.1f%% RCS=%.1f%% stage=%d thrust=%s phase=%s" % [preset_id, elapsed, trace_altitude / 1000.0, trace_velocity.length(), trace_tangential_speed, trace_pitch, rad_to_deg(simulation.rotation_angle), rad_to_deg(angle_difference(simulation.rotation_angle, trace_target_rotation)), trace_twr, 100.0 * simulation.total_propellant_remaining() / maxf(1.0, simulation.total_propellant_capacity()), 100.0 * simulation.rcs_propellant_remaining / maxf(1.0, simulation._remaining_rcs_propellant_capacity()), simulation.stage_index, simulation.thrust_key_down, simulation.autopilot_phase])
				next_trace += 30.0
			if iterations >= 20000:
				break
		var body: Dictionary = simulation._surface_body_state("Earth")
		var relative_position: Vector2 = simulation._relative_position_to_body(body)
		var relative_velocity: Vector2 = simulation.velocity - Vector2(body.velocity)
		var orbit: Dictionary = FlightComputer.orbital_state(relative_position, relative_velocity, PlanetarySystem.G * PlanetarySystem.EARTH_MASS)
		var rcs_capacity: float = simulation._remaining_rcs_propellant_capacity()
		var rcs_percent: float = 100.0 * simulation.rcs_propellant_remaining / maxf(1.0, rcs_capacity)
		var fuel_percent: float = 100.0 * simulation.total_propellant_remaining() / maxf(1.0, simulation.total_propellant_capacity())
		var periapsis: float = float(orbit.get("periapsis", 0.0))
		var apoapsis: float = float(orbit.get("apoapsis", INF))
		var minimum_safe_altitude := FlightComputer.minimum_safe_orbit_altitude("Earth", PlanetarySystem.EARTH_RADIUS)
		var maximum_stable_altitude := FlightComputer.maximum_stable_orbit_altitude(PlanetarySystem.EARTH_RADIUS, float(PlanetarySystem.EARTH_SOI_RADIUS))
		var safe_leo_acquired := _safe_leo_acquired(simulation, target_radius)
		var return_attitude_reserve: float = simulation._minimum_return_attitude_propellant()
		var passed: bool = (simulation.autopilot_complete or safe_leo_acquired) and not simulation.crashed and simulation.rcs_propellant_remaining + 0.1 >= return_attitude_reserve
		print("PRESET LEO %s %s fuel=%.1f%% RCS=%.1f%% elapsed=%.0fs iterations=%d phase=%s periapsis=%.1fkm apoapsis=%.1fkm" % [preset_id, "PASS" if passed else "FAIL", fuel_percent, rcs_percent, elapsed, iterations, simulation.autopilot_phase, (float(orbit.get("periapsis", 0.0)) - PlanetarySystem.EARTH_RADIUS) / 1000.0, (float(orbit.get("apoapsis", 0.0)) - PlanetarySystem.EARTH_RADIUS) / 1000.0])
		if not passed:
			all_passed = false
			push_error("Preset %s failed its LEO autopilot mission: status=%s crashed=%s fuel=%.1f%% RCS=%.1fkg return-attitude reserve=%.1fkg" % [preset_id, simulation.status_message, simulation.crashed, fuel_percent, simulation.rcs_propellant_remaining, return_attitude_reserve])
		_release_simulation(simulation)
	return all_passed


func _validate_leo_autopilot_mission(infinite_propellant: bool) -> bool:
	var simulation: Variant = SimulationView.new()
	simulation.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	simulation.realism = "Realistic"
	simulation.infinite_weightless_fuel = infinite_propellant
	simulation.landed = true
	simulation.landed_body_name = "Earth"
	simulation.landed_surface_normal = Vector2.UP
	simulation._set_rocket_position_components(0.0, -PlanetarySystem.EARTH_RADIUS - 0.5)
	simulation.autopilot_enabled = true
	simulation.guidance_enabled = true
	simulation.autopilot_target_altitude = 200000.0
	simulation.autopilot_target_mode = "ORBIT"
	simulation.autopilot_planet_index = -2
	simulation.autopilot_phase = "ASCENT"
	simulation.thrust_key_down = true
	var target_orbit_radius: float = PlanetarySystem.EARTH_RADIUS + float(simulation.autopilot_target_altitude)
	var target_orbit_period: float = TAU * sqrt(pow(target_orbit_radius, 3.0) / (PlanetarySystem.G * PlanetarySystem.EARTH_MASS))
	var mission_time_limit: float = target_orbit_period * 2.0
	var elapsed := 0.0
	var iterations := 0
	var previous_phase: String = simulation.autopilot_phase
	var next_attitude_trace := 10.0
	var phase_transitions: Array[String] = []
	while elapsed < mission_time_limit and not simulation.autopilot_complete and simulation.autopilot_phase != "FAILED" and not simulation.crashed:
		var step: float = simulation._adaptive_step_size()
		if step <= 0.000001:
			push_error("LEO %s mission produced an invalid physics step." % ("infinite-fuel" if infinite_propellant else "finite-fuel"))
			_release_simulation(simulation)
			return false
		simulation._physics_step(step)
		_yield_for_planning(simulation)
		elapsed += step
		iterations += 1
		if elapsed >= next_attitude_trace and simulation.autopilot_phase == "ASCENT":
			var attitude_body: Dictionary = simulation._nearest_body_state(simulation.rocket_position, simulation.rocket_position_precise)
			var attitude_position: Vector2 = attitude_body.relative_position
			var attitude_radial := attitude_position.normalized()
			var attitude_tangent := Vector2(-attitude_radial.y, attitude_radial.x)
			var attitude_altitude := float(attitude_body.distance) - PlanetarySystem.EARTH_RADIUS
			var attitude_relative_velocity: Vector2 = simulation.velocity - Vector2(attitude_body.velocity)
			var attitude_tangential_speed := absf(attitude_relative_velocity.dot(attitude_tangent))
			var attitude_surface_rotation_speed := absf(float(attitude_body.rotation_rate)) * PlanetarySystem.EARTH_RADIUS
			var attitude_target_radius: float = PlanetarySystem.EARTH_RADIUS + simulation.autopilot_target_altitude
			var attitude_target_speed := FlightComputer.circular_orbit_speed(attitude_target_radius, PlanetarySystem.G * PlanetarySystem.EARTH_MASS)
			var attitude_gravity := PlanetarySystem.G * PlanetarySystem.EARTH_MASS / pow(maxf(1.0, attitude_position.length()), 2.0)
			var attitude_twr: float = simulation._engine_thrust(attitude_altitude) / maxf(1.0, simulation._current_vehicle_mass() * attitude_gravity)
			var attitude_pitch: float = simulation._ascent_pitch_above_horizon(attitude_altitude, maxf(30000.0, simulation.autopilot_target_altitude * 0.5), attitude_tangential_speed, attitude_surface_rotation_speed, attitude_target_speed, attitude_twr)
			var attitude_direction := attitude_radial * sin(deg_to_rad(attitude_pitch)) + attitude_tangent * cos(deg_to_rad(attitude_pitch))
			var attitude_target := attitude_direction.angle() - Vector2.UP.angle()
			print("ASCENT CONTROL t=%.1f alt=%.0f pitch=%.1f rotation=%.3f target=%.3f error=%.3f angular=%.4f rcs=%.1f/%.1f input=%.2f scale=%.3f gimbal=%.3f throttle=%.2f thrust=%s" % [elapsed, attitude_altitude, attitude_pitch, simulation.rotation_angle, attitude_target, angle_difference(simulation.rotation_angle, attitude_target), simulation.angular_velocity, simulation.rcs_propellant_remaining, simulation._remaining_rcs_propellant_capacity(), simulation.rcs_rotation_input, simulation.rcs_rotation_scale, simulation.gimbal_angle, simulation.throttle, simulation.thrust_key_down])
			next_attitude_trace += 10.0
		if simulation.autopilot_phase != previous_phase:
			var transition_body: Dictionary = simulation._nearest_body_state(simulation.rocket_position, simulation.rocket_position_precise)
			var transition_orbit: Dictionary = FlightComputer.orbital_state(transition_body.relative_position, simulation.velocity - transition_body.velocity, PlanetarySystem.G * PlanetarySystem.EARTH_MASS)
			if phase_transitions.size() < 30:
				phase_transitions.append("%.1f s %s>%s alt=%.0f radial=%.1f peri=%.0f apo=%.0f burn=%.1f rcs=%.1f/%.1f stage=%d" % [elapsed, previous_phase, simulation.autopilot_phase, float(transition_body.distance) - PlanetarySystem.EARTH_RADIUS, float(transition_orbit.get("radial_speed", INF)), float(transition_orbit.get("periapsis", 0.0)) - PlanetarySystem.EARTH_RADIUS, float(transition_orbit.get("apoapsis", INF)) - PlanetarySystem.EARTH_RADIUS, simulation.autopilot_burn_remaining, simulation.rcs_propellant_remaining, simulation._remaining_rcs_propellant_capacity(), simulation.stage_index])
			elif phase_transitions.size() == 30:
				phase_transitions.append("Further phase transitions omitted")
			previous_phase = simulation.autopilot_phase
		if iterations >= 300000:
			break
	print("LEO phase trace (%s): " % ("infinite" if infinite_propellant else "finite") + "; ".join(PackedStringArray(phase_transitions)))
	var end_body: Dictionary = simulation._nearest_body_state(simulation.rocket_position, simulation.rocket_position_precise)
	var end_orbit: Dictionary = FlightComputer.orbital_state(end_body.relative_position, simulation.velocity - end_body.velocity, PlanetarySystem.G * PlanetarySystem.EARTH_MASS)
	if simulation.crashed or not simulation.autopilot_complete:
		var mass_properties: Dictionary = simulation._vehicle_mass_properties()
		var center_of_mass: Vector2 = Vector2(mass_properties.center_of_mass)
		var trace_altitude: float = maxf(0.0, float(end_body.distance) - PlanetarySystem.EARTH_RADIUS)
		var density: float = PlanetarySystem.planetary_atmosphere_density("Earth", trace_altitude)
		var pressure_ratio: float = density * PlanetarySystem.planetary_atmosphere_gas_constant("Earth") * PlanetarySystem.planetary_atmosphere_temperature("Earth") / 101325.0
		var engine_torque: float = float(simulation._engine_force_profile(center_of_mass, pressure_ratio, 1.0).get("torque", 0.0))
		var target_direction: Vector2 = simulation.autopilot_burn_direction.normalized()
		if target_direction.length_squared() < 0.5:
			target_direction = Vector2(-end_body.relative_position.y, end_body.relative_position.x).normalized()
		var radial_direction: Vector2 = Vector2(end_body.relative_position).normalized()
		var tangent_direction := Vector2(-radial_direction.y, radial_direction.x)
		var pitch_reference_altitude := maxf(100000.0, simulation.autopilot_target_altitude * 0.75)
		var actual_pitch := lerpf(90.0, 4.0, clampf(trace_altitude / pitch_reference_altitude, 0.0, 1.0))
		var ascent_direction := radial_direction * sin(deg_to_rad(actual_pitch)) + tangent_direction * cos(deg_to_rad(actual_pitch))
		var target_rotation: float = ascent_direction.angle() - Vector2.UP.angle()
		var attitude_error: float = angle_difference(simulation.rotation_angle, target_rotation)
		var inertia: float = maxf(1.0, float(mass_properties.moment_of_inertia))
		var desired_rate: float = signf(attitude_error) * minf(deg_to_rad(2.0), sqrt(2.0 * deg_to_rad(0.5) * absf(attitude_error)))
		var desired_acceleration: float = clampf((desired_rate - simulation.angular_velocity) / 0.05, -deg_to_rad(0.5), deg_to_rad(0.5))
		var desired_torque: float = inertia * desired_acceleration
		var positive_rcs_torque := float(simulation._rcs_force_profile(Vector2.ZERO, 1.0, center_of_mass).get("torque", 0.0))
		var negative_rcs_torque := float(simulation._rcs_force_profile(Vector2.ZERO, -1.0, center_of_mass).get("torque", 0.0))
		push_error("LEO %s mission failed: phase=%s status=%s elapsed=%.1f iterations=%d altitude=%.1f speed=%.1f radial_speed=%.1f periapsis_altitude=%.1f apoapsis_altitude=%.1f fuel=%.1f%% RCS=%.1f/%.1f rcs_input=%.2f rcs_scale=%.3f rcs_authority=%.1f/%.1f jets=%d has_rcs=%s gimbal=%.6f engine_torque=%.2f desired_torque=%.2f attitude_error=%.3f rotation=%.3f target=%.3f pitch=%.2f angular_velocity=%.4f stage=%d stage_thrust=%.1f stage_flow=%.1f liquid=%.1f thrust=%s throttle=%.2f landed=%s crashed=%s transitions=%s" % ["infinite-fuel" if infinite_propellant else "finite-fuel", simulation.autopilot_phase, simulation.status_message, elapsed, iterations, trace_altitude, simulation.velocity.length(), float(end_orbit.get("radial_speed", INF)), float(end_orbit.get("periapsis", 0.0)) - PlanetarySystem.EARTH_RADIUS, float(end_orbit.get("apoapsis", INF)) - PlanetarySystem.EARTH_RADIUS, 100.0 * simulation.total_propellant_remaining() / maxf(1.0, simulation.total_propellant_capacity()), simulation.rcs_propellant_remaining, simulation._remaining_rcs_propellant_capacity(), simulation.rcs_rotation_input, simulation.rcs_rotation_scale, positive_rcs_torque, negative_rcs_torque, simulation._remaining_rcs_elements().size(), simulation.has_rcs_installed(), simulation.gimbal_angle, engine_torque, desired_torque, attitude_error, simulation.rotation_angle, target_rotation, actual_pitch, simulation.angular_velocity, simulation.stage_index, float(simulation._active_stage_data().thrust), float(simulation._active_stage_data().flow), simulation.resource_amount("liquid_propellant"), simulation.thrust_key_down, simulation.throttle, simulation.landed, simulation.crashed, "; ".join(PackedStringArray(phase_transitions))])
		_release_simulation(simulation)
		return false
	var earth_state: Dictionary = simulation._surface_body_state("Earth")
	var relative_position: Vector2 = simulation._relative_position_to_body(earth_state)
	var relative_velocity: Vector2 = simulation.velocity - Vector2(earth_state.velocity)
	var orbit: Dictionary = FlightComputer.orbital_state(relative_position, relative_velocity, PlanetarySystem.G * PlanetarySystem.EARTH_MASS)
	var orbit_failure := ""
	if not bool(orbit.get("valid", false)) or not bool(orbit.get("bound", false)):
		orbit_failure = "insertion did not produce a valid bound orbit"
	elif float(orbit.get("periapsis", 0.0)) <= PlanetarySystem.EARTH_RADIUS + 70000.0:
		orbit_failure = "insertion periapsis is below the safe-orbit floor"
	elif absf(float(orbit.get("periapsis", 0.0)) - target_orbit_radius) >= 5000.0:
		orbit_failure = "insertion periapsis missed the target altitude"
	elif absf(float(orbit.get("apoapsis", 0.0)) - target_orbit_radius) >= 5000.0:
		orbit_failure = "insertion apoapsis missed the target altitude"
	if not orbit_failure.is_empty():
		push_error("LEO %s mission %s: periapsis=%.1f km apoapsis=%.1f km." % ["infinite-fuel" if infinite_propellant else "finite-fuel", orbit_failure, (float(orbit.get("periapsis", 0.0)) - PlanetarySystem.EARTH_RADIUS) / 1000.0, (float(orbit.get("apoapsis", 0.0)) - PlanetarySystem.EARTH_RADIUS) / 1000.0])
		_release_simulation(simulation)
		return false
	var orbital_period := TAU * sqrt(pow(float(orbit.get("semi_major_axis", 0.0)), 3.0) / (PlanetarySystem.G * PlanetarySystem.EARTH_MASS))
	var coast_elapsed := 0.0
	while coast_elapsed < orbital_period:
		var step: float = minf(simulation._adaptive_step_size(), orbital_period - coast_elapsed)
		if step <= 0.000001:
			push_error("LEO %s orbit produced an invalid coast step." % ("infinite-fuel" if infinite_propellant else "finite-fuel"))
			_release_simulation(simulation)
			return false
		simulation._physics_step(step)
		coast_elapsed += step
		if simulation.crashed or simulation.landed:
			push_error("LEO %s orbit did not survive one full revolution: crashed=%s landed=%s altitude=%.1f." % ["infinite-fuel" if infinite_propellant else "finite-fuel", simulation.crashed, simulation.landed, simulation.rocket_position.length() - PlanetarySystem.EARTH_RADIUS])
			_release_simulation(simulation)
			return false
	var coast_earth_state: Dictionary = simulation._surface_body_state("Earth")
	var coast_position: Vector2 = simulation._relative_position_to_body(coast_earth_state)
	var coast_velocity: Vector2 = simulation.velocity - Vector2(coast_earth_state.velocity)
	var coast_orbit: Dictionary = FlightComputer.orbital_state(coast_position, coast_velocity, PlanetarySystem.G * PlanetarySystem.EARTH_MASS)
	if not bool(coast_orbit.get("bound", false)) or float(coast_orbit.get("periapsis", 0.0)) <= PlanetarySystem.EARTH_RADIUS + 70000.0:
		push_error("LEO %s orbit became unbound or unsafe after one revolution." % ("infinite-fuel" if infinite_propellant else "finite-fuel"))
		_release_simulation(simulation)
		return false
	var rcs_reserve_required: float = simulation._minimum_return_attitude_propellant()
	if rcs_reserve_required <= 0.0 or simulation.rcs_propellant_remaining + 0.1 < rcs_reserve_required:
		push_error("LEO %s mission did not preserve its calculated return-attitude reserve: %.1f/%.1f kg" % ["infinite-fuel" if infinite_propellant else "finite-fuel", simulation.rcs_propellant_remaining, rcs_reserve_required])
		_release_simulation(simulation)
		return false
	print("LEO %s COMPLETE fuel=%s (%.1f%% remaining) RCS=%.1f/%.1f (%.1f%%) iterations=%d" % ["infinite-fuel" if infinite_propellant else "finite-fuel", "INFINITE" if infinite_propellant else "%.1f/%.1f" % [simulation.total_propellant_remaining(), simulation.total_propellant_capacity()], 100.0 * simulation.total_propellant_remaining() / maxf(1.0, simulation.total_propellant_capacity()), simulation.rcs_propellant_remaining, simulation._remaining_rcs_propellant_capacity(), 100.0 * simulation.rcs_propellant_remaining / maxf(1.0, simulation._remaining_rcs_propellant_capacity()), iterations])
	_release_simulation(simulation)
	return true
