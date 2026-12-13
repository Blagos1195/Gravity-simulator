class_name NetworkInterpolation
extends RefCounted

const DEFAULT_DELAY_MSEC := 150
const MAX_EXTRAPOLATION_MSEC := 100

var tracks: Dictionary = {}

func reset() -> void:
	tracks.clear()

func push_state(vehicle_name: String, state: Dictionary, received_msec: int) -> void:
	var position: Array = state.get("position", [])
	var velocity: Array = state.get("velocity", [])
	if vehicle_name.is_empty() or position.size() != 2 or velocity.size() != 2:
		return
	var sample := {
		"time_msec": received_msec,
		"position": Vector2(float(position[0]), float(position[1])),
		"velocity": Vector2(float(velocity[0]), float(velocity[1])),
		"rotation_angle": float(state.get("rotation_angle", 0.0)),
		"angular_velocity": float(state.get("angular_velocity", 0.0))
	}
	var track: Dictionary = tracks.get(vehicle_name, {})
	var current: Dictionary = track.get("current", {})
	if not current.is_empty():
		if received_msec <= int(current.get("time_msec", 0)):
			return
		track["previous"] = current
	else:
		track["previous"] = sample
	track["current"] = sample
	tracks[vehicle_name] = track

func sample_at(vehicle_name: String, now_msec: int, delay_msec: int = DEFAULT_DELAY_MSEC) -> Dictionary:
	var track: Dictionary = tracks.get(vehicle_name, {})
	var current: Dictionary = track.get("current", {})
	if current.is_empty():
		return {}
	var previous: Dictionary = track.get("previous", current)
	var render_time := float(now_msec - maxi(0, delay_msec))
	var current_time := float(current.get("time_msec", now_msec))
	var previous_time := float(previous.get("time_msec", current_time))
	if render_time >= current_time:
		var extrapolation_msec := minf(render_time - current_time, MAX_EXTRAPOLATION_MSEC)
		var seconds := extrapolation_msec / 1000.0
		return {
			"position": current.position + current.velocity * seconds,
			"velocity": current.velocity,
			"rotation_angle": float(current.rotation_angle) + float(current.angular_velocity) * seconds,
			"angular_velocity": current.angular_velocity
		}
	var interval := maxf(1.0, current_time - previous_time)
	var alpha := clampf((render_time - previous_time) / interval, 0.0, 1.0)
	return {
		"position": previous.position.lerp(current.position, alpha),
		"velocity": previous.velocity.lerp(current.velocity, alpha),
		"rotation_angle": lerp_angle(float(previous.rotation_angle), float(current.rotation_angle), alpha),
		"angular_velocity": lerpf(float(previous.angular_velocity), float(current.angular_velocity), alpha)
	}
