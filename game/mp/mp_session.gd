extends RefCounted

# High-level Multiplayer Session & Lobby Coordinator for OpenPopulous3D.
# Bridges transport (ENet / WebRTC+Relay), lobby state sync, deterministic
# lockstep ticking, dynamic input delay, chat, rematch, ping monitoring,
# desync detection, and Host-to-Guest snapshot resync.

const MpEnet = preload("res://mp/mp_enet.gd")
const MpWebRtc = preload("res://mp/mp_webrtc.gd")
const MpLockstep = preload("res://mp/mp_lockstep.gd")
const MpCommands = preload("res://mp/mp_commands.gd")

const RESYNC_CHUNK_SIZE: int = 16384
const CONFIG_PATH: String = "user://mp.cfg"

signal lobby_updated()
signal status_updated(state: String, detail: String)
signal match_started()
signal match_ended(reason: String)
signal manual_token_updated(token: String)
signal chat_received(team: int, sender: String, text: String)
signal resync_state_changed(active: bool, detail: String)
signal countdown_updated(seconds_left: int)

var g # main.gd reference
var transport = null
var lockstep := MpLockstep.new()

var session_state: String = "idle" # idle, lobby, playing, disconnected
var status_text: String = "Not connected"
var status_kind: String = "idle"

# Lobby settings (authoritative on Host, mirrored to Guest)
var mode: String = "twin" # "twin" | "long"
var match_seed: int = 562
var host_team: int = 0 # 0 = Blue, 1 = Red
var input_delay: int = MpLockstep.DEFAULT_INPUT_DELAY
var auto_delay: bool = true
var local_ready: bool = false
var remote_ready: bool = false
var local_name: String = "Navigator"
var remote_name: String = ""
var last_ip: String = "127.0.0.1"
var last_port: int = MpEnet.DEFAULT_PORT
var last_signaling_url: String = MpWebRtc.DEFAULT_SIGNALING_URL

# 3-2-1 Start Countdown
var countdown_left: int = 0
var _countdown_next_ms: int = 0

# Chat log: Array of {team:int, sender:String, text:String, ts:int}
var chat_history: Array = []

# Runtime stats & dynamic delay
var ping_ms: int = 0
var _smooth_ping: float = 0.0
var _last_ping_ms: int = 0
var _last_delay_adjust_ms: int = 0
var _last_hash_sent: int = -1
var _synced_paused: bool = false

# Snapshot resync state
var resyncing: bool = false
var resync_count: int = 0
var _resync_seq: int = 0
var _last_resync_ms: int = -20000
var _rx_resync_id: int = -1
var _rx_resync_total: int = 0
var _rx_resync_raw_size: int = 0
var _rx_resync_tick: int = 0
var _rx_resync_chunks: Array = []
var _rx_resync_got: int = 0

func _init(game) -> void:
	g = game
	match_seed = int(Time.get_ticks_usec() % 899999) + 100000
	load_prefs()
	lockstep.desync_detected.connect(_on_desync_detected)

func load_prefs() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	local_name = str(cfg.get_value("mp", "name", "Navigator")).strip_edges().substr(0, 20)
	if local_name == "":
		local_name = "Navigator"
	last_ip = str(cfg.get_value("mp", "ip", "127.0.0.1")).strip_edges()
	last_port = clampi(int(cfg.get_value("mp", "port", MpEnet.DEFAULT_PORT)), 1024, 65535)
	last_signaling_url = str(cfg.get_value("mp", "signaling_url", MpWebRtc.DEFAULT_SIGNALING_URL)).strip_edges()
	var m := str(cfg.get_value("mp", "mode", "twin"))
	if m in ["twin", "long"]:
		mode = m
	auto_delay = bool(cfg.get_value("mp", "auto_delay", true))
	input_delay = clampi(int(cfg.get_value("mp", "input_delay", MpLockstep.DEFAULT_INPUT_DELAY)), 2, 12)

func save_prefs() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("mp", "name", local_name)
	cfg.set_value("mp", "ip", last_ip)
	cfg.set_value("mp", "port", last_port)
	cfg.set_value("mp", "signaling_url", last_signaling_url)
	cfg.set_value("mp", "mode", mode)
	cfg.set_value("mp", "auto_delay", auto_delay)
	cfg.set_value("mp", "input_delay", input_delay)
	cfg.save(CONFIG_PATH)

func set_player_name(raw: String) -> void:
	var clean := raw.strip_edges().substr(0, 20)
	if clean == "":
		clean = "Navigator"
	if clean == local_name:
		return
	local_name = clean
	save_prefs()
	if is_connected_peer():
		_send_packet({"m": "name", "n": local_name}, true)
	lobby_updated.emit()

func _sfx(clip: String, vol: float = .45) -> void:
	if g and g.get("mixbus") and DisplayServer.get_name() != "headless":
		g.mixbus.fx(clip, vol)

func is_active() -> bool:
	return session_state == "playing"

func is_connected_peer() -> bool:
	return transport != null and transport.is_connected_peer()

func is_host() -> bool:
	return transport != null and transport.is_host()

func get_local_team() -> int:
	if transport == null:
		return 0
	return host_team if transport.is_host() else (1 - host_team)

func get_remote_team() -> int:
	return 1 - get_local_team()

# --- Transport Setup ---------------------------------------------------------

func _attach_transport(t) -> void:
	disconnect_session()
	transport = t
	transport.peer_connected.connect(_on_peer_connected)
	transport.peer_disconnected.connect(_on_peer_disconnected)
	transport.packet_received.connect(_on_packet_received)
	transport.status_changed.connect(_on_transport_status)
	if transport.has_signal("manual_token_ready"):
		transport.manual_token_ready.connect(func(tok: String): manual_token_updated.emit(tok))
	session_state = "lobby"
	local_ready = false
	remote_ready = false
	remote_name = ""
	chat_history.clear()
	lobby_updated.emit()

func host_enet(port: int = MpEnet.DEFAULT_PORT) -> Error:
	last_port = clampi(port, 1024, 65535)
	save_prefs()
	var t := MpEnet.new()
	_attach_transport(t)
	return t.host(last_port)

func join_enet(address: String = "127.0.0.1", port: int = MpEnet.DEFAULT_PORT) -> Error:
	last_ip = address.strip_edges() if address.strip_edges() != "" else "127.0.0.1"
	last_port = clampi(port, 1024, 65535)
	save_prefs()
	var t := MpEnet.new()
	_attach_transport(t)
	return t.join(last_ip, last_port)

func host_online_room(url: String, code: String = "") -> Error:
	if url.strip_edges() != "":
		last_signaling_url = url.strip_edges()
		save_prefs()
	var t := MpWebRtc.new()
	_attach_transport(t)
	return t.host_room(last_signaling_url, code)

func join_online_room(url: String, code: String) -> Error:
	if url.strip_edges() != "":
		last_signaling_url = url.strip_edges()
		save_prefs()
	var t := MpWebRtc.new()
	_attach_transport(t)
	return t.join_room(last_signaling_url, code)

func host_manual_p2p() -> Error:
	var t := MpWebRtc.new()
	_attach_transport(t)
	return t.host_manual_p2p()

func join_manual_p2p(offer_token: String) -> Error:
	var t := MpWebRtc.new()
	_attach_transport(t)
	return t.join_manual_p2p(offer_token)

func accept_manual_answer(answer_token: String) -> Error:
	if transport is MpWebRtc:
		return transport.accept_manual_answer(answer_token)
	return ERR_UNCONFIGURED

func disconnect_session() -> void:
	if transport != null:
		transport.close()
		transport = null
	session_state = "idle"
	status_kind = "idle"
	status_text = "Not connected"
	local_ready = false
	remote_ready = false
	remote_name = ""
	ping_ms = 0
	_smooth_ping = 0.0
	_synced_paused = false
	resyncing = false
	countdown_left = 0
	if g:
		g.mp_active = false
		g.local_team = 0
	lobby_updated.emit()
	status_updated.emit(status_kind, status_text)

# --- Lobby Controls ----------------------------------------------------------

func set_mode(new_mode: String) -> void:
	if !is_host() or new_mode not in ["twin", "long"]:
		return
	mode = new_mode
	save_prefs()
	_send_lobby_state()
	lobby_updated.emit()

func set_seed(new_seed: int) -> void:
	if !is_host():
		return
	match_seed = clampi(new_seed, 1, 999999)
	_send_lobby_state()
	lobby_updated.emit()

func randomize_seed() -> void:
	if !is_host():
		return
	match_seed = int((Time.get_ticks_usec() + randi()) % 899999) + 100000
	_send_lobby_state()
	lobby_updated.emit()

func swap_teams() -> void:
	if !is_host():
		return
	host_team = 1 - host_team
	_send_lobby_state()
	lobby_updated.emit()

func set_input_delay(delay: int) -> void:
	if !is_host():
		return
	input_delay = clampi(delay, 2, 12)
	save_prefs()
	_send_lobby_state()
	lobby_updated.emit()

func set_auto_delay(enabled: bool) -> void:
	if !is_host():
		return
	auto_delay = enabled
	save_prefs()
	_send_lobby_state()
	lobby_updated.emit()

func toggle_ready() -> void:
	if !is_connected_peer():
		return
	local_ready = !local_ready
	if !local_ready and countdown_left > 0:
		cancel_countdown()
	_sfx("click", .45)
	_send_packet({"m": "ready", "r": local_ready, "n": local_name}, true)
	lobby_updated.emit()

func can_start_match() -> bool:
	return is_host() and is_connected_peer() and local_ready and remote_ready and session_state == "lobby" and countdown_left == 0

func cancel_countdown() -> void:
	if countdown_left <= 0:
		return
	countdown_left = 0
	_send_packet({"m": "cd_cancel"}, true)
	countdown_updated.emit(0)
	lobby_updated.emit()

func host_start_match(immediate: bool = false) -> bool:
	if !can_start_match():
		return false
	if !immediate:
		countdown_left = 3
		_countdown_next_ms = Time.get_ticks_msec() + 1000
		_sfx("click", .55)
		_send_packet({"m": "cd", "s": 3}, true)
		countdown_updated.emit(3)
		lobby_updated.emit()
		return true
	return _host_commit_start()

func _host_commit_start() -> bool:
	if !is_host() or !is_connected_peer() or session_state != "lobby":
		return false
	countdown_left = 0
	var pkt := {
		"m": "start",
		"mode": mode,
		"seed": match_seed,
		"host_team": host_team,
		"delay": input_delay,
		"auto_delay": auto_delay
	}
	_send_packet(pkt, true)
	_sfx("capture", .48)
	_launch_match(mode, match_seed, host_team, input_delay, auto_delay)
	return true

func _launch_match(m: String, s: int, h_team: int, delay: int, auto_d: bool = true) -> void:
	mode = m
	match_seed = s
	host_team = h_team
	input_delay = clampi(delay, 2, 12)
	auto_delay = auto_d
	session_state = "playing"
	_synced_paused = false
	resyncing = false
	countdown_left = 0
	_last_hash_sent = -1
	var my_team := get_local_team()
	lockstep.reset(my_team, input_delay, 0)
	if g:
		g.mp_start_match(mode == "long", match_seed, my_team)
	match_started.emit()
	lobby_updated.emit()

# --- Chat & Rematch ----------------------------------------------------------

func send_chat(raw_text: String) -> void:
	var txt := raw_text.strip_edges().substr(0, 180)
	if txt == "":
		return
	var my_team := get_local_team()
	var who := local_name if local_name != "" else ("Blue" if my_team == 0 else "Red")
	_record_chat(my_team, who, txt)
	if is_connected_peer():
		_send_packet({"m": "chat", "s": my_team, "n": who, "txt": txt}, true)

func _record_chat(team: int, sender: String, text: String) -> void:
	chat_history.append({"team": team, "sender": sender, "text": text, "ts": Time.get_ticks_msec()})
	if chat_history.size() > 40:
		chat_history.pop_front()
	chat_received.emit(team, sender, text)

func request_rematch() -> void:
	if !is_connected_peer():
		return
	_send_packet({"m": "rematch"}, true)
	# Flush packet onto the wire before g.menu() blocks for globe rebuild.
	if transport != null:
		transport.poll()
	_enter_rematch_lobby()

func _enter_rematch_lobby() -> void:
	session_state = "lobby"
	local_ready = false
	remote_ready = false
	_synced_paused = false
	resyncing = false
	countdown_left = 0
	if g:
		g.mp_active = false
		if g.state != "menu":
			g.menu()
		if g.mp_lobby:
			g.mp_lobby.open_lobby()
	if is_host():
		randomize_seed()
	lobby_updated.emit()

# --- Snapshot Resync (Host -> Guest) -----------------------------------------

func host_trigger_resync() -> bool:
	if !is_host() or session_state != "playing" or !is_connected_peer() or resyncing or g == null or !g.archive:
		return false
	resyncing = true
	_resync_seq += 1
	_last_resync_ms = Time.get_ticks_msec()
	resync_state_changed.emit(true, "Capturing snapshot...")
	var snap: Dictionary = g.archive.world_io.capture()
	var mp_state := {
		"tick": g.tick_count,
		"team_mana": g.team_mana.duplicate(),
		"team_hp": g.team_hp.duplicate(),
		"team_respawn": g.team_respawn.duplicate(),
		"team_ready_time": g.team_ready_time.duplicate(true),
		"team_training": g.team_training.duplicate(true),
		"team_regen": g.team_regen.duplicate(),
		"team_limit": g.team_limit.duplicate(),
		"team_count": g.team_count.duplicate(),
		"team_hold": g.team_hold.duplicate(),
		"team_ranked": g.team_ranked.duplicate(),
		"leader_ids": [
			g.team_leader[0].id if g.team_leader[0] != null else 0,
			g.team_leader[1].id if g.team_leader[1] != null else 0
		],
		"incantations": [
			g.incantations[0].pack().duplicate(true) if g.incantations.size() > 0 and g.incantations[0] else {},
			g.incantations[1].pack().duplicate(true) if g.incantations.size() > 1 and g.incantations[1] else {}
		],
		"castings": [
			g.castings[0].pack().duplicate(true) if g.castings.size() > 0 and g.castings[0] else {},
			g.castings[1].pack().duplicate(true) if g.castings.size() > 1 and g.castings[1] else {}
		]
	}
	var payload := {"snap": snap, "mp": mp_state}
	var raw: PackedByteArray = var_to_bytes(payload)
	var comp: PackedByteArray = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var total := maxi(1, ceili(float(comp.size()) / float(RESYNC_CHUNK_SIZE)))
	_send_packet({"m": "rs_begin", "id": _resync_seq, "n": total, "sz": raw.size(), "tick": g.tick_count}, true)
	for i in total:
		var start := i * RESYNC_CHUNK_SIZE
		var end := mini(comp.size(), start + RESYNC_CHUNK_SIZE)
		_send_packet({"m": "rs_chunk", "id": _resync_seq, "i": i, "d": comp.slice(start, end)}, true)
	resync_state_changed.emit(true, "Sent resync (%d KB), waiting for peer..." % ceili(comp.size() / 1024.0))
	if g:
		g.inform("Resyncing match state...", 3.0)
	return true

func _apply_resync_payload(comp: PackedByteArray, raw_size: int, seq: int) -> void:
	var raw := comp.decompress(raw_size, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty():
		resyncing = false
		resync_state_changed.emit(false, "Resync decompression failed.")
		return
	var payload = bytes_to_var(raw)
	if !(payload is Dictionary) or !payload.has("snap") or !payload.has("mp"):
		resyncing = false
		resync_state_changed.emit(false, "Invalid resync snapshot.")
		return
	var snap: Dictionary = payload.snap
	var mp: Dictionary = payload.mp
	var my_team := get_local_team()
	var saved_focus: Vector2 = g.focus
	var saved_centre: Vector2 = g.centre
	var saved_zoom: float = g.zoom
	var saved_bearing: float = g.bearing

	g.mp_active = true
	g.local_team = my_team
	g.archive.reload_match(snap)
	g.archive.world_io.hydrate(snap)
	g.mp_active = true
	g.local_team = my_team
	g.team_mana = mp.team_mana.duplicate()
	g.team_hp = mp.team_hp.duplicate()
	g.team_respawn = mp.team_respawn.duplicate()
	g.team_ready_time = mp.team_ready_time.duplicate(true)
	g.team_training = mp.team_training.duplicate(true)
	g.team_regen = mp.team_regen.duplicate()
	g.team_limit = mp.team_limit.duplicate()
	g.team_count = mp.team_count.duplicate()
	g.team_hold = mp.team_hold.duplicate()
	g.team_ranked = mp.team_ranked.duplicate()
	var lids: Array = mp.get("leader_ids", [0, 0])
	g.team_leader = [g.by_id(int(lids[0])) if int(lids[0]) > 0 else null, g.by_id(int(lids[1])) if int(lids[1]) > 0 else null]
	var incs: Array = mp.get("incantations", [{}, {}])
	for s_i in 2:
		if g.incantations.size() > s_i and g.incantations[s_i] != null:
			g.incantations[s_i].restore(incs[s_i])
	var casts: Array = mp.get("castings", [{}, {}])
	for s_i in 2:
		if g.castings.size() > s_i and g.castings[s_i] != null:
			g.castings[s_i].restore(casts[s_i])
	g.sync_local_aliases()
	g.focus = saved_focus
	g.centre = saved_centre
	g.zoom = saved_zoom
	g.bearing = saved_bearing
	g.camera_step(.01)

	var restored_tick: int = int(mp.tick)
	g.tick_count = restored_tick
	lockstep.reset(my_team, input_delay, restored_tick)
	_last_hash_sent = restored_tick
	resyncing = false
	resync_count += 1
	_send_packet({"m": "rs_ack", "id": seq, "tick": restored_tick}, true)
	resync_state_changed.emit(false, "Resynced at tick %d" % restored_tick)
	g.inform("Match resynced cleanly at tick %d." % restored_tick, 3.0)

# --- Commands & Lockstep Tick Driving ----------------------------------------

func submit_command(cmd: Dictionary) -> void:
	if session_state != "playing":
		return
	lockstep.queue_local_command(cmd)

func poll() -> void:
	if transport == null:
		return
	transport.poll()
	if transport.is_connected_peer():
		var now := Time.get_ticks_msec()
		if is_host() and session_state == "lobby" and countdown_left > 0 and now >= _countdown_next_ms:
			countdown_left -= 1
			if countdown_left > 0:
				_countdown_next_ms = now + 1000
				_sfx("click", .55)
				_send_packet({"m": "cd", "s": countdown_left}, true)
				countdown_updated.emit(countdown_left)
				lobby_updated.emit()
			else:
				_host_commit_start()
		if now - _last_ping_ms >= 1000:
			_last_ping_ms = now
			_send_packet({"m": "ping", "ts": now}, false)
		# Dynamic input_delay tuning on Host during active play.
		if is_host() and auto_delay and session_state == "playing" and !resyncing and _smooth_ping > 0.0 and now - _last_delay_adjust_ms >= 5000:
			var rec := MpLockstep.recommended_delay(roundi(_smooth_ping))
			if absi(rec - input_delay) >= 1 and (rec > input_delay or _smooth_ping < float(input_delay - 1) * 50.0 - 45.0):
				_last_delay_adjust_ms = now
				input_delay = rec
				lockstep.set_input_delay(rec)
				_send_packet({"m": "delay", "d": rec}, true)

# Called from main.gd run_ticks(dt) instead of the single-player loop.
func tick_drive(dt: float) -> void:
	if session_state != "playing" or g == null:
		return
	if _synced_paused or resyncing:
		return
	g.frame_pace = lerpf(g.frame_pace, minf(dt, .1), .12)
	g.watch_pace(dt)
	# Fixed 1.0x speed in multiplayer for deterministic lockstep.
	g.step_bank = minf(g.step_bank + minf(dt, .15), .25)
	var before: int = g.tick_count
	var max_steps := 4
	while g.step_bank >= .025 and max_steps > 0 and g.state == "play":
		var turn_pkt := lockstep.build_local_turn(g.tick_count)
		if !turn_pkt.is_empty():
			_send_packet(turn_pkt, true)
		if !lockstep.can_advance(g.tick_count):
			g.step_bank = minf(g.step_bank, .05)
			break
		max_steps -= 1
		g.step_bank -= .025
		var turn_data := lockstep.consume_turn(g.tick_count)
		MpCommands.execute_turn(g, turn_data)
		if g.state != "play":
			break
		g.sim(.025)
		if g.tick_count > 0 and g.tick_count % MpLockstep.HASH_INTERVAL == 0 and g.tick_count != _last_hash_sent:
			_last_hash_sent = g.tick_count
			var h := MpLockstep.compute_state_hash(g)
			lockstep.record_local_hash(g.tick_count, h)
			_send_packet({"m": "hash", "k": g.tick_count, "h": h}, true)
	var extra_pkt := lockstep.build_local_turn(g.tick_count)
	if !extra_pkt.is_empty():
		_send_packet(extra_pkt, true)
	g.calm = g.tick_count == before
	if g.world and g.world.stale:
		g.world.dress()
	if g.state == "play" and g.combat and g.combat.army and g.Looks.on("smooth_walk"):
		g.combat.army.glide(clampf(g.step_bank * 40.0, 0.0, 1.0))

# --- Packet Serialization & Dispatch -----------------------------------------

func _send_packet(dict: Dictionary, reliable: bool) -> void:
	if transport == null or !transport.is_connected_peer():
		return
	var bytes := var_to_bytes(dict)
	if reliable:
		transport.send_reliable(bytes)
	else:
		transport.send_unreliable(bytes)

func _send_lobby_state() -> void:
	if !is_host() or !is_connected_peer():
		return
	_send_packet({
		"m": "lobby",
		"mode": mode,
		"seed": match_seed,
		"host_team": host_team,
		"delay": input_delay,
		"auto_delay": auto_delay,
		"ready": local_ready,
		"name": local_name
	}, true)

func _on_peer_connected(_peer_id: int) -> void:
	local_ready = false
	remote_ready = false
	countdown_left = 0
	_sfx("ready", .45)
	if is_host():
		_send_lobby_state()
	else:
		_send_packet({"m": "hello", "name": local_name}, true)
	lobby_updated.emit()

func _on_peer_disconnected(_peer_id: int) -> void:
	remote_ready = false
	resyncing = false
	if session_state == "playing":
		session_state = "disconnected"
		if g:
			g.inform("Opponent disconnected from match.", 6.0)
		match_ended.emit("Opponent disconnected.")
	lobby_updated.emit()

func _on_transport_status(state: String, detail: String) -> void:
	status_kind = state
	status_text = detail
	status_updated.emit(state, detail)
	lobby_updated.emit()

func _on_desync_detected(tick: int, local_h: int, remote_h: int) -> void:
	push_warning("MP DESYNC at tick %d: local=%d remote=%d" % [tick, local_h, remote_h])
	if g:
		g.inform("Sync mismatch at tick %d — initiating resync..." % tick, 4.0)
	if is_host() and Time.get_ticks_msec() - _last_resync_ms >= 10000:
		host_trigger_resync()

func _on_packet_received(_peer_id: int, data: PackedByteArray) -> void:
	var msg = bytes_to_var(data)
	if !(msg is Dictionary):
		return
	var kind: String = str(msg.get("m", ""))
	match kind:
		"hello":
			remote_name = str(msg.get("name", "Opponent"))
			if is_host():
				_send_lobby_state()
			lobby_updated.emit()
		"name":
			remote_name = str(msg.get("n", remote_name)).strip_edges().substr(0, 20)
			lobby_updated.emit()
		"cd":
			countdown_left = maxi(0, int(msg.get("s", 0)))
			if countdown_left > 0:
				_sfx("click", .55)
			countdown_updated.emit(countdown_left)
			lobby_updated.emit()
		"cd_cancel":
			countdown_left = 0
			countdown_updated.emit(0)
			lobby_updated.emit()
		"lobby":
			if !is_host():
				mode = str(msg.get("mode", "twin"))
				match_seed = int(msg.get("seed", 562))
				host_team = int(msg.get("host_team", 0))
				input_delay = int(msg.get("delay", MpLockstep.DEFAULT_INPUT_DELAY))
				auto_delay = bool(msg.get("auto_delay", true))
				remote_ready = bool(msg.get("ready", false))
				remote_name = str(msg.get("name", "Host"))
				lobby_updated.emit()
		"ready":
			remote_ready = bool(msg.get("r", false))
			if msg.has("n"):
				remote_name = str(msg.get("n", remote_name))
			if !remote_ready and countdown_left > 0:
				cancel_countdown()
			_sfx("click", .42)
			lobby_updated.emit()
		"start":
			if !is_host() and session_state == "lobby":
				countdown_left = 0
				_sfx("capture", .48)
				_launch_match(
					str(msg.get("mode", "twin")),
					int(msg.get("seed", 562)),
					int(msg.get("host_team", 0)),
					int(msg.get("delay", MpLockstep.DEFAULT_INPUT_DELAY)),
					bool(msg.get("auto_delay", true))
				)
		"chat":
			_sfx("clickb", .38)
			_record_chat(int(msg.get("s", get_remote_team())), str(msg.get("n", "Opponent")), str(msg.get("txt", "")))
		"rematch":
			_enter_rematch_lobby()
		"delay":
			var new_d := clampi(int(msg.get("d", input_delay)), 2, 12)
			input_delay = new_d
			lockstep.set_input_delay(new_d)
		"rs_begin":
			if !is_host() and session_state == "playing":
				resyncing = true
				_rx_resync_id = int(msg.get("id", 0))
				_rx_resync_total = int(msg.get("n", 0))
				_rx_resync_raw_size = int(msg.get("sz", 0))
				_rx_resync_tick = int(msg.get("tick", 0))
				_rx_resync_chunks = []
				_rx_resync_chunks.resize(_rx_resync_total)
				_rx_resync_got = 0
				resync_state_changed.emit(true, "Receiving resync snapshot...")
		"rs_chunk":
			if !is_host() and resyncing and int(msg.get("id", -1)) == _rx_resync_id:
				var idx: int = int(msg.get("i", -1))
				if idx >= 0 and idx < _rx_resync_total and _rx_resync_chunks[idx] == null:
					_rx_resync_chunks[idx] = msg.get("d", PackedByteArray())
					_rx_resync_got += 1
					if _rx_resync_got >= _rx_resync_total:
						var full := PackedByteArray()
						for part in _rx_resync_chunks:
							full.append_array(part)
						_apply_resync_payload(full, _rx_resync_raw_size, _rx_resync_id)
		"rs_ack":
			if is_host() and resyncing and int(msg.get("id", -1)) == _resync_seq:
				var ack_tick: int = int(msg.get("tick", g.tick_count))
				lockstep.reset(get_local_team(), input_delay, ack_tick)
				_last_hash_sent = ack_tick
				resyncing = false
				resync_count += 1
				resync_state_changed.emit(false, "Resynced at tick %d" % ack_tick)
				if g:
					g.inform("Match resynced cleanly at tick %d." % ack_tick, 3.0)
		"turn":
			lockstep.receive_remote_turn(msg)
		"hash":
			lockstep.receive_remote_hash(int(msg.get("k", -1)), int(msg.get("h", 0)))
		"ping":
			_send_packet({"m": "pong", "ts": int(msg.get("ts", 0))}, false)
		"pong":
			var sent: int = int(msg.get("ts", 0))
			if sent > 0:
				ping_ms = maxi(0, Time.get_ticks_msec() - sent)
				_smooth_ping = float(ping_ms) if _smooth_ping <= 0.0 else lerpf(_smooth_ping, float(ping_ms), 0.25)
