extends SceneTree

const CombatSystem = preload("res://scripts/combat_system.gd")
const RocketAssembly = preload("res://scripts/rocket_assembly.gd")

func _initialize() -> void:
	assert(CombatSystem.weapon_definitions().size() == 3)
	assert(CombatSystem.weapon_definition(CombatSystem.LASER).gravity_scale == 0.0)
	assert(CombatSystem.weapon_definition(CombatSystem.GUN).gravity_scale == 1.0)
	assert(CombatSystem.weapon_definition(CombatSystem.MISSILE).homing > 0.0)
	assert(CombatSystem.segment_circle_fraction(Vector2.ZERO, Vector2(100.0, 0.0), Vector2(50.0, 0.0), 5.0) >= 0.0)
	assert(CombatSystem.segment_circle_fraction(Vector2.ZERO, Vector2(100.0, 0.0), Vector2(50.0, 20.0), 5.0) < 0.0)
	assert(CombatSystem.debris_impact_damage(100.0, 1.0) == 17.0)
	assert(CombatSystem.debris_impact_damage(1000.0, 1.0) == 60.0)
	var component := CombatSystem.apply_component_damage({"kind": "engine", "component_health": 100.0}, 45.0)
	assert(component.component_health == 55.0)
	assert(not component.destroyed)
	component = CombatSystem.apply_component_damage(component, 60.0)
	assert(component.component_health == 0.0)
	assert(component.destroyed)
	var test_stage := {"components": [{"kind": "tank", "attachment": "stack", "length_m": 4.0, "collision_radius_m": 1.0, "part_uid": "tank_a"}]}
	var component_hit := CombatSystem.segment_component_hit([test_stage], 0, Vector2.ZERO, 0.0, Vector2(0.0, -10.0), Vector2(0.0, 10.0))
	assert(not component_hit.is_empty())
	assert(str(component_hit.component.part_uid) == "tank_a")
	var ordered_hit_stage := {"components": [
		{"kind": "tank", "attachment": "free", "position_m": [0.0, 10.0], "length_m": 2.0, "collision_radius_m": 1.0, "part_uid": "farther"},
		{"kind": "tank", "attachment": "free", "position_m": [0.0, 0.0], "length_m": 2.0, "collision_radius_m": 1.0, "part_uid": "nearest"}
	]}
	var ordered_hit := CombatSystem.segment_component_hit([ordered_hit_stage], 0, Vector2.ZERO, 0.0, Vector2(0.0, -20.0), Vector2(0.0, 20.0))
	assert(str(ordered_hit.component.part_uid) == "nearest")
	var engine_component := {
		"kind": "engine",
		"attachment": "stack",
		"length_m": 2.0,
		"collision_radius_m": 0.5,
		"vacuum_thrust": 1000.0,
		"thrust": 1000.0,
		"flow": 1.0,
		"fuel_type": "liquid_propellant",
		"engine_enabled": true
	}
	var engine_stage := {"components": [engine_component]}
	assert(RocketAssembly.stage_engine_elements(engine_stage, 1.0).size() == 1)
	engine_component["destroyed"] = true
	engine_stage["components"] = [engine_component]
	assert(RocketAssembly.stage_engine_elements(engine_stage, 1.0).is_empty())
	engine_component["destroyed"] = false
	engine_component["component_health"] = 0.0
	engine_stage["components"] = [engine_component]
	assert(RocketAssembly.stage_engine_elements(engine_stage, 1.0).is_empty())
	assert(is_zero_approx(float(RocketAssembly.compile_stage(engine_stage, [engine_component]).get("thrust", 0.0))))
	var state := CombatSystem.new_match_state()
	state = CombatSystem.apply_damage(state, 60.0)
	assert(state.shields == 0.0)
	assert(state.hull == 90.0)
	state = CombatSystem.apply_damage(state, 100.0)
	assert(state.crashed)
	assert(state.deaths == 1)
	state.respawn_seconds = 0.5
	state = CombatSystem.respawn(state, 0.5)
	assert(not state.crashed)
	assert(state.hull == 100.0)
	print("Combat system tests passed.")
	quit(0)
