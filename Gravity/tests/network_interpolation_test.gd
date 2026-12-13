extends SceneTree

const NetworkInterpolation = preload("res://scripts/network_interpolation.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var interpolation := NetworkInterpolation.new()
	interpolation.push_state("Test Vehicle", {
		"position": [0.0, 0.0],
		"velocity": [10.0, 0.0],
		"rotation_angle": 3.1,
		"angular_velocity": 1.0
	}, 1000)
	var first := interpolation.sample_at("Test Vehicle", 1000, 0)
	assert(first.position == Vector2.ZERO)
	interpolation.push_state("Test Vehicle", {
		"position": [10.0, 0.0],
		"velocity": [20.0, 0.0],
		"rotation_angle": -3.1,
		"angular_velocity": 3.0
	}, 1100)
	var middle := interpolation.sample_at("Test Vehicle", 1200, 150)
	assert(absf(middle.position.x - 5.0) < 0.001)
	assert(absf(middle.velocity.x - 15.0) < 0.001)
	assert(absf(absf(middle.rotation_angle) - PI) < 0.05)
	interpolation.push_state("Test Vehicle", {
		"position": [1000.0, 0.0],
		"velocity": [1000.0, 0.0],
		"rotation_angle": 0.0,
		"angular_velocity": 0.0
	}, 1050)
	var after_stale := interpolation.sample_at("Test Vehicle", 1200, 150)
	assert(absf(after_stale.position.x - 5.0) < 0.001)
	var extrapolated := interpolation.sample_at("Test Vehicle", 1400, 150)
	assert(absf(extrapolated.position.x - 12.0) < 0.001)
	interpolation.reset()
	assert(interpolation.sample_at("Test Vehicle", 1400).is_empty())
	print("Network interpolation tests passed.")
	quit(0)
