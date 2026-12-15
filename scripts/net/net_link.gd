extends RefCounted
class_name NetLink

## Thin ENet wrapper. The host and each client own one of these. Packets are
## dictionaries of plain values. Call [method poll] every frame; this peer is
## not installed on the scene tree, so solo play never opens a socket.

signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)

const CHANNELS := 3

var peer: ENetMultiplayerPeer
var is_host := false

func status() -> MultiplayerPeer.ConnectionStatus:
	if peer == null:
		return MultiplayerPeer.CONNECTION_DISCONNECTED
	return peer.get_connection_status()

func host(port: int) -> Error:
	close()
	peer = ENetMultiplayerPeer.new()
	# Extra slots so a dropped client can reconnect before ENet forgets the old peer.
	var err := peer.create_server(port, 8, CHANNELS)
	if err != OK:
		peer = null
		return err
	is_host = true
	_bind()
	return OK

func join_address(address: String, port: int) -> Error:
	close()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port, CHANNELS)
	if err != OK:
		peer = null
		return err
	is_host = false
	_bind()
	return OK

func poll() -> void:
	if peer != null:
		peer.poll()

func close() -> void:
	if peer != null:
		peer.close()
		peer = null

func disconnect_id(peer_id: int) -> void:
	if peer != null:
		peer.disconnect_peer(peer_id)

func send(target: int, msg: Dictionary, reliable: bool) -> void:
	if peer == null:
		return
	if not is_host and status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	peer.set_target_peer(target)
	if reliable:
		peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
		peer.transfer_channel = 0
	else:
		peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		peer.transfer_channel = 1
	peer.put_packet(var_to_bytes(msg))

func broadcast(msg: Dictionary, reliable: bool) -> void:
	send(0, msg, reliable)

func drain() -> Array:
	var out: Array = []
	if peer == null:
		return out
	while peer.get_available_packet_count() > 0:
		var from_id := peer.get_packet_peer()
		var parsed = bytes_to_var(peer.get_packet())
		if typeof(parsed) == TYPE_DICTIONARY:
			out.append({"from": from_id, "msg": parsed})
	return out

func _bind() -> void:
	peer.peer_connected.connect(func(id: int) -> void:
		peer_joined.emit(id)
	)
	peer.peer_disconnected.connect(func(id: int) -> void:
		peer_left.emit(id)
	)
