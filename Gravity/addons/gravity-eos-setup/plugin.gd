@tool
extends EditorPlugin

const CREDENTIAL_SETTINGS := [
	{"name": "eosg/credentials/product_name", "default": "GRAVITY", "hint": PROPERTY_HINT_NONE},
	{"name": "eosg/credentials/product_version", "default": "0.1.0", "hint": PROPERTY_HINT_NONE},
	{"name": "eosg/credentials/product_id", "default": "", "hint": PROPERTY_HINT_NONE},
	{"name": "eosg/credentials/sandbox_id", "default": "", "hint": PROPERTY_HINT_NONE},
	{"name": "eosg/credentials/deployment_id", "default": "", "hint": PROPERTY_HINT_NONE},
	{"name": "eosg/credentials/client_id", "default": "", "hint": PROPERTY_HINT_NONE},
	{"name": "eosg/credentials/client_secret", "default": "", "hint": PROPERTY_HINT_PASSWORD},
	{"name": "eosg/credentials/encryption_key", "default": "", "hint": PROPERTY_HINT_PASSWORD}
]


func _enter_tree() -> void:
	for setting in CREDENTIAL_SETTINGS:
		var setting_name: String = setting.name
		ProjectSettings.add_property_info({
			"name": setting_name,
			"type": TYPE_STRING,
			"hint": setting.hint
		})
		if not ProjectSettings.has_setting(setting_name):
			ProjectSettings.set_setting(setting_name, setting.default)
		ProjectSettings.set_as_basic(setting_name, true)
