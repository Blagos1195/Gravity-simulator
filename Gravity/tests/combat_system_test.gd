extends SceneTree

const CombatSystem = preload("res://scripts/combat_system.gd")

func _initialize() -> void:
	assert(CombatSystem.weapon_definitions().size() == 3)
	assert(CombatSystem.weapon_definition(CombatSystem.LASER).gravity_scale == 0.0)
	assert(CombatSystem.weapon_definition(CombatSystem.GUN).gravity_scale == 1.0)
	assert(CombatSystem.weapon_definition(CombatSystem.MISSILE).homing > 0.0)
	assert(CombatSystem.segment_circle_fraction(Vector2.ZERO, Vector2(100.0, 0.0), Vector2(50.0, 0.0), 5.0) >= 0.0)
	assert(CombatSystem.segment_circle_fraction(Vector2.ZERO, Vector2(100.0, 0.0), Vector2(50.0, 20.0), 5.0) < 0.0)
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
