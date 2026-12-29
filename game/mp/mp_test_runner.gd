extends SceneTree

# Comprehensive headless verification suite for OpenPopulous3D Multiplayer.
# Modes (pass after --):
#   --unit                     Unit tests (tokens, subsystem desyncs, delay, prefs)
#   --sp-regression            Single-player Twin Gates + Long Tide vs AI
#   --enet-host / --enet-guest Live 2-process ENet tests
#   --room-host / --room-guest Live 2-process Online Room (Signaling/Relay) tests
# Scenarios:
#   --scenario=pause           Pause by Host -> hold 0.6s -> Resume by Guest -> verify
#   --scenario=patrol          Verify equal PvP stats, SP blocks, Red patrol, 2-way chat
#   --scenario=asym_resync     Blue builds 3rd lodge (3 vs 2) -> Resync -> verify 3 vs 2 on both
#   --scenario=red_host_resync Host is Red (2 vs 3 lodges) -> Resync -> verify 2 vs 3 on both
#   --scenario=full_rematch    Match #1 -> Rematch -> Swap Sides -> 3-2-1 Countdown -> Match #2
#   --scenario=reconnect       Guest drops at tick 60 -> Reconnects -> Snapshot Resync -> tick 160
#   --scenario=reconnect_paused Host pauses -> Guest drops -> Reconnects -> Both still paused -> Resume
#   --scenario=stress          Full combat, upwell, pour, rally, train, bloom, shove

const MpTransport = preload("res://mp/mp_transport.gd")
const MpEnet = preload("res://mp/mp_enet.gd")
const MpWebRtc = preload("res://mp/mp_webrtc.gd")
const MpLockstep = preload("res://mp/mp_lockstep.gd")
const MpCommands = preload("res://mp/mp_commands.gd")
const MpSession = preload("res://mp/mp_session.gd")

var _role: String = "unit"
var _mode: String = "twin"
var _scenario: String = "stress"
var _port: int = 17777
var _url: String = "ws://127.0.0.1:18765"
var _room: String = "TEST"
var _target_ticks: int = 160

var _main = null
var _sent_cmds: Dictionary = {}
var _ready_sent: bool = false
var _started_sent: bool = false
var _elapsed_wall: float = 0.0
var _done: bool = false
var _sp_phase: int = 0

# Scenario state
var _pause_wall_start: float = -1.0
var _pause_tick_at: int = -1
var _resume_sent: bool = false
var _match_num: int = 1
var _rematch_requested: bool = false
var _reconnect_dropped: bool = false
var _reconnect_wall: float = -1.0
var _red_patrol_seen: bool = false

class MockInstall:
	extends RefCounted
	func find_game(_s): return ["test", "test"]
	func check(_a, _b): return "test"

class MockPacketTransport:
	extends MpTransport
	var queued_packets: Array = []
	var sent_packets: Array = []
	var _mock_host: bool = true
	func _init(as_host: bool = true) -> void:
		_mock_host = as_host
		_connected = true
	func is_host() -> bool:
		return _mock_host
	func is_connected_peer() -> bool:
		return _connected
	func send_reliable(data: PackedByteArray, _channel: int = 0) -> Error:
		sent_packets.append(bytes_to_var(data))
		return OK
	func send_unreliable(data: PackedByteArray, _channel: int = 0) -> Error:
		sent_packets.append(bytes_to_var(data))
		return OK
	func poll() -> void:
		while !queued_packets.is_empty():
			var pkt: PackedByteArray = queued_packets.pop_front()
			packet_received.emit(1, pkt)
	func close() -> void:
		_connected = false

class MockAsyncWorld:
	extends RefCounted
	signal world_ready()
	var mp_active: bool = false
	var tick_count: int = 0
	var local_team: int = 1
	func mp_start_match(_is_long: bool, _seed: int, _team: int) -> void:
		pass
	func inform(_txt: String, _dur: float = 3.0) -> void:
		pass

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--unit": _role = "unit"
		elif a == "--sp-regression": _role = "sp-regression"
		elif a == "--enet-host": _role = "enet-host"
		elif a == "--enet-guest": _role = "enet-guest"
		elif a == "--room-host": _role = "room-host"
		elif a == "--room-guest": _role = "room-guest"
		elif a.begins_with("--mode="): _mode = a.substr(7)
		elif a.begins_with("--scenario="): _scenario = a.substr(11)
		elif a.begins_with("--port="): _port = a.substr(7).to_int()
		elif a.begins_with("--url="): _url = a.substr(6)
		elif a.begins_with("--room="): _room = a.substr(7)
		elif a.begins_with("--ticks="): _target_ticks = a.substr(8).to_int()

	if _role == "unit":
		quit(0 if _run_unit_tests() else 1)
		return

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
	var decoded := MpWebRtc.decode_manual_token(tok)
	if !tok.begins_with("OP3D-") or decoded.get("sdp", "") != sample.sdp:
		push_error("Token round-trip mismatch")
		return false

	print("[UNIT] Testing MpLockstep subsystem desync detection & preserve_desyncs...")
	var ls := MpLockstep.new()
	ls.reset(0, 4, 0, false)
	if !ls.can_advance(0) or !ls.can_advance(3) or ls.can_advance(4):
		push_error("Pre-seeded delay window incorrect")
		return false
	ls.record_local_hash(40, {"all": 100, "u": 1, "e": 2, "b": 3, "w": 4})
	ls.receive_remote_hash(40, {"all": 100, "u": 1, "e": 2, "b": 3, "w": 4})
	if ls.desync_count != 0 or ls.last_verified_tick != 40:
		push_error("Matching subsystem hash failed")
		return false
	ls.record_local_hash(80, {"all": 200, "u": 1, "e": 2, "b": 999, "w": 4})
	ls.receive_remote_hash(80, {"all": 201, "u": 1, "e": 2, "b": 3, "w": 4})
	if ls.desync_count != 1 or ls.last_desync_subsystems != ["buildings"]:
		push_error("Subsystem desync breakdown failed: " + str(ls.last_desync_subsystems))
		return false
	ls.reset(0, 4, 80, true)
	if ls.desync_count != 1:
		push_error("preserve_desyncs=true should keep cumulative desync_count")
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
	s2.set_player_name("Navigator")
	s2.last_ip = "127.0.0.1"
	s2.last_port = MpEnet.DEFAULT_PORT
	s2.save_prefs()

	print("[UNIT] Testing MpSession protocol version mismatch & missing version during poll()...")
	for bad_pkt in [{"m": "hello", "v": 999, "name": "BadPeer"}, {"m": "hello", "name": "NoVerPeer"}]:
		var sp := MpSession.new(null)
		var mt := MockPacketTransport.new(true)
		sp._attach_transport(mt)
		mt.queued_packets.append(var_to_bytes(bad_pkt))
		sp.poll() # Must NOT crash on Nil transport after disconnect_session()!
		if sp.transport != null:
			push_error("Transport was not cleared on protocol mismatch: " + str(bad_pkt))
			return false
		if sp.status_kind != "error" or !sp.status_text.begins_with("Protocol version mismatch"):
			push_error("Expected preserved protocol mismatch error, got: %s / %s" % [sp.status_kind, sp.status_text])
			return false

	print("[UNIT] Testing MpSession async world_ready gating for rejoin_ready...")
	var mw := MockAsyncWorld.new()
	var sr := MpSession.new(mw)
	var mr := MockPacketTransport.new(false)
	sr._attach_transport(mr)
	mr.queued_packets.append(var_to_bytes({
		"m": "rejoin", "v": MpSession.PROTOCOL_VERSION,
		"mode": "twin", "seed": 562, "host_team": 0, "delay": 4, "auto_delay": true, "paused": true
	}))
	sr.poll()
	if !sr._synced_paused:
		push_error("Rejoin did not preserve paused=true state")
		return false
	for sent in mr.sent_packets:
		if sent is Dictionary and sent.get("m", "") == "rejoin_ready":
			push_error("rejoin_ready was sent prematurely before world_ready!")
			return false
	mw.world_ready.emit()
	var saw_ready := false
	for sent in mr.sent_packets:
		if sent is Dictionary and sent.get("m", "") == "rejoin_ready":
			saw_ready = true
	if !saw_ready:
		push_error("rejoin_ready was NOT sent after world_ready emitted!")
		return false

	print("[UNIT] ALL UNIT TESTS PASSED")
	return true

func _fail(msg: String) -> bool:
	push_error("MP_TEST_FAIL role=%s scenario=%s: %s" % [_role, _scenario, msg])
	_done = true
	if _main and _main.mp_session:
		_main.mp_session.disconnect_session()
	quit(4)
	return true

func _process(dt: float) -> bool:
	if _done or _main == null:
		return false
	_elapsed_wall += dt
	if _elapsed_wall > 55.0:
		return _fail("TIMEOUT state=%s ticks=%d match=%d" % [_main.mp_session.session_state, _main.tick_count, _match_num])

	var s = _main.mp_session
	if s == null:
		return false

	# Single-player regression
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

	# Reconnect scenarios: Guest reconnects 1.0s after dropping (works for both ENet and Online Room!)
	if (_scenario == "reconnect" or _scenario == "reconnect_paused") and _reconnect_dropped and _role.ends_with("guest"):
		if _elapsed_wall - _reconnect_wall >= 1.0:
			_reconnect_dropped = false
			if _role == "enet-guest":
				s.join_enet("127.0.0.1", _port)
			elif _role == "room-guest":
				s.join_online_room(_url, _room)
		return false

	# Step 1: Connect transport
	if s.transport == null and _elapsed_wall > 0.2:
		match _role:
			"enet-host": s.host_enet(_port)
			"enet-guest":
				if _elapsed_wall > 0.6: s.join_enet("127.0.0.1", _port)
			"room-host": s.host_online_room(_url, _room)
			"room-guest":
				if _elapsed_wall > 0.6: s.join_online_room(_url, _room)
		return false

	# Step 2: Lobby setup, Ready, and Start (handles Match #1 AND Match #2 in full_rematch!)
	if s.session_state == "lobby" and s.is_connected_peer():
		if _rematch_requested:
			_rematch_requested = false
			_match_num = 2
			_ready_sent = false
			_started_sent = false
			_sent_cmds.clear()
			if s.is_host():
				s.swap_teams()
				s.set_seed(563)
		if !_ready_sent:
			if s.is_host() and _match_num == 1:
				s.set_mode(_mode)
				s.set_seed(562)
				s.set_input_delay(4)
				if _scenario == "red_host_resync":
					s.swap_teams()
			s.toggle_ready()
			_ready_sent = true
		if s.can_start_match() and !_started_sent:
			_started_sent = true
			# Use real 3-2-1 countdown on Match #2 of full_rematch!
			var immediate: bool = !(_scenario == "full_rematch" and _match_num == 2)
			s.host_start_match(immediate)
		return false

	# Step 3: Active gameplay scenarios
	if s.session_state == "playing" and _main.state == "play":
		var tk: int = _main.tick_count
		var me: int = _main.local_team

		# Scenario: PAUSE & RESUME
		if _scenario == "pause":
			if tk >= 40 and !_sent_cmds.has("paused"):
				_sent_cmds["paused"] = true
				_pause_wall_start = _elapsed_wall
				_pause_tick_at = tk
				if s.is_host():
					s.request_toggle_pause()
			if _sent_cmds.has("paused") and !_resume_sent and _elapsed_wall - _pause_wall_start >= 0.6:
				if !s._synced_paused:
					return _fail("Pause did not activate on %s" % _role)
				_resume_sent = true
				if !s.is_host():
					s.request_toggle_pause()
			if tk >= _target_ticks and s.lockstep.last_verified_tick >= _target_ticks:
				if !_resume_sent or s._synced_paused:
					return _fail("Resume failed")
				return _finish_pass(s, "PAUSE_RESUME_OK")

		# Scenario: PATROL, PVP BALANCE, SP BLOCKS, 2-WAY CHAT
		elif _scenario == "patrol":
			if tk >= 5 and !_sent_cmds.has("checks"):
				_sent_cmds["checks"] = true
				# 1. Verify SP save/load blocked
				if _main.archive.can_save() or _main.archive.save("manual") or _main.archive.restore("manual"):
					return _fail("Save/Load was NOT blocked in MP")
				# 2. Verify equal PvP Guardian HP (65.0 for BOTH Team 0 and Team 1)
				var hp0 := -1.0
				var hp1 := -1.0
				for u in _main.units:
					if !u.hero and u.role == "guardian":
						if u.team == 0: hp0 = u.max
						elif u.team == 1: hp1 = u.max
				if hp0 != 65.0 or hp1 != 65.0:
					return _fail("PvP Guardian HP asymmetric: blue=%.1f red=%.1f" % [hp0, hp1])
				# 3. 2-way chat
				s.send_chat("hello from team %d" % me)
			if tk >= 15 and !_sent_cmds.has("patrol"):
				_sent_cmds["patrol"] = true
				var my_units := []
				for u in _main.units:
					if u.team == me and !u.hero and u.role == "guardian":
						my_units.append(u.id)
				var wp: Vector2 = _main.GATES[0] if me == 0 else _main.GATES[1]
				s.submit_command({"t": "waypoint", "u": my_units, "p": wp, "patrol": true})
			if tk >= 25 and !_red_patrol_seen:
				for u in _main.units:
					if u.team == 1 and u.get("chain", {}).get("loop", false):
						_red_patrol_seen = true
						break
			if tk >= _target_ticks and s.lockstep.last_verified_tick >= _target_ticks:
				if !_red_patrol_seen:
					return _fail("Red player patrol was NOT applied")
				if s.chat_history.size() < 2:
					return _fail("2-way chat not received (got %d)" % s.chat_history.size())
				return _finish_pass(s, "PATROL_BALANCE_CHAT_OK")

		# Scenario: ASYMMETRIC LODGE BUILD (3 vs 2) + SNAPSHOT RESYNC
		elif _scenario == "asym_resync":
			if tk >= 10 and !_sent_cmds.has("build_lodge"):
				_sent_cmds["build_lodge"] = true
				if me == 0:
					# Find a valid dry spot near Blue BASE for a 3rd lodge
					for j in 60:
						var cand: Vector2 = _main.BASE + Vector2.from_angle(j * 0.45) * (4.0 + (j % 5) * 1.1)
						if _main.reason(cand, "lodge", 0) == "":
							s.submit_command({"t": "cast", "id": "lodge", "p": cand})
							break
			if tk >= 45 and !_sent_cmds.has("resync"):
				_sent_cmds["resync"] = true
				if s.is_host():
					if _main.team_lodges[0].size() != 3 or _main.team_lodges[1].size() != 2:
						return _fail("Expected 3 vs 2 lodges before resync, got %d vs %d" % [_main.team_lodges[0].size(), _main.team_lodges[1].size()])
					s.host_trigger_resync()
			if tk >= _target_ticks and s.lockstep.last_verified_tick >= _target_ticks:
				if s.resync_count < 1:
					return _fail("Resync did not complete")
				if _main.team_lodges[0].size() != 3 or _main.team_lodges[1].size() != 2:
					return _fail("Lodge counts corrupted after resync: blue=%d red=%d" % [_main.team_lodges[0].size(), _main.team_lodges[1].size()])
				return _finish_pass(s, "ASYM_RESYNC_OK lodges=%d:%d" % [_main.team_lodges[0].size(), _main.team_lodges[1].size()])

		# Scenario: RED HOST RESYNC (Host plays Red, Red builds 3rd lodge -> Blue=2 vs Red=3 -> Resync)
		elif _scenario == "red_host_resync":
			if tk >= 10 and !_sent_cmds.has("build_red_lodge"):
				_sent_cmds["build_red_lodge"] = true
				if me == 1:
					if !s.is_host():
						return _fail("Expected Host to be Red (team 1)")
					var red_home: Vector2 = _main.get_home(1)
					var built := false
					var reasons := {}
					for ix in range(-20, 21):
						if built: break
						for iy in range(-20, 21):
							var cand: Vector2 = red_home + Vector2(ix * 0.5, iy * 0.5)
							if cand.distance_to(red_home) > 10.5: continue
							var r: String = _main.reason(cand, "lodge", 1)
							if r == "":
								s.submit_command({"t": "cast", "id": "lodge", "p": cand})
								built = true
								break
							reasons[r] = reasons.get(r, 0) + 1
					if !built:
						return _fail("Could not find valid Red lodge site near %s: %s" % [str(red_home), str(reasons)])
			if tk >= 45 and !_sent_cmds.has("resync"):
				_sent_cmds["resync"] = true
				if s.is_host():
					if _main.team_lodges[0].size() != 2 or _main.team_lodges[1].size() != 3:
						return _fail("Expected 2 vs 3 lodges before resync, got %d vs %d" % [_main.team_lodges[0].size(), _main.team_lodges[1].size()])
					s.host_trigger_resync()
			if tk >= _target_ticks and s.lockstep.last_verified_tick >= _target_ticks:
				if s.resync_count < 1:
					return _fail("Red-host resync did not complete")
				if _main.team_lodges[0].size() != 2 or _main.team_lodges[1].size() != 3:
					return _fail("Lodge counts corrupted after red-host resync: blue=%d red=%d" % [_main.team_lodges[0].size(), _main.team_lodges[1].size()])
				return _finish_pass(s, "RED_HOST_RESYNC_OK lodges=%d:%d" % [_main.team_lodges[0].size(), _main.team_lodges[1].size()])

		# Scenario: RECONNECT WHILE PAUSED (Host pauses -> Guest drops -> Reconnects -> Both still paused -> Guest resumes)
		elif _scenario == "reconnect_paused":
			if s.is_host() and tk >= 40 and !_sent_cmds.has("pause"):
				_sent_cmds["pause"] = true
				s.request_toggle_pause()
			if s._synced_paused and !_sent_cmds.has("pause_seen"):
				_sent_cmds["pause_seen"] = true
				_pause_wall_start = _elapsed_wall
			if _sent_cmds.has("pause_seen") and !_sent_cmds.has("drop") and _elapsed_wall - _pause_wall_start >= 0.4:
				_sent_cmds["drop"] = true
				if !s._synced_paused:
					return _fail("Pause did not activate before disconnect")
				if !s.is_host():
					_reconnect_dropped = true
					_reconnect_wall = _elapsed_wall
					s.transport.close()
					return false
			if s.reconnect_count >= 1 and s.resync_count >= 1 and !_sent_cmds.has("verified_paused"):
				_sent_cmds["verified_paused"] = true
				if !s._synced_paused:
					return _fail("Pause state LOST after reconnect+resync on %s!" % _role)
				_pause_wall_start = _elapsed_wall
			if _sent_cmds.has("verified_paused") and !_resume_sent and _elapsed_wall - _pause_wall_start >= 0.4:
				if !s._synced_paused:
					return _fail("Pause state drifted during post-resync hold on %s!" % _role)
				_resume_sent = true
				if !s.is_host():
					s.request_toggle_pause()
			if tk >= _target_ticks and s.lockstep.last_verified_tick >= _target_ticks:
				if !_sent_cmds.has("verified_paused") or !_resume_sent or s._synced_paused:
					return _fail("Reconnect-while-paused did not complete cleanly")
				return _finish_pass(s, "RECONNECT_PAUSED_OK reconn=%d resync=%d" % [s.reconnect_count, s.resync_count])

		# Scenario: FULL REMATCH (Match #1 -> Rematch -> Swap Sides -> 3-2-1 Countdown -> Match #2)
		elif _scenario == "full_rematch":
			if tk >= 80 and s.lockstep.last_verified_tick >= 80:
				if _match_num == 1 and !_rematch_requested:
					_rematch_requested = true
					print("MP_MATCH1_OK role=%s team=%d ticks=%d desyncs=%d" % [_role, me, tk, s.lockstep.desync_count])
					if s.is_host():
						s.request_rematch()
					return false
				elif _match_num == 2:
					var expected_team := 1 if s.is_host() else 0
					if me != expected_team:
						return _fail("Team swap failed in Match #2: got %d expected %d" % [me, expected_team])
					return _finish_pass(s, "FULL_REMATCH_MATCH2_OK team=%d" % me)

		# Scenario: RECONNECT MID-MATCH
		elif _scenario == "reconnect":
			if tk >= 55 and !_sent_cmds.has("drop"):
				_sent_cmds["drop"] = true
				if !s.is_host():
					_reconnect_dropped = true
					_reconnect_wall = _elapsed_wall
					s.transport.close()
					return false
			if tk >= _target_ticks and s.lockstep.last_verified_tick >= _target_ticks:
				if s.reconnect_count < 1 or s.resync_count < 1:
					return _fail("Reconnect/resync did not occur (reconn=%d resync=%d)" % [s.reconnect_count, s.resync_count])
				return _finish_pass(s, "RECONNECT_OK reconn=%d resync=%d" % [s.reconnect_count, s.resync_count])

		# Default: STRESS
		else:
			if tk >= 10 and !_sent_cmds.has("move"):
				_sent_cmds["move"] = true
				var my_units := []
				for u in _main.units:
					if u.team == me and !u.hero and u.role == "guardian":
						my_units.append(u.id)
				s.submit_command({"t": "send", "u": my_units, "p": _main.GATES[0], "f": false, "m": false})
			if tk >= 20 and !_sent_cmds.has("upwell"):
				_sent_cmds["upwell"] = true
				s.submit_command({"t": "cast", "id": "upwell", "p": _main.BRIDGES[0] if me == 0 else _main.BRIDGES[1]})
			if tk >= 25 and !_sent_cmds.has("train"):
				_sent_cmds["train"] = true
				s.submit_command({"t": "train", "id": "guardian", "prod": 0})
			if tk >= 35 and !_sent_cmds.has("pour"):
				_sent_cmds["pour"] = true
				s.submit_command({"t": "pour", "id": "shove"})
			if tk >= 45 and !_sent_cmds.has("bloom"):
				_sent_cmds["bloom"] = true
				var lead = _main.get_leader(me)
				if lead != null: s.submit_command({"t": "cast", "id": "bloom", "p": lead.p})
			if tk >= _target_ticks and s.lockstep.last_verified_tick >= _target_ticks:
				return _finish_pass(s, "STRESS_OK")
	return false

func _finish_pass(s, tag: String) -> bool:
	var final_h := MpLockstep.compute_state_hash(_main)
	print("MP_TEST_RESULT %s role=%s mode=%s team=%d ticks=%d hash=%d desyncs=%d verified=%d resyncs=%d chats=%d" % [
		tag, _role, _mode, _main.local_team, _main.tick_count, final_h,
		s.lockstep.desync_count, s.lockstep.last_verified_tick, s.resync_count, s.chat_history.size()
	])
	_done = true
	var ok: bool = s.lockstep.desync_count == 0
	if s.is_host():
		OS.delay_msec(350)
	s.disconnect_session()
	quit(0 if ok else 3)
	return true
