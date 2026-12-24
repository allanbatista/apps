class_name NetworkManagerAutoload
extends Node

signal status_changed(status_key: String, detail: String)
signal peer_list_changed(peers: Array)

var is_hosting: bool = false
var is_connected: bool = false
var peer_ids: Array[int] = [1]
var server_ip: String = "127.0.0.1"
var server_port: int = GameConfig.DEFAULT_NET_PORT


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host_game(port: int = GameConfig.DEFAULT_NET_PORT) -> Error:
	disconnect_game()
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_server(port, 6)
	if err != OK:
		status_changed.emit("hud_net_failed", str(err))
		return err
	multiplayer.multiplayer_peer = enet
	is_hosting = true
	is_connected = true
	server_port = port
	peer_ids = [1]
	MatchState.is_network_match = true
	status_changed.emit("hud_net_hosting", _local_ip())
	peer_list_changed.emit(peer_ids.duplicate())
	return OK


func join_game(ip: String, port: int = GameConfig.DEFAULT_NET_PORT) -> Error:
	disconnect_game()
	var enet := ENetMultiplayerPeer.new()
	var clean_ip := ip.strip_edges()
	if clean_ip.is_empty():
		clean_ip = "127.0.0.1"
	var err := enet.create_client(clean_ip, port)
	if err != OK:
		status_changed.emit("hud_net_failed", str(err))
		return err
	multiplayer.multiplayer_peer = enet
	server_ip = clean_ip
	server_port = port
	is_hosting = false
	MatchState.is_network_match = true
	status_changed.emit("hud_net_connected", clean_ip)
	return OK


func disconnect_game() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_hosting = false
	is_connected = false
	MatchState.is_network_match = false
	peer_ids = [1]
	status_changed.emit("hud_net_idle", "")
	peer_list_changed.emit(peer_ids.duplicate())


func _on_peer_connected(id: int) -> void:
	if not peer_ids.has(id):
		peer_ids.append(id)
	peer_list_changed.emit(peer_ids.duplicate())


func _on_peer_disconnected(id: int) -> void:
	peer_ids.erase(id)
	peer_list_changed.emit(peer_ids.duplicate())


func _on_connected_to_server() -> void:
	is_connected = true
	var my_id := multiplayer.get_unique_id()
	if not peer_ids.has(my_id):
		peer_ids.append(my_id)
	status_changed.emit("hud_net_connected", server_ip)
	peer_list_changed.emit(peer_ids.duplicate())


func _on_connection_failed() -> void:
	disconnect_game()
	status_changed.emit("hud_net_failed", server_ip)


func _on_server_disconnected() -> void:
	disconnect_game()


func _local_ip() -> String:
	for addr in IP.get_local_addresses():
		if addr.begins_with("192.168.") or addr.begins_with("10.") or addr.begins_with("172."):
			return addr
	return "127.0.0.1"
