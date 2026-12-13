extends Node

const SOCKET_NAME := "GravitySimulator"
const DEFAULT_BUCKET_ID := "gravity-simulator-v1"

var transport := 1
var peer: MultiplayerPeer
var lobby: Variant
var last_result := ""
var active := false

func host_async(options: Dictionary) -> bool:
	if active:
		last_result = "A multiplayer session is already active."
		return false
	if not _services_available():
		last_result = "EOS lobby services are unavailable."
		return false
	if not ClassDB.class_exists("EOSGMultiplayerPeer"):
		last_result = "EOSGMultiplayerPeer is not registered. Check the EOSG extension."
		return false
	var auth := get_node("/root/HAuth")
	var product_user_id := str(auth.get("product_user_id"))
	if product_user_id.is_empty():
		last_result = "EOS Connect sign-in is required before hosting."
		return false
	var lobby_options = EOS.Lobby.CreateLobbyOptions.new()
	lobby_options.local_user_id = product_user_id
	lobby_options.max_lobby_members = clampi(int(options.get("max_players", 2)), 2, 2)
	lobby_options.permission_level = EOS.Lobby.LobbyPermissionLevel.PublicAdvertised
	lobby_options.presence_enabled = false
	lobby_options.allow_invites = false
	lobby_options.disable_host_migration = true
	lobby_options.enable_join_by_id = true
	lobby_options.bucket_id = str(options.get("bucket_id", DEFAULT_BUCKET_ID))
	lobby = await get_node("/root/HLobbies").call("create_lobby_async", lobby_options)
	if lobby == null:
		last_result = "EOS could not create the lobby."
		return false
	var new_peer: Variant = ClassDB.instantiate("EOSGMultiplayerPeer")
	if new_peer == null or not new_peer is MultiplayerPeer:
		await lobby.call("destroy_async")
		lobby = null
		last_result = "EOSGMultiplayerPeer could not be created."
		return false
	var create_result := int(new_peer.call("create_server", SOCKET_NAME))
	if create_result != OK:
		await lobby.call("destroy_async")
		lobby = null
		last_result = "EOS P2P server creation failed: %s" % error_string(create_result)
		return false
	peer = new_peer
	active = true
	last_result = ""
	return true

func join_async(lobby_id: String) -> bool:
	if active:
		last_result = "A multiplayer session is already active."
		return false
	if not _services_available():
		last_result = "EOS lobby services are unavailable."
		return false
	if not ClassDB.class_exists("EOSGMultiplayerPeer"):
		last_result = "EOSGMultiplayerPeer is not registered. Check the EOSG extension."
		return false
	var auth := get_node("/root/HAuth")
	if str(auth.get("product_user_id")).is_empty():
		last_result = "EOS Connect sign-in is required before joining."
		return false
	lobby = await get_node("/root/HLobbies").call("join_by_id_async", lobby_id)
	if lobby == null:
		last_result = "EOS could not join that lobby."
		return false
	var host_user_id := str(lobby.get("owner_product_user_id"))
	if host_user_id.is_empty():
		await lobby.call("leave_async")
		lobby = null
		last_result = "The lobby did not identify its host."
		return false
	var new_peer: Variant = ClassDB.instantiate("EOSGMultiplayerPeer")
	if new_peer == null or not new_peer is MultiplayerPeer:
		await lobby.call("leave_async")
		lobby = null
		last_result = "EOSGMultiplayerPeer could not be created."
		return false
	var create_result := int(new_peer.call("create_client", SOCKET_NAME, host_user_id))
	if create_result != OK:
		await lobby.call("leave_async")
		lobby = null
		last_result = "EOS P2P connection setup failed: %s" % error_string(create_result)
		return false
	peer = new_peer
	active = true
	last_result = ""
	return true

func is_active() -> bool:
	return active

func get_peer_user_id(_peer_id: int) -> String:
	if lobby == null:
		return ""
	var owner_user_id := str(lobby.get("owner_product_user_id"))
	var members: Array = lobby.get("members")
	var remote_user_id := ""
	for member in members:
		var product_user_id := str(member.get("product_user_id"))
		if product_user_id.is_empty() or product_user_id == owner_user_id:
			continue
		if not remote_user_id.is_empty():
			return ""
		remote_user_id = product_user_id
	return remote_user_id

func leave_async() -> bool:
	if not active and lobby == null and peer == null:
		return true
	if peer != null:
		peer.close()
	peer = null
	var leave_succeeded := true
	if lobby != null and bool(lobby.call("is_valid")):
		if bool(lobby.call("is_owner")):
			leave_succeeded = bool(await lobby.call("destroy_async"))
		else:
			leave_succeeded = bool(await lobby.call("leave_async"))
	if not leave_succeeded:
		last_result = "EOS could not close the lobby cleanly."
	else:
		last_result = ""
	lobby = null
	active = false
	return leave_succeeded

func _services_available() -> bool:
	return get_node_or_null("/root/HAuth") != null and get_node_or_null("/root/HLobbies") != null
