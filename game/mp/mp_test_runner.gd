extends SceneTree

# Automated headless verification suite for OpenPopulous3D Multiplayer.
# Modes (pass after --):
#   --unit                     Fast unit + parse checks for all MP modules
#   --enet-host / --enet-guest Live 2-process ENet lockstep test
#   --room-host / --room-guest Live 2-process Online Room (WebRTC/Relay) test
# Options:
#   --mode=twin|long           Game mode (default: twin)
#   --port=17777               UDP port for ENet
#   --url=ws://127.0.0.1:18765 Signaling server URL for Online Room
#   --room=TEST                Room code for Online Room
#   --ticks=160                Ticks to simulate (default: 160 = 4 seconds)

const MpEnet = preload("res://mp/mp_enet.gd")
const MpWebRtc = preload("res://mp/mp_webrtc.gd")
const MpLockstep = preload("res://mp/mp_lockstep.gd")
const MpCommands = preload("res://mp/mp_commands.gd")
const MpSession = preload("res://mp/mp_session.gd")
const MpLobbyUi = preload("res://mp/mp_lobby_ui.gd")

var _role: String = "unit"
var _mode: String = "twin"
var _port: int = 17777
var _url: String = "ws://127.0.0.1:18765"
var _room: String = "TEST"
var _target_ticks: int = 160
var _stress: bool = false
var _test_rematch: bool = false
var _rematch_requested: bool = false
var _sp_phase: int = 0
var _main = null
var _sent_cmds: Dictionary = {}
var _ready_sent: bool = false
var _started_sent: bool = false
var _elapsed_wall: float = 0.0
var _done: bool = false

class MockInstall:
	extends RefCounted
	func find_game(_s): return ["test", "test"]
	func check(_a, _b): return "test"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--unit": _role = "unit"
		elif a == "--sp-regression": _role = "sp-regression"
		elif a == "--enet-host": _role = "enet-host"
		elif a == "--enet-guest": _role = "enet-guest"
		elif a == "--room-host": _role = "room-host"
		elif a == "--room-guest": _role = "room-guest"
		elif a == "--stress": _stress = true
		elif a == "--test-rematch": _test_rematch = true
		elif a.begins_with("--mode="): _mode = a.substr(7)
		elif a.begins_with("--port="): _port = a.substr(7).to_int()
		elif a.begins_with("--url="): _url = a.substr(6)
		elif a.begins_with("--room="): _room = a.substr(7)
		elif a.begins_with("--ticks="): _target_ticks = a.substr(8).to_int()

	if _role == "unit":
		var ok := _run_unit_tests()
		quit(0 if ok else 1)
		return

	# Instantiate the real main scene for live 2-process lockstep verification.
	var packed: PackedScene = load("res://main.tscn")
	if packed == null:
		push_error("Failed to load res://main.tscn")
		quit(1)
		return
	_main = packed.instantiate()
	_main.install = MockInstall.new()
	root.add_child(_main)

func _run_unit_tests() -> bool:
	print("[UNIT] Testing MpWebRtc manual token encode/decode...")
	var sample := {"type": "offer", "sdp": "v=0\r\no=- 12345 2 IN IP4 127.0.0.1\r\n", "ice": [{"m": "0", "i": 0, "c": "candidate:1"}]}
	var tok := MpWebRtc.encode_manual_token(sample)
	if !tok.begins_with("OP3D-"):
		push_error("Token prefix missing")
		return false
	var decoded := MpWebRtc.decode_manual_token(tok)
	if decoded.get("sdp", "") != sample.sdp or decoded.get("ice", []).size() != 1:
		push_error("Token round-trip mismatch")
		return false

	print("[UNIT] Testing MpLockstep turn scheduling & desync detection...")
	var ls := MpLockstep.new()
	ls.reset(0, 4, 0)
	if !ls.can_advance(0) or !ls.can_advance(3) or ls.can_advance(4):
		push_error("Pre-seeded delay window incorrect")
		return false
	ls.queue_local_command({"t": "halt", "u": [1, 2]})
	var pkt := ls.build_local_turn(0)
	if pkt.is_empty() or pkt.b.size() != 1 or pkt.b[0].k != 4:
		push_error("Local turn packet malformed")
		return false
	ls.receive_remote_turn({"m": "turn", "s": 1, "b": [{"k": 4, "c": [{"t": "work_call"}]}]})
	if !ls.can_advance(4):
		push_error("Turn 4 should be ready after receiving remote turn")
		return false
	var consumed := ls.consume_turn(4)
	if consumed[0].size() != 1 or consumed[1].size() != 1:
		push_error("Consumed turn 4 missing commands")
		return false
	ls.record_local_hash(40, 123456)
	ls.receive_remote_hash(40, 123456)
	if ls.desync_count != 0 or ls.last_verified_tick != 40:
		push_error("Matching hash failed")
		return false
	ls.record_local_hash(80, 111)
	ls.receive_remote_hash(80, 222)
	if ls.desync_count != 1 or ls.last_desync_tick != 80:
		push_error("Desync detection failed")
		return false

	print("[UNIT] Testing MpLockstep dynamic recommended_delay...")
	if MpLockstep.recommended_delay(20) != 2 or MpLockstep.recommended_delay(120) != 4 or MpLockstep.recommended_delay(400) != 10:
		push_error("Dynamic delay formula mismatch")
		return false

	print("[UNIT] Testing MpSession prefs persistence...")
	var s1 := MpSession.new(null)
	s1.set_player_name("MorfidonTest")
	s1.last_ip = "10.0.0.5"
	s1.last_port = 7788
	s1.save_prefs()
	var s2 := MpSession.new(null)
	if s2.local_name != "MorfidonTest" or s2.last_ip != "10.0.0.5" or s2.last_port != 7788:
		push_error("MpSession prefs persistence mismatch")
		return false
	# Restore clean defaults in user://mp.cfg
	s2.set_player_name("Navigator")
	s2.last_ip = "127.0.0.1"
	s2.last_port = MpEnet.DEFAULT_PORT
	s2.save_prefs()

	print("[UNIT] Native WebRTC available: ", MpWebRtc.new().has_native_webrtc())
	print("[UNIT] ALL UNIT TESTS PASSED")
	return true

func _process(dt: float) -> bool:
	if _done or _main == null:
		return false
	_elapsed_wall += dt
	if _elapsed_wall > 45.0:
		push_error("MP_TEST_TIMEOUT role=%s mode=%s state=%s ticks=%d" % [_role, _mode, _main.mp_session.session_state, _main.tick_count])
		quit(2)
		return true

	var s = _main.mp_session
	if s == null:
		return false

	# Single-player regression mode: verify Twin Gates + Long Tide vs AI still work cleanly.
	if _role == "sp-regression":
		if _sp_phase == 0 and _elapsed_wall > 0.2:
			_sp_phase = 1
			_main.expedition = false
			_main.repeat_seed = true
			_main.map_seed = 562
			_main.new_match(false)
		elif _sp_phase == 1 and _main.state == "play" and _main.tick_count >= 120:
			print("SP_REGRESSION twin OK ticks=%d units=%d hp=%.1f mana=%.1f" % [_main.tick_count, _main.units.size(), _main.hp, _main.mana])
			_sp_phase = 2
			_main.expedition = true
			_main.repeat_seed = true
			_main.map_seed = 562
			_main.new_match(false)
		elif _sp_phase == 2 and _main.state == "play" and _main.tick_count >= 120:
			print("SP_REGRESSION long OK ticks=%d units=%d hp=%.1f wood0=%d" % [_main.tick_count, _main.units.size(), _main.hp, _main.village.wood[0]])
			_done = true
			quit(0)
			return true
		return false

	# Step 1: Connect transport once main is ready.
	if s.transport == null and _elapsed_wall > 0.2:
		match _role:
			"enet-host":
				s.host_enet(_port)
			"enet-guest":
				if _elapsed_wall > 0.6:
					s.join_enet("127.0.0.1", _port)
			"room-host":
				s.host_online_room(_url, _room)
			"room-guest":
				if _elapsed_wall > 0.6:
					s.join_online_room(_url, _room)
		return false

	# Step 2b: Rematch verification (both peers return to lobby while staying connected).
	if _rematch_requested and s.session_state == "lobby" and s.is_connected_peer():
		print("MP_REMATCH_OK role=%s connected=%s state=%s" % [_role, str(s.is_connected_peer()), s.session_state])
		_done = true
		OS.delay_msec(1500)
		s.disconnect_session()
		quit(0)
		return true

	# Step 2: Configure lobby & ready up.
	if s.session_state == "lobby" and s.is_connected_peer():
		if s.is_host() and !_ready_sent:
			s.set_mode(_mode)
			s.set_seed(562)
			s.set_input_delay(4)
			s.toggle_ready()
			_ready_sent = true
		elif !s.is_host() and !_ready_sent:
			s.toggle_ready()
			_ready_sent = true
		if s.can_start_match() and !_started_sent:
			_started_sent = true
			s.host_start_match(true)
		return false

	# Step 3: Issue deterministic gameplay commands from BOTH teams during live match!
	if s.session_state == "playing" and _main.state == "play":
		var tk: int = _main.tick_count
		var me: int = _main.local_team
		if tk >= 10 and !_sent_cmds.has("move"):
			_sent_cmds["move"] = true
			var my_units := []
			for u in _main.units:
				if u.team == me and !u.hero and u.role == "guardian":
					my_units.append(u.id)
			var dest: Vector2 = _main.GATES[0] if (!_stress and me == 0) else (_main.GATES[1] if !_stress else _main.GATES[0])
			s.submit_command({"t": "send", "u": my_units, "p": dest, "f": false, "m": false})
		if tk >= 20 and !_sent_cmds.has("chat"):
			_sent_cmds["chat"] = true
			if s.is_host():
				s.send_chat("gl hf from host")
		if _stress and tk >= 22 and !_sent_cmds.has("upwell"):
			_sent_cmds["upwell"] = true
			var ford: Vector2 = _main.BRIDGES[0] if me == 0 else _main.BRIDGES[1]
			s.submit_command({"t": "cast", "id": "upwell", "p": ford})
		if tk >= 25 and !_sent_cmds.has("train"):
			_sent_cmds["train"] = true
			s.submit_command({"t": "train", "id": "guardian", "prod": 0})
		if _stress and tk >= 35 and !_sent_cmds.has("pour_rally"):
			_sent_cmds["pour_rally"] = true
			s.submit_command({"t": "pour", "id": "shove"})
			var prod_id: int = _main.rally.hearth_id(me) if _main.rally else 0
			s.submit_command({"t": "rally", "prod": prod_id, "p": _main.get_home(me) + (Vector2(3.5, -1.0) if me == 0 else Vector2(-3.5, 1.0)), "clear": false})
		if tk >= 45 and !_sent_cmds.has("spell"):
			_sent_cmds["spell"] = true
			var lead = _main.get_leader(me)
			if lead != null:
				s.submit_command({"t": "cast", "id": "bloom", "p": lead.p})
		if _stress and tk >= 110 and !_sent_cmds.has("shove"):
			_sent_cmds["shove"] = true
			s.submit_command({"t": "cast", "id": "shove", "p": _main.GATES[0]})
		if tk >= 60 and !_sent_cmds.has("resync") and _mode == "twin" and !_stress:
			_sent_cmds["resync"] = true
			if s.is_host():
				s.host_trigger_resync()
		if tk >= _target_ticks and s.lockstep.last_verified_tick >= _target_ticks:
			var final_h := MpLockstep.compute_state_hash(_main)
			print("MP_TEST_RESULT role=%s mode=%s team=%d ticks=%d hash=%d desyncs=%d verified=%d resyncs=%d chats=%d units=%d mana0=%.2f mana1=%.2f" % [
				_role, _mode, me, tk, final_h, s.lockstep.desync_count, s.lockstep.last_verified_tick,
				s.resync_count, s.chat_history.size(), _main.units.size(), _main.get_mana(0), _main.get_mana(1)
			])
			if _test_rematch and !_rematch_requested:
				_rematch_requested = true
				if s.is_host():
					s.request_rematch()
				return false
			_done = true
			var pass_ok: bool = s.lockstep.desync_count == 0 and s.lockstep.last_verified_tick >= _target_ticks
			# Keep connection open briefly if host so guest also receives final hash.
			if s.is_host():
				OS.delay_msec(250)
			s.disconnect_session()
			quit(0 if pass_ok else 3)
			return true
	return false
