extends Node
class_name NetClient

# Lightweight WebSocket client for Cloudflare Durable Object relay (up to 8 players/room)
const RELAY_BASE: String = "wss://laguna-surf-relay.dzulfadhil33333.workers.dev/ws"
const MAX_PLAYERS: int = 8

signal status_changed(msg: String)
signal lobby_updated(room_code: String, my_id: int, is_host: bool, players: Array)
signal race_started(players: Array)
signal remote_state_received(peer_id: int, dist: float, x: float, y: float, speed: float, boost: bool, air: bool)
signal remote_finished(peer_id: int, p_name: String, finish_time: float)

var ws: WebSocketPeer = WebSocketPeer.new()
var active: bool = false
var connected: bool = false
var room_code: String = ""
var player_name: String = "RACER"
var my_id: int = -1
var is_host: bool = false
var players: Array = []
var send_accum: float = 0.0

func connect_room(code: String, p_name: String) -> void:
	disconnect_room()
	room_code = code.to_upper().strip_edges().substr(0, 8)
	if room_code.is_empty():
		room_code = "MAIN"
	player_name = p_name.strip_edges().substr(0, 14)
	if player_name.is_empty():
		player_name = "RACER"
	var url: String = "%s?room=%s&name=%s" % [RELAY_BASE, room_code.uri_encode(), player_name.uri_encode()]
	ws = WebSocketPeer.new()
	var err: Error = ws.connect_to_url(url)
	if err != OK:
		status_changed.emit("Connect error (%d)" % err)
		active = false
		return
	active = true
	connected = false
	status_changed.emit("Joining %s..." % room_code)

func disconnect_room() -> void:
	if active:
		ws.close()
	active = false
	connected = false
	my_id = -1
	is_host = false
	players.clear()

func send_start_race() -> void:
	if active and connected and is_host:
		_send_json({"t": "start"})

func send_state(dist: float, x: float, y: float, speed: float, boost: bool, air: bool) -> void:
	if active and connected:
		_send_json({
			"t": "state",
			"d": snappedf(dist, 0.1),
			"x": snappedf(x, 0.05),
			"y": snappedf(y, 0.05),
			"v": snappedf(speed, 0.5),
			"b": boost,
			"a": air,
		})

func send_finish(finish_time: float) -> void:
	if active and connected:
		_send_json({"t": "finish", "time": snappedf(finish_time, 0.01)})

func _send_json(obj: Dictionary) -> void:
	ws.send_text(JSON.stringify(obj))

func poll(dt: float) -> void:
	if not active:
		return
	ws.poll()
	var st: int = ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not connected:
			connected = true
			status_changed.emit("Entering lobby...")
		while ws.get_available_packet_count() > 0:
			var raw: String = ws.get_packet().get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(raw)
			if parsed is Dictionary:
				_handle_msg(parsed as Dictionary)
	elif st == WebSocketPeer.STATE_CLOSED:
		if active:
			var reason: String = ws.get_close_reason()
			status_changed.emit("Left lobby" + (("  •  " + reason) if not reason.is_empty() else ""))
		active = false
		connected = false
		my_id = -1
		is_host = false
		players.clear()
		lobby_updated.emit("", -1, false, [])
	send_accum += dt

func _handle_msg(msg: Dictionary) -> void:
	var t: String = str(msg.get("t", ""))
	if t == "welcome":
		my_id = int(msg.get("id", -1))
		is_host = bool(msg.get("is_host", false))
		room_code = str(msg.get("room", room_code))
		players = msg.get("players", [])
		status_changed.emit("Lobby %s  •  %d/%d" % [room_code, players.size(), MAX_PLAYERS])
		lobby_updated.emit(room_code, my_id, is_host, players)
	elif t == "lobby" or t == "left":
		var host_id: int = int(msg.get("host_id", -1))
		is_host = (my_id >= 0 and host_id == my_id)
		players = msg.get("players", [])
		status_changed.emit("Lobby %s  •  %d/%d" % [room_code, players.size(), MAX_PLAYERS])
		lobby_updated.emit(room_code, my_id, is_host, players)
	elif t == "start":
		players = msg.get("players", players)
		race_started.emit(players)
	elif t == "state":
		var pid: int = int(msg.get("id", -1))
		if pid != my_id and pid >= 0:
			remote_state_received.emit(
				pid,
				float(msg.get("d", 0.0)),
				float(msg.get("x", 0.0)),
				float(msg.get("y", 0.0)),
				float(msg.get("v", 0.0)),
				bool(msg.get("b", false)),
				bool(msg.get("a", false))
			)
	elif t == "finish":
		var fid: int = int(msg.get("id", -1))
		if fid != my_id:
			remote_finished.emit(fid, str(msg.get("name", "RACER")), float(msg.get("time", 0.0)))
