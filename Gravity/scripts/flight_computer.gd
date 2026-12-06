extends RefCounted
class_name FlightComputer

const PlanetarySystem = preload("res://scripts/planetary_system.gd")

static var G := 6.67430e-11
static var EARTH_MU := 3.986004418e14
static var EARTH_RADIUS := 6.371e6
static var MOON_ORBIT_RADIUS := 3.844e8
static var MOON_MASS := 7.342e22
static var MOON_RADIUS := 1.7374e6
static var MOON_MU := G * MOON_MASS
static var SUN_MU := 1.32712440018e20
static var EARTH_ORBIT_RADIUS := 1.495978707e11
static var EARTH_ORBIT_PERIOD := 365.256363004 * 86400.0
const INFINITE_FUEL_PLANNING_DELTA_V := 100000.0
const BURN_COMPLETION_TOLERANCE := 0.05
const SATELLITE_TARGET_INDEX_BASE := 1000
static var PLANET_TARGETS: Array[Dictionary] = []
static var SATELLITE_TARGETS: Array[Dictionary] = []

static func _static_init() -> void:
	G = PlanetarySystem.G
	EARTH_MU = G * PlanetarySystem.EARTH_MASS
	EARTH_RADIUS = PlanetarySystem.EARTH_RADIUS
	MOON_ORBIT_RADIUS = PlanetarySystem.MOON_TRANSFER_ORBIT_RADIUS
	MOON_MASS = PlanetarySystem.MOON_MASS
	MOON_RADIUS = PlanetarySystem.MOON_RADIUS
	MOON_MU = G * MOON_MASS
	SUN_MU = G * PlanetarySystem.SUN_MASS
	for planet in PlanetarySystem.PLANETS:
		if str(planet.get("name", "")) == "Earth":
			EARTH_ORBIT_RADIUS = float(planet.get("a", EARTH_ORBIT_RADIUS / PlanetarySystem.ASTRONOMICAL_UNIT)) * PlanetarySystem.ASTRONOMICAL_UNIT
			EARTH_ORBIT_PERIOD = float(planet.get("orbital_period", 365.256)) * 86400.0
			continue
		PLANET_TARGETS.append({
			"name": str(planet.get("name", "")),
			"radius": float(planet.get("a", 0.0)) * PlanetarySystem.ASTRONOMICAL_UNIT,
			"planet_radius": float(planet.get("radius", 0.0)),
			"mass": float(planet.get("mass", 0.0)),
			"period_days": float(planet.get("orbital_period", 0.0))
		})
	SATELLITE_TARGETS = _build_satellite_targets(PlanetarySystem.PLANETS)

static func _build_satellite_targets(planets: Array) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	for planet in planets:
		var host_name := str(planet.get("name", ""))
		var host_target_index := -2 if host_name == "Earth" else -1
		if host_target_index != -2:
			for planet_index in range(PLANET_TARGETS.size()):
				if str(PLANET_TARGETS[planet_index].get("name", "")) == host_name:
					host_target_index = planet_index
					break
		for satellite_variant in planet.get("satellites", []):
			var satellite: Dictionary = satellite_variant
			var satellite_name := str(satellite.get("name", ""))
			targets.append({
				"id": SATELLITE_TARGET_INDEX_BASE + targets.size(),
				"name": "%s %s" % [host_name, satellite_name],
				"display_name": "%s (%s)" % [satellite_name, host_name],
				"host_name": host_name,
				"host_target_index": host_target_index
			})
	return targets

static func _satellite_target_data(target_index: int) -> Dictionary:
	var satellite_index := target_index - SATELLITE_TARGET_INDEX_BASE
	if satellite_index < 0 or satellite_index >= SATELLITE_TARGETS.size():
		return {}
	return SATELLITE_TARGETS[satellite_index]

static func satellite_targets_for_host(host_name: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for satellite in SATELLITE_TARGETS:
		if str(satellite.get("host_name", "")) == host_name:
			result.append(satellite.duplicate(true))
	return result


static func _is_satellite_target(target_index: int) -> bool:
	return not _satellite_target_data(target_index).is_empty()

static func _is_valid_target_index(target_index: int) -> bool:
	return target_index == -2 or target_index == -1 or (target_index >= 0 and target_index < PLANET_TARGETS.size()) or _is_satellite_target(target_index)

static func target_body_name(target_index: int) -> String:
	if target_index == -2:
		return "Earth"
	if target_index == -1:
		return "Moon"
	if target_index >= 0 and target_index < PLANET_TARGETS.size():
		return str(PLANET_TARGETS[target_index].get("name", ""))
	var satellite: Dictionary = _satellite_target_data(target_index)
	if not satellite.is_empty():
		return str(satellite.get("name", ""))
	return ""

static func minimum_safe_orbit_altitude(body_name: String, body_radius: float) -> float:
	var atmosphere_height := maxf(0.0, PlanetarySystem.planetary_atmosphere_height(body_name))
	var atmosphere_margin := maxf(1000.0, atmosphere_height * 0.1) if atmosphere_height > 0.0 else 0.0
	return maxf(maxf(1000.0, body_radius * 0.001), atmosphere_height + atmosphere_margin)


static func maximum_stable_orbit_altitude(body_radius: float, sphere_of_influence: float) -> float:
	if body_radius <= 0.0 or sphere_of_influence <= body_radius:
		return 0.0
	return maxf(0.0, sphere_of_influence * 0.45 - body_radius)


static func orbit_radius_tolerance(target_radius: float) -> float:
	return maxf(500.0, minf(4000.0, target_radius * 0.0008))


static func orbital_state(position: Vector2, velocity: Vector2, mu: float = -1.0) -> Dictionary:
	if mu < 0.0:
		mu = EARTH_MU
	var radius := position.length()
	if radius <= 0.0 or mu <= 0.0:
		return {"valid": false}
	var speed_squared := velocity.length_squared()
	var specific_energy := speed_squared * 0.5 - mu / radius
	var angular_momentum := position.cross(velocity)
	var eccentricity_vector := Vector2(velocity.y * angular_momentum, -velocity.x * angular_momentum) / mu - position / radius
	var eccentricity := eccentricity_vector.length()
	var semi_major_axis := -mu / (2.0 * specific_energy) if absf(specific_energy) > 0.000001 else INF
	var periapsis := semi_major_axis * (1.0 - eccentricity) if semi_major_axis > 0.0 else -semi_major_axis * (eccentricity - 1.0)
	var apoapsis := semi_major_axis * (1.0 + eccentricity) if eccentricity < 1.0 and semi_major_axis > 0.0 else INF
	var radial_speed := velocity.dot(position / radius)
	var tangential_speed := absf(angular_momentum) / radius
	return {
		"valid": true,
		"specific_energy": specific_energy,
		"angular_momentum": angular_momentum,
		"eccentricity": eccentricity,
		"semi_major_axis": semi_major_axis,
		"periapsis": periapsis,
		"apoapsis": apoapsis,
		"radial_speed": radial_speed,
		"tangential_speed": tangential_speed,
		"bound": specific_energy < 0.0
	}

static func circular_orbit_speed(radius: float, mu: float = -1.0) -> float:
	if mu < 0.0:
		mu = EARTH_MU
	if radius <= 0.0 or mu <= 0.0:
		return 0.0
	return sqrt(mu / radius)

static func circularisation_burn(position: Vector2, velocity: Vector2, prograde: bool = true, mu: float = -1.0) -> Dictionary:
	if mu < 0.0:
		mu = EARTH_MU
	var radius := position.length()
	if radius <= 0.0:
		return {"valid": false}
	var tangent := Vector2(-position.y, position.x).normalized()
	var direction := 1.0 if velocity.dot(tangent) >= 0.0 else -1.0
	if not prograde:
		direction *= -1.0
	var desired_velocity := tangent * direction * circular_orbit_speed(radius, mu)
	var burn_vector := desired_velocity - velocity
	return {
		"valid": true,
		"delta_v": burn_vector.length(),
		"burn_vector": burn_vector,
		"desired_velocity": desired_velocity,
		"direction": burn_vector.normalized() if burn_vector.length() > 0.001 else Vector2.ZERO
	}

static func target_radius_burn(position: Vector2, velocity: Vector2, target_radius: float, mu: float = -1.0) -> Dictionary:
	if mu < 0.0:
		mu = EARTH_MU
	var radius := position.length()
	if radius <= 0.0 or target_radius <= 0.0 or mu <= 0.0:
		return {"valid": false}
	var tangent := Vector2(-position.y, position.x).normalized()
	var direction := 1.0 if velocity.dot(tangent) >= 0.0 else -1.0
	var transfer_semi_major_axis := (radius + target_radius) * 0.5
	var desired_speed := sqrt(mu * (2.0 / radius - 1.0 / transfer_semi_major_axis))
	var desired_velocity := tangent * direction * desired_speed
	var burn_vector := desired_velocity - velocity
	var resulting_orbit := orbital_state(position, desired_velocity, mu)
	var safe_periapsis := target_radius
	return {
		"valid": bool(resulting_orbit.get("bound", false)) and target_radius > 0.0,
		"delta_v": burn_vector.length(),
		"burn_vector": burn_vector,
		"desired_velocity": desired_velocity,
		"direction": burn_vector.normalized() if burn_vector.length() > 0.001 else Vector2.ZERO,
		"target_radius": target_radius,
		"periapsis": float(resulting_orbit.get("periapsis", 0.0)),
		"apoapsis": float(resulting_orbit.get("apoapsis", INF)),
		"safe_periapsis": safe_periapsis
	}

static func finite_burn_circularization_plan(position: Vector2, velocity: Vector2, mu: float, target_radius: float, thrust: float, mass: float, mass_flow: float, available_propellant: float, prograde_sign: float = 1.0) -> Dictionary:
	var stage_profile: Array[Dictionary] = [{
		"thrust": thrust,
		"flow": mass_flow,
		"fuel": available_propellant,
		"dry_mass": 0.0
	}]
	return FlightComputer.finite_burn_circularization_plan_staged(position, velocity, mu, target_radius, stage_profile, mass, prograde_sign)


static func finite_burn_circularization_plan_staged(position: Vector2, velocity: Vector2, mu: float, target_radius: float, stage_profile: Array[Dictionary], mass: float, prograde_sign: float = 1.0) -> Dictionary:
	if position.length_squared() <= 1.0 or velocity.length_squared() <= 0.0 or mu <= 0.0 or target_radius <= 0.0 or mass <= 0.0 or stage_profile.is_empty():
		return {"valid": false, "reason": "Invalid orbital state or vehicle data for finite-burn planning."}
	var total_burn_time := 0.0
	for stage_entry in stage_profile:
		var flow := float(stage_entry.get("flow", 0.0))
		var fuel := maxf(0.0, float(stage_entry.get("fuel", 0.0)))
		if flow > 0.0 and float(stage_entry.get("thrust", 0.0)) > 0.0:
			total_burn_time += fuel / flow
	var maximum_duration := total_burn_time
	if maximum_duration <= 0.05:
		return {"valid": false, "reason": "Insufficient powered burn time across the remaining stages."}
	var radial := position.normalized()
	var tangent := Vector2(-radial.y, radial.x) * (1.0 if prograde_sign >= 0.0 else -1.0)
	var best_score := INF
	var best_duration := 0.0
	var best_delta_v := 0.0
	var best_periapsis := 0.0
	var best_apoapsis := INF
	var candidate_count := 72
	for candidate_index in range(candidate_count + 1):
		var duration := maximum_duration * float(candidate_index) / float(candidate_count)
		var candidate_position := position
		var candidate_velocity := velocity
		var candidate_mass := mass
		var candidate_delta_v := 0.0
		var remaining_fuel: Array[float] = []
		for stage_entry in stage_profile:
			remaining_fuel.append(maxf(0.0, float(stage_entry.get("fuel", 0.0))))
		var active_stage := 0
		var elapsed := 0.0
		while elapsed < duration - 0.000001:
			if active_stage >= stage_profile.size():
				var coast_step := minf(3.0, duration - elapsed)
				var coast_gravity := -candidate_position.normalized() * mu / pow(maxf(1.0, candidate_position.length()), 2.0)
				var coast_half_velocity := candidate_velocity + coast_gravity * coast_step * 0.5
				candidate_position += coast_half_velocity * coast_step
				var coast_final_gravity := -candidate_position.normalized() * mu / pow(maxf(1.0, candidate_position.length()), 2.0)
				candidate_velocity = coast_half_velocity + coast_final_gravity * coast_step * 0.5
				elapsed += coast_step
				continue
			var active_stage_data: Dictionary = stage_profile[active_stage]
			var stage_thrust := maxf(0.0, float(active_stage_data.get("thrust", 0.0)))
			var stage_flow := maxf(0.0, float(active_stage_data.get("flow", 0.0)))
			if remaining_fuel[active_stage] <= 0.000001 or stage_thrust <= 0.0 or stage_flow <= 0.0:
				candidate_mass = maxf(1.0, candidate_mass - maxf(0.0, float(active_stage_data.get("dry_mass", 0.0))))
				active_stage += 1
				continue
			var step_size := minf(3.0, duration - elapsed)
			step_size = minf(step_size, remaining_fuel[active_stage] / stage_flow)
			if step_size <= 0.000001:
				remaining_fuel[active_stage] = 0.0
				continue
			var propellant_step := stage_flow * step_size
			var midpoint_mass := maxf(1.0, candidate_mass - propellant_step * 0.5)
			var current_radial := candidate_position.normalized()
			var current_tangent := Vector2(-current_radial.y, current_radial.x) * (1.0 if prograde_sign >= 0.0 else -1.0)
			var initial_gravity := -current_radial * mu / pow(maxf(1.0, candidate_position.length()), 2.0)
			var thrust_acceleration := current_tangent * (stage_thrust / midpoint_mass)
			var half_velocity := candidate_velocity + (initial_gravity + thrust_acceleration) * (step_size * 0.5)
			var next_position := candidate_position + half_velocity * step_size
			var final_gravity := -next_position.normalized() * mu / pow(maxf(1.0, next_position.length()), 2.0)
			candidate_velocity = half_velocity + (final_gravity + thrust_acceleration) * (step_size * 0.5)
			candidate_position = next_position
			candidate_mass = maxf(1.0, candidate_mass - propellant_step)
			remaining_fuel[active_stage] = maxf(0.0, remaining_fuel[active_stage] - propellant_step)
			candidate_delta_v += stage_thrust / midpoint_mass * step_size
			elapsed += step_size
			if remaining_fuel[active_stage] <= 0.000001:
				candidate_mass = maxf(1.0, candidate_mass - maxf(0.0, float(active_stage_data.get("dry_mass", 0.0))))
				active_stage += 1
		var candidate_orbit := FlightComputer.orbital_state(candidate_position, candidate_velocity, mu)
		if not bool(candidate_orbit.get("bound", false)):
			continue
		var periapsis := float(candidate_orbit.get("periapsis", 0.0))
		var apoapsis := float(candidate_orbit.get("apoapsis", INF))
		if not is_finite(periapsis) or not is_finite(apoapsis):
			continue
		var score := absf(periapsis - target_radius) + absf(apoapsis - target_radius)
		if score < best_score:
			best_score = score
			best_duration = duration
			best_delta_v = candidate_delta_v
			best_periapsis = periapsis
			best_apoapsis = apoapsis
	if not is_finite(best_score):
		return {"valid": false, "reason": "No bound post-burn trajectory was found within the remaining stages and propellant."}
	return {
		"valid": true,
		"duration": best_duration,
		"delta_v": best_delta_v,
		"direction": tangent,
		"predicted_periapsis": best_periapsis,
		"predicted_apoapsis": best_apoapsis,
		"orbit_error": best_score,
		"search_candidates": candidate_count + 1
	}

static func _remaining_stage_delta_v(stage_profile: Array[Dictionary], remaining_fuel: Array[float], start_stage: int, initial_mass: float) -> float:
	var current_mass := initial_mass
	var available_delta_v := 0.0
	for stage_index in range(start_stage, stage_profile.size()):
		var stage_data: Dictionary = stage_profile[stage_index]
		var stage_fuel := maxf(0.0, remaining_fuel[stage_index])
		var stage_flow := maxf(0.0, float(stage_data.get("flow", 0.0)))
		var stage_thrust := maxf(0.0, float(stage_data.get("vacuum_thrust", stage_data.get("thrust", 0.0))))
		if stage_fuel > 0.0 and stage_flow > 0.0 and stage_thrust > 0.0:
			var final_mass := maxf(1.0, current_mass - stage_fuel)
			available_delta_v += stage_thrust / stage_flow * log(current_mass / final_mass)
			current_mass = final_mass
		if stage_index < stage_profile.size() - 1:
			current_mass = maxf(1.0, current_mass - maxf(0.0, float(stage_data.get("dry_mass", 0.0))))
	return available_delta_v


static func plan_ascent_trajectory(position: Vector2, velocity: Vector2, body_radius: float, mu: float, target_altitude: float, rotation_rate: float, body_name: String, stage_profile: Array[Dictionary], initial_mass: float, minimum_safe_altitude: float) -> Dictionary:
	if position.length_squared() <= 1.0 or body_radius <= 0.0 or mu <= 0.0 or target_altitude <= minimum_safe_altitude or initial_mass <= 0.0 or stage_profile.is_empty():
		return {"valid": false, "reason": "Invalid launch state or vehicle data."}
	var total_burn_time := 0.0
	for stage_entry in stage_profile:
		var flow := float(stage_entry.get("flow", 0.0))
		var fuel := maxf(0.0, float(stage_entry.get("fuel", 0.0)))
		if flow > 0.0 and float(stage_entry.get("vacuum_thrust", 0.0)) > 0.0:
			total_burn_time += fuel / flow
	var maximum_burn_time := total_burn_time
	if maximum_burn_time <= 1.0:
		return {"valid": false, "reason": "The remaining stages do not contain enough powered flight time."}
	var turn_starts := [1000.0, 5000.0, 10000.0]
	var turn_ends := [30000.0, 60000.0, 100000.0, 150000.0]
	var turn_exponents := [0.7, 1.3]
	var final_pitches := [0.0, 8.0]
	var best_score := INF
	var best_plan: Dictionary = {}
	var direction_sign := 1.0
	if position.cross(velocity) < 0.0:
		direction_sign = -1.0
	for turn_start in turn_starts:
		for turn_end in turn_ends:
			if float(turn_end) <= float(turn_start) + 1000.0:
				continue
			for exponent in turn_exponents:
				for final_pitch in final_pitches:
					var candidate_position := position
					var candidate_velocity := velocity
					var candidate_mass := initial_mass
					var candidate_pitch := 90.0
					var maximum_altitude_reached := maxf(0.0, position.length() - body_radius)
					var remaining_fuel: Array[float] = []
					for stage_entry in stage_profile:
						remaining_fuel.append(maxf(0.0, float(stage_entry.get("fuel", 0.0))))
					var active_stage := 0
					var elapsed := 0.0
					var collided := false
					var stage_events: Array[Dictionary] = []
					while elapsed < maximum_burn_time - 0.000001 and active_stage < stage_profile.size():
						var active_stage_data: Dictionary = stage_profile[active_stage]
						var stage_flow := maxf(0.0, float(active_stage_data.get("flow", 0.0)))
						var stage_vacuum_thrust := maxf(0.0, float(active_stage_data.get("vacuum_thrust", 0.0)))
						if remaining_fuel[active_stage] <= 0.000001 or stage_flow <= 0.0 or stage_vacuum_thrust <= 0.0:
							candidate_mass = maxf(1.0, candidate_mass - maxf(0.0, float(active_stage_data.get("dry_mass", 0.0))))
							stage_events.append({"stage_index": active_stage, "time": elapsed, "altitude": candidate_position.length() - body_radius})
							active_stage += 1
							continue
						var step_size := minf(1.0, maximum_burn_time - elapsed)
						step_size = minf(step_size, remaining_fuel[active_stage] / stage_flow)
						if step_size <= 0.000001:
							remaining_fuel[active_stage] = 0.0
							continue
						var radius := maxf(1.0, candidate_position.length())
						var altitude := radius - body_radius
						maximum_altitude_reached = maxf(maximum_altitude_reached, altitude)
						var radial := candidate_position / radius
						var tangent := Vector2(-radial.y, radial.x) * direction_sign
						var pitch_fraction := clampf((maximum_altitude_reached - float(turn_start)) / (float(turn_end) - float(turn_start)), 0.0, 1.0)
						var requested_pitch := lerpf(90.0, float(final_pitch), pow(pitch_fraction, float(exponent)))
						candidate_pitch = move_toward(candidate_pitch, requested_pitch, 0.45 * step_size)
						var pitch := candidate_pitch
						var thrust_direction := radial * sin(deg_to_rad(pitch)) + tangent * cos(deg_to_rad(pitch))
						var density := PlanetarySystem.atmospheric_density(altitude) if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_density(body_name, altitude)
						var temperature := PlanetarySystem.atmospheric_temperature(altitude) if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_temperature(body_name)
						var gas_constant := PlanetarySystem.earth_atmosphere_gas_constant() if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_gas_constant(body_name)
						var pressure_ratio := clampf(density * gas_constant * temperature / 101325.0, 0.0, 1.0)
						var thrust := lerpf(stage_vacuum_thrust, float(active_stage_data.get("sea_level_thrust", stage_vacuum_thrust)), pressure_ratio)
						var propellant_step := stage_flow * step_size
						var midpoint_mass := maxf(1.0, candidate_mass - propellant_step * 0.5)
						var atmosphere_velocity := tangent * rotation_rate * radius
						var relative_velocity := candidate_velocity - atmosphere_velocity
						var relative_speed := relative_velocity.length()
						var drag_acceleration := Vector2.ZERO
						if density > 0.0 and relative_speed > 0.01:
							drag_acceleration = -relative_velocity / relative_speed * (0.5 * density * relative_speed * relative_speed * 0.35 * 0.45 / midpoint_mass)
						var initial_gravity := -radial * mu / (radius * radius)
						var thrust_acceleration := thrust_direction * (thrust / midpoint_mass)
						var half_velocity := candidate_velocity + (initial_gravity + drag_acceleration + thrust_acceleration) * (step_size * 0.5)
						var next_position := candidate_position + half_velocity * step_size
						var next_radius := maxf(1.0, next_position.length())
						var next_altitude := next_radius - body_radius
						var next_radial := next_position / next_radius
						var next_tangent := Vector2(-next_radial.y, next_radial.x) * direction_sign
						var next_density := PlanetarySystem.atmospheric_density(next_altitude) if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_density(body_name, next_altitude)
						var next_temperature := PlanetarySystem.atmospheric_temperature(next_altitude) if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_temperature(body_name)
						var next_gas_constant := PlanetarySystem.earth_atmosphere_gas_constant() if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_gas_constant(body_name)
						var next_pressure_ratio := clampf(next_density * next_gas_constant * next_temperature / 101325.0, 0.0, 1.0)
						var next_thrust := lerpf(stage_vacuum_thrust, float(active_stage_data.get("sea_level_thrust", stage_vacuum_thrust)), next_pressure_ratio)
						var next_relative_velocity := half_velocity - next_tangent * rotation_rate * next_radius
						var next_relative_speed := next_relative_velocity.length()
						var next_drag_acceleration := Vector2.ZERO
						if next_density > 0.0 and next_relative_speed > 0.01:
							next_drag_acceleration = -next_relative_velocity / next_relative_speed * (0.5 * next_density * next_relative_speed * next_relative_speed * 0.35 * 0.45 / midpoint_mass)
						var final_gravity := -next_radial * mu / (next_radius * next_radius)
						var final_thrust_acceleration := thrust_direction * (next_thrust / midpoint_mass)
						candidate_velocity = half_velocity + (final_gravity + next_drag_acceleration + final_thrust_acceleration) * (step_size * 0.5)
						candidate_position = next_position
						candidate_mass = maxf(1.0, candidate_mass - propellant_step)
						remaining_fuel[active_stage] = maxf(0.0, remaining_fuel[active_stage] - propellant_step)
						elapsed += step_size
						if candidate_position.length() <= body_radius:
							collided = true
							break
						if remaining_fuel[active_stage] <= 0.000001:
							candidate_mass = maxf(1.0, candidate_mass - maxf(0.0, float(active_stage_data.get("dry_mass", 0.0))))
							stage_events.append({"stage_index": active_stage, "time": elapsed, "altitude": candidate_position.length() - body_radius})
							active_stage += 1
						var live_orbit := FlightComputer.orbital_state(candidate_position, candidate_velocity, mu)
						var live_apoapsis := float(live_orbit.get("apoapsis", 0.0))
						if bool(live_orbit.get("bound", false)) and live_apoapsis >= body_radius + target_altitude - maxf(1000.0, target_altitude * 0.002) and float(live_orbit.get("radial_speed", 0.0)) > 0.0:
							var live_angular_momentum := absf(candidate_position.cross(candidate_velocity))
							var live_capture_delta_v := absf(sqrt(mu / maxf(1.0, live_apoapsis)) - live_angular_momentum / maxf(1.0, live_apoapsis))
							var live_available_delta_v := FlightComputer._remaining_stage_delta_v(stage_profile, remaining_fuel, active_stage, candidate_mass)
							if live_available_delta_v >= live_capture_delta_v * 1.15:
								break
						if candidate_position.length() - body_radius > target_altitude * 2.5:
							break
						if collided:
							break

						if candidate_velocity.length() > 50000.0:
							break
						if elapsed > maximum_burn_time:
							break
					if collided:
						continue
					var final_orbit := FlightComputer.orbital_state(candidate_position, candidate_velocity, mu)
					if not bool(final_orbit.get("bound", false)):
						continue
					var apoapsis := float(final_orbit.get("apoapsis", 0.0))
					var periapsis := float(final_orbit.get("periapsis", 0.0))
					if not is_finite(apoapsis) or not is_finite(periapsis):
						continue
					var target_radius := body_radius + target_altitude
					var apoapsis_error := absf(apoapsis - target_radius)
					var safe_periapsis := body_radius + minimum_safe_altitude
					var periapsis_penalty := maxf(0.0, safe_periapsis - periapsis) * 2.0
					var angular_momentum := absf(candidate_position.cross(candidate_velocity))
					var apoapsis_speed := angular_momentum / maxf(1.0, apoapsis)
					var circular_speed := sqrt(mu / maxf(1.0, apoapsis))
					var capture_delta_v := absf(circular_speed - apoapsis_speed)
					var available_capture_delta_v := FlightComputer._remaining_stage_delta_v(stage_profile, remaining_fuel, active_stage, candidate_mass)
					if available_capture_delta_v < capture_delta_v * 1.15:
						continue
					var score := apoapsis_error + periapsis_penalty + capture_delta_v * 100.0 + elapsed * 2.0
					if score < best_score:
						best_score = score
						best_plan = {
							"valid": true,
							"turn_start_altitude": float(turn_start),
							"turn_end_altitude": float(turn_end),
							"turn_exponent": float(exponent),
							"final_pitch_deg": float(final_pitch),
							"burnout_time": elapsed,
							"predicted_apoapsis": apoapsis,
							"predicted_periapsis": periapsis,
							"predicted_circularisation_delta_v": capture_delta_v,
							"stage_events": stage_events.duplicate(true),
							"search_candidates": 48,
						"available_capture_delta_v": available_capture_delta_v,
							"search_score": score
						}
	if best_plan.is_empty():
		return {"valid": false, "reason": "No candidate ascent produced a bound orbit with the available stages and propellant."}
	return best_plan


static func manoeuvre_burn_guidance(position: Vector2, velocity: Vector2, prograde_delta_v: float, radial_delta_v: float) -> Dictionary:
	var radius := position.length()
	if radius <= 0.0:
		return {"valid": false}
	var radial := position / radius
	var tangent := Vector2(-radial.y, radial.x)
	if position.cross(velocity) < 0.0:
		tangent = -tangent
	var burn_vector := tangent * prograde_delta_v + radial * radial_delta_v
	return {
		"valid": true,
		"burn_vector": burn_vector,
		"delta_v": burn_vector.length(),
		"direction": burn_vector.normalized() if burn_vector.length() > 0.001 else Vector2.ZERO,
		"prograde": prograde_delta_v,
		"radial": radial_delta_v,
		"angle_from_prograde": atan2(radial_delta_v, prograde_delta_v)
	}

static func hohmann_transfer(origin_radius: float, target_radius: float, mu: float = -1.0) -> Dictionary:
	if mu < 0.0:
		mu = EARTH_MU
	if origin_radius <= 0.0 or target_radius <= 0.0 or is_equal_approx(origin_radius, target_radius):
		return {"valid": false}
	var transfer_axis := (origin_radius + target_radius) * 0.5
	var origin_speed := sqrt(mu / origin_radius)
	var target_speed := sqrt(mu / target_radius)
	var transfer_origin_speed := sqrt(mu * (2.0 / origin_radius - 1.0 / transfer_axis))
	var transfer_target_speed := sqrt(mu * (2.0 / target_radius - 1.0 / transfer_axis))
	var first_burn := absf(transfer_origin_speed - origin_speed)
	var second_burn := absf(target_speed - transfer_target_speed)
	var transfer_time := PI * sqrt(pow(transfer_axis, 3.0) / mu)
	return {
		"valid": true,
		"departure_delta_v": first_burn,
		"arrival_delta_v": second_burn,
		"total_delta_v": first_burn + second_burn,
		"transfer_time": transfer_time,
		"transfer_semi_major_axis": transfer_axis
	}

static func interplanetary_transfer(target_index: int, parking_altitude: float = 200000.0) -> Dictionary:
	if target_index == -1:
		var lunar := hohmann_transfer(EARTH_RADIUS + parking_altitude, EARTH_RADIUS + MOON_ORBIT_RADIUS)
		if not bool(lunar.get("valid", false)):
			return {"valid": false}
		var lunar_transfer_axis := (EARTH_RADIUS + parking_altitude + EARTH_RADIUS + MOON_ORBIT_RADIUS) * 0.5
		var lunar_arrival_speed := sqrt(EARTH_MU * (2.0 / (EARTH_RADIUS + MOON_ORBIT_RADIUS) - 1.0 / lunar_transfer_axis))
		var moon_orbital_speed := sqrt(EARTH_MU / (EARTH_RADIUS + MOON_ORBIT_RADIUS))
		var lunar_arrival_excess := absf(lunar_arrival_speed - moon_orbital_speed)
		var lunar_parking_radius := MOON_RADIUS + 100000.0
		var lunar_circular_speed := sqrt(MOON_MU / lunar_parking_radius)
		var lunar_capture_speed := sqrt(lunar_arrival_excess * lunar_arrival_excess + 2.0 * MOON_MU / lunar_parking_radius)
		var lunar_capture_delta_v := lunar_capture_speed - lunar_circular_speed
		return {
			"valid": true,
			"name": "Moon",
			"departure_delta_v": float(lunar.departure_delta_v),
			"arrival_delta_v": lunar_capture_delta_v,
			"total_delta_v": float(lunar.departure_delta_v) + lunar_capture_delta_v,
			"transfer_time": float(lunar.transfer_time),
			"direction": 1.0,
			"phase_angle": 0.0,
			"arrival_excess_speed": lunar_arrival_excess
		}
	if target_index < 0 or target_index >= PLANET_TARGETS.size():
		return {"valid": false}
	var target: Dictionary = PLANET_TARGETS[target_index]
	var target_radius := float(target.radius)
	var planet_transfer_axis := (EARTH_ORBIT_RADIUS + target_radius) * 0.5
	var earth_speed := sqrt(SUN_MU / EARTH_ORBIT_RADIUS)
	var target_speed := sqrt(SUN_MU / target_radius)
	var transfer_departure_speed := sqrt(SUN_MU * (2.0 / EARTH_ORBIT_RADIUS - 1.0 / planet_transfer_axis))
	var transfer_arrival_speed := sqrt(SUN_MU * (2.0 / target_radius - 1.0 / planet_transfer_axis))
	var departure_excess := absf(transfer_departure_speed - earth_speed)
	var arrival_excess := absf(target_speed - transfer_arrival_speed)
	var target_parking_radius := maxf(float(target.planet_radius) + 200000.0, float(target.planet_radius) * 1.1)
	var target_mu := G * float(target.mass)
	var target_circular_speed := sqrt(target_mu / target_parking_radius)
	var target_capture_speed := sqrt(arrival_excess * arrival_excess + 2.0 * target_mu / target_parking_radius)
	var arrival_capture_delta_v := target_capture_speed - target_circular_speed
	var parking_radius := EARTH_RADIUS + maxf(70000.0, parking_altitude)
	var parking_speed := circular_orbit_speed(parking_radius)
	var escape_speed := sqrt(departure_excess * departure_excess + 2.0 * EARTH_MU / parking_radius)
	var injection_delta_v := escape_speed - parking_speed
	var transfer_time := PI * sqrt(pow(planet_transfer_axis, 3.0) / SUN_MU)
	var target_mean_motion := TAU / (float(target.period_days) * 86400.0)
	var phase_angle := wrapf(PI - target_mean_motion * transfer_time, -PI, PI)
	return {
		"valid": true,
		"name": str(target.name),
		"departure_delta_v": injection_delta_v,
		"arrival_delta_v": arrival_capture_delta_v,
		"total_delta_v": injection_delta_v + arrival_capture_delta_v,
		"transfer_time": transfer_time,
		"departure_excess_speed": departure_excess,
		"arrival_excess_speed": arrival_excess,
		"direction": 1.0 if transfer_departure_speed >= earth_speed else -1.0,
		"phase_angle": phase_angle,
		"transfer_semi_major_axis": planet_transfer_axis
	}

static func departure_wait_time(target_index: int, current_time: float, parking_position: Vector2 = Vector2.ZERO) -> float:
	if _is_satellite_target(target_index):
		target_index = int(_satellite_target_data(target_index).get("host_target_index", -1))
	if target_index == -1:
		if parking_position.length() <= EARTH_RADIUS:
			return 0.0
		var lunar_window_transfer := hohmann_transfer(parking_position.length(), EARTH_RADIUS + MOON_ORBIT_RADIUS)
		var lunar_rate := TAU / (27.321661 * 86400.0)
		var parking_rate := sqrt(EARTH_MU / pow(parking_position.length(), 3.0))
		var lunar_current_phase := wrapf(lunar_rate * current_time - parking_position.angle(), -PI, PI)
		var lunar_desired_phase := wrapf(PI - lunar_rate * float(lunar_window_transfer.get("transfer_time", 0.0)), -PI, PI)
		var lunar_relative_rate := lunar_rate - parking_rate
		var lunar_phase_difference := wrapf(lunar_desired_phase - lunar_current_phase, -PI, PI)
		var lunar_wait := lunar_phase_difference / lunar_relative_rate
		return fposmod(lunar_wait, TAU / absf(lunar_relative_rate))
	if target_index < 0 or target_index >= PLANET_TARGETS.size():
		return 0.0
	var target: Dictionary = PLANET_TARGETS[target_index]
	var earth_rate := TAU / EARTH_ORBIT_PERIOD
	var target_rate := TAU / (float(target.period_days) * 86400.0)
	var relative_rate := target_rate - earth_rate
	if absf(relative_rate) < 0.000000000001:
		return 0.0
	var earth_angle := earth_rate * current_time
	var target_angle := target_rate * current_time
	var current_phase := wrapf(target_angle - earth_angle, -PI, PI)
	var planetary_window_transfer := interplanetary_transfer(target_index)
	var desired_phase := float(planetary_window_transfer.get("phase_angle", 0.0))
	var phase_difference := wrapf(desired_phase - current_phase, -PI, PI)
	var wait := phase_difference / relative_rate
	var synodic_period := TAU / absf(relative_rate)
	return fposmod(wait, synodic_period)

static func departure_periapsis_direction(target_index: int, current_time: float, parking_radius: float) -> Vector2:
	if _is_satellite_target(target_index):
		target_index = int(_satellite_target_data(target_index).get("host_target_index", -1))
	if target_index == -1:
		var transfer := hohmann_transfer(parking_radius, EARTH_RADIUS + MOON_ORBIT_RADIUS)
		var moon_rate := TAU / (27.321661 * 86400.0)
		var arrival_angle := moon_rate * (current_time + float(transfer.get("transfer_time", 0.0)))
		return -Vector2(cos(arrival_angle), sin(arrival_angle))
	if target_index < 0 or target_index >= PLANET_TARGETS.size():
		return Vector2.ZERO
	var transfer_data := interplanetary_transfer(target_index, parking_radius - EARTH_RADIUS)
	var direction_sign := float(transfer_data.get("direction", 1.0))
	var excess_speed := float(transfer_data.get("departure_excess_speed", 0.0))
	var eccentricity := 1.0 + parking_radius * excess_speed * excess_speed / EARTH_MU
	var bend_angle := atan(1.0 / sqrt(maxf(0.000001, eccentricity * eccentricity - 1.0)))
	var earth_rate := TAU / EARTH_ORBIT_PERIOD
	var earth_angle := earth_rate * current_time
	var earth_tangent := Vector2(-sin(earth_angle), cos(earth_angle))
	var asymptote_direction := earth_tangent * direction_sign
	var periapsis_tangent := asymptote_direction.rotated(direction_sign * bend_angle)
	return periapsis_tangent.rotated(-direction_sign * PI * 0.5).normalized()


static func parking_orbit_recovery_plan(position: Vector2, velocity: Vector2, body_mu: float, body_radius: float, body_soi: float, body_name: String, requested_altitude: float = 200000.0) -> Dictionary:
	if body_mu <= 0.0 or body_radius <= 0.0 or position.length() <= 0.0 or body_name.is_empty():
		return {"valid": false, "reason": "Invalid current-body state."}
	var minimum_altitude := minimum_safe_orbit_altitude(body_name, body_radius)
	var maximum_altitude := maximum_stable_orbit_altitude(body_radius, body_soi)
	var current_radius := position.length()
	if maximum_altitude <= minimum_altitude:
		return {"valid": false, "reason": "The current body has no safe parking-orbit band."}
	if current_radius <= body_radius or current_radius >= body_soi:
		return {"valid": false, "reason": "The spacecraft is outside the body's physical sphere of influence."}
	var orbit_margin := orbit_radius_tolerance(body_radius + maximum_altitude)
	var minimum_target_altitude := minimum_altitude + orbit_radius_tolerance(body_radius + minimum_altitude)
	var maximum_target_altitude := maximum_altitude - orbit_margin
	if maximum_target_altitude <= minimum_target_altitude:
		return {"valid": false, "reason": "The current body has no parking-orbit band with adequate safety margins."}
	var target_altitude := clampf(requested_altitude, minimum_target_altitude, maximum_target_altitude)
	var target_radius := body_radius + target_altitude
	var burn := target_radius_burn(position, velocity, target_radius, body_mu)
	if not bool(burn.get("valid", false)):
		return {"valid": false, "reason": "No bound recovery orbit can be created from the current state."}
	var recovered_orbit := orbital_state(position, Vector2(burn.get("desired_velocity", velocity)), body_mu)
	var periapsis := float(recovered_orbit.get("periapsis", 0.0))
	var apoapsis := float(recovered_orbit.get("apoapsis", INF))
	var lower_safe_radius := body_radius + minimum_altitude
	var upper_safe_radius := body_radius + maximum_altitude
	var atmospheric_floor := body_radius + maxf(1000.0, PlanetarySystem.planetary_atmosphere_height(body_name))
	var staged_from_high_orbit := current_radius > upper_safe_radius and periapsis > lower_safe_radius and absf(apoapsis - current_radius) <= orbit_radius_tolerance(current_radius)
	var staged_from_low_orbit := current_radius < lower_safe_radius and current_radius > atmospheric_floor and apoapsis < upper_safe_radius and absf(apoapsis - target_radius) <= orbit_radius_tolerance(target_radius)
	var already_safe := periapsis > lower_safe_radius and apoapsis < upper_safe_radius
	if not bool(recovered_orbit.get("bound", false)) or not (already_safe or staged_from_high_orbit or staged_from_low_orbit):
		return {"valid": false, "reason": "No safe direct or staged recovery orbit can be created from the current state."}
	return {
		"valid": true,
		"staged": not already_safe,
		"burn_vector": Vector2(burn.get("burn_vector", Vector2.ZERO)),
		"desired_velocity": Vector2(burn.get("desired_velocity", velocity)),
		"delta_v": float(burn.get("delta_v", INF)),
		"target_altitude": target_altitude,
		"target_radius": target_radius,
		"periapsis": periapsis,
		"apoapsis": apoapsis
	}


static func arrival_capture_burn(position: Vector2, velocity: Vector2, body_mu: float, body_radius: float, target_altitude: float = 100000.0, minimum_safe_altitude: float = 1000.0) -> Dictionary:
	var radius := position.length()
	var target_radius := body_radius + maxf(minimum_safe_altitude, target_altitude)
	if body_mu <= 0.0 or radius <= body_radius + minimum_safe_altitude:
		return {"valid": false, "reason": "Encounter is below the minimum safe altitude."}
	if radius < target_radius:
		if target_radius - radius > orbit_radius_tolerance(target_radius):
			return {"valid": false, "reason": "Encounter is below the requested target-orbit radius."}
		target_radius = radius
	var capture := target_radius_burn(position, velocity, target_radius, body_mu)
	if not bool(capture.get("valid", false)):
		return {"valid": false, "reason": "Capture burn does not produce a bound orbit."}
	if float(capture.get("periapsis", 0.0)) < target_radius * 0.999:
		return {"valid": false, "reason": "Capture periapsis is below the requested orbit radius."}
	var transfer_axis := (radius + target_radius) * 0.5
	var transfer_speed_at_periapsis := sqrt(body_mu * (2.0 / target_radius - 1.0 / transfer_axis))
	var circular_speed := sqrt(body_mu / target_radius)
	var circularisation_delta_v := absf(circular_speed - transfer_speed_at_periapsis)
	var burn_vector: Vector2 = capture.burn_vector
	var desired_velocity: Vector2 = capture.desired_velocity
	return {
		"valid": true,
		"burn_vector": burn_vector,
		"delta_v": burn_vector.length(),
		"desired_velocity": desired_velocity,
		"periapsis": float(capture.periapsis),
		"apoapsis": float(capture.apoapsis),
		"safe_periapsis": target_radius,
		"target_radius": target_radius,
		"circularisation_delta_v": circularisation_delta_v,
		"total_delta_v": burn_vector.length() + circularisation_delta_v
	}

static func available_delta_v(design: Dictionary, active_stage_index: int = 0, active_fuel: float = -1.0) -> float:
	var stages: Array = design.get("stages", [])
	if stages.is_empty():
		return 0.0
	var stage_start := clampi(active_stage_index, 0, stages.size() - 1)
	var mass := float(design.get("payload_mass", 0.0))
	for i in range(stage_start, stages.size()):
		var stage: Dictionary = stages[i]
		var stage_fuel := float(stage.get("fuel_capacity", 0.0))
		if i == stage_start and active_fuel >= 0.0:
			stage_fuel = minf(stage_fuel, active_fuel)
		mass += float(stage.get("dry_mass", 0.0)) + stage_fuel
	var delta_v := 0.0
	for i in range(stage_start, stages.size()):
		var stage: Dictionary = stages[i]
		var stage_fuel := float(stage.get("fuel_capacity", 0.0))
		if i == stage_start and active_fuel >= 0.0:
			stage_fuel = minf(stage_fuel, active_fuel)
		var dry_mass := float(stage.get("dry_mass", 0.0))
		var flow := float(stage.get("flow", 0.0))
		var thrust := float(stage.get("vacuum_thrust", 0.0))
		var final_mass := mass - stage_fuel
		if stage_fuel > 0.0 and flow > 0.0 and thrust > 0.0 and final_mass > 0.0:
			delta_v += thrust / flow * log(mass / final_mass)
		mass = final_mass - dry_mass
	return delta_v


static func _simulated_target_state(target_index: int, time_seconds: float, body_states: Dictionary = {}) -> Dictionary:
	if not _is_valid_target_index(target_index):
		return {}
	var states := body_states if not body_states.is_empty() else PlanetarySystem.gravity_body_states(time_seconds)
	var target_name := target_body_name(target_index)
	for body_variant in states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		if str(body.get("name", "")) == target_name:
			return body.duplicate()
	return {}


static func _segment_intersects_circle(start: Vector2, finish: Vector2, center: Vector2, radius: float) -> bool:
	var segment := finish - start
	var length_squared := segment.length_squared()
	var fraction := 0.0
	if length_squared > 0.0:
		fraction = clampf((center - start).dot(segment) / length_squared, 0.0, 1.0)
	var closest := start + segment * fraction
	return closest.distance_squared_to(center) <= radius * radius


static func _segment_intersects_circle_precise(start: PackedFloat64Array, finish: PackedFloat64Array, center: PackedFloat64Array, radius: float) -> bool:
	if start.size() < 2 or finish.size() < 2 or center.size() < 2:
		return false
	var segment_x: float = finish[0] - start[0]
	var segment_y: float = finish[1] - start[1]
	var length_squared := segment_x * segment_x + segment_y * segment_y
	var fraction := 0.0
	if length_squared > 0.0:
		fraction = clampf(((center[0] - start[0]) * segment_x + (center[1] - start[1]) * segment_y) / length_squared, 0.0, 1.0)
	var closest_x := start[0] + segment_x * fraction
	var closest_y := start[1] + segment_y * fraction
	var offset_x := closest_x - center[0]
	var offset_y := closest_y - center[1]
	return offset_x * offset_x + offset_y * offset_y <= radius * radius


static func simulated_transfer_search(start_position: Vector2, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, coarse_search: bool = false, target_orbit_altitude: float = 100000.0) -> Dictionary:
	return simulated_transfer_search_precise(PackedFloat64Array([start_position.x, start_position.y]), start_velocity, start_time, target_index, maximum_delta_v, speed_priority, coarse_search, target_orbit_altitude)


static func simulated_transfer_search_precise(start_position_components: PackedFloat64Array, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, coarse_search: bool = false, target_orbit_altitude: float = 100000.0, refinement_center: Dictionary = {}) -> Dictionary:
	if start_position_components.size() < 2 or not _is_valid_target_index(target_index) or maximum_delta_v <= 0.0:
		return {"valid": false, "reason": "Invalid target, position or manoeuvre capability."}
	var initial_target := _simulated_target_state(target_index, start_time)
	if initial_target.is_empty():
		return {"valid": false, "reason": "Destination state unavailable."}
	var initial_target_components: PackedFloat64Array = initial_target.position_components
	if target_index == -1:
		var start_radius_squared := start_position_components[0] * start_position_components[0] + start_position_components[1] * start_position_components[1]
		var target_radius_squared := initial_target_components[0] * initial_target_components[0] + initial_target_components[1] * initial_target_components[1]
		var start_radius := sqrt(start_radius_squared)
		var target_radius := sqrt(target_radius_squared)
		if start_radius > PlanetarySystem.EARTH_RADIUS and start_radius < PlanetarySystem.EARTH_SOI_RADIUS * 0.1 and target_radius > start_radius * 10.0:
			var current_speed := start_velocity.length()
			var earth_mu := G * PlanetarySystem.EARTH_MASS
			var current_specific_energy := 0.5 * current_speed * current_speed - earth_mu / start_radius
			var required_specific_energy := -earth_mu / target_radius
			var required_speed_squared := maxf(0.0, current_speed * current_speed + 2.0 * (required_specific_energy - current_specific_energy))
			var minimum_departure_delta_v := maxf(0.0, sqrt(required_speed_squared) - current_speed)
			if maximum_delta_v < minimum_departure_delta_v - 500.0:
				return {
					"valid": false,
					"reason": "Transfer budget is below the minimum Earth-departure energy requirement.",
					"minimum_departure_delta_v": minimum_departure_delta_v,
					"search_candidates": 0
				}
	if target_index == -2:
		var local_relative_position := Vector2(start_position_components[0] - initial_target_components[0], start_position_components[1] - initial_target_components[1])
		var local_relative_velocity: Vector2 = start_velocity - Vector2(initial_target.velocity)
		var local_orbit := orbital_state(local_relative_position, local_relative_velocity, G * float(initial_target.mass))
		var local_target_radius := float(initial_target.radius) + maxf(minimum_safe_orbit_altitude("Earth", float(initial_target.radius)), target_orbit_altitude)
		var local_tolerance := orbit_radius_tolerance(local_target_radius)
		if bool(local_orbit.get("bound", false)) and float(local_orbit.get("periapsis", 0.0)) > float(initial_target.radius) + minimum_safe_orbit_altitude("Earth", float(initial_target.radius)) and absf(float(local_orbit.get("periapsis", 0.0)) - local_target_radius) <= local_tolerance and absf(float(local_orbit.get("apoapsis", INF)) - local_target_radius) <= local_tolerance:
			return {
				"valid": true,
				"departure_delta_v": 0.0,
				"departure_direction": Vector2.ZERO,
				"capture_delta_v": 0.0,
				"capture_direction": Vector2.ZERO,
				"total_delta_v": 0.0,
				"transfer_time": 0.0,
				"closest_approach": local_relative_position.length(),
				"arrival_speed": local_relative_velocity.length(),
				"target_position": initial_target_components.duplicate(),
				"trajectory": PackedVector2Array([Vector2(start_position_components[0], start_position_components[1])]),
				"target_soi": float(initial_target.get("soi", 0.0)),
				"simulated_steps": 0,
				"search_candidates": 1
			}
	var initial_dx: float = start_position_components[0] - initial_target_components[0]
	var initial_dy: float = start_position_components[1] - initial_target_components[1]
	var initial_distance := sqrt(initial_dx * initial_dx + initial_dy * initial_dy)
	var rough_speed := maxf(1500.0, minf(18000.0, start_velocity.length() + 5000.0))
	var nominal_time := clampf(maxf(initial_distance / rough_speed, 3.0 * 86400.0 if target_index == -1 else 0.0), 3600.0, 30.0 * 365.25 * 86400.0)
	var durations := [nominal_time * 0.75, nominal_time * 1.25, nominal_time * 2.5]
	if target_index == -1 and not coarse_search:
		durations = [nominal_time * 0.75, nominal_time * 1.25, nominal_time * 1.65, nominal_time * 2.5]
	var magnitudes := [0.0, maximum_delta_v * 0.25, maximum_delta_v * 0.5, maximum_delta_v * 0.75, maximum_delta_v] if coarse_search else [0.0, maximum_delta_v * 0.1, maximum_delta_v * 0.2, maximum_delta_v * 0.2133, maximum_delta_v * 0.25, maximum_delta_v * 0.3, maximum_delta_v * 0.35, maximum_delta_v * 0.4, maximum_delta_v * 0.5, maximum_delta_v * 0.65, maximum_delta_v * 0.8, maximum_delta_v]
	var direction_count := 12 if coarse_search else 24
	if not refinement_center.is_empty():
		var center_time := maxf(3600.0, float(refinement_center.get("transfer_time", nominal_time)))
		var center_delta_v := clampf(float(refinement_center.get("departure_delta_v", 0.0)), 0.0, maximum_delta_v)
		var delta_v_step := maxf(25.0, minf(maximum_delta_v * 0.1, maxf(250.0, center_delta_v * 0.1)))
		durations = [maxf(3600.0, center_time * 0.9), center_time, center_time * 1.1]
		magnitudes = [maxf(0.0, center_delta_v - delta_v_step), center_delta_v, minf(maximum_delta_v, center_delta_v + delta_v_step)]
		direction_count = 9
	var best_score := INF
	var best_plan: Dictionary = {}
	var rejected_collisions := 0
	var rejected_soi := 0
	var rejected_capture := 0
	var rejected_delta_v := 0
	var first_capture_failure := ""
	var fuel_weight := 1.0 - clampf(speed_priority, 0.0, 1.0)
	var time_weight := 1.0 - fuel_weight
	var maximum_flight_duration := 0.0
	for duration_candidate in durations:
		maximum_flight_duration = maxf(maximum_flight_duration, float(duration_candidate))
	for duration_value in durations:
		var flight_duration: float = float(duration_value)
		var minimum_steps := 360 if coarse_search else 720
		var maximum_steps := 1200 if coarse_search else 2400
		var integration_steps := clampi(int(ceil(flight_duration / 21600.0)), minimum_steps, maximum_steps)
		var step_size := flight_duration / float(integration_steps)
		var gravity_states: Array[Dictionary] = []
		var target_states: Array[Dictionary] = []
		for step_index in range(integration_steps + 1):
			var sample_time := start_time + float(step_index) * step_size
			var sample_states: Dictionary = PlanetarySystem.gravity_body_states(sample_time)
			gravity_states.append(sample_states)
			target_states.append(_simulated_target_state(target_index, sample_time, sample_states))
		for direction_index in range(direction_count):
			var angle := TAU * float(direction_index) / float(direction_count)
			if not refinement_center.is_empty():
				var center_direction: Vector2 = refinement_center.get("departure_direction", Vector2.RIGHT)
				angle = center_direction.angle() + deg_to_rad(float(direction_index - 4) * 5.0)
			var burn_direction := Vector2(cos(angle), sin(angle))
			for magnitude_value in magnitudes:
				var departure_delta_v: float = float(magnitude_value)
				var position := start_position_components.duplicate()
				var velocity := start_velocity + burn_direction * departure_delta_v
				var closest_distance := INF
				var closest_relative_position := Vector2.ZERO
				var closest_relative_velocity := Vector2.ZERO
				var closest_target_position := PackedFloat64Array()
				var closest_time := flight_duration
				var closest_trajectory_index := 0
				var candidate_trajectory := PackedVector2Array([Vector2(position[0], position[1])])
				var collided := false
				for step_index in range(integration_steps):
					var initial_acceleration := PlanetarySystem.gravity_acceleration_from_precise_states(position, gravity_states[step_index])
					var previous_velocity := velocity
					var half_velocity := velocity + initial_acceleration * (step_size * 0.5)
					var next_position := PackedFloat64Array([
						position[0] + half_velocity.x * step_size,
						position[1] + half_velocity.y * step_size
					])
					var final_acceleration := PlanetarySystem.gravity_acceleration_from_precise_states(next_position, gravity_states[step_index + 1])
					velocity = half_velocity + final_acceleration * (step_size * 0.5)
					var previous_position := position
					position = next_position
					candidate_trajectory.append(Vector2(position[0], position[1]))
					if _segment_intersects_circle_precise(previous_position, position, PackedFloat64Array([0.0, 0.0]), EARTH_RADIUS):
						collided = true
						break
					var bodies: Array = gravity_states[step_index + 1].get("bodies", [])
					for body in bodies:
						var body_position: Vector2 = body.get("position", Vector2.ZERO)
						var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
						if _segment_intersects_circle_precise(previous_position, position, body_components, float(body.get("radius", 0.0))):
							collided = true
							break
					if collided:
						break
					var previous_target_state: Dictionary = target_states[step_index]
					var target_state: Dictionary = target_states[step_index + 1]
					var previous_target_position: PackedFloat64Array = previous_target_state.position_components
					var target_position: PackedFloat64Array = target_state.position_components
					var relative_start_x: float = previous_position[0] - previous_target_position[0]
					var relative_start_y: float = previous_position[1] - previous_target_position[1]
					var relative_end_x: float = position[0] - target_position[0]
					var relative_end_y: float = position[1] - target_position[1]
					var relative_start_velocity: Vector2 = previous_velocity - Vector2(previous_target_state.velocity)
					var relative_end_velocity: Vector2 = velocity - Vector2(target_state.velocity)
					var segment_closest_distance := INF
					var closest_fraction := 0.0
					var closest_relative_x := relative_start_x
					var closest_relative_y := relative_start_y
					var interpolated_relative_velocity := relative_start_velocity
					for refinement_sample in range(9):
						var fraction := float(refinement_sample) / 8.0
						var fraction_squared := fraction * fraction
						var fraction_cubed := fraction_squared * fraction
						var h00 := 2.0 * fraction_cubed - 3.0 * fraction_squared + 1.0
						var h10 := fraction_cubed - 2.0 * fraction_squared + fraction
						var h01 := -2.0 * fraction_cubed + 3.0 * fraction_squared
						var h11 := fraction_cubed - fraction_squared
						var sample_x := h00 * relative_start_x + h10 * step_size * relative_start_velocity.x + h01 * relative_end_x + h11 * step_size * relative_end_velocity.x
						var sample_y := h00 * relative_start_y + h10 * step_size * relative_start_velocity.y + h01 * relative_end_y + h11 * step_size * relative_end_velocity.y
						var sample_distance := sqrt(sample_x * sample_x + sample_y * sample_y)
						if sample_distance >= segment_closest_distance:
							continue
						segment_closest_distance = sample_distance
						closest_fraction = fraction
						closest_relative_x = sample_x
						closest_relative_y = sample_y
						var dh00 := 6.0 * fraction_squared - 6.0 * fraction
						var dh10 := 3.0 * fraction_squared - 4.0 * fraction + 1.0
						var dh01 := -6.0 * fraction_squared + 6.0 * fraction
						var dh11 := 3.0 * fraction_squared - 2.0 * fraction
						interpolated_relative_velocity = Vector2(
							(dh00 * relative_start_x + dh01 * relative_end_x) / step_size + dh10 * relative_start_velocity.x + dh11 * relative_end_velocity.x,
							(dh00 * relative_start_y + dh01 * relative_end_y) / step_size + dh10 * relative_start_velocity.y + dh11 * relative_end_velocity.y
						)
					var distance_squared := segment_closest_distance * segment_closest_distance
					if distance_squared < closest_distance * closest_distance:
						closest_distance = segment_closest_distance
						closest_relative_position = Vector2(closest_relative_x, closest_relative_y)
						closest_relative_velocity = interpolated_relative_velocity
						closest_target_position = PackedFloat64Array([
							lerpf(previous_target_position[0], target_position[0], closest_fraction),
							lerpf(previous_target_position[1], target_position[1], closest_fraction)
						])
						closest_time = (float(step_index) + closest_fraction) * step_size
						closest_trajectory_index = candidate_trajectory.size() - 1
				if collided:
					rejected_collisions += 1
					continue
				var target_soi := float(initial_target.soi)
				if closest_distance > target_soi:
					rejected_soi += 1
					continue
				var target_mu := G * float(initial_target.mass)
				var target_safe_altitude := minimum_safe_orbit_altitude(str(initial_target.get("name", "")), float(initial_target.radius))
				var capture := arrival_capture_burn(closest_relative_position, closest_relative_velocity, target_mu, float(initial_target.radius), target_orbit_altitude, target_safe_altitude)
				if not bool(capture.get("valid", false)):
					rejected_capture += 1
					if first_capture_failure.is_empty():
						first_capture_failure = str(capture.get("reason", "Unspecified capture rejection"))
					continue
				var capture_delta_v := float(capture.get("total_delta_v", INF))
				var total_delta_v := departure_delta_v + capture_delta_v
				if total_delta_v > maximum_delta_v:
					rejected_delta_v += 1
					continue
				var fuel_cost := total_delta_v / maxf(1.0, maximum_delta_v)
				var time_cost := closest_time / maxf(1.0, maximum_flight_duration)
				var candidate_score := fuel_cost * fuel_weight + time_cost * time_weight
				if candidate_score >= best_score:
					continue
				best_score = candidate_score
				var arrival_trajectory := PackedVector2Array()
				for trajectory_index in range(closest_trajectory_index + 1):
					arrival_trajectory.append(candidate_trajectory[trajectory_index])
				best_plan = {
					"valid": true,
					"departure_delta_v": departure_delta_v,
					"departure_direction": burn_direction,
					"capture_delta_v": capture_delta_v,
					"capture_direction": Vector2(capture.get("burn_vector", Vector2.ZERO)).normalized(),
					"capture_periapsis": float(capture.get("periapsis", 0.0)),
					"capture_apoapsis": float(capture.get("apoapsis", 0.0)),
					"arrival_relative_position": closest_relative_position,
					"arrival_relative_velocity": closest_relative_velocity,
					"total_delta_v": total_delta_v,
					"transfer_time": closest_time,
					"closest_approach": closest_distance,
					"arrival_speed": closest_relative_velocity.length(),
					"target_position": closest_target_position,
					"trajectory": arrival_trajectory,
					"target_soi": target_soi,
					"simulated_steps": integration_steps,
					"search_candidates": direction_count * magnitudes.size() * durations.size(),
					"search_score": candidate_score
				}
	if best_plan.is_empty():
		return {
			"valid": false,
			"reason": "No feasible candidate. Rejected: collision=%d, outside_soi=%d, unsafe_capture=%d, delta_v=%d. First capture rejection: %s" % [rejected_collisions, rejected_soi, rejected_capture, rejected_delta_v, first_capture_failure],
			"search_candidates": direction_count * magnitudes.size() * durations.size()
		}
	if not coarse_search and refinement_center.is_empty():
		var refined_plan := simulated_transfer_search_precise(start_position_components, start_velocity, start_time, target_index, maximum_delta_v, speed_priority, false, target_orbit_altitude, best_plan)
		if bool(refined_plan.get("valid", false)) and float(refined_plan.get("search_score", INF)) < float(best_plan.get("search_score", INF)):
			refined_plan["search_candidates"] = int(best_plan.get("search_candidates", 0)) + int(refined_plan.get("search_candidates", 0))
			return refined_plan
	return best_plan


static func _propagate_wait_state(start_position_components: PackedFloat64Array, start_velocity: Vector2, start_time: float, wait_seconds: float) -> Dictionary:
	if start_position_components.size() < 2 or wait_seconds < 0.0:
		return {"valid": false, "reason": "Invalid departure state or wait duration."}
	var position := start_position_components.duplicate()
	var velocity := start_velocity
	var elapsed := 0.0
	var initial_states: Dictionary = PlanetarySystem.gravity_body_states(start_time)
	var maximum_step := 1800.0
	var nearest_distance := INF
	for body_variant in initial_states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		var body_position: Vector2 = body.get("position", Vector2.ZERO)
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var dx: float = position[0] - body_components[0]
		var dy: float = position[1] - body_components[1]
		var distance := sqrt(dx * dx + dy * dy)
		if distance > float(body.get("soi", 0.0)) or distance >= nearest_distance:
			continue
		nearest_distance = distance
		var relative_position := Vector2(dx, dy)
		var relative_velocity := velocity - Vector2(body.get("velocity", Vector2.ZERO))
		var orbit := orbital_state(relative_position, relative_velocity, G * float(body.get("mass", 0.0)))
		if bool(orbit.get("bound", false)) and float(orbit.get("semi_major_axis", 0.0)) > 0.0:
			var period := TAU * sqrt(pow(float(orbit.semi_major_axis), 3.0) / (G * float(body.get("mass", 0.0))))
			maximum_step = clampf(period / 48.0, 5.0, 1800.0)
	while elapsed < wait_seconds:
		var step_size := minf(maximum_step, wait_seconds - elapsed)
		var step_initial_states: Dictionary = PlanetarySystem.gravity_body_states(start_time + elapsed)
		var final_states: Dictionary = PlanetarySystem.gravity_body_states(start_time + elapsed + step_size)
		var initial_acceleration: Vector2 = PlanetarySystem.gravity_acceleration_from_precise_states(position, step_initial_states)
		var half_velocity := velocity + initial_acceleration * (step_size * 0.5)
		var next_position := PackedFloat64Array([
			position[0] + half_velocity.x * step_size,
			position[1] + half_velocity.y * step_size
		])
		var final_acceleration: Vector2 = PlanetarySystem.gravity_acceleration_from_precise_states(next_position, final_states)
		velocity = half_velocity + final_acceleration * (step_size * 0.5)
		for body_variant in final_states.get("surface_bodies", []):
			var body: Dictionary = body_variant
			var body_position: Vector2 = body.get("position", Vector2.ZERO)
			var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
			if _segment_intersects_circle_precise(position, next_position, body_components, float(body.get("radius", 0.0))):
				return {"valid": false, "reason": "The waiting orbit intersects %s." % str(body.get("name", "a celestial body"))}
		position = next_position
		elapsed += step_size
	return {"valid": true, "position_components": position, "velocity": velocity}


static func _has_safe_parking_orbit_at(position_components: PackedFloat64Array, velocity: Vector2, time_seconds: float, body_name: String) -> bool:
	if position_components.size() < 2 or body_name.is_empty():
		return false
	var states: Dictionary = PlanetarySystem.gravity_body_states(time_seconds)
	for body_variant in states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		if str(body.get("name", "")) != body_name:
			continue
		var body_position: Vector2 = body.get("position", Vector2.ZERO)
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var relative_position := Vector2(position_components[0] - body_components[0], position_components[1] - body_components[1])
		if relative_position.length() > float(body.get("soi", 0.0)):
			return false
		var relative_velocity := velocity - Vector2(body.get("velocity", Vector2.ZERO))
		var radius := float(body.get("radius", 0.0))
		var orbit := orbital_state(relative_position, relative_velocity, G * float(body.get("mass", 0.0)))
		var minimum_altitude := minimum_safe_orbit_altitude(body_name, radius)
		var maximum_altitude := maximum_stable_orbit_altitude(radius, float(body.get("soi", 0.0)))
		return bool(orbit.get("bound", false)) and float(orbit.get("periapsis", 0.0)) > radius + minimum_altitude and float(orbit.get("apoapsis", INF)) < radius + maximum_altitude
	return false


static func scan_launch_windows(start_position: Vector2, start_velocity: Vector2, start_time: float, target_index: int, maximum_delta_v: float, speed_priority: float = 0.0, scan_days: int = 540, interval_days: int = 30, target_orbit_altitude: float = 100000.0, start_position_components: PackedFloat64Array = PackedFloat64Array()) -> Dictionary:
	if not _is_valid_target_index(target_index) or maximum_delta_v <= 0.0 or scan_days <= 0 or interval_days <= 0:
		return {"valid": false, "reason": "Select a valid destination and provide a positive manoeuvre budget and scan interval."}
	var initial_position := start_position_components if start_position_components.size() >= 2 else PackedFloat64Array([start_position.x, start_position.y])
	var initial_states: Dictionary = PlanetarySystem.gravity_body_states(start_time)
	var nearest_body: Dictionary = {}
	var nearest_distance := INF
	for body_variant in initial_states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		var body_position: Vector2 = body.get("position", Vector2.ZERO)
		var body_components: PackedFloat64Array = body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var dx: float = initial_position[0] - body_components[0]
		var dy: float = initial_position[1] - body_components[1]
		var distance := sqrt(dx * dx + dy * dy)
		if distance <= float(body.get("soi", 0.0)) and distance < nearest_distance:
			nearest_body = body
			nearest_distance = distance
	if not nearest_body.is_empty():
		if str(nearest_body.get("name", "")) == target_body_name(target_index):
			return {"valid": false, "reason": "The selected destination is the current local body; use local orbit planning instead of a departure window."}
		var body_position: Vector2 = nearest_body.get("position", Vector2.ZERO)
		var body_velocity: Vector2 = nearest_body.get("velocity", Vector2.ZERO)
		var body_components: PackedFloat64Array = nearest_body.get("position_components", PackedFloat64Array([body_position.x, body_position.y]))
		var relative_position := Vector2(initial_position[0] - body_components[0], initial_position[1] - body_components[1])
		var relative_velocity := start_velocity - body_velocity
		var body_radius := float(nearest_body.get("radius", 0.0))
		var safe_altitude := minimum_safe_orbit_altitude(str(nearest_body.get("name", "")), body_radius)
		var orbit := orbital_state(relative_position, relative_velocity, G * float(nearest_body.get("mass", 0.0)))
		var maximum_altitude := maximum_stable_orbit_altitude(body_radius, float(nearest_body.get("soi", 0.0)))
		if not bool(orbit.get("bound", false)) or float(orbit.get("periapsis", 0.0)) <= body_radius + safe_altitude or float(orbit.get("apoapsis", INF)) >= body_radius + maximum_altitude:
			return {"valid": false, "reason": "A safe, stable parking orbit around the current body is required before scanning departure windows."}
	var parking_body_name := str(nearest_body.get("name", ""))
	var best_window: Dictionary = {}
	var best_score := INF
	var dates_checked := 0
	var coarse_windows: Array[Dictionary] = []
	var samples := maxi(2, int(ceil(float(scan_days) / float(interval_days))) + 1)
	var propagated_position := initial_position.duplicate()
	var propagated_velocity := start_velocity
	var propagated_days := 0.0
	for sample_index in range(samples):
		var wait_days := float(mini(scan_days, sample_index * interval_days))
		var wait_seconds := wait_days * 86400.0
		var future_state := _propagate_wait_state(propagated_position, propagated_velocity, start_time + propagated_days * 86400.0, (wait_days - propagated_days) * 86400.0)
		dates_checked += 1
		if not bool(future_state.get("valid", false)):
			continue
		if not parking_body_name.is_empty() and not _has_safe_parking_orbit_at(future_state.position_components, future_state.velocity, start_time + wait_seconds, parking_body_name):
			continue
		propagated_position = future_state.position_components
		propagated_velocity = future_state.velocity
		propagated_days = wait_days
		var future_components: PackedFloat64Array = future_state.position_components
		var future_position := Vector2(future_components[0], future_components[1])
		var plan := simulated_transfer_search_precise(future_components, future_state.velocity, start_time + wait_seconds, target_index, maximum_delta_v, speed_priority, true, target_orbit_altitude)
		if not bool(plan.get("valid", false)):
			continue
		plan["departure_wait_days"] = wait_days
		plan["departure_time_seconds"] = start_time + wait_days * 86400.0
		plan["planned_at_time"] = start_time + wait_days * 86400.0
		plan["planned_position"] = future_position
		plan["planned_position_precise"] = future_components
		plan["planned_velocity"] = future_state.velocity
		coarse_windows.append(plan)
		var score := float(plan.get("total_delta_v", INF)) / maxf(1.0, maximum_delta_v) * (1.0 - clampf(speed_priority, 0.0, 1.0)) + float(plan.get("transfer_time", 0.0)) / (30.0 * 365.25 * 86400.0) * clampf(speed_priority, 0.0, 1.0)
		if score < best_score:
			best_score = score
			best_window = plan
	if best_window.is_empty():
		return {"valid": false, "reason": "No propagated departure date produced a feasible transfer within the available delta-v.", "dates_checked": dates_checked}
	var coarse_best_day := float(best_window.departure_wait_days)
	var refinement_seed: Dictionary = best_window.duplicate(true)
	var refinement_spacing := maxf(1.0, float(interval_days) / 4.0)
	for refinement_index in range(-2, 3):
		var wait_days := clampf(coarse_best_day + float(refinement_index) * refinement_spacing, 0.0, float(scan_days))
		if absf(wait_days - coarse_best_day) < 0.01:
			continue
		if wait_days < coarse_best_day:
			continue
		var wait_seconds := (wait_days - coarse_best_day) * 86400.0
		var best_position: PackedFloat64Array = refinement_seed.planned_position_precise
		var best_velocity: Vector2 = refinement_seed.planned_velocity
		var future_state := _propagate_wait_state(best_position, best_velocity, float(refinement_seed.departure_time_seconds), wait_seconds)
		dates_checked += 1
		if not bool(future_state.get("valid", false)):
			continue
		if not parking_body_name.is_empty() and not _has_safe_parking_orbit_at(future_state.position_components, future_state.velocity, float(refinement_seed.departure_time_seconds) + wait_seconds, parking_body_name):
			continue
		var future_components: PackedFloat64Array = future_state.position_components
		var future_position := Vector2(future_components[0], future_components[1])
		var plan := simulated_transfer_search_precise(future_components, future_state.velocity, float(refinement_seed.departure_time_seconds) + wait_seconds, target_index, maximum_delta_v, speed_priority, true, target_orbit_altitude)
		if not bool(plan.get("valid", false)):
			continue
		plan["departure_wait_days"] = wait_days
		plan["departure_time_seconds"] = start_time + wait_days * 86400.0
		plan["planned_at_time"] = start_time + wait_days * 86400.0
		plan["planned_position"] = future_position
		plan["planned_position_precise"] = future_components
		plan["planned_velocity"] = future_state.velocity
		var score := float(plan.get("total_delta_v", INF)) / maxf(1.0, maximum_delta_v) * (1.0 - clampf(speed_priority, 0.0, 1.0)) + float(plan.get("transfer_time", 0.0)) / (30.0 * 365.25 * 86400.0) * clampf(speed_priority, 0.0, 1.0)
		if score < best_score:
			best_score = score
			best_window = plan
	var final_wait_days := float(best_window.departure_wait_days)
	var final_wait_seconds := final_wait_days * 86400.0
	var final_components: PackedFloat64Array = best_window.planned_position_precise
	var final_velocity: Vector2 = best_window.planned_velocity
	var final_position := Vector2(final_components[0], final_components[1])
	var final_plan := simulated_transfer_search_precise(final_components, final_velocity, start_time + final_wait_seconds, target_index, maximum_delta_v, speed_priority, false, target_orbit_altitude)
	if bool(final_plan.get("valid", false)):
			final_plan["departure_wait_days"] = final_wait_days
			final_plan["departure_time_seconds"] = start_time + final_wait_seconds
			final_plan["planned_at_time"] = start_time + final_wait_seconds
			final_plan["planned_position"] = final_position
			final_plan["planned_position_precise"] = final_components
			final_plan["planned_velocity"] = final_velocity
			best_window = final_plan
	return {"valid": true, "best": best_window, "windows": coarse_windows, "dates_checked": dates_checked, "refined": true}


static func target_orbit_report(position: Vector2, velocity: Vector2, altitude: float) -> Dictionary:
	var target_radius := EARTH_RADIUS + maxf(0.0, altitude)
	var state := orbital_state(position, velocity)
	var circular_burn := circularisation_burn(position, velocity)
	var transfer := hohmann_transfer(maxf(EARTH_RADIUS + 100000.0, position.length()), target_radius)
	return {
		"state": state,
		"target_radius": target_radius,
		"target_speed": circular_orbit_speed(target_radius),
		"circularisation": circular_burn,
		"transfer": transfer
	}
