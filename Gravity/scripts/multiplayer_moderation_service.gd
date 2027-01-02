extends Node

var worker_url := ""

func _ready() -> void:
	worker_url = str(ProjectSettings.get_setting("gravity/moderation/worker_url", "")).strip_edges().trim_suffix("/")

func is_configured() -> bool:
	return worker_url.begins_with("https://")

func authenticate() -> Dictionary:
	return await _request("/v1/session", HTTPClient.METHOD_POST, {})

func issue_ban(product_user_id: String, reason: String, permanent: bool, duration_seconds: int = 3600) -> Dictionary:
	return await _request("/v1/moderation/ban", HTTPClient.METHOD_POST, {
		"product_user_id": product_user_id,
		"reason": reason,
		"permanent": permanent,
		"duration_seconds": duration_seconds
	})

func unban(product_user_id: String, reason: String = "") -> Dictionary:
	return await _request("/v1/moderation/unban", HTTPClient.METHOD_POST, {
		"product_user_id": product_user_id,
		"reason": reason
	})

func set_admin(product_user_id: String, enabled: bool) -> Dictionary:
	return await _request("/v1/moderation/" + ("admin" if enabled else "remove-admin"), HTTPClient.METHOD_POST, {
		"product_user_id": product_user_id
	})

func get_ban_status(product_user_id: String) -> Dictionary:
	return await _request("/v1/moderation/ban-status?product_user_id=" + product_user_id.uri_encode(), HTTPClient.METHOD_GET, {})

func get_bans() -> Dictionary:
	return await _request("/v1/moderation/bans", HTTPClient.METHOD_GET, {})

func get_audit_log() -> Dictionary:
	return await _request("/v1/moderation/audit", HTTPClient.METHOD_GET, {})

func _request(path: String, method: int, payload: Dictionary) -> Dictionary:
	if not is_configured():
		return {"success": false, "status": 0, "data": {"error": "Moderation Worker URL is not configured."}}
	var auth := get_node_or_null("/root/HAuth")
	if auth == null:
		return {"success": false, "status": 0, "data": {"error": "EOS authentication is unavailable."}}
	var token := str(auth.call("copy_connect_id_token"))
	if token.is_empty():
		return {"success": false, "status": 0, "data": {"error": "EOS identity token is unavailable."}}
	var request := HTTPRequest.new()
	request.timeout = 15.0
	add_child(request)
	var headers := [
		"Authorization: Bearer " + token,
		"Content-Type: application/json"
	]
	var body := "" if method == HTTPClient.METHOD_GET else JSON.stringify(payload)
	var request_error := request.request(worker_url + path, headers, method, body)
	if request_error != OK:
		request.queue_free()
		return {"success": false, "status": 0, "data": {"error": error_string(request_error)}}
	var result: Array = await request.request_completed
	request.queue_free()
	var response_code := int(result[1])
	var response_body := (result[3] as PackedByteArray).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(response_body)
	if not parsed is Dictionary:
		parsed = {"error": "Moderation service returned an invalid response."}
	return {
		"success": int(result[0]) == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300,
		"status": response_code,
		"data": parsed
	}
