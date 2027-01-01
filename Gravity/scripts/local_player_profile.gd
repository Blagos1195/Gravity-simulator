extends Node

signal profile_changed(username: String)

const PROFILE_CONFIG_PATH := "user://gravity_local_profile.cfg"
const MAX_USERNAME_LENGTH := 20

var username := ""
var current_user: Dictionary = {}


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(PROFILE_CONFIG_PATH) == OK:
		set_username(str(config.get_value("player", "username", "")), false)


func is_signed_in() -> bool:
	return not username.is_empty()


func set_username(value: String, save_profile: bool = true) -> bool:
	var cleaned := value.strip_edges()
	cleaned = cleaned.replace("\n", "").replace("\r", "").strip_edges()
	if cleaned.is_empty():
		return false
	if cleaned.length() > MAX_USERNAME_LENGTH:
		cleaned = cleaned.substr(0, MAX_USERNAME_LENGTH)
	username = cleaned
	current_user = {"username": username}
	if save_profile:
		var config := ConfigFile.new()
		config.set_value("player", "username", username)
		config.save(PROFILE_CONFIG_PATH)
	profile_changed.emit(username)
	return true


func clear_profile() -> void:
	username = ""
	current_user.clear()
	var config := ConfigFile.new()
	config.set_value("player", "username", "")
	config.save(PROFILE_CONFIG_PATH)
	profile_changed.emit("")