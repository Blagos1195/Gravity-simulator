extends Node

const SOCKET_NAME := "GravitySimulator"
const DEFAULT_BUCKET_ID := "gravity-simulator-v1"
const JOIN_CODE_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var transport := 1
var peer: MultiplayerPeer
var lobby: Variant
var join_code := ""
var last_result := ""
var active := false
signal peer_joined(peer_id: int)
signal peer_replaced(peer: MultiplayerPeer, is_owner: bool)
signal migration_failed(message: String)

var _leaving := false
var _migration_in_progress := false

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
	var lobby_service := get_node("/root/HLobbies")
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_unix_time_from_system() * 1000003 + Time.get_ticks_usec()
	for attempt in range(8):
		var join_code := _generate_join_code(rng)
		self.join_code = ""
		var lobby_options = EOS.Lobby.CreateLobbyOptions.new()
		lobby_options.local_user_id = product_user_id
		lobby_options.lobby_id = join_code
		var requested_max_players := clampi(int(options.get("max_players", 16)), 2, 16)
		lobby_options.max_lobby_members = requested_max_players
		var public_lobby := bool(options.get("public", false))
		lobby_options.permission_level = (
			EOS.Lobby.LobbyPermissionLevel.PublicAdvertised
			if public_lobby
			else EOS.Lobby.LobbyPermissionLevel.InviteOnly
		)
		lobby_options.presence_enabled = false
		lobby_options.allow_invites = false
		lobby_options.disable_host_migration = false
		lobby_options.rejoin_after_kick_requires_invite = true
		lobby_options.enable_join_by_id = true
		lobby_options.bucket_id = str(options.get("bucket_id", DEFAULT_BUCKET_ID))
		lobby = await lobby_service.call("create_lobby_async", lobby_options)
		if lobby != null:
			self.join_code = join_code
			break
	if lobby == null:
		last_result = "EOS could not create a lobby with an available join code."
		return false
	_connect_lobby_migration_signals()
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
	if new_peer.has_method("set_auto_accept_connection_requests"):
		new_peer.call("set_auto_accept_connection_requests", true)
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
	var normalized_code := lobby_id.strip_edges().replace(" ", "").replace("-", "").to_upper()
	var lobby_service := get_node("/root/HLobbies")
	lobby = await lobby_service.call("join_by_id_async", normalized_code)
	if lobby == null:
		var search_results: Variant = await lobby_service.call("search_by_lobby_id_async", normalized_code)
		if search_results is Array:
			for search_result in search_results:
				if search_result != null and str(search_result.get("lobby_id")) == normalized_code:
					lobby = await lobby_service.call("join_async", search_result)
					if lobby != null:
						break
	if lobby == null:
		last_result = "EOS could not join that lobby."
		return false
	_connect_lobby_migration_signals()
	var host_user_id := str(lobby.get("owner_product_user_id")).strip_edges()
	for attempt in range(20):
		if not host_user_id.is_empty():
			break
		await get_tree().create_timer(0.05).timeout
		host_user_id = str(lobby.get("owner_product_user_id")).strip_edges()
	if host_user_id.is_empty():
		await lobby.call("leave_async")
		lobby = null
		last_result = "The lobby did not identify its host."
		return false
	if host_user_id == str(auth.get("product_user_id")).strip_edges():
		await lobby.call("leave_async")
		lobby = null
		last_result = "EOS reports the same Product User ID on this device. Join from a separate PC."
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
	if new_peer.has_method("set_auto_accept_connection_requests"):
		new_peer.call("set_auto_accept_connection_requests", true)
	peer = new_peer
	active = true
	last_result = ""
	return true

func list_public_lobbies_async(bucket_id: String = DEFAULT_BUCKET_ID) -> Array:
	var lobby_service := get_node_or_null("/root/HLobbies")
	if lobby_service == null:
		last_result = "EOS lobby search service is unavailable."
		return []
	var results: Variant = await lobby_service.call("search_by_bucket_id_async", bucket_id)
	if not results is Array:
		last_result = "EOS public lobby search returned no results."
		return []
	var public_lobbies: Array = []
	for lobby_result in results:
		if lobby_result == null:
			continue
		var max_members := maxi(0, int(lobby_result.get("max_members")))
		var available_slots := maxi(0, int(lobby_result.get("available_slots")))
		if max_members <= 0 or available_slots <= 0:
			continue
		var attributes: Array = []
		var raw_attributes: Variant = lobby_result.get("attributes")
		if raw_attributes is Array:
			for attribute in raw_attributes:
				if attribute is Dictionary:
					attributes.append({
						"key": str(attribute.get("key", "")),
						"value": attribute.get("value", "")
					})
		public_lobbies.append({
			"lobby_id": str(lobby_result.get("lobby_id")),
			"owner_product_user_id": str(lobby_result.get("owner_product_user_id")),
			"max_members": max_members,
			"available_slots": available_slots,
			"bucket_id": str(lobby_result.get("bucket_id")),
			"attributes": attributes
		})
	last_result = ""
	return public_lobbies

func is_active() -> bool:
	return active

func get_peer_user_id(peer_id: int) -> String:
	if peer != null and peer.has_method("get_peer_user_id"):
		var native_user_id := str(peer.call("get_peer_user_id", peer_id))
		if not native_user_id.is_empty():
			return native_user_id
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
	var leave_succeeded := true
	if lobby != null and bool(lobby.call("is_valid")):
		if bool(lobby.call("is_owner")):
			var successor := _select_successor()
			if not successor.is_empty():
				leave_succeeded = await transfer_host_async(successor, false)
				if leave_succeeded:
					_leaving = true
					leave_succeeded = bool(await lobby.call("leave_async"))
			else:
				_leaving = true
				leave_succeeded = bool(await lobby.call("destroy_async"))
		else:
			_leaving = true
			leave_succeeded = bool(await lobby.call("leave_async"))
	if not leave_succeeded:
		_leaving = false
		last_result = "EOS could not transfer ownership or leave the lobby cleanly."
		return false
	_leaving = true
	if peer != null:
		peer.close()
	peer = null
	last_result = ""
	lobby = null
	join_code = ""
	active = false
	_leaving = false
	_migration_in_progress = false
	return true

func transfer_host_async(product_user_id: String, reconnect_old_host: bool = true) -> bool:
	if lobby == null or not bool(lobby.call("is_owner")) or _leaving:
		return false
	var auth := get_node("/root/HAuth")
	if product_user_id.is_empty() or product_user_id == str(auth.get("product_user_id")):
		return false
	var member: Variant = lobby.call("get_member_by_product_user_id", product_user_id)
	if member == null:
		return false
	_migration_in_progress = true
	var promoted := bool(await member.call("promote_member_async"))
	if not promoted:
		_migration_in_progress = false
		last_result = "EOS could not transfer lobby ownership."
		return false
	for attempt in range(40):
		if not bool(lobby.call("is_owner")):
			break
		await get_tree().create_timer(0.05).timeout
	if bool(lobby.call("is_owner")):
		_migration_in_progress = false
		last_result = "EOS did not confirm the new lobby owner."
		return false
	_migration_in_progress = false
	if reconnect_old_host:
		await _rebuild_peer_for_owner()
	return true

func _select_successor() -> String:
	if lobby == null:
		return ""
	var auth := get_node("/root/HAuth")
	var local_id := str(auth.get("product_user_id"))
	for member in lobby.get("members"):
		var candidate := str(member.get("product_user_id"))
		if not candidate.is_empty() and candidate != local_id:
			return candidate
	return ""

func _connect_lobby_migration_signals() -> void:
	if lobby == null:
		return
	var callback := Callable(self, "_on_lobby_owner_changed")
	if not lobby.is_connected("lobby_owner_changed", callback):
		lobby.connect("lobby_owner_changed", callback)

func _on_lobby_owner_changed() -> void:
	if _leaving or not active or lobby == null or _migration_in_progress:
		return
	_rebuild_peer_for_owner()

func _rebuild_peer_for_owner() -> void:
	if _leaving or _migration_in_progress or lobby == null or not bool(lobby.call("is_valid")):
		return
	_migration_in_progress = true
	if peer != null:
		peer.close()
		peer = null
	var auth := get_node("/root/HAuth")
	var local_id := str(auth.get("product_user_id")).strip_edges()
	for attempt in range(60):
		if _leaving or lobby == null or not bool(lobby.call("is_valid")):
			break
		var owner_id := str(lobby.get("owner_product_user_id")).strip_edges()
		if owner_id.is_empty() or local_id.is_empty():
			last_result = "Waiting for EOS to confirm the migrated lobby owner."
			await get_tree().create_timer(0.25).timeout
			continue
		var new_peer: Variant = ClassDB.instantiate("EOSGMultiplayerPeer")
		if new_peer == null or not new_peer is MultiplayerPeer:
			last_result = "Could not create a network peer after host migration."
			await get_tree().create_timer(0.25).timeout
			continue
		var result := ERR_UNAVAILABLE
		if owner_id == local_id:
			result = int(new_peer.call("create_server", SOCKET_NAME))
		else:
			result = int(new_peer.call("create_client", SOCKET_NAME, owner_id))
		if result == OK:
			if new_peer.has_method("set_auto_accept_connection_requests"):
				new_peer.call("set_auto_accept_connection_requests", true)
			peer = new_peer
			peer_replaced.emit(peer, owner_id == local_id)
			_migration_in_progress = false
			last_result = ""
			return
		new_peer.close()
		last_result = "Waiting for the new host transport: %s" % error_string(result)
		await get_tree().create_timer(0.25).timeout
	_migration_in_progress = false
	if not _leaving and lobby != null and bool(lobby.call("is_valid")):
		last_result = "Host migration could not restore the EOS transport. Leave and rejoin the lobby."
		migration_failed.emit(last_result)

func kick_peer_async(peer_id: int) -> bool:
	if lobby == null or not bool(lobby.call("is_owner")):
		return false
	var product_user_id := get_peer_user_id(peer_id)
	if product_user_id.is_empty():
		return false
	var member: Variant = lobby.call("get_member_by_product_user_id", product_user_id)
	if member == null:
		return false
	var kicked := bool(await member.call("kick_member_async"))
	if not kicked:
		last_result = "EOS could not remove the rejected lobby member."
	return kicked

func _generate_join_code(rng: RandomNumberGenerator) -> String:
	var code := ""
	for index in range(6):
		code += JOIN_CODE_ALPHABET.substr(rng.randi_range(0, JOIN_CODE_ALPHABET.length() - 1), 1)
	return code

func _services_available() -> bool:
	return get_node_or_null("/root/HAuth") != null and get_node_or_null("/root/HLobbies") != null
