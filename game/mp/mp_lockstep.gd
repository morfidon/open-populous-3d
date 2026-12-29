extends RefCounted

# 40 Hz Deterministic Lockstep turn manager for OpenPopulous3D.
# Schedules local commands at (current_tick + input_delay), exchanges per-tick
# command bundles with the remote peer, gates sim(0.025) until both teams'
# commands for tick T have arrived, and verifies periodic state checksums.

const DEFAULT_INPUT_DELAY: int = 4 # 4 ticks @ 40 Hz = 100 ms
const HASH_INTERVAL: int = 40 # 1.0 s

signal desync_detected(tick: int, local_hash: int, remote_hash: int)

var local_team: int = 0
var input_delay: int = DEFAULT_INPUT_DELAY
var turns: Dictionary = {} # tick:int -> {0: Array, 1: Array}
var pending_local_cmds: Array = []
var last_sent_tick: int = -1
var waiting_for_peer: bool = false
var wait_ms: int = 0
var _wait_started_ms: int = 0

var local_hashes: Dictionary = {} # tick:int -> int
var remote_hashes: Dictionary = {} # tick:int -> int
var desync_count: int = 0
var last_desync_tick: int = -1
var last_verified_tick: int = -1

func reset(team: int, delay: int = DEFAULT_INPUT_DELAY, start_tick: int = 0) -> void:
	local_team = team
	input_delay = clampi(delay, 1, 20)
	turns.clear()
	pending_local_cmds.clear()
	local_hashes.clear()
	remote_hashes.clear()
	desync_count = 0
	last_desync_tick = -1
	last_verified_tick = -1
	waiting_for_peer = false
	wait_ms = 0
	_wait_started_ms = 0
	# Pre-seed empty turns for the initial input delay window so both peers
	# begin ticking immediately without stalling on tick 0.
	for t in range(start_tick, start_tick + input_delay):
		turns[t] = {0: [], 1: []}
	last_sent_tick = start_tick + input_delay - 1

func set_input_delay(delay: int) -> void:
	input_delay = clampi(delay, 2, 12)

static func recommended_delay(rtt_ms: int) -> int:
	# Target one-way latency + 35 ms jitter margin at 40 Hz (25 ms/tick).
	return clampi(ceili((float(rtt_ms) * 0.5 + 35.0) / 25.0), 2, 12)

func queue_local_command(cmd: Dictionary) -> void:
	pending_local_cmds.append(cmd)

# Schedules all commands queued since the last flush for (current_tick + input_delay).
# Returns the packet dictionary to transmit reliably, or empty dict if already sent.
func build_local_turn(current_tick: int) -> Dictionary:
	var target_tick := current_tick + input_delay
	if target_tick <= last_sent_tick:
		return {}
	# Fill any skipped ticks with empty command lists so the remote peer never stalls.
	var batch: Array = []
	for t in range(last_sent_tick + 1, target_tick + 1):
		var cmds: Array = pending_local_cmds.duplicate(true) if t == target_tick else []
		if !turns.has(t):
			turns[t] = {}
		turns[t][local_team] = cmds
		batch.append({"k": t, "c": cmds})
	pending_local_cmds.clear()
	last_sent_tick = target_tick
	return {"m": "turn", "s": local_team, "b": batch}

func receive_remote_turn(packet: Dictionary) -> void:
	var side: int = int(packet.get("s", 1 - local_team))
	var batch: Array = packet.get("b", [])
	for entry in batch:
		if !(entry is Dictionary):
			continue
		var t: int = int(entry.get("k", -1))
		if t < 0:
			continue
		if !turns.has(t):
			turns[t] = {}
		turns[t][side] = entry.get("c", [])

func can_advance(tick: int) -> bool:
	var ready: bool = turns.has(tick) and turns[tick].has(0) and turns[tick].has(1)
	if !ready:
		if !waiting_for_peer:
			waiting_for_peer = true
			_wait_started_ms = Time.get_ticks_msec()
		wait_ms = Time.get_ticks_msec() - _wait_started_ms
	else:
		waiting_for_peer = false
		wait_ms = 0
	return ready

func consume_turn(tick: int) -> Dictionary:
	var data: Dictionary = turns.get(tick, {0: [], 1: []})
	turns.erase(tick)
	return data

func record_local_hash(tick: int, h: int) -> void:
	local_hashes[tick] = h
	_compare_hash(tick)

func receive_remote_hash(tick: int, h: int) -> void:
	remote_hashes[tick] = h
	_compare_hash(tick)

func _compare_hash(tick: int) -> void:
	if !local_hashes.has(tick) or !remote_hashes.has(tick):
		return
	var lh: int = local_hashes[tick]
	var rh: int = remote_hashes[tick]
	local_hashes.erase(tick)
	remote_hashes.erase(tick)
	if lh != rh:
		desync_count += 1
		last_desync_tick = tick
		desync_detected.emit(tick, lh, rh)
	else:
		last_verified_tick = tick

# Fast deterministic 64-bit FNV-1a checksum over core simulation state.
static func compute_state_hash(g) -> int:
	var h: int = -3750763034362895579 # 14695981039346656037 signed
	h = _mix(h, int(g.tick_count))
	h = _mix(h, int(g.next_unit_id))
	h = _mix(h, int(g.units.size()))
	h = _mix(h, roundi(g.get_mana(0) * 100.0))
	h = _mix(h, roundi(g.get_mana(1) * 100.0))
	h = _mix(h, roundi(g.get_hp(0) * 10.0))
	h = _mix(h, roundi(g.get_hp(1) * 10.0))
	h = _mix(h, int(g.world.revision))
	for gate in g.gates:
		h = _mix(h, int(gate.own))
		h = _mix(h, roundi(gate.v * 1000.0))
	for u in g.units:
		h = _mix(h, int(u.id))
		h = _mix(h, int(u.team))
		h = _mix(h, roundi(u.p.x * 100.0))
		h = _mix(h, roundi(u.p.y * 100.0))
		h = _mix(h, roundi(u.hp * 10.0))
	if g.expedition and g.village:
		h = _mix(h, int(g.village.wood[0]))
		h = _mix(h, int(g.village.wood[1]))
		h = _mix(h, int(g.village.sites.size()))
	if g.expedition and g.tide:
		h = _mix(h, int(g.tide.score[0]))
		h = _mix(h, int(g.tide.score[1]))
		h = _mix(h, int(g.tide.turns))
	return h

static func _mix(h: int, val: int) -> int:
	h = (h ^ val) * 1099511628211
	return h
