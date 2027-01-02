extends RefCounted

const COOP_CAMPAIGN := "coop_campaign"
const CHALLENGE_COOP := "challenge_coop"
const PHYSICS_VERSUS := "physics_versus"
const ASYMMETRIC := "asymmetric"

static func mode_options() -> Array[Dictionary]:
	return [
		{"id": COOP_CAMPAIGN, "label": "Co-op campaign", "description": "Shared campaign, shared progress, crew roles."},
		{"id": CHALLENGE_COOP, "label": "Co-op challenge", "description": "Complete one timed orbital or docking objective together."},
		{"id": PHYSICS_VERSUS, "label": "Physics versus", "description": "Independent spacecraft compete with mounted weapons and real flight physics."},
		{"id": ASYMMETRIC, "label": "Asymmetric", "description": "The host completes a mission while guests defend their own spacecraft and try to stop them."}
	]

static func role_options() -> Array[Dictionary]:
	return [
		{"id": "pilot", "label": "Pilot", "description": "Engine, rotation and flight-control authority."},
		{"id": "navigator", "label": "Navigator", "description": "Guidance, trajectory planning and burn timing."},
		{"id": "engineer", "label": "Engineer", "description": "Staging, fuel and docking operations."},
		{"id": "mission_control", "label": "Mission control", "description": "Fleet operations, time warp and mission coordination."}
	]

static func challenge_options() -> Array[Dictionary]:
	return [
		{"id": "earth_orbit", "label": "Earth orbit", "description": "Reach a stable Earth orbit in the least time.", "duration_seconds": 2700.0, "target": "Earth"},
		{"id": "moon_orbit", "label": "Lunar orbit", "description": "Reach a stable lunar orbit before the challenge deadline.", "duration_seconds": 7200.0, "target": "Moon"},
		{"id": "docking", "label": "Docking trial", "description": "Complete a docking operation within the deadline.", "duration_seconds": 3600.0, "target": "Dock"},
		{"id": "efficient_launch", "label": "Efficient launch", "description": "Reach stable orbit with the lowest propellant use.", "duration_seconds": 2700.0, "target": "Earth"}
	]

static func new_match(mode: String = COOP_CAMPAIGN, host_role: String = "pilot", guest_role: String = "engineer", challenge: String = "earth_orbit", preparation_seconds: float = 90.0) -> Dictionary:
	return {
		"phase": "waiting",
		"preparation_seconds": clampf(preparation_seconds, 0.0, 900.0),
		"preparation_started_msec": 0,
		"preparation_remaining": clampf(preparation_seconds, 0.0, 900.0),
		"mode": mode,
		"host_role": host_role,
		"guest_role": guest_role,
		"challenge": challenge,
		"started_at": 0,
		"elapsed_seconds": 0.0,
		"completed": false,
		"host_score": 0.0,
		"guest_score": 0.0,
		"score_limit": 5,
		"host_fuel_used": 0.0,
		"objective": "Share the campaign and complete its contracts.",
		"medals": []
	}

static func begin_preparation(match_state: Dictionary, now_msec: int) -> Dictionary:
	match_state["phase"] = "preparing"
	match_state["preparation_started_msec"] = now_msec
	match_state["preparation_remaining"] = maxf(0.0, float(match_state.get("preparation_seconds", 90.0)))
	if float(match_state["preparation_remaining"]) <= 0.0:
		match_state["phase"] = "in_progress"
	return match_state

static func update_preparation(match_state: Dictionary, now_msec: int) -> Dictionary:
	if str(match_state.get("phase", "")) != "preparing":
		return match_state
	var elapsed := maxf(0.0, float(now_msec - int(match_state.get("preparation_started_msec", now_msec))) / 1000.0)
	var remaining := maxf(0.0, float(match_state.get("preparation_seconds", 90.0)) - elapsed)
	match_state["preparation_remaining"] = remaining
	if remaining <= 0.0:
		match_state["phase"] = "in_progress"
		match_state["preparation_remaining"] = 0.0
	return match_state

static func mode_label(mode: String) -> String:
	for option in mode_options():
		if str(option.id) == mode:
			return str(option.label)
	return "Co-op campaign"

static func role_label(role: String) -> String:
	for option in role_options():
		if str(option.id) == role:
			return str(option.label)
	return "Pilot"

static func challenge_by_id(challenge: String) -> Dictionary:
	for option in challenge_options():
		if str(option.id) == challenge:
			return option
	return challenge_options()[0]

static func update_objective(match_state: Dictionary, sim: Variant, seconds_elapsed: float) -> Dictionary:
	match_state.elapsed_seconds = seconds_elapsed
	var mode := str(match_state.mode)
	var challenge := challenge_by_id(str(match_state.challenge))
	match_state.objective = str(challenge.description) if mode != COOP_CAMPAIGN else "Complete contracts and keep the shared campaign flying."
	if mode == ASYMMETRIC:
		match_state.objective = "Host must establish the target orbit. Guests get three host-craft eliminations to stop them."
	elif mode == PHYSICS_VERSUS:
		match_state.objective = "Independent spacecraft: first to five eliminations wins, or highest score after ten minutes."

	if mode == PHYSICS_VERSUS:
		return match_state
	if sim == null:
		return match_state
	var stable_orbit := false
	if sim.has_method("_vehicle_in_stable_orbit"):
		stable_orbit = bool(sim.call("_vehicle_in_stable_orbit"))
	var fuel := maxf(0.0, float(sim.get("fuel")))
	if stable_orbit and not bool(match_state.completed):
		match_state.completed = true
		match_state.host_score = 10000.0 / maxf(1.0, seconds_elapsed)
		match_state.host_score += maxf(0.0, fuel) * 0.001
		match_state.medals.append("Orbit established")
	return match_state
