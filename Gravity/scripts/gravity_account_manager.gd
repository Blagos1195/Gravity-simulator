extends Node

signal account_changed(user: Dictionary)

const ACCOUNT_CONFIG_PATH := "user://gravity_account.cfg"

var api_base_url := ""
var access_token := ""
var current_user: Dictionary = {}
var request_in_progress := false

func _ready() -> void:
	api_base_url = str(ProjectSettings.get_setting("gravity/online/api_base_url", "")).strip_edges().trim_suffix("/")
	var config := ConfigFile.new()
	if config.load(ACCOUNT_CONFIG_PATH) == OK:
		access_token = str(config.get_value("account", "access_token", ""))
	if not access_token.is_empty() and not api_base_url.is_empty():
		call_deferred("_restore_session")

func is_signed_in() -> bool:
	return not access_token.is_empty() and not current_user.is_empty()

func register_account(username: String, display_name: String, password: String) -> Dictionary:
	var final_display_name := display_name.strip_edges()
	if final_display_name.is_empty():
		final_display_name = username.strip_edges()
	return await _authenticate("/api/register", username, final_display_name, password)

func login_account(username: String, password: String) -> Dictionary:
	return await _authenticate("/api/login", username, username, password)

func _authenticate(path: String, username: String, display_name: String, password: String) -> Dictionary:
	if request_in_progress:
		return {"ok": false, "error": "Another account request is already running."}
	request_in_progress = true
	var result := await _request_json(path, HTTPClient.METHOD_POST, {
		"username": username,
		"displayName": display_name,
		"password": password
	}, false)
	request_in_progress = false
	if not result.ok:
		return result
	var data: Dictionary = result.data
	access_token = str(data.get("token", ""))
	current_user = data.get("user", {})
	if access_token.is_empty() or current_user.is_empty():
		_clear_session()
		return {"ok": false, "error": "The account service returned an invalid session."}
	_save_session()
	account_changed.emit(current_user)
	return {"ok": true, "user": current_user}

func logout_account() -> void:
	if not access_token.is_empty():
		await _request_json("/api/logout", HTTPClient.METHOD_POST, {})
	_clear_session()
	account_changed.emit({})

func refresh_account() -> Dictionary:
	if access_token.is_empty():
		return {"ok": false, "error": "Sign in to a Gravity account first."}
	var result := await _request_json("/api/me", HTTPClient.METHOD_GET)
	if result.ok:
		current_user = result.data.get("user", {})
		account_changed.emit(current_user)
	elif int(result.get("status", 0)) == 401:
		_clear_session()
		account_changed.emit({})
	return result

func _restore_session() -> void:
	await refresh_account()

func create_multiplayer_ticket(product_user_id: String) -> Dictionary:
	return await _request_json("/api/multiplayer-ticket", HTTPClient.METHOD_POST, {"productUserId": product_user_id})

func verify_multiplayer_ticket(ticket: String, product_user_id: String) -> Dictionary:
	return await _request_json("/api/verify-multiplayer-ticket", HTTPClient.METHOD_POST, {
		"ticket": ticket,
		"productUserId": product_user_id
	}, false)

func _request_json(path: String, method: int, payload: Dictionary = {}, authenticated: bool = true) -> Dictionary:
	var headers := ["Content-Type: application/json"]
	var body := JSON.stringify(payload).to_utf8_buffer() if method != HTTPClient.METHOD_GET else PackedByteArray()
	return await _perform_request(path, method, body, "application/json", headers, authenticated)

func _perform_request(path: String, method: int, body: PackedByteArray, content_type: String, extra_headers: Array[String], authenticated: bool) -> Dictionary:
	if api_base_url.is_empty():
		return {"ok": false, "error": "Online services are not configured. Set gravity/online/api_base_url in Project Settings."}
	if not api_base_url.begins_with("https://") and not api_base_url.begins_with("http://127.0.0.1") and not api_base_url.begins_with("http://localhost"):
		return {"ok": false, "error": "The Gravity online API must use HTTPS."}
	if authenticated and access_token.is_empty():
		return {"ok": false, "error": "Sign in to a Gravity account first."}
	var headers: Array[String] = ["Accept: application/json"]
	if not content_type.is_empty():
		headers.append("Content-Type: %s" % content_type)
	if authenticated:
		headers.append("Authorization: Bearer %s" % access_token)
	headers.append_array(extra_headers)
	var http := HTTPRequest.new()
	http.timeout = 25.0
	add_child(http)
	var request_error := http.request_raw(api_base_url + path, headers, method, body)
	if request_error != OK:
		http.queue_free()
		return {"ok": false, "error": "Could not start the online request: %s" % error_string(request_error)}
	var completed: Array = await http.request_completed
	http.queue_free()
	var response_code := int(completed[1])
	var response_body: PackedByteArray = completed[3]
	var response_text := response_body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(response_text) if not response_text.is_empty() else {}
	var data: Dictionary = parsed if parsed is Dictionary else {}
	if response_code < 200 or response_code >= 300:
		return {
			"ok": false,
			"status": response_code,
			"error": str(data.get("error", "Online request failed (%d)." % response_code))
		}
	if method == HTTPClient.METHOD_GET and path.contains("/content"):
		return {"ok": true, "status": response_code, "body": response_body, "headers": completed[2]}
	return {"ok": true, "status": response_code, "data": data, "headers": completed[2]}


func _save_session() -> void:
	var config := ConfigFile.new()
	config.set_value("account", "access_token", access_token)
	config.save(ACCOUNT_CONFIG_PATH)

func _clear_session() -> void:
	access_token = ""
	current_user.clear()
	_save_session()
