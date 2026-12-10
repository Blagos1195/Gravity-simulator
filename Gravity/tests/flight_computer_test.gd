extends SceneTree

const FlightComputer = preload("res://scripts/flight_computer.gd")
const AutopilotPlanner = preload("res://scripts/autopilot_planner.gd")
const PlanetarySystem = preload("res://scripts/planetary_system.gd")
const SimulationView = preload("res://scripts/simulation_view.gd")
const RocketDesign = preload("res://scripts/rocket_design.gd")
const RoutePlanner = preload("res://scripts/route_planner.gd")

func _initialize() -> void:
	assert(FlightComputer.target_body_name(-2) == "Earth")
	assert(FlightComputer.target_body_name(-1) == "Moon")
	assert(FlightComputer.target_body_name(0) == "Mercury")
	assert(FlightComputer.target_body_name(1) == "Venus")
	assert(not FlightComputer.SATELLITE_TARGETS.is_empty())
	var first_satellite_target: Dictionary = FlightComputer.SATELLITE_TARGETS[0]
	var first_satellite_id := int(first_satellite_target.get("id", -1))
	assert(first_satellite_id >= FlightComputer.SATELLITE_TARGET_INDEX_BASE)
	assert(FlightComputer.target_body_name(first_satellite_id) == str(first_satellite_target.get("name", "")))
	assert(FlightComputer.target_host_name(-1) == "Earth")
	assert(FlightComputer.target_host_name(-2) == "Earth")
	assert(FlightComputer.target_host_name(first_satellite_id) == str(first_satellite_target.get("host_name", "")))
	var modded_planets := PlanetarySystem.get_planet_catalog()
	for planet_index in range(modded_planets.size()):
		if str(modded_planets[planet_index].get("name", "")) == "Earth":
			var earth: Dictionary = modded_planets[planet_index]
			var earth_satellites: Array = earth.get("satellites", []).duplicate(true)
			earth_satellites.append({
				"name": "Test Moon",
				"mass_kg": 1.0e15,
				"radius_m": 10000.0,
				"semi_major_axis_m": 100000000.0,
				"orbital_period_s": 86400.0,
				"phase_rad": 0.0,
				"rotation_rate_rad_s": 0.0001,
				"solid": true,
				"color_rgb": [0.7, 0.7, 0.7]
			})
			earth["satellites"] = earth_satellites
			modded_planets[planet_index] = earth
	var modded_satellite_targets := FlightComputer._build_satellite_targets(modded_planets)
	var earth_moon_target: Dictionary = {}
	for satellite_target in modded_satellite_targets:
		if str(satellite_target.get("name", "")) == "Earth Test Moon":
			earth_moon_target = satellite_target
	assert(not earth_moon_target.is_empty())
	assert(int(earth_moon_target.get("host_target_index", -1)) == -2)
	var first_satellite_state := FlightComputer._simulated_target_state(first_satellite_id, 0.0)
	assert(str(first_satellite_state.get("name", "")) == str(first_satellite_target.get("name", "")))
	var radius := FlightComputer.EARTH_RADIUS + 200000.0
	var circular_speed := FlightComputer.circular_orbit_speed(radius)
	var state := FlightComputer.orbital_state(Vector2(radius, 0.0), Vector2(0.0, circular_speed))
	assert(bool(state.get("valid", false)))
	assert(bool(state.get("bound", false)))
	assert(absf(float(state.get("eccentricity", 1.0))) < 0.000001)
	assert(absf(float(state.get("apoapsis", 0.0)) - radius) < 1.0)
	assert(absf(float(state.get("periapsis", 0.0)) - radius) < 1.0)

	var burn := FlightComputer.circularisation_burn(Vector2(radius, 0.0), Vector2(120.0, circular_speed * 0.9))
	assert(float(burn.get("delta_v", 0.0)) > 0.0)
	var manual_burn := FlightComputer.manoeuvre_burn_guidance(Vector2(radius, 0.0), Vector2(0.0, circular_speed), 100.0, 50.0)
	assert(bool(manual_burn.get("valid", false)))
	var manual_burn_vector: Vector2 = manual_burn.get("burn_vector", Vector2.ZERO)
	assert(manual_burn_vector.distance_to(Vector2(50.0, 100.0)) < 0.001)
	assert(absf(float(manual_burn.get("delta_v", 0.0)) - sqrt(12500.0)) < 0.001)
	assert(absf(rad_to_deg(float(manual_burn.get("angle_from_prograde", 0.0))) - 26.565051) < 0.001)
	var retrograde_manual_burn := FlightComputer.manoeuvre_burn_guidance(Vector2(radius, 0.0), Vector2(0.0, -circular_speed), 100.0, 50.0)
	assert(Vector2(retrograde_manual_burn.get("burn_vector", Vector2.ZERO)).distance_to(Vector2(50.0, -100.0)) < 0.001)
	var corrected_orbit := FlightComputer.orbital_state(Vector2(radius, 0.0), Vector2(120.0, circular_speed * 0.9) + Vector2(burn.get("burn_vector", Vector2.ZERO)))
	assert(bool(corrected_orbit.get("bound", false)))
	assert(absf(float(corrected_orbit.get("eccentricity", 1.0))) < 0.000001)
	assert(float(corrected_orbit.get("periapsis", 0.0)) > FlightComputer.EARTH_RADIUS + 70000.0)

	var target_radius := FlightComputer.EARTH_RADIUS + 200000.0
	var high_position := Vector2(target_radius + 300000.0, 0.0)
	var high_velocity_speed := FlightComputer.circular_orbit_speed(high_position.length())
	var high_velocity := Vector2(0.0, high_velocity_speed)
	var target_transfer := FlightComputer.target_radius_burn(high_position, high_velocity, target_radius)
	assert(bool(target_transfer.get("valid", false)))
	assert(float(target_transfer.get("delta_v", 0.0)) > 0.0)
	var target_burn_vector: Vector2 = target_transfer.get("burn_vector", Vector2.ZERO)
	var target_orbit := FlightComputer.orbital_state(high_position, high_velocity + target_burn_vector)
	assert(bool(target_orbit.get("bound", false)))
	assert(absf(float(target_orbit.get("periapsis", 0.0)) - target_radius) < 5000.0)
	var finite_burn_profile: Array[Dictionary] = [{
		"thrust": 1500000.0,
		"flow": 500.0,
		"fuel": 30000.0,
		"dry_mass": 0.0
	}]
	var finite_burn_test := AutopilotPlanner.finite_burn_circularization_plan_staged(
		Vector2(target_radius, 0.0),
		Vector2(0.0, circular_speed * 0.9),
		FlightComputer.EARTH_MU,
		target_radius,
		finite_burn_profile,
		100000.0,
		1.0
	)
	assert(bool(finite_burn_test.get("valid", false)), "Finite-burn circularisation planner failed: %s" % str(finite_burn_test))
	assert(float(finite_burn_test.get("duration", 0.0)) > 0.0)
	assert(absf(float(finite_burn_test.get("predicted_periapsis", 0.0)) - target_radius) < 100000.0)
	assert(absf(float(finite_burn_test.get("predicted_apoapsis", 0.0)) - target_radius) < 100000.0)
	var retrograde_finite_burn := AutopilotPlanner.finite_burn_circularization_plan_staged(
		Vector2(target_radius, 0.0),
		Vector2(0.0, -circular_speed * 0.9),
		FlightComputer.EARTH_MU,
		target_radius,
		finite_burn_profile,
		100000.0,
		-1.0
	)
	assert(bool(retrograde_finite_burn.get("valid", false)), "Retrograde finite-burn circularisation planner failed: %s" % str(retrograde_finite_burn))
	assert(float(retrograde_finite_burn.get("duration", 0.0)) > 0.0)
	var retrograde_result := FlightComputer.orbital_state(
		Vector2(retrograde_finite_burn.get("predicted_position", Vector2.ZERO)),
		Vector2(retrograde_finite_burn.get("predicted_velocity", Vector2.ZERO)),
		FlightComputer.EARTH_MU
	)
	assert(bool(retrograde_result.get("bound", false)))
	assert(float(retrograde_result.get("angular_momentum", 0.0)) < 0.0)
	var ascent_profile: Array[Dictionary] = [{
		"sea_level_thrust": 1500000.0,
		"vacuum_thrust": 1500000.0,
		"flow": 100.0,
		"fuel": 20000.0,
		"dry_mass": 15000.0
	}]
	var lunar_ascent := AutopilotPlanner.plan_ascent_trajectory(
		Vector2(FlightComputer.MOON_RADIUS + 0.5, 0.0),
		Vector2.ZERO,
		FlightComputer.MOON_RADIUS,
		FlightComputer.MOON_MU,
		50000.0,
		0.0,
		"Moon",
		ascent_profile,
		60000.0,
		FlightComputer.minimum_safe_orbit_altitude("Moon", FlightComputer.MOON_RADIUS)
	)
	assert(bool(lunar_ascent.get("valid", false)), "Multi-stage ascent optimiser failed: %s" % str(lunar_ascent))
	assert(float(lunar_ascent.get("predicted_apoapsis", 0.0)) >= FlightComputer.MOON_RADIUS + 45000.0)
	assert(float(lunar_ascent.get("burnout_time", 0.0)) > 0.0)
	var landing_rotation_rate := PlanetarySystem.planetary_rotation_rate("Earth")
	var landing_position := Vector2(FlightComputer.EARTH_RADIUS + 10000.0, 0.0)
	var landing_velocity := Vector2(-150.0, landing_rotation_rate * landing_position.length())
	var landing_profile: Array[Dictionary] = [{
		"sea_level_thrust": 1500000.0,
		"vacuum_thrust": 1500000.0,
		"flow": 100.0,
		"fuel": 20000.0,
		"dry_mass": 15000.0
	}]
	var landing_plan := AutopilotPlanner.optimize_landing_trajectory(
		landing_position,
		landing_velocity,
		"Earth",
		FlightComputer.EARTH_RADIUS,
		PlanetarySystem.EARTH_MASS,
		landing_rotation_rate,
		landing_profile,
		35000.0
	)
	assert(bool(landing_plan.get("valid", false)), "Powered landing optimiser failed: %s" % str(landing_plan))
	assert(float(landing_plan.get("touchdown_speed", INF)) <= 8.0)
	assert(float(landing_plan.get("fuel_remaining_percent", -1.0)) >= 0.0)
	assert(int(landing_plan.get("search_candidates", 0)) == 36)
	assert(landing_plan.get("trajectory", PackedVector2Array()).size() > 1)
	var impossible_landing_profile: Array[Dictionary] = [{
		"sea_level_thrust": 10000.0,
		"vacuum_thrust": 10000.0,
		"flow": 1.0,
		"fuel": 10000.0,
		"dry_mass": 15000.0
	}]
	var impossible_landing := AutopilotPlanner.optimize_landing_trajectory(
		landing_position,
		landing_velocity,
		"Earth",
		FlightComputer.EARTH_RADIUS,
		PlanetarySystem.EARTH_MASS,
		landing_rotation_rate,
		impossible_landing_profile,
		35000.0
	)
	assert(not bool(impossible_landing.get("valid", false)), "Landing optimiser accepted a vehicle without enough thrust or propellant.")
	var recovery_position := Vector2(target_radius, 0.0)
	var recovery_velocity := Vector2(0.0, FlightComputer.circular_orbit_speed(target_radius) * 1.5)
	assert(not bool(FlightComputer.orbital_state(recovery_position, recovery_velocity).get("bound", true)))
	var recovery_plan := FlightComputer.parking_orbit_recovery_plan(recovery_position, recovery_velocity, FlightComputer.EARTH_MU, FlightComputer.EARTH_RADIUS, PlanetarySystem.EARTH_SOI_RADIUS, "Earth", 200000.0)
	assert(bool(recovery_plan.get("valid", false)), "Hyperbolic local recovery plan failed: %s" % str(recovery_plan))
	var recovered_velocity: Vector2 = recovery_velocity + Vector2(recovery_plan.get("burn_vector", Vector2.ZERO))
	var recovered_orbit := FlightComputer.orbital_state(recovery_position, recovered_velocity)
	assert(bool(recovered_orbit.get("bound", false)))
	assert(absf(float(recovered_orbit.get("periapsis", 0.0)) - target_radius) < 1.0)
	assert(absf(float(recovered_orbit.get("apoapsis", 0.0)) - target_radius) < 1.0)
	var maximum_safe_altitude := FlightComputer.maximum_stable_orbit_altitude(FlightComputer.EARTH_RADIUS, PlanetarySystem.EARTH_SOI_RADIUS)
	var high_recovery_radius := FlightComputer.EARTH_RADIUS + maximum_safe_altitude + 100000000.0
	var high_recovery_position := Vector2(high_recovery_radius, 0.0)
	var high_recovery_velocity := Vector2(0.0, FlightComputer.circular_orbit_speed(high_recovery_radius) * 0.7)
	var high_recovery := FlightComputer.parking_orbit_recovery_plan(high_recovery_position, high_recovery_velocity, FlightComputer.EARTH_MU, FlightComputer.EARTH_RADIUS, PlanetarySystem.EARTH_SOI_RADIUS, "Earth", 200000.0)
	assert(bool(high_recovery.get("valid", false)), "High-orbit staged recovery was rejected: %s" % str(high_recovery))
	assert(bool(high_recovery.get("staged", false)), "High-orbit recovery was not marked as staged")
	var high_recovery_orbit := FlightComputer.orbital_state(high_recovery_position, high_recovery_velocity + Vector2(high_recovery.get("burn_vector", Vector2.ZERO)))
	assert(absf(float(high_recovery_orbit.get("periapsis", 0.0)) - float(high_recovery.get("target_radius", 0.0))) < 5000.0)
	var atmosphere_height := PlanetarySystem.planetary_atmosphere_height("Earth")
	var low_recovery_radius := FlightComputer.EARTH_RADIUS + maxf(1000.0, atmosphere_height) + 10000.0
	var low_recovery_position := Vector2(low_recovery_radius, 0.0)
	var low_recovery_velocity := Vector2(0.0, FlightComputer.circular_orbit_speed(low_recovery_radius) * 0.8)
	var low_recovery := FlightComputer.parking_orbit_recovery_plan(low_recovery_position, low_recovery_velocity, FlightComputer.EARTH_MU, FlightComputer.EARTH_RADIUS, PlanetarySystem.EARTH_SOI_RADIUS, "Earth", 200000.0)
	assert(bool(low_recovery.get("valid", false)), "Low-orbit staged recovery was rejected: %s" % str(low_recovery))
	assert(bool(low_recovery.get("staged", false)), "Low-orbit recovery was not marked as staged")
	var low_recovery_orbit := FlightComputer.orbital_state(low_recovery_position, low_recovery_velocity + Vector2(low_recovery.get("burn_vector", Vector2.ZERO)))
	assert(absf(float(low_recovery_orbit.get("apoapsis", 0.0)) - float(low_recovery.get("target_radius", 0.0))) < 5000.0)
	assert(not bool(FlightComputer.parking_orbit_recovery_plan(Vector2(PlanetarySystem.EARTH_RADIUS + PlanetarySystem.EARTH_SOI_RADIUS * 1.1, 0.0), Vector2.ZERO, FlightComputer.EARTH_MU, FlightComputer.EARTH_RADIUS, PlanetarySystem.EARTH_SOI_RADIUS, "Earth").get("valid", true)))
	assert(FlightComputer._segment_intersects_circle(Vector2(-10.0, 0.0), Vector2(10.0, 0.0), Vector2.ZERO, 2.0))
	assert(FlightComputer._segment_intersects_circle(Vector2(0.0, 0.0), Vector2(0.0, 0.0), Vector2.ZERO, 2.0))
	assert(not FlightComputer._segment_intersects_circle(Vector2(-10.0, 3.0), Vector2(10.0, 3.0), Vector2.ZERO, 2.0))
	var distant_origin := 1.495978707e11
	var precise_segment_start := PackedFloat64Array([distant_origin, 2500.0])
	var precise_segment_end := PackedFloat64Array([distant_origin, -2500.0])
	var precise_segment_center := PackedFloat64Array([distant_origin, 0.0])
	assert(FlightComputer._segment_intersects_circle_precise(precise_segment_start, precise_segment_end, precise_segment_center, 1000.0))
	var precise_miss_center := PackedFloat64Array([distant_origin + 2000.0, 0.0])
	assert(not FlightComputer._segment_intersects_circle_precise(precise_segment_start, precise_segment_end, precise_miss_center, 1000.0))
	var mars_target_components: PackedFloat64Array = FlightComputer._simulated_target_state(0, 0.0).position_components
	var expected_mars_components: PackedFloat64Array = PlanetarySystem.planet_position_relative_to_earth_components("Mercury", 0.0)
	assert(absf(mars_target_components[0] - expected_mars_components[0]) < 0.001)
	assert(absf(mars_target_components[1] - expected_mars_components[1]) < 0.001)
	var gravity_snapshot := PlanetarySystem.gravity_body_states(0.0)
	var expected_body_count := 9
	for planet in PlanetarySystem.get_planet_catalog():
		if str(planet.get("name", "")) != "Earth":
			expected_body_count += planet.get("satellites", []).size()
	assert(gravity_snapshot.get("bodies", []).size() == expected_body_count)
	for body in gravity_snapshot.get("surface_bodies", []):
		assert(body.get("position_components", PackedFloat64Array()) is PackedFloat64Array)
		assert(body.get("velocity_components", PackedFloat64Array()) is PackedFloat64Array)
		assert(body.position_components.size() == 2)
		assert(body.velocity_components.size() == 2)
	var snapshot_gravity := PlanetarySystem.gravity_acceleration_from_states(Vector2(0.0, -radius), gravity_snapshot)
	assert(snapshot_gravity.is_finite())
	var heliocentric_gravity := PlanetarySystem.gravity_acceleration_from_heliocentric_states(Vector2(0.0, -radius), gravity_snapshot)
	assert(heliocentric_gravity.is_finite())
	assert(heliocentric_gravity.distance_to(snapshot_gravity) < 0.0001)
	var mars_test_x := 2.2794e11
	var mars_test_altitude := 150000.0
	var mars_test_radius := 3.3895e6
	var mars_test_distance := mars_test_radius + mars_test_altitude
	var mars_test_position := PackedFloat64Array([mars_test_x + mars_test_distance, 0.0])
	var mars_test_states := {
		"bodies": [{
			"name": "Mars",
			"mass": 6.4171e23,
			"position": Vector2(mars_test_x, 0.0),
			"position_components": PackedFloat64Array([mars_test_x, 0.0]),
			"radius": mars_test_radius
		}]
	}
	var precise_mars_gravity := PlanetarySystem.gravity_acceleration_from_precise_states(mars_test_position, mars_test_states)
	var expected_mars_gravity := -PlanetarySystem.G * PlanetarySystem.EARTH_MASS / pow(mars_test_position[0], 2.0) - PlanetarySystem.G * 6.4171e23 / pow(mars_test_distance, 2.0) - PlanetarySystem.G * 6.4171e23 / pow(mars_test_x, 2.0)
	assert(absf(precise_mars_gravity.x - expected_mars_gravity) < 0.000001)
	assert(absf(precise_mars_gravity.y) < 0.000001)
	var earth_only_gravity := Vector2(0.0, 1.0) * PlanetarySystem.G * PlanetarySystem.EARTH_MASS / (radius * radius)
	assert(heliocentric_gravity.distance_to(earth_only_gravity) < 0.001)

	var transfer := FlightComputer.hohmann_transfer(radius, FlightComputer.EARTH_RADIUS + 35786000.0)
	assert(bool(transfer.get("valid", false)))
	assert(float(transfer.get("total_delta_v", 0.0)) > 0.0)
	assert(float(transfer.get("transfer_time", 0.0)) > 0.0)

	var mars_transfer := FlightComputer.interplanetary_transfer(2, 200000.0)
	assert(bool(mars_transfer.get("valid", false)))
	assert(float(mars_transfer.get("departure_delta_v", 0.0)) > 0.0)
	assert(float(mars_transfer.get("arrival_delta_v", 0.0)) > 0.0)
	assert(float(mars_transfer.get("transfer_time", 0.0)) > 100.0 * 86400.0)
	var departure_wait := FlightComputer.departure_wait_time(2, 0.0)
	assert(departure_wait >= 0.0)
	assert(departure_wait < 900.0 * 86400.0)
	var mars_departure_direction := FlightComputer.departure_periapsis_direction(2, 0.0, radius)
	assert(absf(mars_departure_direction.length() - 1.0) < 0.000001)
	for target_index in range(7):
		var destination := FlightComputer.interplanetary_transfer(target_index, 200000.0)
		assert(bool(destination.get("valid", false)))
		assert(float(destination.get("departure_delta_v", 0.0)) > 0.0)
		assert(float(destination.get("arrival_delta_v", 0.0)) > 0.0)
		var target_wait := FlightComputer.departure_wait_time(target_index, 0.0)
		assert(target_wait >= 0.0 and target_wait < 900.0 * 86400.0)
		var target_direction := FlightComputer.departure_periapsis_direction(target_index, 0.0, radius)
		assert(absf(target_direction.length() - 1.0) < 0.000001)

	var mars_position := PlanetarySystem.planet_position_relative_to_earth("Mars", 86400.0 * 100.0)
	var mars_velocity := PlanetarySystem.planet_velocity_relative_to_earth("Mars", 86400.0 * 100.0)
	assert(mars_position.length() > 1.0e11)
	assert(mars_velocity.length() > 1000.0)
	var ephemeris_time := 86400.0 * 250.0
	var numerical_mars_velocity := (
		PlanetarySystem.planet_position_relative_to_earth("Mars", ephemeris_time + 86400.0)
		- PlanetarySystem.planet_position_relative_to_earth("Mars", ephemeris_time - 86400.0)
	) / 172800.0
	var mars_velocity_error := numerical_mars_velocity.distance_to(PlanetarySystem.planet_velocity_relative_to_earth("Mars", ephemeris_time))
	assert(mars_velocity_error < 5.0)
	var mars_planet: Dictionary = PlanetarySystem._planet_data("Mars")
	var precise_step := minf(float(mars_planet.orbital_period) * 86400.0 * 0.001, 86400.0)
	var precise_before := PlanetarySystem._planet_relative_position_components(mars_planet, ephemeris_time - precise_step)
	var precise_after := PlanetarySystem._planet_relative_position_components(mars_planet, ephemeris_time + precise_step)
	var precise_mars_velocity := Vector2(
		(precise_after[0] - precise_before[0]) / (2.0 * precise_step),
		(precise_after[1] - precise_before[1]) / (2.0 * precise_step)
	)
	assert(precise_mars_velocity.distance_to(PlanetarySystem.planet_velocity_relative_to_earth("Mars", ephemeris_time)) < 1.0)
	assert(PlanetarySystem.planet_soi_radius("Mars") > 1.0e8)
	assert(PlanetarySystem.moon_soi_radius() > 1.0e7)
	assert(absf(PlanetarySystem.planetary_atmosphere_density("Mars", 0.0) - 0.020) < 0.000001)
	assert(absf(PlanetarySystem.planetary_atmosphere_density("Venus", 0.0) - 65.0) < 0.000001)
	assert(PlanetarySystem.planetary_atmosphere_density("Jupiter", 0.0) > 0.1)
	assert(PlanetarySystem.planetary_atmosphere_density("Mercury", 0.0) == 0.0)
	assert(PlanetarySystem.planetary_atmosphere_density("Mars", 200000.0) == 0.0)
	var simulation: Variant = SimulationView.new()
	simulation.sim_time = 86400.0 * 100.0
	var mars_surface_position_for_view := mars_position + Vector2(3.3895e6 + 150000.0, 0.0)
	var mars_local_body: Dictionary = simulation._nearest_body_state(mars_surface_position_for_view)
	assert(str(mars_local_body.get("name", "")) == "Mars")
	assert(absf(float(mars_local_body.get("distance", 0.0)) - (3.3895e6 + 150000.0)) < 50000.0)
	var precision_simulation: Variant = SimulationView.new()
	precision_simulation.set_rocket_design(RocketDesign.create_default())
	precision_simulation.sim_time = ephemeris_time
	precision_simulation.landed = false
	var mars_position_components := PlanetarySystem._planet_relative_position_components(mars_planet, ephemeris_time)
	var mars_local_radius := 3.3895e6 + 150000.0
	precision_simulation._set_rocket_position_components(mars_position_components[0] + mars_local_radius, mars_position_components[1])
	var precise_local_body: Dictionary = precision_simulation._nearest_body_state(precision_simulation.rocket_position, precision_simulation.rocket_position_precise)
	assert(str(precise_local_body.get("name", "")) == "Mars")
	assert(absf(float(precise_local_body.get("distance", 0.0)) - mars_local_radius) < 1.0)
	var mars_local_speed := sqrt(PlanetarySystem.G * 6.4171e23 / mars_local_radius)
	precision_simulation.velocity = PlanetarySystem.planet_velocity_relative_to_earth("Mars", ephemeris_time) + Vector2(0.0, mars_local_speed)
	precision_simulation._physics_step(0.1)
	var precise_local_body_after: Dictionary = precision_simulation._nearest_body_state(precision_simulation.rocket_position, precision_simulation.rocket_position_precise)
	assert(str(precise_local_body_after.get("name", "")) == "Mars")
	assert(absf(float(precise_local_body_after.get("distance", 0.0)) - mars_local_radius) < 100.0)
	precision_simulation.sim_time = ephemeris_time
	var moon_position_components: PackedFloat64Array = PlanetarySystem.moon_state(ephemeris_time).position_components
	var moon_local_radius := PlanetarySystem.MOON_RADIUS + 150000.0
	precision_simulation._set_rocket_position_components(moon_position_components[0] + moon_local_radius, moon_position_components[1])
	var precise_moon_body: Dictionary = precision_simulation._nearest_body_state(precision_simulation.rocket_position, precision_simulation.rocket_position_precise)
	assert(str(precise_moon_body.get("name", "")) == "Moon")
	assert(absf(float(precise_moon_body.get("distance", 0.0)) - moon_local_radius) < 1.0)
	var moon_local_speed := sqrt(PlanetarySystem.G * PlanetarySystem.MOON_MASS / moon_local_radius)
	precision_simulation.velocity = PlanetarySystem.moon_velocity(ephemeris_time) + Vector2(0.0, moon_local_speed)
	precision_simulation._physics_step(0.1)
	var precise_moon_body_after: Dictionary = precision_simulation._nearest_body_state(precision_simulation.rocket_position, precision_simulation.rocket_position_precise)
	assert(str(precise_moon_body_after.get("name", "")) == "Moon")
	assert(absf(float(precise_moon_body_after.get("distance", 0.0)) - moon_local_radius) < 100.0)
	var landed_moon_simulation: Variant = SimulationView.new()
	landed_moon_simulation.sim_time = ephemeris_time
	var landed_moon_state: Dictionary = landed_moon_simulation._surface_body_state("Moon")
	var landed_normal := Vector2.RIGHT
	landed_moon_simulation._set_rocket_position_relative_to_body(landed_moon_state, landed_normal * (PlanetarySystem.MOON_RADIUS + 0.1))
	landed_moon_simulation.velocity = landed_moon_state.velocity + Vector2(-landed_normal.y, landed_normal.x) * PlanetarySystem.MOON_RADIUS * float(landed_moon_state.rotation_rate)
	landed_moon_simulation._handle_body_contact()
	assert(landed_moon_simulation.landed)
	assert(landed_moon_simulation.landed_body_name == "Moon")
	landed_moon_simulation._physics_step(1000.0)
	var landed_moon_state_after: Dictionary = landed_moon_simulation._surface_body_state("Moon")
	assert(absf(landed_moon_simulation._relative_position_to_body(landed_moon_state_after).length() - (PlanetarySystem.MOON_RADIUS + 0.5)) < 1.0)
	assert(absf(angle_difference(landed_moon_simulation.landed_surface_normal.angle(), landed_normal.angle() + float(landed_moon_state.rotation_rate) * 1000.0)) < 0.000001)
	landed_moon_simulation.free()
	var staged_save_sim: Variant = SimulationView.new()
	var staged_design: Dictionary = RocketDesign.create_default()
	var staged_stage: Dictionary = staged_design.stages[0].duplicate(true)
	staged_design["stages"] = [staged_stage.duplicate(true), staged_stage.duplicate(true)]
	staged_save_sim.set_rocket_design(staged_design)
	staged_save_sim.stage_index = 1
	var remaining_fuel := RocketDesign.stage_total_fuel_capacity(staged_stage) * 0.5
	staged_save_sim.stage_fuel_remaining[0] = 0.0
	staged_save_sim.stage_fuel_remaining[1] = remaining_fuel
	staged_save_sim.fuel = remaining_fuel
	var staged_save_data: Dictionary = staged_save_sim.get_save_data()
	var staged_saved_design: Dictionary = staged_save_data.get("rocket_design", {})
	assert(int(staged_save_data.get("stage_index", -1)) == 0, "Saved vehicle did not rebase its active stage")
	assert((staged_saved_design.get("stages", []) as Array).size() == staged_design.stages.size() - 1, "Discarded stages remained in the saved vehicle")
	assert((staged_save_data.get("stage_fuel_remaining", []) as Array).size() == staged_design.stages.size() - 1, "Saved stage fuel did not match the remaining stack")
	var restored_staged_sim: Variant = SimulationView.new()
	assert(restored_staged_sim.load_save_data(staged_save_data), "Staged vehicle save could not be restored")
	assert(restored_staged_sim.stage_index == 0, "Reload restored a discarded stage index")
	assert(restored_staged_sim.rocket_stages.size() == staged_design.stages.size() - 1, "Reload restored discarded rocket stages")
	assert(is_equal_approx(restored_staged_sim.fuel, remaining_fuel), "Reload changed active-stage fuel")
	staged_save_sim.free()
	restored_staged_sim.free()
	var precise_save_data: Dictionary = precision_simulation.get_save_data()
	var restored_precision_simulation: Variant = SimulationView.new()
	restored_precision_simulation.load_save_data(precise_save_data)
	assert(absf(restored_precision_simulation.rocket_position_precise[0] - precision_simulation.rocket_position_precise[0]) < 0.000001)
	assert(absf(restored_precision_simulation.rocket_position_precise[1] - precision_simulation.rocket_position_precise[1]) < 0.000001)
	restored_precision_simulation.free()
	precision_simulation.free()
	var moon_surface_position := PlanetarySystem.moon_position(simulation.sim_time) + Vector2(PlanetarySystem.MOON_RADIUS + 100000.0, 0.0)
	var moon_local_body: Dictionary = simulation._nearest_body_state(moon_surface_position)
	assert(str(moon_local_body.get("name", "")) == "Moon")
	var earth_local_body: Dictionary = simulation._nearest_body_state(Vector2(0.0, -FlightComputer.EARTH_RADIUS - 2.0))
	assert(str(earth_local_body.get("name", "")) == "Earth")

	var earth_surface_state: Dictionary = simulation._surface_body_state("Earth")
	simulation.rocket_position = Vector2(float(earth_surface_state.radius) + 0.1, 0.0)
	simulation.velocity = Vector2(0.0, float(earth_surface_state.radius) * float(earth_surface_state.rotation_rate))
	simulation.throttle = 0.0
	simulation._handle_body_contact()
	assert(simulation.landed)
	assert(simulation.landed_body_name == "Earth")

	var crash_sim: Variant = SimulationView.new()
	crash_sim.sim_time = simulation.sim_time
	var crash_body: Dictionary = crash_sim._surface_body_state("Earth")
	crash_sim.rocket_position = Vector2(float(crash_body.radius) + 0.1, 0.0)
	crash_sim.velocity = Vector2(1000.0, 0.0)
	crash_sim._handle_body_contact()
	assert(crash_sim.crashed)
	assert(not crash_sim.landed)

	var mars_surface_position := mars_position + Vector2(3.3895e6, 0.0)
	var mars_surface_gravity := PlanetarySystem.gravity_acceleration(mars_surface_position, 86400.0 * 100.0)
	assert(mars_surface_gravity.length() > 1.0)

	var mars_mu := FlightComputer.G * 6.4171e23
	var arrival_position := Vector2(1.0e7, 0.0)
	var arrival_velocity := Vector2(500.0, 7000.0)
	var target_orbit_altitude := 250000.0
	var capture := FlightComputer.arrival_capture_burn(arrival_position, arrival_velocity, mars_mu, 3.3895e6, target_orbit_altitude)
	assert(bool(capture.get("valid", false)))
	assert(float(capture.get("delta_v", 0.0)) > 0.0)
	assert(float(capture.get("total_delta_v", 0.0)) >= float(capture.get("delta_v", 0.0)))
	var captured_orbit := FlightComputer.orbital_state(arrival_position, capture.desired_velocity, mars_mu)
	assert(bool(captured_orbit.get("bound", false)))
	assert(float(captured_orbit.get("eccentricity", 0.0)) > 0.0)
	assert(absf(float(captured_orbit.get("apoapsis", 0.0)) - arrival_position.length()) < 1.0)
	assert(absf(float(captured_orbit.get("periapsis", 0.0)) - (3.3895e6 + target_orbit_altitude)) < 1.0)
	assert(not bool(FlightComputer.arrival_capture_burn(Vector2(3.4e6, 0.0), Vector2.ZERO, mars_mu, 3.3895e6).get("valid", true)))

	var moon_transfer := FlightComputer.interplanetary_transfer(-1, 200000.0)
	assert(bool(moon_transfer.get("valid", false)))
	assert(float(moon_transfer.get("departure_delta_v", 0.0)) > 0.0)
	assert(float(moon_transfer.get("arrival_delta_v", 0.0)) > 0.0)
	var moon_wait := FlightComputer.departure_wait_time(-1, 0.0, Vector2(radius, 0.0))
	assert(moon_wait >= 0.0)
	assert(moon_wait < 86400.0)
	var moon_departure_direction := FlightComputer.departure_periapsis_direction(-1, 0.0, radius)
	assert(absf(moon_departure_direction.length() - 1.0) < 0.000001)


	var sample_design := {
		"payload_mass": 1000.0,
		"stages": [
			{"dry_mass": 1000.0, "fuel_capacity": 9000.0, "vacuum_thrust": 100000.0, "flow": 10.0},
			{"dry_mass": 500.0, "fuel_capacity": 4000.0, "vacuum_thrust": 50000.0, "flow": 5.0}
		]
	}
	var full_vehicle_delta_v := FlightComputer.available_delta_v(sample_design)
	var partial_vehicle_delta_v := FlightComputer.available_delta_v(sample_design, 0, 4500.0)
	var upper_stage_delta_v := FlightComputer.available_delta_v(sample_design, 1, 4000.0)
	assert(full_vehicle_delta_v > partial_vehicle_delta_v)
	assert(partial_vehicle_delta_v > 0.0)
	assert(upper_stage_delta_v > 0.0)
	assert(upper_stage_delta_v < full_vehicle_delta_v)

	var earth_destination := FlightComputer._simulated_target_state(-2, 0.0)
	var earth_destination_position: Vector2 = earth_destination.get("position", Vector2.ONE)
	assert(is_equal_approx(earth_destination_position.length(), 0.0))
	assert(is_equal_approx(float(earth_destination.get("mass", 0.0)), PlanetarySystem.EARTH_MASS))
	var earth_orbit_radius := PlanetarySystem.EARTH_RADIUS + 3000000.0
	var earth_orbit_speed := FlightComputer.circular_orbit_speed(earth_orbit_radius)
	var propagated_wait := FlightComputer._propagate_wait_state(PackedFloat64Array([0.0, -earth_orbit_radius]), Vector2(earth_orbit_speed, 0.0), 0.0, 3600.0)
	assert(bool(propagated_wait.get("valid", false)), "Stable parking-orbit propagation failed: %s" % str(propagated_wait))
	var propagated_position: PackedFloat64Array = propagated_wait.position_components
	var propagated_orbit := FlightComputer.orbital_state(Vector2(propagated_position[0], propagated_position[1]), propagated_wait.velocity)
	assert(bool(propagated_orbit.get("bound", false)))
	assert(float(propagated_orbit.get("periapsis", 0.0)) > PlanetarySystem.EARTH_RADIUS + FlightComputer.minimum_safe_orbit_altitude("Earth", PlanetarySystem.EARTH_RADIUS))
	assert(FlightComputer._has_safe_parking_orbit_at(propagated_position, propagated_wait.velocity, 3600.0, "Earth"))
	var waiting_sim: Variant = SimulationView.new()
	waiting_sim.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	waiting_sim.landed = false
	var departure_wait_state := FlightComputer._propagate_wait_state(PackedFloat64Array([0.0, -earth_orbit_radius]), Vector2(earth_orbit_speed, 0.0), 0.0, 86400.0)
	assert(bool(departure_wait_state.get("valid", false)), "Future departure propagation failed: %s" % str(departure_wait_state))
	var departure_position: PackedFloat64Array = departure_wait_state.position_components
	var departure_velocity: Vector2 = departure_wait_state.velocity
	waiting_sim._set_rocket_position_components(departure_position[0], departure_position[1])
	waiting_sim.velocity = departure_velocity
	waiting_sim.sim_time = 86400.0
	waiting_sim.autopilot_enabled = true
	waiting_sim.guidance_enabled = true
	waiting_sim.autopilot_planet_index = -1
	waiting_sim.autopilot_target_altitude = 300000.0
	waiting_sim.autopilot_phase = "WAIT_WINDOW"
	waiting_sim.autopilot_precomputed_transfer_plan = {
		"valid": true,
		"target_id": -1,
		"target_altitude": 300000.0,
		"departure_time_seconds": 86400.0,
		"planned_at_time": 86400.0,
		"planned_position": Vector2(departure_position[0], departure_position[1]),
		"planned_velocity": departure_velocity,
		"departure_direction": Vector2.RIGHT,
		"departure_delta_v": 100.0,
		"transfer_time": 10000.0
	}
	var restored_waiting_sim: Variant = SimulationView.new()
	assert(restored_waiting_sim.load_save_data(waiting_sim.get_save_data()), "Could not restore a saved departure-window plan")
	assert(not restored_waiting_sim.autopilot_precomputed_transfer_plan.is_empty(), "Saved departure-window plan was lost")
	restored_waiting_sim._update_guidance(0.1)
	assert(restored_waiting_sim.autopilot_phase == "TRANSFER_BURN", "Validated departure plan was not handed directly to the burn phase")
	assert(is_equal_approx(restored_waiting_sim.autopilot_burn_remaining, 100.0), "Autopilot discarded the stored departure solution and recalculated it")
	assert(is_equal_approx(restored_waiting_sim.autopilot_transfer_duration, 10000.0))
	assert(restored_waiting_sim.autopilot_precomputed_transfer_plan.is_empty())
	waiting_sim.free()
	restored_waiting_sim.free()
	var local_transfer_plan := FlightComputer.simulated_transfer_search_precise(PackedFloat64Array([0.0, -earth_orbit_radius]), Vector2(earth_orbit_speed, 0.0), 0.0, -2, 5000.0, 0.0, false, 3000000.0)
	assert(bool(local_transfer_plan.get("valid", false)), "Local Earth-orbit transfer failed: %s" % str(local_transfer_plan))
	assert(float(local_transfer_plan.get("total_delta_v", INF)) < 100.0, "Local Earth-orbit transfer exceeded its expected delta-v: %s" % str(local_transfer_plan))
	var invalid_transfer_plan := FlightComputer.simulated_transfer_search(Vector2.ZERO, Vector2.ZERO, 0.0, -3, 5000.0)
	assert(not bool(invalid_transfer_plan.get("valid", true)))

	var manoeuvre_sim: Variant = SimulationView.new()
	manoeuvre_sim.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	manoeuvre_sim.infinite_weightless_fuel = true
	var manoeuvre_radius: float = FlightComputer.EARTH_RADIUS + 200000.0
	var manoeuvre_speed: float = FlightComputer.circular_orbit_speed(manoeuvre_radius)
	manoeuvre_sim.landed = false
	manoeuvre_sim.rocket_position = Vector2(0.0, -manoeuvre_radius)
	manoeuvre_sim.velocity = Vector2(manoeuvre_speed, 0.0)
	manoeuvre_sim.rotation_angle = PI * 0.5
	manoeuvre_sim.autopilot_enabled = true
	manoeuvre_sim.guidance_enabled = true
	manoeuvre_sim.autopilot_phase = "MANEUVER_BURN"
	manoeuvre_sim.autopilot_burn_direction = Vector2.RIGHT
	manoeuvre_sim.autopilot_burn_remaining = 10.0
	for _iteration in range(6):
		manoeuvre_sim._autopilot_attitude_control(PI * 0.5, 0.01, true)
		manoeuvre_sim.rotation_angle = PI * 0.5 - manoeuvre_sim.gimbal_angle
	manoeuvre_sim._update_guidance(0.01)
	assert(manoeuvre_sim.thrust_key_down)
	manoeuvre_sim._physics_step(1.0)
	assert(manoeuvre_sim.autopilot_phase == "COMPLETE")
	assert(manoeuvre_sim.autopilot_complete)
	var manual_tracking_sim: Variant = SimulationView.new()
	manual_tracking_sim.set_rocket_design(RocketDesign.create_default())
	manual_tracking_sim.landed = false
	manual_tracking_sim.infinite_weightless_fuel = true
	manual_tracking_sim._set_rocket_position_components(0.0, -manoeuvre_radius)
	manual_tracking_sim.velocity = Vector2(manoeuvre_speed, 0.0)
	manual_tracking_sim.rotation_angle = Vector2.RIGHT.angle() - Vector2.UP.angle()
	manual_tracking_sim.manual_burn_tracking_enabled = true
	manual_tracking_sim.manual_burn_target_vector = Vector2.RIGHT * 100.0
	manual_tracking_sim.manual_burn_accumulated_vector = Vector2.ZERO
	manual_tracking_sim.thrust_key_down = true
	manual_tracking_sim._physics_step(0.1)
	assert(manual_tracking_sim.manual_burn_accumulated_vector.dot(Vector2.RIGHT) > 0.0, "Manual burn tracking did not record actual thrust impulse")
	assert(not manual_tracking_sim.autopilot_enabled, "Manual burn tracking unexpectedly engaged autopilot")
	manual_tracking_sim.manual_flight_plan = {
		"active": true,
		"target_name": "Mars",
		"phase": "DEPARTURE_BURN",
		"departure_time": 10.0,
		"transfer_time": 1000.0,
		"departure_delta_v": 100.0,
		"target_altitude": 200000.0,
		"burn_delta_v": 100.0,
		"departure_direction": Vector2.RIGHT,
		"burn_vector": Vector2.RIGHT * 100.0
	}
	var manual_save_data: Dictionary = manual_tracking_sim.get_save_data()
	var restored_manual_sim: Variant = SimulationView.new()
	assert(restored_manual_sim.load_save_data(manual_save_data), "Manual flight plan save could not be restored")
	assert(bool(restored_manual_sim.manual_flight_plan.get("active", false)), "Manual flight plan was lost on save/load")
	assert(str(restored_manual_sim.manual_flight_plan.get("phase", "")) == "DEPARTURE_BURN")
	assert(Vector2(restored_manual_sim.manual_flight_plan.get("burn_vector", Vector2.ZERO)).distance_to(Vector2.RIGHT * 100.0) < 0.001)
	assert(restored_manual_sim.manual_burn_tracking_enabled)
	manual_tracking_sim.free()
	restored_manual_sim.free()
	var route_sim: Variant = SimulationView.new()
	route_sim.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	route_sim.infinite_weightless_fuel = true
	route_sim.landed = false
	route_sim.rocket_position = Vector2(0.0, -manoeuvre_radius)
	route_sim.velocity = Vector2(manoeuvre_speed, 0.0)
	route_sim.rotation_angle = PI * 0.5
	route_sim.autopilot_enabled = true
	route_sim.guidance_enabled = true
	var route_nodes: Array[Dictionary] = [
		{"time": 10.0, "prograde": 5.0, "radial": 0.0},
		{"time": 20.0, "prograde": 5.0, "radial": 0.0}
	]
	route_sim.autopilot_route_nodes = route_nodes
	route_sim.autopilot_phase = "ROUTE_COAST"
	for _iteration in range(6):
		route_sim._autopilot_attitude_control(PI * 0.5, 0.01, true)
		route_sim.rotation_angle = PI * 0.5 - route_sim.gimbal_angle
	route_sim._update_guidance(0.01)
	assert(route_sim.autopilot_phase == "ROUTE_COAST")
	route_sim.sim_time = 10.0
	route_sim._update_guidance(0.01)
	assert(route_sim.autopilot_phase == "ROUTE_BURN")
	route_sim._physics_step(2.0)
	assert(route_sim.autopilot_phase == "ROUTE_COAST")
	assert(route_sim.autopilot_route_node_index == 1)
	route_sim.sim_time = 20.0
	route_sim._update_guidance(0.01)
	assert(route_sim.autopilot_phase == "ROUTE_BURN")
	route_sim._physics_step(2.0)
	assert(route_sim.autopilot_phase == "COMPLETE")
	assert(route_sim.autopilot_complete)
	route_sim.free()

	var planner_sim: Variant = SimulationView.new()
	planner_sim.set_rocket_design(RocketDesign.create_default())
	planner_sim.landed = false
	planner_sim.discovered_body_names["Moon"] = true
	planner_sim.discovered_body_names["Mars"] = true
	planner_sim.visited_body_names.erase("Moon")
	planner_sim.visited_body_names.erase("Mars")
	planner_sim.rocket_position = Vector2(0.0, -manoeuvre_radius)
	planner_sim.velocity = Vector2(manoeuvre_speed, 0.0)
	var route_planner_window: Window = RoutePlanner.new()
	root.add_child(route_planner_window)
	route_planner_window.configure(planner_sim, RocketDesign.create_default())
	assert(route_planner_window.navigation_moon_dropdown.get_item_text(1) == "Moon", "Telescope-spotted Moon should appear in the Flight Computer")
	assert(route_planner_window.navigation_moon_dropdown.get_item_id(1) == -1, "Moon target ID must remain distinct from planet indices")
	assert(not route_planner_window.navigation_moon_dropdown.is_item_disabled(1), "Telescope-spotted Moon should be selectable before visiting")
	var mars_option := -1
	for option_index in range(route_planner_window.navigation_planet_dropdown.item_count):
		if route_planner_window.navigation_planet_dropdown.get_item_text(option_index) == "Mars":
			mars_option = option_index
	assert(mars_option >= 0, "Telescope-spotted Mars should appear in the Flight Computer")
	assert(not route_planner_window.navigation_planet_dropdown.is_item_disabled(mars_option), "Telescope-spotted Mars should be selectable before visiting")
	route_planner_window.navigation_plan_valid = true
	route_planner_window.navigation_plan = {"target_id": route_planner_window.navigation_planet_dropdown.get_item_id(mars_option), "target_name": "Mars"}
	route_planner_window._refresh_navigation_state()
	assert(route_planner_window.navigation_engage_button.disabled, "Autopilot must remain locked until Mars has been visited")
	assert(not route_planner_window.manual_navigation_button.disabled, "Manual Flight Computer guidance should remain available for telescope-only targets")
	planner_sim.visited_body_names["Mars"] = true
	route_planner_window._refresh_navigation_state()
	assert(not route_planner_window.navigation_engage_button.disabled, "Autopilot should unlock after physically visiting Mars")
	planner_sim.visited_body_names.erase("Mars")
	route_planner_window.navigation_plan_valid = false
	route_planner_window.navigation_plan.clear()
	assert(route_planner_window.interface_scroll is ScrollContainer)
	assert(route_planner_window.target_x_input is SpinBox)
	assert(route_planner_window.target_y_input is SpinBox)
	assert(route_planner_window.route_time_input.max_value >= 8760.0)
	assert(route_planner_window.navigation_planet_dropdown is OptionButton)
	assert(route_planner_window.navigation_moon_dropdown is OptionButton)
	assert(route_planner_window.navigation_altitude_input is SpinBox)
	assert(route_planner_window.navigation_moon_dropdown.get_selected_id() == -2)
	route_planner_window.navigation_altitude_input.value = 300.0
	route_planner_window._calculate_destination_plan()
	assert(route_planner_window.navigation_plan_valid)
	assert(float(route_planner_window.navigation_plan.get("delta_v", INF)) > 0.0)
	assert(route_planner_window.navigation_report.text.contains("ORBIT CHANGE SOLVED"))
	assert(route_planner_window.manual_navigation_button is Button)
	route_planner_window.manual_navigation_button.emit_signal("pressed")
	assert(bool(planner_sim.manual_flight_plan.get("active", false)), "Manual local-orbit plan was not created")
	assert(planner_sim.manual_flight_plan.get("phase", "") == "LOCAL_BURN")
	assert(planner_sim.manual_burn_tracking_enabled)
	assert(not planner_sim.autopilot_enabled, "Manual flight-computer mode engaged autopilot")
	planner_sim.manual_burn_accumulated_vector = planner_sim.manual_burn_target_vector
	planner_sim.thrust_key_down = false
	route_planner_window._update_manual_flight_plan()
	assert(planner_sim.manual_flight_plan.get("phase", "") == "LOCAL_COAST", "Manual local transfer did not coast to its target apsis")
	var manual_target_radius: float = float(planner_sim.manual_flight_plan.get("target_radius", 0.0))
	planner_sim._set_rocket_position_components(0.0, -manual_target_radius)
	planner_sim.velocity = Vector2(FlightComputer.circular_orbit_speed(manual_target_radius) * 1.1, 0.0)
	route_planner_window._update_manual_flight_plan()
	assert(planner_sim.manual_flight_plan.get("phase", "") == "LOCAL_CIRCULARISE", "Manual local transfer did not arm its circularisation burn")
	assert(planner_sim.manual_burn_tracking_enabled)
	route_planner_window.manual_navigation_button.emit_signal("pressed")
	assert(planner_sim.manual_flight_plan.is_empty(), "Manual plan cancellation did not clear the plan")
	var mars_target_id := -1
	for target_index in range(FlightComputer.PLANET_TARGETS.size()):
		if str(FlightComputer.PLANET_TARGETS[target_index].get("name", "")) == "Mars":
			mars_target_id = target_index
	assert(mars_target_id >= 0)
	route_planner_window.navigation_plan = {
		"valid": true,
		"target_id": mars_target_id,
		"target_name": "Mars",
		"target_altitude": 200000.0,
		"local": false,
		"deep_space_start": false,
		"planned_at_time": planner_sim.sim_time,
		"planned_position": planner_sim.rocket_position,
		"planned_velocity": planner_sim.velocity,
		"departure_direction": Vector2.RIGHT,
		"departure_delta_v": 100.0,
		"capture_delta_v": 500.0,
		"total_delta_v": 600.0,
		"transfer_time": 86400.0
	}
	route_planner_window.navigation_plan_valid = true
	route_planner_window._refresh_navigation_state()
	route_planner_window.manual_navigation_button.emit_signal("pressed")
	assert(planner_sim.manual_flight_plan.get("phase", "") == "DEPARTURE_BURN", "Manual interplanetary departure burn was not armed")
	assert(planner_sim.manual_burn_tracking_enabled)
	assert(not planner_sim.autopilot_enabled, "Manual interplanetary plan engaged autopilot")
	planner_sim.manual_burn_accumulated_vector = planner_sim.manual_burn_target_vector
	planner_sim.thrust_key_down = false
	route_planner_window._update_manual_flight_plan()
	assert(planner_sim.manual_flight_plan.get("phase", "") == "TRANSFER_COAST", "Manual departure burn did not transition to transfer coast")
	route_planner_window._refresh_navigation_state()
	assert(not route_planner_window.replan_button.disabled, "Mid-course replan was not offered during manual transfer coast")
	route_planner_window.manual_navigation_button.emit_signal("pressed")
	assert(planner_sim.manual_flight_plan.is_empty(), "Manual interplanetary plan cancellation did not clear the plan")
	route_planner_window._calculate_destination_plan()
	assert(route_planner_window.navigation_plan_valid and bool(route_planner_window.navigation_plan.get("local", false)))
	route_planner_window._send_destination_to_autopilot()
	assert(planner_sim.autopilot_enabled)
	assert(planner_sim.autopilot_target_mode == "ORBIT")
	assert(planner_sim.autopilot_phase == "CIRCULARISE")
	assert(is_equal_approx(planner_sim.autopilot_target_altitude, 300000.0))
	planner_sim.autopilot_enabled = false
	planner_sim.guidance_enabled = false
	planner_sim.autopilot_phase = "IDLE"
	var surface_sim: Variant = SimulationView.new()
	surface_sim.set_rocket_design(RocketDesign.create_default())
	surface_sim.landed = true
	surface_sim.landed_body_name = "Earth"
	surface_sim.visited_body_names["Moon"] = true
	surface_sim.landed_surface_normal = Vector2.UP
	surface_sim._set_rocket_position_components(0.0, -PlanetarySystem.EARTH_RADIUS - 0.5)
	var surface_planner_window: Window = RoutePlanner.new()
	root.add_child(surface_planner_window)
	surface_planner_window.configure(surface_sim, RocketDesign.create_default())
	surface_planner_window.navigation_moon_dropdown.select(1)
	surface_planner_window.navigation_altitude_input.value = 300.0
	surface_planner_window._calculate_destination_plan()
	assert(surface_planner_window.navigation_plan_valid, "Surface destination plan failed: %s" % surface_planner_window.navigation_report.text)
	assert(bool(surface_planner_window.navigation_plan.get("needs_parking_orbit", false)), "Surface plan did not request parking orbit: %s landed=%s body=%s" % [str(surface_planner_window.navigation_plan), str(surface_sim.landed), str(surface_sim.call("_nearest_body_state", surface_sim.rocket_position).get("name", ""))])
	surface_planner_window._send_destination_to_autopilot()
	assert(surface_sim.autopilot_enabled)
	assert(surface_sim.autopilot_phase == "ASCENT")
	surface_planner_window.free()
	surface_sim.free()
	var escape_sim: Variant = SimulationView.new()
	escape_sim.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	escape_sim.landed = false
	escape_sim._set_rocket_position_components(0.0, -PlanetarySystem.EARTH_RADIUS - 500000.0)
	escape_sim.velocity = Vector2(0.0, -12000.0)
	escape_sim.autopilot_enabled = true
	escape_sim.guidance_enabled = true
	escape_sim.autopilot_planet_index = -1
	escape_sim.autopilot_target_altitude = 300000.0
	escape_sim.autopilot_phase = "ASCENT"
	escape_sim.autopilot_ascent_plan = {
		"target_altitude": 300000.0,
		"body_name": "Earth",
		"turn_start_altitude": 3000.0,
		"turn_end_altitude": 50000.0,
		"turn_exponent": 1.0,
		"final_pitch_deg": 5.0,
		"pitch_rate_deg_per_sec": 0.45,
		"elapsed": INF
	}
	var escaping_orbit := FlightComputer.orbital_state(Vector2(0.0, -PlanetarySystem.EARTH_RADIUS - 500000.0), escape_sim.velocity)
	assert(not bool(escaping_orbit.get("bound", true)), "Direct-escape ascent regression did not begin on an unbound trajectory")
	escape_sim._update_guidance(0.1)
	assert(escape_sim.autopilot_phase == "ASCENT", "Autopilot left ascent before establishing a safe parking orbit")
	assert(escape_sim.thrust_key_down or escape_sim.rcs_rotation_scale > 0.0 or absf(escape_sim.gimbal_angle) > 0.0001, "Autopilot stopped all ascent control while escaping: phase=%s status=%s angle=%.4f gimbal=%.4f RCS=%.3f/%.3f" % [escape_sim.autopilot_phase, escape_sim.status_message, escape_sim.rotation_angle, escape_sim.gimbal_angle, escape_sim.rcs_rotation_input, escape_sim.rcs_rotation_scale])
	escape_sim.fuel = 0.0
	escape_sim._update_guidance(0.1)
	assert(escape_sim.autopilot_phase == "FAILED", "Ascent did not fail cleanly after exhausting propellant before parking orbit")
	escape_sim.free()
	var unstable_sim: Variant = SimulationView.new()
	unstable_sim.set_rocket_design(RocketAssembly.add_preset_hardware(RocketDesign.create_default()))
	unstable_sim.landed = false
	var unstable_radius := PlanetarySystem.EARTH_RADIUS + 200000.0
	var unstable_speed := FlightComputer.circular_orbit_speed(unstable_radius) * 1.4141
	unstable_sim._set_rocket_position_components(0.0, -unstable_radius)
	unstable_sim.velocity = Vector2(unstable_speed, 0.0)
	unstable_sim.autopilot_enabled = true
	unstable_sim.guidance_enabled = true
	unstable_sim.autopilot_planet_index = -1
	unstable_sim.autopilot_target_altitude = 300000.0
	unstable_sim.autopilot_phase = "ASCENT"
	unstable_sim.autopilot_ascent_plan = {
		"target_altitude": 300000.0,
		"body_name": "Earth",
		"turn_start_altitude": 3000.0,
		"turn_end_altitude": 50000.0,
		"turn_exponent": 1.0,
		"final_pitch_deg": 5.0,
		"pitch_rate_deg_per_sec": 0.45,
		"elapsed": INF
	}
	var unstable_orbit := FlightComputer.orbital_state(Vector2(0.0, -unstable_radius), unstable_sim.velocity)
	assert(bool(unstable_orbit.get("bound", false)))
	assert(float(unstable_orbit.get("apoapsis", 0.0)) > unstable_radius + FlightComputer.maximum_stable_orbit_altitude(PlanetarySystem.EARTH_RADIUS, PlanetarySystem.EARTH_SOI_RADIUS))
	assert(not FlightComputer._has_safe_parking_orbit_at(PackedFloat64Array([0.0, -unstable_radius]), unstable_sim.velocity, 0.0, "Earth"))
	unstable_sim._update_guidance(0.1)
	assert(unstable_sim.autopilot_phase == "ASCENT", "Unstable high-apoapsis orbit was accepted as a safe parking orbit")
	assert(unstable_sim.thrust_key_down or unstable_sim.rcs_rotation_scale > 0.0 or absf(unstable_sim.gimbal_angle) > 0.0001, "Autopilot stopped all attitude control in an unstable orbit")
	unstable_sim.free()
	var recovery_sim: Variant = SimulationView.new()
	recovery_sim.set_rocket_design(RocketDesign.create_default())
	recovery_sim.landed = false
	recovery_sim.visited_body_names["Moon"] = true
	recovery_sim._set_rocket_position_components(0.0, -unstable_radius)
	recovery_sim.velocity = Vector2(unstable_speed, 0.0)
	var recovery_planner_window: Window = RoutePlanner.new()
	root.add_child(recovery_planner_window)
	recovery_planner_window.configure(recovery_sim, RocketDesign.create_default())
	recovery_planner_window.navigation_moon_dropdown.select(1)
	recovery_planner_window.navigation_altitude_input.value = 300.0
	recovery_planner_window._calculate_destination_plan()
	assert(recovery_planner_window.navigation_plan_valid, "Unbound local departure recovery was not accepted: %s" % recovery_planner_window.navigation_report.text)
	assert(bool(recovery_planner_window.navigation_plan.get("needs_parking_orbit", false)))
	assert(float(recovery_planner_window.navigation_plan.get("recovery_delta_v", INF)) > 0.0)
	recovery_planner_window._send_destination_to_autopilot()
	assert(recovery_sim.autopilot_enabled)
	assert(recovery_sim.autopilot_phase == "CIRCULARISE", "Unbound local trajectory did not enter the recovery burn phase")
	recovery_planner_window.free()
	recovery_sim.free()
	var low_altitude_sim: Variant = SimulationView.new()
	low_altitude_sim.set_rocket_design(RocketDesign.create_default())
	low_altitude_sim.landed = false
	low_altitude_sim.visited_body_names["Moon"] = true
	var low_altitude_radius := PlanetarySystem.EARTH_RADIUS + 50000.0
	low_altitude_sim._set_rocket_position_components(0.0, -low_altitude_radius)
	low_altitude_sim.velocity = Vector2(FlightComputer.circular_orbit_speed(low_altitude_radius) * 0.8, 0.0)
	var low_altitude_planner: Window = RoutePlanner.new()
	root.add_child(low_altitude_planner)
	low_altitude_planner.configure(low_altitude_sim, RocketDesign.create_default())
	low_altitude_planner.navigation_moon_dropdown.select(1)
	low_altitude_planner.navigation_altitude_input.value = 300.0
	low_altitude_planner._calculate_destination_plan()
	assert(low_altitude_planner.navigation_plan_valid, "Low-altitude recovery to a planetary transfer was rejected: %s" % low_altitude_planner.navigation_report.text)
	assert(bool(low_altitude_planner.navigation_plan.get("recovery_ascent", false)), "Low-altitude recovery did not select ascent guidance")
	low_altitude_planner._send_destination_to_autopilot()
	assert(low_altitude_sim.autopilot_phase == "ASCENT", "Low-altitude recovery did not enter ascent guidance")
	low_altitude_planner.free()
	low_altitude_sim.free()
	var mars_surface_sim: Variant = SimulationView.new()
	mars_surface_sim.set_rocket_design(RocketDesign.create_default())
	mars_surface_sim.landed = true
	mars_surface_sim.landed_body_name = "Mars"
	mars_surface_sim.landed_surface_normal = Vector2.UP
	var mars_surface_state: Dictionary = mars_surface_sim._surface_body_state("Mars")
	mars_surface_sim._set_rocket_position_relative_to_body(mars_surface_state, Vector2.UP * (float(mars_surface_state.radius) + 0.5))
	mars_surface_sim.velocity = Vector2(mars_surface_state.get("velocity", Vector2.ZERO))
	var mars_planner_window: Window = RoutePlanner.new()
	root.add_child(mars_planner_window)
	mars_planner_window.configure(mars_surface_sim, RocketDesign.create_default())
	mars_planner_window.navigation_planet_dropdown.select(0)
	mars_planner_window._rebuild_navigation_moons(-2)
	mars_planner_window.navigation_moon_dropdown.select(0)
	mars_planner_window.navigation_altitude_input.value = 300.0
	mars_planner_window._calculate_destination_plan()
	assert(mars_planner_window.navigation_plan_valid, "Mars surface destination plan failed: %s" % mars_planner_window.navigation_report.text)
	assert(bool(mars_planner_window.navigation_plan.get("needs_parking_orbit", false)), "Mars surface plan did not request a parking orbit")
	mars_planner_window._send_destination_to_autopilot()
	assert(mars_surface_sim.autopilot_enabled)
	assert(mars_surface_sim.autopilot_phase == "ASCENT")
	mars_planner_window.free()
	mars_surface_sim.free()
	route_planner_window.target_x_input.value = 8000.0
	route_planner_window.target_y_input.value = 3000.0
	route_planner_window._apply_target_coordinates()
	assert(route_planner_window.has_route_target)
	assert(route_planner_window.route_target.distance_to(Vector2(8000000.0, 3000000.0)) < 1.0)
	assert(route_planner_window.route_status.begins_with("TRANSFER SOLVED"), route_planner_window.route_status)
	assert(is_finite(route_planner_window.route_delta_v) and route_planner_window.route_delta_v > 0.0)
	assert(route_planner_window.nodes.size() == 1)
	assert(route_planner_window.route_report.text.contains("TARGET X 8000.0 km"))
	route_planner_window._clear_route_target()
	assert(not route_planner_window.has_route_target)
	assert(is_zero_approx(route_planner_window.target_x_input.value))
	assert(is_zero_approx(route_planner_window.target_y_input.value))
	route_planner_window.add_node_button.emit_signal("pressed")
	assert(route_planner_window.autopilot_button.disabled)
	assert(route_planner_window.burn_report.text.contains("ADD A NON-ZERO BURN"))
	planner_sim.landed = true
	route_planner_window._update_manoeuvre()
	assert(route_planner_window.autopilot_button.disabled)
	assert(route_planner_window.autopilot_button.tooltip_text.contains("Launch"))
	planner_sim.landed = false
	route_planner_window.time_input.value = 30.0
	route_planner_window.prograde_input.value = 5.0
	route_planner_window._update_selected_node()
	assert(not route_planner_window.autopilot_button.disabled)
	assert(route_planner_window.nodes.size() == 1)
	assert(route_planner_window.orbit_plot.planned_path.size() > 1)
	route_planner_window.autopilot_button.emit_signal("pressed")
	assert(planner_sim.autopilot_phase == "ROUTE_COAST")
	assert(planner_sim.autopilot_route_nodes.size() == 1)
	assert(route_planner_window.autopilot_button.disabled)
	assert(route_planner_window.autopilot_button.text == "ROUTE ACTIVE IN AUTOPILOT")
	assert(route_planner_window.cancel_route_button.visible)
	route_planner_window.cancel_route_button.emit_signal("pressed")
	assert(not planner_sim.autopilot_enabled)
	assert(planner_sim.autopilot_phase == "IDLE")
	assert(planner_sim.autopilot_route_nodes.is_empty())
	assert(not route_planner_window.cancel_route_button.visible)
	assert(not route_planner_window.autopilot_button.disabled)
	planner_sim.autopilot_enabled = true
	planner_sim.autopilot_complete = true
	planner_sim.autopilot_target_mode = "MANEUVER"
	planner_sim.autopilot_phase = "COMPLETE"
	route_planner_window._update_manoeuvre()
	assert(route_planner_window.cancel_route_button.visible)
	assert(route_planner_window.cancel_route_button.text == "CLEAR COMPLETED ROUTE")
	route_planner_window.cancel_route_button.emit_signal("pressed")
	assert(not planner_sim.autopilot_enabled)
	assert(not planner_sim.autopilot_complete)
	assert(planner_sim.autopilot_phase == "IDLE")
	route_planner_window.free()
	planner_sim.free()

	var moon_velocity_time := 86400.0 * 123.0
	var analytical_moon_velocity: Vector2 = PlanetarySystem.moon_velocity(moon_velocity_time)
	var numerical_moon_velocity: Vector2 = (PlanetarySystem.moon_position(moon_velocity_time + 3600.0) - PlanetarySystem.moon_position(moon_velocity_time - 3600.0)) / 7200.0
	assert(analytical_moon_velocity.distance_to(numerical_moon_velocity) < 0.1)
	assert(gravity_snapshot.get("surface_bodies", []).size() == expected_body_count)
	var cached_simulation: Variant = SimulationView.new()
	var cached_moon: Dictionary = cached_simulation._surface_body_state("Moon")
	var interpolated_states: Dictionary = cached_simulation._ephemeris_states_at(5.0)
	var interpolated_moon: Dictionary = interpolated_states.get("surface_bodies", [])[1]
	var expected_moon_position: Vector2 = cached_moon.position + cached_moon.velocity * 5.0
	assert(Vector2(interpolated_moon.position).distance_to(expected_moon_position) < 50.0)
	cached_simulation.set_rocket_design(RocketDesign.create_default())
	cached_simulation.landed = false
	cached_simulation.rocket_position = Vector2(0.0, -FlightComputer.EARTH_RADIUS - 200000.0)
	var orbital_body: Dictionary = cached_simulation._surface_body_state("Earth")
	cached_simulation.velocity = Vector2(orbital_body.get("velocity", Vector2.ZERO)) + Vector2(7800.0, 0.0)
	var orbital_step: float = cached_simulation._adaptive_step_size()
	assert(orbital_step > 0.5 and orbital_step <= 5.0)
	cached_simulation.rocket_position = Vector2(0.0, -FlightComputer.EARTH_RADIUS - 1000.0)
	var atmospheric_step: float = cached_simulation._adaptive_step_size()
	assert(atmospheric_step <= 0.25)
	cached_simulation.rocket_position = Vector2(1.495978707e11, 0.0)
	cached_simulation.velocity = Vector2(30000.0, 0.0)
	var deep_space_step: float = cached_simulation._adaptive_step_size()
	assert(deep_space_step >= 1000.0)
	cached_simulation.rocket_position = Vector2(0.0, -FlightComputer.EARTH_RADIUS - 200000.0)
	cached_simulation.velocity = Vector2(7800.0, 0.0)
	cached_simulation.autopilot_enabled = true
	cached_simulation.autopilot_phase = "MANEUVER_BURN"
	cached_simulation.autopilot_burn_remaining = 100.0
	var alignment_step: float = cached_simulation._adaptive_step_size()
	assert(alignment_step <= 0.1)
	cached_simulation.autopilot_enabled = false
	cached_simulation.autopilot_phase = "IDLE"
	cached_simulation.autopilot_burn_remaining = 0.0
	cached_simulation.time_warp = 1000.0
	cached_simulation.landed = false
	cached_simulation.sim_time = 0.0
	cached_simulation._process(0.016)
	assert(cached_simulation.sim_time > 0.0 and cached_simulation.sim_time <= 16.0)
	assert(cached_simulation.simulation_time_backlog >= 0.0)
	assert(is_equal_approx(cached_simulation.sim_time + cached_simulation.simulation_time_backlog, 16.0))
	cached_simulation.free()
	simulation.free()
	crash_sim.free()
	manoeuvre_sim.free()

	print("Flight computer orbital calculation tests passed.")
	quit()
