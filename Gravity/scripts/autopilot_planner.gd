extends RefCounted
class_name AutopilotPlanner

const FlightComputer = preload("res://scripts/flight_computer.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")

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
	var best_position := position
	var best_velocity := velocity
	var best_remaining_fuel: Array[float] = []
	var best_stage_index := 0
	var best_mass := mass
	var best_candidate_elapsed := 0.0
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
			best_position = candidate_position
			best_velocity = candidate_velocity
			best_remaining_fuel = remaining_fuel.duplicate()
			best_stage_index = active_stage
			best_mass = candidate_mass
			best_candidate_elapsed = elapsed
	if not is_finite(best_score):
		return {"valid": false, "reason": "No bound post-burn trajectory was found within the remaining stages and propellant."}
	return {
		"valid": true,
		"duration": best_duration,
		"delta_v": best_delta_v,
		"direction": tangent,
		"predicted_periapsis": best_periapsis,
		"predicted_apoapsis": best_apoapsis,
		"predicted_position": best_position,
		"predicted_velocity": best_velocity,
		"remaining_fuel": best_remaining_fuel,
		"next_stage_index": best_stage_index,
		"remaining_mass": best_mass,
		"elapsed": best_candidate_elapsed,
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
							var live_capture_mass := candidate_mass
							var live_available_delta_v := 0.0
							for live_stage_index in range(active_stage, stage_profile.size()):
								var live_stage_data: Dictionary = stage_profile[live_stage_index]
								var live_stage_fuel := maxf(0.0, remaining_fuel[live_stage_index])
								var live_stage_flow := maxf(0.0, float(live_stage_data.get("flow", 0.0)))
								var live_stage_thrust := maxf(0.0, float(live_stage_data.get("vacuum_thrust", live_stage_data.get("thrust", 0.0))))
								if live_stage_fuel > 0.0 and live_stage_flow > 0.0 and live_stage_thrust > 0.0:
									var live_final_mass := maxf(1.0, live_capture_mass - live_stage_fuel)
									live_available_delta_v += live_stage_thrust / live_stage_flow * log(live_capture_mass / live_final_mass)
									live_capture_mass = live_final_mass
								if live_stage_index < stage_profile.size() - 1:
									live_capture_mass = maxf(1.0, live_capture_mass - maxf(0.0, float(live_stage_data.get("dry_mass", 0.0))))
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
					var final_capture_mass := candidate_mass
					var available_capture_delta_v := 0.0
					for final_stage_index in range(active_stage, stage_profile.size()):
						var final_stage_data: Dictionary = stage_profile[final_stage_index]
						var final_stage_fuel := maxf(0.0, remaining_fuel[final_stage_index])
						var final_stage_flow := maxf(0.0, float(final_stage_data.get("flow", 0.0)))
						var final_stage_thrust := maxf(0.0, float(final_stage_data.get("vacuum_thrust", final_stage_data.get("thrust", 0.0))))
						if final_stage_fuel > 0.0 and final_stage_flow > 0.0 and final_stage_thrust > 0.0:
							var final_mass_after_stage := maxf(1.0, final_capture_mass - final_stage_fuel)
							available_capture_delta_v += final_stage_thrust / final_stage_flow * log(final_capture_mass / final_mass_after_stage)
							final_capture_mass = final_mass_after_stage
						if final_stage_index < stage_profile.size() - 1:
							final_capture_mass = maxf(1.0, final_capture_mass - maxf(0.0, float(final_stage_data.get("dry_mass", 0.0))))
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
							"predicted_position": candidate_position,
							"predicted_velocity": candidate_velocity,
							"remaining_fuel": remaining_fuel.duplicate(),
							"next_stage_index": active_stage,
							"remaining_mass": candidate_mass,
							"elapsed": elapsed,
							"predicted_circularisation_delta_v": capture_delta_v,
							"stage_events": stage_events.duplicate(true),
							"search_candidates": 48,
						"available_capture_delta_v": available_capture_delta_v,
							"search_score": score
						}
	if best_plan.is_empty():
		return {"valid": false, "reason": "No candidate ascent produced a bound orbit with the available stages and propellant."}
	return best_plan


