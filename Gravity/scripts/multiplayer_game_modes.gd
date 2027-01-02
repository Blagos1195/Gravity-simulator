extends RefCounted

const COOP_CAMPAIGN := "coop_campaign"
const CHALLENGE_COOP := "challenge_coop"
const PHYSICS_VERSUS := "physics_versus"
const ASYMMETRIC := "asymmetric"
const SCORE_DEATHMATCH := "score_deathmatch"
const LAST_SPACECRAFT_STANDING := "last_spacecraft_standing"

static func mode_options() -> Array[Dictionary]:
	return [
		{"id": COOP_CAMPAIGN, "label": "Co-op campaign", "description": "Shared campaign, shared progress, crew roles."},
		{"id": CHALLENGE_COOP, "label": "Co-op challenge", "description": "Complete one timed orbital or docking objective together."},
		{"id": PHYSICS_VERSUS, "label": "Physics versus", "description": "Independent spacecraft compete with mounted weapons and real flight physics."},
		{"id": ASYMMETRIC, "label": "Asymmetric", "description": "The host completes a mission while guests defend their own spacecraft and try to stop them."},
		{"id": SCORE_DEATHMATCH, "label": "Score Deathmatch", "description": "Free-for-all scoring with configurable points or time limit."},
		{"id": LAST_SPACECRAFT_STANDING, "label": "Last Spacecraft Standing", "description": "One life per player. Last surviving spacecraft wins."}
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
	var prep := clampf(preparation_seconds, 0.0, 900.0)
	return {
		"phase": "waiting",
		"preparation_seconds": prep,
		"preparation_started_msec": 0,
		"preparation_remaining": prep,
		"mode": mode,
		"host_role": host_role,
		"guest_role": guest_role,
		"challenge": challenge,
		"started_at": 0,
		"elapsed_seconds": 0.0,
		"completed": false,
		"host_score": 0.0,
		"guest_score": 0.0,
		"score_limit": 500,
		"match_duration_seconds": 600.0,
		"deathmatch_win_condition": "points_or_time",
		"last_spacecraft_duration_seconds": 900.0,
		"leaderboard": [],
		"winner_peer_id": -1,
		"result_reason": "",
		"host_fuel_used": 0.0,
		"objective": "Share the campaign and complete its contracts.",
		"medals": []
	}

static func configure_competitive_rules(match_state: Dictionary, rules: Dictionary) -> Dictionary:
	match_state["score_limit"] = clampi(int(rules.get("score_limit", match_state.get("score_limit", 500))), 100, 100000)
	match_state["match_duration_seconds"] = clampf(float(rules.get("match_duration_seconds", match_state.get("match_duration_seconds", 600.0))), 60.0, 7200.0)
	match_state["deathmatch_win_condition"] = str(rules.get("deathmatch_win_condition", "points_or_time"))
	if match_state["deathmatch_win_condition"] not in ["first_to_points", "highest_at_time"]:
		match_state["deathmatch_win_condition"] = "points_or_time"
	match_state["last_spacecraft_duration_seconds"] = clampf(float(rules.get("last_spacecraft_duration_seconds", match_state.get("last_spacecraft_duration_seconds", 900.0))), 60.0, 7200.0)
	return match_state

static func set_preparation_seconds(match_state: Dictionary, seconds: float) -> Dictionary:
	if str(match_state.get("phase", "waiting")) != "waiting":
		return match_state
	match_state["preparation_seconds"] = clampf(seconds, 0.0, 900.0)
	match_state["preparation_remaining"] = match_state["preparation_seconds"]
	return match_state

static func begin_preparation(match_state: Dictionary, now_msec: int) -> Dictionary:
	if str(match_state.get("phase", "waiting")) != "waiting":
		return match_state
	match_state["phase"] = "preparing"
	match_state["preparation_started_msec"] = now_msec
	match_state["preparation_remaining"] = maxf(0.0, float(match_state.get("preparation_seconds", 90.0)))
	if float(match_state["preparation_remaining"]) <= 0.0:
		return start_match(match_state, now_msec)
	return match_state

static func start_match(match_state: Dictionary, now_msec: int) -> Dictionary:
	if bool(match_state.get("completed", false)):
		return match_state
	match_state["phase"] = "in_progress"
	match_state["preparation_remaining"] = 0.0
	match_state["started_at"] = now_msec
	match_state["elapsed_seconds"] = 0.0
	return match_state

static func update_preparation(match_state: Dictionary, now_msec: int) -> Dictionary:
	if str(match_state.get("phase", "")) != "preparing":
		return match_state
	var elapsed := maxf(0.0, float(now_msec - int(match_state.get("preparation_started_msec", now_msec))) / 1000.0)
	var remaining := maxf(0.0, float(match_state.get("preparation_seconds", 90.0)) - elapsed)
	match_state["preparation_remaining"] = remaining
	if remaining <= 0.0:
		return start_match(match_state, now_msec)
	return match_state

static func update_competitive_match(match_state: Dictionary, combat_states: Dictionary, elapsed_seconds: float) -> Dictionary:
	var mode := str(match_state.get("mode", ""))
	match_state["elapsed_seconds"] = maxf(0.0, elapsed_seconds)
	if mode not in [SCORE_DEATHMATCH, LAST_SPACECRAFT_STANDING, PHYSICS_VERSUS]:
		return match_state
	var leaderboard: Array[Dictionary] = []
	for key in combat_states:
		var state: Dictionary = combat_states[key]
		var kills := maxi(0, int(state.get("kills", 0)))
		var deaths := maxi(0, int(state.get("deaths", 0)))
		var points := kills * 100 - deaths * 25
		leaderboard.append({
			"peer_id": int(key),
			"kills": kills,
			"deaths": deaths,
			"points": points,
			"eliminated": bool(state.get("crashed", false))
		})
	leaderboard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if mode == LAST_SPACECRAFT_STANDING and int(a.kills) != int(b.kills):
			return int(a.kills) > int(b.kills)
		if int(a.points) != int(b.points):
			return int(a.points) > int(b.points)
		if int(a.kills) != int(b.kills):
			return int(a.kills) > int(b.kills)
		return int(a.peer_id) < int(b.peer_id)
	)
	match_state["leaderboard"] = leaderboard
	if leaderboard.is_empty():
		return match_state
	if mode == LAST_SPACECRAFT_STANDING:
		var alive: Array[Dictionary] = []
		for entry in leaderboard:
			if not bool(entry.eliminated):
				alive.append(entry)
		var duration := float(match_state.get("last_spacecraft_duration_seconds", 900.0))
		if alive.size() <= 1:
			match_state["completed"] = true
			match_state["winner_peer_id"] = int(alive[0].peer_id) if alive.size() == 1 else -1
			match_state["result_reason"] = "last_survivor" if alive.size() == 1 else "everyone_eliminated"
		elif elapsed_seconds >= duration:
			match_state["completed"] = true
			var highest_kills := int(leaderboard[0].kills)
			var tied_for_kills := 0
			for entry in leaderboard:
				if int(entry.kills) == highest_kills:
					tied_for_kills += 1
			match_state["winner_peer_id"] = int(leaderboard[0].peer_id) if tied_for_kills == 1 else -1
			match_state["result_reason"] = "time_limit_most_eliminations"
	else:
		var target := int(match_state.get("score_limit", 500))
		var condition := str(match_state.get("deathmatch_win_condition", "points_or_time"))
		var duration := float(match_state.get("match_duration_seconds", 600.0))
		var first_to_points := condition == "first_to_points" or condition == "points_or_time"
		if first_to_points and int(leaderboard[0].points) >= target:
			match_state["completed"] = true
			match_state["winner_peer_id"] = int(leaderboard[0].peer_id)
			match_state["result_reason"] = "target_reached"
		elif elapsed_seconds >= duration:
			match_state["completed"] = true
			match_state["winner_peer_id"] = int(leaderboard[0].peer_id) if int(leaderboard[0].points) > 0 else -1
			match_state["result_reason"] = "time_limit"
	if bool(match_state.get("completed", false)):
		var winner_id := int(match_state.get("winner_peer_id", -1))
		match_state["objective"] = "DRAW" if winner_id < 0 else "PLAYER %d WINS" % winner_id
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
		match_state.objective = "Individual eliminations: +100 points, deaths: -25 points."
	if mode in [PHYSICS_VERSUS, SCORE_DEATHMATCH, LAST_SPACECRAFT_STANDING]:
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
