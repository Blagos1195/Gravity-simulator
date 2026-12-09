extends RefCounted
class_name AutopilotPlanner

const FlightComputer = preload("res://scripts/flight_computer.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")

static func _initial_resource_state(stage_profile: Array[Dictionary]) -> Array:
	var result: Array = []
	for stage in stage_profile:
		var groups: Array = stage.get("engine_groups", [])
		var group_fuel: Array[float] = []
		if groups.is_empty():
			group_fuel.append(maxf(0.0, float(stage.get("fuel", 0.0))))
		else:
			for group_variant in groups:
				var group: Dictionary = group_variant
				group_fuel.append(maxf(0.0, float(group.get("fuel", 0.0))))
		result.append(group_fuel)
	return result


static func _active_stage_engine_state(stage: Dictionary, remaining_resources: Array, pressure_ratio: float = 0.0) -> Dictionary:
	var groups: Array = stage.get("engine_groups", [])
	if groups.is_empty():
		var fuel := float(remaining_resources[0]) if not remaining_resources.is_empty() else maxf(0.0, float(stage.get("fuel", 0.0)))
		var legacy_flow := maxf(0.0, float(stage.get("flow", 0.0)))
		var vacuum_thrust := maxf(0.0, float(stage.get("vacuum_thrust", stage.get("thrust", 0.0))))
		var sea_level_thrust := maxf(0.0, float(stage.get("sea_level_thrust", vacuum_thrust)))
		return {"thrust": lerpf(vacuum_thrust, sea_level_thrust, clampf(pressure_ratio, 0.0, 1.0)) if fuel > 0.000001 else 0.0, "vacuum_thrust": vacuum_thrust if fuel > 0.000001 else 0.0, "sea_level_thrust": sea_level_thrust if fuel > 0.000001 else 0.0, "flow": legacy_flow if fuel > 0.000001 else 0.0, "time_to_empty": fuel / legacy_flow if fuel > 0.000001 and legacy_flow > 0.0 else INF}
	var total_vacuum_thrust := 0.0
	var total_sea_level_thrust := 0.0
	var total_flow := 0.0
	var time_to_empty := INF
	for group_index in range(groups.size()):
		var group: Dictionary = groups[group_index]
		var fuel := float(remaining_resources[group_index]) if group_index < remaining_resources.size() else 0.0
		var group_flow := maxf(0.0, float(group.get("flow", 0.0)))
		if fuel <= 0.000001 or group_flow <= 0.0:
			continue
		total_vacuum_thrust += maxf(0.0, float(group.get("vacuum_thrust", group.get("thrust", 0.0))))
		total_sea_level_thrust += maxf(0.0, float(group.get("sea_level_thrust", group.get("vacuum_thrust", group.get("thrust", 0.0)))))
		total_flow += group_flow
		time_to_empty = minf(time_to_empty, fuel / group_flow)
	return {"thrust": lerpf(total_vacuum_thrust, total_sea_level_thrust, clampf(pressure_ratio, 0.0, 1.0)), "vacuum_thrust": total_vacuum_thrust, "sea_level_thrust": total_sea_level_thrust, "flow": total_flow, "time_to_empty": time_to_empty}


static func _consume_stage_resources(stage: Dictionary, remaining_resources: Array, elapsed: float) -> Array:
	var groups: Array = stage.get("engine_groups", [])
	var result := remaining_resources.duplicate()
	if groups.is_empty():
		if not result.is_empty():
			result[0] = maxf(0.0, float(result[0]) - maxf(0.0, float(stage.get("flow", 0.0))) * elapsed)
		return result
	for group_index in range(groups.size()):
		var group: Dictionary = groups[group_index]
		var group_flow := maxf(0.0, float(group.get("flow", 0.0)))
		if group_index < result.size():
			result[group_index] = maxf(0.0, float(result[group_index]) - group_flow * elapsed)
	return result


static func _stage_remaining_fuel(stage: Dictionary, remaining_resources: Array) -> float:
	var total := 0.0
	for amount in remaining_resources:
		total += maxf(0.0, float(amount))
	return total


static func _remaining_fuel_by_stage(stage_profile: Array[Dictionary], remaining_resources: Array) -> Array[float]:
	var result: Array[float] = []
	for stage_index in range(stage_profile.size()):
		var stage_resources: Array = remaining_resources[stage_index] if stage_index < remaining_resources.size() else []
		result.append(_stage_remaining_fuel(stage_profile[stage_index], stage_resources))
	return result


static func finite_burn_circularization_plan_staged(position: Vector2, velocity: Vector2, mu: float, target_radius: float, stage_profile: Array[Dictionary], mass: float, prograde_sign: float = 1.0) -> Dictionary:
	if position.length_squared() <= 1.0 or velocity.length_squared() <= 0.0 or mu <= 0.0 or target_radius <= 0.0 or mass <= 0.0 or stage_profile.is_empty():
		return {"valid": false, "reason": "Invalid orbital state or vehicle data for finite-burn planning."}
	var total_burn_time := 0.0
	for stage_entry in stage_profile:
		var stage_duration := 0.0
		var groups: Array = stage_entry.get("engine_groups", [])
		if groups.is_empty():
			var legacy_flow := maxf(0.0, float(stage_entry.get("flow", 0.0)))
			var fuel := maxf(0.0, float(stage_entry.get("fuel", 0.0)))
			if legacy_flow > 0.0 and float(stage_entry.get("thrust", stage_entry.get("vacuum_thrust", 0.0))) > 0.0:
				stage_duration = fuel / legacy_flow
		else:
			for group_variant in groups:
				var group: Dictionary = group_variant
				var group_flow := maxf(0.0, float(group.get("flow", 0.0)))
				if group_flow > 0.0:
					stage_duration = maxf(stage_duration, maxf(0.0, float(group.get("fuel", 0.0))) / group_flow)
		total_burn_time += stage_duration
	var maximum_duration := total_burn_time
	if maximum_duration <= 0.05:
		return {"valid": false, "reason": "Insufficient powered burn time across the remaining stages."}
	var radial := position.normalized()
	var tangent := Vector2(-radial.y, radial.x) * (1.0 if prograde_sign >= 0.0 else -1.0)
	var target_periapsis := minf(position.length(), target_radius)
	var target_apoapsis := maxf(position.length(), target_radius)
	var best_score := INF
	var best_duration := 0.0
	var best_delta_v := 0.0
	var best_periapsis := 0.0
	var best_apoapsis := INF
	var best_position := position
	var best_velocity := velocity
	var best_remaining_fuel: Array[float] = []
	var best_remaining_resources: Array = []
	var best_stage_index := 0
	var best_mass := mass
	var best_candidate_elapsed := 0.0
	var candidate_durations: Array[float] = []
	for candidate_index in range(73):
		candidate_durations.append(maximum_duration * float(candidate_index) / 72.0)
	var estimate_resources := _initial_resource_state(stage_profile)
	var estimate_engine_state := _active_stage_engine_state(stage_profile[0], estimate_resources[0])
	var estimate_thrust := maxf(0.0, float(estimate_engine_state.get("thrust", 0.0)))
	var estimate_acceleration := estimate_thrust / maxf(1.0, mass)
	var estimate_burn := FlightComputer.target_radius_burn(position, velocity, target_radius, mu)
	if bool(estimate_burn.get("valid", false)) and estimate_acceleration > 0.0:
		var estimated_duration := float(estimate_burn.get("delta_v", 0.0)) / estimate_acceleration
		for duration_factor in [0.5, 0.75, 0.9, 1.0, 1.1, 1.25, 1.5]:
			candidate_durations.append(clampf(estimated_duration * float(duration_factor), 0.0, maximum_duration))
	for duration_value in candidate_durations:
		var duration: float = float(duration_value)
		var candidate_position := position
		var candidate_velocity := velocity
		var candidate_mass := mass
		var candidate_delta_v := 0.0
		var remaining_resources := _initial_resource_state(stage_profile)
		var remaining_fuel := _remaining_fuel_by_stage(stage_profile, remaining_resources)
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
			var active_resources: Array = remaining_resources[active_stage]
			var engine_state := _active_stage_engine_state(active_stage_data, active_resources)
			var stage_thrust := maxf(0.0, float(engine_state.get("thrust", 0.0)))
			var stage_flow := maxf(0.0, float(engine_state.get("flow", 0.0)))
			if stage_thrust <= 0.0 or stage_flow <= 0.0:
				candidate_mass = maxf(1.0, candidate_mass - maxf(0.0, float(active_stage_data.get("dry_mass", 0.0))))
				active_stage += 1
				continue
			var step_size := minf(3.0, duration - elapsed)
			step_size = minf(step_size, float(engine_state.get("time_to_empty", INF)))
			if step_size <= 0.000001:
				remaining_resources[active_stage] = _consume_stage_resources(active_stage_data, active_resources, 0.000001)
				remaining_fuel[active_stage] = _stage_remaining_fuel(active_stage_data, remaining_resources[active_stage])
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
			remaining_resources[active_stage] = _consume_stage_resources(active_stage_data, active_resources, step_size)
			remaining_fuel[active_stage] = _stage_remaining_fuel(active_stage_data, remaining_resources[active_stage])
			candidate_delta_v += stage_thrust / midpoint_mass * step_size
			elapsed += step_size
			var remaining_engine_state := _active_stage_engine_state(active_stage_data, remaining_resources[active_stage])
			if float(remaining_engine_state.get("flow", 0.0)) <= 0.0:
				candidate_mass = maxf(1.0, candidate_mass - maxf(0.0, float(active_stage_data.get("dry_mass", 0.0))))
				active_stage += 1
		var candidate_orbit := FlightComputer.orbital_state(candidate_position, candidate_velocity, mu)
		if not bool(candidate_orbit.get("bound", false)):
			continue
		var periapsis := float(candidate_orbit.get("periapsis", 0.0))
		var apoapsis := float(candidate_orbit.get("apoapsis", INF))
		if not is_finite(periapsis) or not is_finite(apoapsis):
			continue
		var score := absf(periapsis - target_periapsis) + absf(apoapsis - target_apoapsis)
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
			best_remaining_resources = remaining_resources.duplicate(true)
			best_mass = candidate_mass
			best_candidate_elapsed = elapsed
	if not is_finite(best_score):
		return {"valid": false, "reason": "No bound post-burn trajectory was found within the remaining stages and propellant."}
	return {
		"valid": true,
		"duration": best_duration,
		"delta_v": best_delta_v,
		"direction": tangent,
		"start_position": position,
		"start_velocity": velocity,
		"predicted_periapsis": best_periapsis,
		"predicted_apoapsis": best_apoapsis,
		"predicted_position": best_position,
		"predicted_velocity": best_velocity,
		"remaining_fuel": best_remaining_fuel,
		"remaining_resources": best_remaining_resources,
		"next_stage_index": best_stage_index,
		"remaining_mass": best_mass,
		"elapsed": best_candidate_elapsed,
		"orbit_error": best_score,
		"search_candidates": candidate_durations.size()
	}

static func _remaining_stage_delta_v(stage_profile: Array[Dictionary], remaining_fuel: Array[float], start_stage: int, initial_mass: float, remaining_resources: Array = []) -> float:
	var current_mass := initial_mass
	var available_delta_v := 0.0
	for stage_index in range(start_stage, stage_profile.size()):
		var stage_data: Dictionary = stage_profile[stage_index]
		var stage_resources: Array = []
		if stage_index < remaining_resources.size():
			stage_resources = (remaining_resources[stage_index] as Array).duplicate()
		elif stage_data.get("engine_groups", []).is_empty():
			stage_resources = [maxf(0.0, remaining_fuel[stage_index])]
		else:
			var groups: Array = stage_data.get("engine_groups", [])
			var total_group_fuel := 0.0
			for group_variant in groups:
				total_group_fuel += maxf(0.0, float((group_variant as Dictionary).get("fuel", 0.0)))
			for group_variant in groups:
				var ratio_group: Dictionary = group_variant
				var ratio := maxf(0.0, float(ratio_group.get("fuel", 0.0))) / maxf(0.000001, total_group_fuel)
				stage_resources.append(maxf(0.0, remaining_fuel[stage_index]) * ratio)
		while true:
			var engine_state := _active_stage_engine_state(stage_data, stage_resources)
			var stage_flow := maxf(0.0, float(engine_state.get("flow", 0.0)))
			var stage_thrust := maxf(0.0, float(engine_state.get("thrust", 0.0)))
			if stage_flow <= 0.0 or stage_thrust <= 0.0:
				break
			var burn_time := float(engine_state.get("time_to_empty", INF))
			if not is_finite(burn_time) or burn_time <= 0.0:
				break
			var final_mass := maxf(1.0, current_mass - stage_flow * burn_time)
			available_delta_v += stage_thrust / stage_flow * log(current_mass / final_mass)
			current_mass = final_mass
			stage_resources = _consume_stage_resources(stage_data, stage_resources, burn_time)
		if stage_index < stage_profile.size() - 1:
			current_mass = maxf(1.0, current_mass - maxf(0.0, float(stage_data.get("dry_mass", 0.0))))
	return available_delta_v


static func _consume_planned_delta_v(stage_profile: Array[Dictionary], requested_delta_v: float, initial_mass: float) -> Dictionary:
	var remaining_resources := _initial_resource_state(stage_profile)
	var remaining_fuel := _remaining_fuel_by_stage(stage_profile, remaining_resources)
	var current_mass := initial_mass
	var delta_v_remaining := maxf(0.0, requested_delta_v)
	for stage_index in range(stage_profile.size()):
		var stage_data: Dictionary = stage_profile[stage_index]
		while delta_v_remaining > 0.01:
			var engine_state := _active_stage_engine_state(stage_data, remaining_resources[stage_index])
			var flow := maxf(0.0, float(engine_state.get("flow", 0.0)))
			var thrust := maxf(0.0, float(engine_state.get("thrust", 0.0)))
			if flow <= 0.0 or thrust <= 0.0:
				break
			var exhaust_velocity := thrust / flow
			var burn_time := float(engine_state.get("time_to_empty", INF))
			if not is_finite(burn_time) or burn_time <= 0.0:
				break
			var mass_after_depletion := maxf(1.0, current_mass - flow * burn_time)
			var delta_v_until_depletion := exhaust_velocity * log(current_mass / mass_after_depletion)
			if delta_v_remaining >= delta_v_until_depletion:
				remaining_resources[stage_index] = _consume_stage_resources(stage_data, remaining_resources[stage_index], burn_time)
				remaining_fuel[stage_index] = _stage_remaining_fuel(stage_data, remaining_resources[stage_index])
				current_mass = mass_after_depletion
				delta_v_remaining -= delta_v_until_depletion
			else:
				var final_mass := current_mass / exp(delta_v_remaining / exhaust_velocity)
				var propellant_used := maxf(0.0, current_mass - final_mass)
				var partial_burn_time := propellant_used / flow
				remaining_resources[stage_index] = _consume_stage_resources(stage_data, remaining_resources[stage_index], partial_burn_time)
				remaining_fuel[stage_index] = _stage_remaining_fuel(stage_data, remaining_resources[stage_index])
				current_mass = final_mass
				delta_v_remaining = 0.0
		if delta_v_remaining <= 0.01:
			break
		if stage_index < stage_profile.size() - 1:
			current_mass = maxf(1.0, current_mass - maxf(0.0, float(stage_data.get("dry_mass", 0.0))))
	return {
		"valid": delta_v_remaining <= 0.01,
		"remaining_delta_v": delta_v_remaining,
		"remaining_resources": remaining_resources,
		"remaining_fuel": remaining_fuel,
		"remaining_mass": current_mass
	}


static func plan_ascent_trajectory(position: Vector2, velocity: Vector2, body_radius: float, mu: float, target_altitude: float, rotation_rate: float, body_name: String, stage_profile: Array[Dictionary], initial_mass: float, minimum_safe_altitude: float) -> Dictionary:
	if position.length_squared() <= 1.0 or body_radius <= 0.0 or mu <= 0.0 or target_altitude <= minimum_safe_altitude or initial_mass <= 0.0 or stage_profile.is_empty():
		return {"valid": false, "reason": "Invalid launch state or vehicle data."}
	var total_burn_time := 0.0
	for stage_entry in stage_profile:
		var stage_duration := 0.0
		var groups: Array = stage_entry.get("engine_groups", [])
		if groups.is_empty():
			var legacy_flow := maxf(0.0, float(stage_entry.get("flow", 0.0)))
			var fuel := maxf(0.0, float(stage_entry.get("fuel", 0.0)))
			if legacy_flow > 0.0 and float(stage_entry.get("vacuum_thrust", 0.0)) > 0.0:
				stage_duration = fuel / legacy_flow
		else:
			for group_variant in groups:
				var group: Dictionary = group_variant
				var group_flow := maxf(0.0, float(group.get("flow", 0.0)))
				if group_flow > 0.0 and float(group.get("vacuum_thrust", 0.0)) > 0.0:
					stage_duration = maxf(stage_duration, maxf(0.0, float(group.get("fuel", 0.0))) / group_flow)
		total_burn_time += stage_duration
	var maximum_burn_time := total_burn_time
	if maximum_burn_time <= 1.0:
		return {"valid": false, "reason": "The remaining stages do not contain enough powered flight time."}
	var turn_starts := [0.0, 5000.0, 15000.0]
	var turn_ends := [30000.0, 80000.0, 150000.0, 200000.0]
	var turn_exponents := [0.5, 1.2]
	var final_pitches := [0.0, 5.0, 10.0]
	var best_score := INF
	var best_plan: Dictionary = {}
	var evaluated_candidates := 0
	var collision_candidates := 0
	var unbound_candidates := 0
	var capture_reserve_rejections := 0
	var best_capture_shortfall := INF
	var best_capture_required := 0.0
	var best_capture_available := 0.0
	var best_capture_apoapsis := 0.0
	var best_capture_periapsis := 0.0
	var best_capture_turn_start := 0.0
	var best_capture_turn_end := 0.0
	var best_capture_exponent := 0.0
	var best_capture_final_pitch := 0.0
	var direction_sign := 1.0
	if position.cross(velocity) < 0.0:
		direction_sign = -1.0
	for turn_start in turn_starts:
		for turn_end in turn_ends:
			if float(turn_end) <= float(turn_start) + 1000.0:
				continue
			for exponent in turn_exponents:
				for final_pitch in final_pitches:
					evaluated_candidates += 1
					var candidate_position := position
					var candidate_velocity := velocity
					var candidate_mass := initial_mass
					var candidate_pitch := 90.0
					var maximum_altitude_reached := maxf(0.0, position.length() - body_radius)
					var remaining_resources := _initial_resource_state(stage_profile)
					var remaining_fuel := _remaining_fuel_by_stage(stage_profile, remaining_resources)
					var active_stage := 0
					var elapsed := 0.0
					var collided := false
					var stage_events: Array[Dictionary] = []
					while elapsed < maximum_burn_time - 0.000001 and active_stage < stage_profile.size():
						var active_stage_data: Dictionary = stage_profile[active_stage]
						var active_resources: Array = remaining_resources[active_stage]
						var engine_state := _active_stage_engine_state(active_stage_data, active_resources)
						var stage_flow := maxf(0.0, float(engine_state.get("flow", 0.0)))
						var stage_vacuum_thrust := maxf(0.0, float(engine_state.get("vacuum_thrust", 0.0)))
						if stage_flow <= 0.0 or stage_vacuum_thrust <= 0.0:
							candidate_mass = maxf(1.0, candidate_mass - maxf(0.0, float(active_stage_data.get("dry_mass", 0.0))))
							stage_events.append({"stage_index": active_stage, "time": elapsed, "altitude": candidate_position.length() - body_radius})
							active_stage += 1
							continue
						var step_size := minf(2.0, maximum_burn_time - elapsed)
						step_size = minf(step_size, float(engine_state.get("time_to_empty", INF)))
						if step_size <= 0.000001:
							remaining_resources[active_stage] = _consume_stage_resources(active_stage_data, active_resources, 0.000001)
							remaining_fuel[active_stage] = _stage_remaining_fuel(active_stage_data, remaining_resources[active_stage])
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
						var pressure_engine_state := _active_stage_engine_state(active_stage_data, active_resources, pressure_ratio)
						var thrust := float(pressure_engine_state.get("thrust", stage_vacuum_thrust))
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
						var next_engine_state := _active_stage_engine_state(active_stage_data, active_resources, next_pressure_ratio)
						var next_thrust := float(next_engine_state.get("thrust", stage_vacuum_thrust))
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
						remaining_resources[active_stage] = _consume_stage_resources(active_stage_data, active_resources, step_size)
						remaining_fuel[active_stage] = _stage_remaining_fuel(active_stage_data, remaining_resources[active_stage])
						elapsed += step_size
						if candidate_position.length() <= body_radius:
							collided = true
							break
						var remaining_engine_state := _active_stage_engine_state(active_stage_data, remaining_resources[active_stage])
						if float(remaining_engine_state.get("flow", 0.0)) <= 0.0:
							candidate_mass = maxf(1.0, candidate_mass - maxf(0.0, float(active_stage_data.get("dry_mass", 0.0))))
							stage_events.append({"stage_index": active_stage, "time": elapsed, "altitude": candidate_position.length() - body_radius})
							active_stage += 1
						var live_orbit := FlightComputer.orbital_state(candidate_position, candidate_velocity, mu)
						var live_apoapsis := float(live_orbit.get("apoapsis", 0.0))
						if bool(live_orbit.get("bound", false)) and live_apoapsis >= body_radius + target_altitude - maxf(1000.0, target_altitude * 0.002) and float(live_orbit.get("radial_speed", 0.0)) > 0.0:
							var live_angular_momentum := absf(candidate_position.cross(candidate_velocity))
							var live_capture_delta_v := absf(sqrt(mu / maxf(1.0, live_apoapsis)) - live_angular_momentum / maxf(1.0, live_apoapsis))
							var live_available_delta_v := _remaining_stage_delta_v(stage_profile, remaining_fuel, active_stage, candidate_mass, remaining_resources)
							if live_available_delta_v >= live_capture_delta_v * 1.15:
								break
						if candidate_position.length() - body_radius > target_altitude * 10.0:
							break
						if collided:
							break

						if candidate_velocity.length() > 50000.0:
							break
						if elapsed > maximum_burn_time:
							break
					if collided:
						collision_candidates += 1
						continue
					var final_orbit := FlightComputer.orbital_state(candidate_position, candidate_velocity, mu)
					if not bool(final_orbit.get("bound", false)):
						unbound_candidates += 1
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
					var available_capture_delta_v := _remaining_stage_delta_v(stage_profile, remaining_fuel, active_stage, candidate_mass, remaining_resources)
					if available_capture_delta_v < capture_delta_v * 1.15:
						capture_reserve_rejections += 1
						var capture_shortfall := capture_delta_v * 1.15 - available_capture_delta_v
						if capture_shortfall < best_capture_shortfall:
							best_capture_shortfall = capture_shortfall
							best_capture_required = capture_delta_v
							best_capture_available = available_capture_delta_v
							best_capture_apoapsis = apoapsis
							best_capture_periapsis = periapsis
							best_capture_turn_start = float(turn_start)
							best_capture_turn_end = float(turn_end)
							best_capture_exponent = float(exponent)
							best_capture_final_pitch = float(final_pitch)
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
							"pitch_rate_deg_per_sec": 0.45,
							"burnout_time": elapsed,
							"predicted_apoapsis": apoapsis,
							"predicted_periapsis": periapsis,
							"predicted_position": candidate_position,
							"predicted_velocity": candidate_velocity,
							"remaining_fuel": remaining_fuel.duplicate(),
							"remaining_resources": remaining_resources.duplicate(true),
							"next_stage_index": active_stage,
							"remaining_mass": candidate_mass,
							"elapsed": elapsed,
							"predicted_circularisation_delta_v": capture_delta_v,
							"stage_events": stage_events.duplicate(true),
							"search_candidates": 72,
						"available_capture_delta_v": available_capture_delta_v,
							"search_score": score
						}
	if best_plan.is_empty():
		return {"valid": false, "reason": "No feasible ascent candidate. evaluated=%d collision=%d unbound=%d capture_reserve=%d best_apoapsis=%.0f best_periapsis=%.0f capture=%.1f available=%.1f turn=%.0f..%.0f exp=%.2f pitch=%.1f." % [evaluated_candidates, collision_candidates, unbound_candidates, capture_reserve_rejections, best_capture_apoapsis, best_capture_periapsis, best_capture_required, best_capture_available, best_capture_turn_start, best_capture_turn_end, best_capture_exponent, best_capture_final_pitch]}
	best_plan["initial_position"] = position
	best_plan["initial_velocity"] = velocity
	return best_plan



static func _body_state_at(body_name: String, time_seconds: float) -> Dictionary:
	var states := PlanetarySystem.gravity_body_states(time_seconds)
	for body_variant in states.get("surface_bodies", []):
		var body: Dictionary = body_variant
		if str(body.get("name", "")) == body_name:
			return body
	return {}


static func _world_state_from_local(body_state: Dictionary, local_position: Vector2, local_velocity: Vector2) -> Dictionary:
	if body_state.is_empty():
		return {"valid": false}
	var body_components: PackedFloat64Array = body_state.get("position_components", PackedFloat64Array())
	if body_components.size() < 2:
		return {"valid": false}
	var body_velocity: Vector2 = body_state.get("velocity", Vector2.ZERO)
	return {
		"valid": true,
		"position_components": PackedFloat64Array([body_components[0] + local_position.x, body_components[1] + local_position.y]),
		"velocity": body_velocity + local_velocity
	}


static func _time_to_next_apoapsis(position: Vector2, velocity: Vector2, mu: float) -> float:
	var orbit := FlightComputer.orbital_state(position, velocity, mu)
	if not bool(orbit.get("bound", false)):
		return -1.0
	var semi_major_axis := float(orbit.get("semi_major_axis", 0.0))
	var eccentricity := float(orbit.get("eccentricity", 0.0))
	if semi_major_axis <= 0.0:
		return -1.0
	if eccentricity <= 0.000001:
		return 0.0
	var angular_momentum := position.cross(velocity)
	var eccentricity_vector := Vector2(velocity.y * angular_momentum, -velocity.x * angular_momentum) / mu - position.normalized()
	var radius := position.length()
	var cosine_eccentric := clampf((1.0 - radius / semi_major_axis) / eccentricity, -1.0, 1.0)
	var sine_eccentric := position.dot(velocity) / (eccentricity * sqrt(mu * semi_major_axis))
	var eccentric_anomaly := atan2(sine_eccentric, cosine_eccentric)
	var mean_anomaly := eccentric_anomaly - eccentricity * sin(eccentric_anomaly)
	var mean_anomaly_to_apoapsis := PI - mean_anomaly
	if mean_anomaly_to_apoapsis <= 0.0:
		mean_anomaly_to_apoapsis += TAU
	return mean_anomaly_to_apoapsis / sqrt(mu / pow(semi_major_axis, 3.0))


static func _remaining_profile(stage_profile: Array[Dictionary], remaining_fuel: Array[float], first_stage: int, remaining_resources: Array = []) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for stage_index in range(first_stage, stage_profile.size()):
		var stage := stage_profile[stage_index].duplicate(true)
		var groups: Array = stage.get("engine_groups", []).duplicate(true)
		if not groups.is_empty() and stage_index < remaining_resources.size():
			var group_fuel: Array = remaining_resources[stage_index]
			var group_total := 0.0
			for group_index in range(groups.size()):
				var group: Dictionary = groups[group_index]
				var amount := maxf(0.0, float(group_fuel[group_index])) if group_index < group_fuel.size() else 0.0
				group["fuel"] = amount
				groups[group_index] = group
				group_total += amount
			stage["engine_groups"] = groups
			stage["fuel"] = group_total
		else:
			stage["fuel"] = maxf(0.0, remaining_fuel[stage_index])
		stage["thrust"] = maxf(0.0, float(stage.get("vacuum_thrust", stage.get("thrust", 0.0))))
		result.append(stage)
	return result


static func optimize_landing_trajectory(position: Vector2, velocity: Vector2, body_name: String, body_radius: float, body_mass: float, rotation_rate: float, stage_profile: Array[Dictionary], initial_mass: float, maximum_flight_time: float = 7200.0, touchdown_speed_limit: float = 8.0) -> Dictionary:
	if position.length() <= body_radius or body_radius <= 0.0 or body_mass <= 0.0 or initial_mass <= 0.0 or stage_profile.is_empty():
		return {"valid": false, "reason": "Landing state or vehicle resources are invalid."}
	var best_plan: Dictionary = {}
	var best_score := INF
	var response_times := [6.0, 10.0, 16.0, 24.0]
	var tangential_response_times := [30.0, 60.0, 120.0]
	var descent_speed_limits := [8.0, 15.0, 30.0]
	var candidate_count := 0
	var rejected_fuel := 0
	var rejected_impact := 0
	for response_time in response_times:
		for tangential_response_time in tangential_response_times:
			for descent_speed_limit in descent_speed_limits:
				candidate_count += 1
				var candidate_position := position
				var candidate_velocity := velocity
				var candidate_mass := initial_mass
				var remaining_resources := _initial_resource_state(stage_profile)
				var active_stage := 0
				var elapsed := 0.0
				var trajectory := PackedVector2Array([candidate_position])
				var fuel_used := 0.0
				var touchdown_speed := INF
				var landed := false
				var failed_for_fuel := false
				while elapsed < maximum_flight_time:
					var altitude := candidate_position.length() - body_radius
					if altitude <= 0.0:
						var ground_tangent := Vector2(-candidate_position.normalized().y, candidate_position.normalized().x)
						var ground_velocity := candidate_velocity - ground_tangent * rotation_rate * body_radius
						touchdown_speed = ground_velocity.length()
						landed = true
						break
					if active_stage >= stage_profile.size():
						failed_for_fuel = true
						break
					var step_size := 0.25 if altitude < 10000.0 else (1.0 if altitude < 100000.0 else 2.0)
					var radial := candidate_position.normalized()
					var tangent := Vector2(-radial.y, radial.x)
					var distance := maxf(body_radius, candidate_position.length())
					var gravity := PlanetarySystem.G * body_mass / (distance * distance)
					var radial_speed := candidate_velocity.dot(radial)
					var tangential_speed := candidate_velocity.dot(tangent) - rotation_rate * distance
					var target_radial_speed := -minf(float(descent_speed_limit), sqrt(2.0 * gravity * maxf(0.0, altitude - 2.0)))
					var radial_acceleration := maxf(0.0, gravity + (target_radial_speed - radial_speed) / float(response_time))
					var tangential_acceleration := -tangential_speed / float(tangential_response_time)
					var requested_acceleration := radial * radial_acceleration + tangent * tangential_acceleration
					var density := PlanetarySystem.atmospheric_density(altitude) if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_density(body_name, altitude)
					var temperature := PlanetarySystem.atmospheric_temperature(altitude) if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_temperature(body_name)
					var gas_constant := PlanetarySystem.earth_atmosphere_gas_constant() if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_gas_constant(body_name)
					var pressure_ratio := clampf(density * gas_constant * temperature / 101325.0, 0.0, 1.0)
					var stage: Dictionary = stage_profile[active_stage]
					var stage_resources: Array = remaining_resources[active_stage]
					var engine_state := _active_stage_engine_state(stage, stage_resources, pressure_ratio)
					var available_thrust := maxf(0.0, float(engine_state.get("thrust", 0.0)))
					var available_acceleration := available_thrust / maxf(1.0, candidate_mass)
					if available_thrust <= 0.0 or float(engine_state.get("flow", 0.0)) <= 0.0:
						candidate_mass -= maxf(0.0, float(stage.get("dry_mass", 0.0)))
						active_stage += 1
						continue
					var throttle := clampf(requested_acceleration.length() / maxf(0.001, available_acceleration), 0.0, 1.0)
					var thrust_direction := requested_acceleration.normalized() if requested_acceleration.length_squared() > 0.000001 else radial
					var atmosphere_velocity := tangent * rotation_rate * distance
					var relative_velocity := candidate_velocity - atmosphere_velocity
					var drag_acceleration := Vector2.ZERO
					if density > 0.0 and relative_velocity.length() > 0.01:
						drag_acceleration = -relative_velocity.normalized() * (0.5 * density * relative_velocity.length_squared() * 0.35 * 0.45 / maxf(1.0, candidate_mass))
					var acceleration := -radial * gravity + drag_acceleration + thrust_direction * (available_acceleration * throttle)
					var half_velocity := candidate_velocity + acceleration * step_size * 0.5
					var half_position := candidate_position + half_velocity * step_size * 0.5
					var half_altitude := maxf(0.0, half_position.length() - body_radius)
					var half_density := PlanetarySystem.atmospheric_density(half_altitude) if body_name == "Earth" else PlanetarySystem.planetary_atmosphere_density(body_name, half_altitude)
					var half_radial := half_position.normalized()
					var half_tangent := Vector2(-half_radial.y, half_radial.x)
					var half_relative_velocity := half_velocity - half_tangent * rotation_rate * half_position.length()
					var half_drag := Vector2.ZERO
					if half_density > 0.0 and half_relative_velocity.length() > 0.01:
						half_drag = -half_relative_velocity.normalized() * (0.5 * half_density * half_relative_velocity.length_squared() * 0.35 * 0.45 / maxf(1.0, candidate_mass))
					var half_gravity := PlanetarySystem.G * body_mass / pow(maxf(body_radius, half_position.length()), 2.0)
					var final_acceleration := -half_radial * half_gravity + half_drag + thrust_direction * (available_acceleration * throttle)
					candidate_velocity += final_acceleration * step_size
					candidate_position += candidate_velocity * step_size
					var consumed_fuel := float(engine_state.get("flow", 0.0)) * throttle * step_size
					remaining_resources[active_stage] = _consume_stage_resources(stage, stage_resources, throttle * step_size)
					candidate_mass = maxf(1.0, candidate_mass - consumed_fuel)
					fuel_used += consumed_fuel
					elapsed += step_size
					if int(elapsed / 10.0) > int((elapsed - step_size) / 10.0):
						trajectory.append(candidate_position)
					if _stage_remaining_fuel(stage, remaining_resources[active_stage]) <= 0.000001:
						candidate_mass -= maxf(0.0, float(stage.get("dry_mass", 0.0)))
						active_stage += 1
					if candidate_mass <= 0.0:
						failed_for_fuel = true
						break
				if not landed:
					if failed_for_fuel:
						rejected_fuel += 1
					continue
				if touchdown_speed > touchdown_speed_limit:
					rejected_impact += 1
					continue
				var fuel_fraction := fuel_used / maxf(1.0, _sum_profile_fuel(stage_profile))
				var score := fuel_fraction + elapsed / maxf(1.0, maximum_flight_time) * 0.05 + touchdown_speed / maxf(0.1, touchdown_speed_limit) * 0.1
				if score >= best_score:
					continue
				best_score = score
				trajectory.append(candidate_position)
				best_plan = {
					"valid": true,
					"response_time": float(response_time),
					"tangential_response_time": float(tangential_response_time),
					"maximum_descent_speed": float(descent_speed_limit),
					"touchdown_speed": touchdown_speed,
					"fuel_used": fuel_used,
					"fuel_remaining_percent": clampf(100.0 * (1.0 - fuel_fraction), 0.0, 100.0),
					"duration": elapsed,
					"trajectory": trajectory,
					"search_candidates": candidate_count,
					"gravity_model": "LOCAL_BODY",
					"atmosphere_model": "BODY_PROFILE"
				}
	if best_plan.is_empty():
		return {"valid": false, "reason": "No candidate reached the surface within the touchdown speed and propellant limits.", "search_candidates": candidate_count, "rejected_fuel": rejected_fuel, "rejected_impact": rejected_impact}
	best_plan["search_candidates"] = candidate_count
	return best_plan


static func plan_mission(local_position: Vector2, local_velocity: Vector2, world_position: PackedFloat64Array, world_velocity: Vector2, start_time: float, body_name: String, body_radius: float, mu: float, rotation_rate: float, target_altitude: float, stage_profile: Array[Dictionary], initial_mass: float, minimum_safe_altitude: float, destination_index: int, destination_altitude: float, speed_priority: float, safety_margin: float, rcs_available: float, rcs_capacity: float, rcs_rotation_flow: float, initial_rotation_angle: float, initial_angular_velocity: float, existing_ascent_plan: Dictionary = {}) -> Dictionary:
	if world_position.size() < 2 or body_name.is_empty():
		return {"valid": false, "reason": "The launch state is incomplete."}
	var destination_is_local := destination_index == -2 or FlightComputer.target_body_name(destination_index) == body_name
	var destination_is_local_transfer := FlightComputer.target_host_name(destination_index) == body_name and not destination_is_local
	var ascent_plan: Dictionary
	if bool(existing_ascent_plan.get("valid", false)):
		ascent_plan = existing_ascent_plan.duplicate(true)
		var original_position: Vector2 = ascent_plan.get("initial_position", Vector2.ZERO)
		var original_velocity: Vector2 = ascent_plan.get("initial_velocity", Vector2.ZERO)
		if original_position.length_squared() <= 1.0:
			return {"valid": false, "reason": "The stored ascent plan has no initial reference state."}
		var rotation_delta := angle_difference(original_position.angle(), local_position.angle())
		if original_velocity.rotated(rotation_delta).distance_to(local_velocity) > 100.0:
			return {"valid": false, "reason": "The vehicle's launch velocity changed beyond the stored ascent plan's rebase tolerance."}
		ascent_plan["predicted_position"] = Vector2(ascent_plan.get("predicted_position", Vector2.ZERO)).rotated(rotation_delta)
		ascent_plan["predicted_velocity"] = Vector2(ascent_plan.get("predicted_velocity", Vector2.ZERO)).rotated(rotation_delta)
		ascent_plan["initial_position"] = local_position
		ascent_plan["initial_velocity"] = local_velocity
	else:
		ascent_plan = plan_ascent_trajectory(local_position, local_velocity, body_radius, mu, target_altitude, rotation_rate, body_name, stage_profile, initial_mass, minimum_safe_altitude)
	if not bool(ascent_plan.get("valid", false)):
		return {"valid": false, "reason": str(ascent_plan.get("reason", "No feasible ascent.")), "ascent": ascent_plan}
	var ascent_end_time := start_time + float(ascent_plan.get("elapsed", ascent_plan.get("burnout_time", 0.0)))
	var ascent_body_state := _body_state_at(body_name, ascent_end_time)
	var ascent_world_state := _world_state_from_local(ascent_body_state, Vector2(ascent_plan.get("predicted_position", Vector2.ZERO)), Vector2(ascent_plan.get("predicted_velocity", Vector2.ZERO)))
	if not bool(ascent_world_state.get("valid", false)):
		return {"valid": false, "reason": "The launch body's predicted state could not be resolved."}
	var ascent_local_position: Vector2 = ascent_plan.get("predicted_position", Vector2.ZERO)
	var ascent_local_velocity: Vector2 = ascent_plan.get("predicted_velocity", Vector2.ZERO)
	var coast_to_apoapsis := _time_to_next_apoapsis(ascent_local_position, ascent_local_velocity, mu)
	if coast_to_apoapsis < 0.0:
		return {"valid": false, "reason": "The planned ascent does not reach a bound parking trajectory."}
	var coast_state := FlightComputer._propagate_wait_state(ascent_world_state.position_components, ascent_world_state.velocity, ascent_end_time, coast_to_apoapsis)
	if not bool(coast_state.get("valid", false)):
		return {"valid": false, "reason": str(coast_state.get("reason", "The planned coast to apoapsis is unsafe."))}
	var insertion_time := ascent_end_time + coast_to_apoapsis
	var insertion_body_state := _body_state_at(body_name, insertion_time)
	var insertion_position_components: PackedFloat64Array = coast_state.position_components
	var insertion_body_components: PackedFloat64Array = insertion_body_state.get("position_components", PackedFloat64Array())
	if insertion_body_components.size() < 2:
		return {"valid": false, "reason": "The parking body's state is unavailable at insertion."}
	var insertion_local_position := Vector2(insertion_position_components[0] - insertion_body_components[0], insertion_position_components[1] - insertion_body_components[1])
	var insertion_local_velocity: Vector2 = coast_state.velocity - Vector2(insertion_body_state.get("velocity", Vector2.ZERO))
	var insertion_profile := _remaining_profile(stage_profile, ascent_plan.get("remaining_fuel", []), int(ascent_plan.get("next_stage_index", 0)), ascent_plan.get("remaining_resources", []))
	if insertion_profile.is_empty():
		return {"valid": false, "reason": "The ascent consumes every powered stage before orbital insertion."}
	var insertion_mass := float(ascent_plan.get("remaining_mass", initial_mass))
	var insertion_plan := finite_burn_circularization_plan_staged(insertion_local_position, insertion_local_velocity, mu, body_radius + target_altitude, insertion_profile, insertion_mass, 1.0 if insertion_local_position.cross(insertion_local_velocity) >= 0.0 else -1.0)
	if not bool(insertion_plan.get("valid", false)):
		return {"valid": false, "reason": str(insertion_plan.get("reason", "No feasible orbital insertion burn.")), "ascent": ascent_plan}
	var insertion_end_time := insertion_time + float(insertion_plan.get("duration", 0.0))
	var insertion_end_body := _body_state_at(body_name, insertion_end_time)
	var insertion_end_world := _world_state_from_local(insertion_end_body, Vector2(insertion_plan.get("predicted_position", insertion_local_position)), Vector2(insertion_plan.get("predicted_velocity", insertion_local_velocity)))
	if not bool(insertion_end_world.get("valid", false)):
		return {"valid": false, "reason": "The post-insertion vehicle state could not be resolved."}
	var transfer_plan: Dictionary = {}
	var transfer_budget := 0.0
	var correction_reserve_delta_v := 0.0
	var transfer_profile := _remaining_profile(insertion_profile, insertion_plan.get("remaining_fuel", []), int(insertion_plan.get("next_stage_index", 0)), insertion_plan.get("remaining_resources", []))
	var transfer_fuel: Array[float] = []
	for stage in transfer_profile:
		transfer_fuel.append(float(stage.get("fuel", 0.0)))
	var raw_transfer_delta_v := _remaining_stage_delta_v(transfer_profile, transfer_fuel, 0, float(insertion_plan.get("remaining_mass", insertion_mass)))
	var transfer_capability_after_margin := raw_transfer_delta_v * (1.0 - clampf(safety_margin, 0.0, 0.4))
	if not destination_is_local:
		correction_reserve_delta_v = minf(transfer_capability_after_margin * 0.1, maxf(20.0, transfer_capability_after_margin * 0.05))
	transfer_budget = maxf(0.0, transfer_capability_after_margin - correction_reserve_delta_v)
	if not destination_is_local:
		if transfer_budget <= 0.0:
			return {"valid": false, "reason": "No propellant remains for the destination transfer after reaching parking orbit.", "ascent": ascent_plan, "insertion": insertion_plan}
		if destination_is_local_transfer:
			transfer_plan = FlightComputer.local_transfer_search_precise(
				insertion_end_world.position_components,
				insertion_end_world.velocity,
				insertion_end_time,
				destination_index,
				transfer_budget,
				speed_priority,
				destination_altitude
			)
		else:
			transfer_plan = FlightComputer.advanced_transfer_search_precise(
				insertion_end_world.position_components,
				insertion_end_world.velocity,
				insertion_end_time,
				destination_index,
				transfer_budget,
				speed_priority,
				destination_altitude,
				540,
				30,
				4
			)
		
		if not bool(transfer_plan.get("valid", false)):
			return {"valid": false, "reason": "The ascent and insertion are feasible, but no destination transfer fits the remaining propellant: " + str(transfer_plan.get("reason", "No transfer candidate.")), "ascent": ascent_plan, "insertion": insertion_plan}
		transfer_plan["target_id"] = destination_index
		transfer_plan["target_altitude"] = destination_altitude
		if not transfer_plan.has("planned_at_time"):
			transfer_plan["planned_at_time"] = insertion_end_time
		if not transfer_plan.has("planned_position"):
			transfer_plan["planned_position"] = Vector2(insertion_end_world.position_components[0], insertion_end_world.position_components[1])
		if not transfer_plan.has("planned_velocity"):
			transfer_plan["planned_velocity"] = insertion_end_world.velocity
		if not transfer_plan.has("departure_time_seconds"):
			transfer_plan["departure_time_seconds"] = insertion_end_time
	var planned_burn_count := 2 if destination_is_local else 4
	var has_gimballed_engine := false
	var maximum_gimbal_angle := 0.0
	for stage in stage_profile:
		if bool(stage.get("gimballed", false)):
			has_gimballed_engine = true
			maximum_gimbal_angle = maxf(maximum_gimbal_angle, float(stage.get("gimbal_limit_deg", 0.0)))
	var expected_launch_rotation := local_position.angle() + PI * 0.5
	var initial_alignment_error := absf(wrapf(expected_launch_rotation - initial_rotation_angle, -PI, PI))
	var rotation_acceleration := deg_to_rad(0.5)
	var maximum_rotation_rate := deg_to_rad(2.0)
	var initial_rotation_time := absf(initial_angular_velocity) / rotation_acceleration
	initial_rotation_time += 2.0 * maximum_rotation_rate / rotation_acceleration + maxf(0.0, initial_alignment_error - maximum_rotation_rate * maximum_rotation_rate / rotation_acceleration) / maximum_rotation_rate
	var gimbal_assisted_burns := 1 if has_gimballed_engine and maximum_gimbal_angle > 0.0 else 0
	var estimated_attitude_seconds := initial_rotation_time + float(planned_burn_count - gimbal_assisted_burns) * 90.0
	var estimated_rcs_required := estimated_attitude_seconds * maxf(0.0, rcs_rotation_flow) * 1.5
	var rcs_reserve := maxf(rcs_capacity * 0.5, estimated_rcs_required)
	var remaining_fuel_after_route: Array[float] = insertion_plan.get("remaining_fuel", [])
	var transfer_resource_plan: Dictionary = {}
	if not destination_is_local:
		transfer_resource_plan = _consume_planned_delta_v(transfer_profile, float(transfer_plan.get("total_delta_v", 0.0)) + correction_reserve_delta_v, float(insertion_plan.get("remaining_mass", insertion_mass)))
		if not bool(transfer_resource_plan.get("valid", false)):
			return {"valid": false, "reason": "The planned transfer and correction reserve exceed the remaining staged propellant.", "ascent": ascent_plan, "insertion": insertion_plan, "transfer": transfer_plan}
		remaining_fuel_after_route = transfer_resource_plan.get("remaining_fuel", [])
	var initial_fuel_total := _sum_profile_fuel(stage_profile)
	var fuel_remaining_percent := 100.0 * _sum_fuel(remaining_fuel_after_route) / maxf(1.0, initial_fuel_total)
	var fuel_reserve_percent := 10.0 if not destination_is_local else 5.0
	var resource_summary := {
		"ascent_fuel_used": maxf(0.0, initial_fuel_total - _sum_fuel(ascent_plan.get("remaining_fuel", []))),
		"insertion_fuel_used": maxf(0.0, _sum_fuel(ascent_plan.get("remaining_fuel", [])) - _sum_fuel(insertion_plan.get("remaining_fuel", []))),
		"fuel_remaining_percent": clampf(fuel_remaining_percent, 0.0, 100.0),
		"fuel_used_percent": clampf(100.0 - fuel_remaining_percent, 0.0, 100.0),
		"fuel_reserve_percent": fuel_reserve_percent,
		"fuel_sufficient": fuel_remaining_percent >= fuel_reserve_percent,
		"transfer_fuel_used": maxf(0.0, _sum_fuel(insertion_plan.get("remaining_fuel", [])) - _sum_fuel(remaining_fuel_after_route)),
		"transfer_delta_v_available": transfer_budget,
		"correction_reserve_delta_v": correction_reserve_delta_v,
		"transfer_delta_v_required": float(transfer_plan.get("total_delta_v", 0.0)),
		"transfer_delta_v_margin": maxf(0.0, transfer_budget - float(transfer_plan.get("total_delta_v", 0.0))),
		"rcs_available": rcs_available,
		"rcs_required_estimate": estimated_rcs_required,
		"rcs_reserve": rcs_reserve,
		"rcs_sufficient": rcs_available >= rcs_reserve,
		"initial_alignment_error_deg": rad_to_deg(initial_alignment_error),
		"estimated_attitude_seconds": estimated_attitude_seconds,
		"gimballed_engine_available": has_gimballed_engine,
		"maximum_gimbal_angle_deg": maximum_gimbal_angle
	}
	var mission_steps: Array[Dictionary] = [
		{"type": "ASCENT", "start_time": start_time, "duration": float(ascent_plan.get("elapsed", 0.0)), "stage_events": ascent_plan.get("stage_events", [])},
		{"type": "COAST_TO_APOAPSIS", "start_time": ascent_end_time, "duration": coast_to_apoapsis},
		{"type": "ORBITAL_INSERTION", "start_time": insertion_time, "duration": float(insertion_plan.get("duration", 0.0))}
	]
	if not destination_is_local:
		var transfer_departure_time := float(transfer_plan.get("departure_time_seconds", insertion_end_time))
		if transfer_departure_time > insertion_end_time + 1.0:
			mission_steps.append({"type": "WAIT_FOR_DEPARTURE_WINDOW", "start_time": insertion_end_time, "duration": transfer_departure_time - insertion_end_time})
		mission_steps.append({"type": "TRANSFER", "start_time": transfer_departure_time, "duration": float(transfer_plan.get("transfer_time", 0.0)), "departure_delta_v": float(transfer_plan.get("departure_delta_v", 0.0)), "arrival_delta_v": float(transfer_plan.get("capture_delta_v", 0.0)), "departure_direction": transfer_plan.get("departure_direction", Vector2.ZERO), "arrival_direction": transfer_plan.get("capture_direction", Vector2.ZERO), "route_type": str(transfer_plan.get("route_type", "DIRECT")), "route_legs": transfer_plan.get("route_legs", [])})
		mission_steps.append({"type": "MIDCOURSE_CORRECTION_CHECK", "start_time": transfer_departure_time + float(transfer_plan.get("transfer_time", 0.0)) * 0.4, "delta_v_reserve": correction_reserve_delta_v})
	return {
		"valid": true,
		"body_name": body_name,
		"destination_index": destination_index,
		"destination_is_local": destination_is_local,
		"target_altitude": target_altitude,
		"planned_at_time": start_time,
		"ascent": ascent_plan,
		"insertion": insertion_plan,
		"transfer": transfer_plan,
		"ascent_end_time": ascent_end_time,
		"insertion_time": insertion_time,
		"insertion_end_time": insertion_end_time,
		"resource_summary": resource_summary,
"steps": mission_steps
	}


static func _sum_profile_fuel(profile: Array[Dictionary]) -> float:
	var total := 0.0
	for stage in profile:
		total += maxf(0.0, float(stage.get("fuel", 0.0)))
	return total


static func _sum_fuel(values: Variant) -> float:
	var total := 0.0
	if values is Array:
		for value in values:
			total += maxf(0.0, float(value))
	return total


