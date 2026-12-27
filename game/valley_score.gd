extends RefCounted

# Across the Valley belongs exclusively to the title. Gameplay pieces
# run intact, with a single quiet accent at major changes in the world.
var rng=RandomNumberGenerator.new()
var menu_again=.0
var previous=true
var exit_gain=.0
var exit_left=.0
var backing={
	"drums":{"until":.0,"after":.0,"from":.0,"quiet":.0,"armed":true},
	"drones":{"until":.0,"after":.0,"from":.0,"quiet":.0,"armed":true}
}

func prepare(b):
	rng.randomize()
	for key in ["chorus","drones","drums"]:
		var p=b.tracks[key]
		p.stream.loop=false
		p.volume_linear=.0

func clear_accents(b):
	for key in backing:
		var p=b.tracks[key]
		p.stop()
		p.volume_linear=.0
		backing[key].until=.0
		backing[key].armed=true

func accent(b,name,active,allow):
	var entry=backing[name]
	var p=b.tracks[name]
	if !active:
		if b.clock>=entry.quiet:entry.armed=true
	else:
		# A long battle or a brief lull between salvos counts as one event.
		entry.quiet=b.clock+12.
		if entry.armed and allow:
			entry.armed=false
			if b.clock>=entry.after and !p.playing:
				var span=rng.randf_range(5.3,8.2) if name=="drums" else rng.randf_range(4.4,6.6)
				entry.from=b.clock
				entry.until=b.clock+span
				entry.after=entry.until+rng.randf_range(75.,111.)
				p.volume_linear=.0
				p.play(rng.randf_range(.0,maxf(.0,p.stream.get_length()-span-4.)))
	if !p.playing:return .0
	if !active or !allow:entry.until=minf(entry.until,b.clock+.64)
	if b.clock>=entry.until and p.volume_linear<.00028:
		p.stop()
		return .0
	return smoothstep(.0,.79,b.clock-entry.from)*(1.-smoothstep(entry.until-1.42,entry.until,b.clock))

func step(b,dt,g,speak,amp):
	var title=g.state=="menu" or g.front or (g.booting and previous)
	var p=b.tracks.chorus
	var current=b.clock
	var audible=!b.muted and b.music>.001 and b.vol>.001
	if title!=previous:
		if title:
			menu_again=current+.29
			clear_accents(b)
			if exit_left>.0:p.stop()
			exit_left=.0
		else:
			# Twin Gates can start straight from the title scene, bypassing
			# the loading curtain. Finish the same short release first.
			exit_gain=p.volume_linear
			exit_left=b.RELEASE_SECONDS if p.playing and exit_gain>.0001 else .0
		previous=title
	if title:
		amp.score=.0
		if audible and p.stream_paused:p.stream_paused=false
		elif !audible and p.playing:p.stream_paused=true
		if !p.playing and current>=menu_again and audible:
			p.volume_linear=.0
			p.play()
			menu_again=current+p.stream.get_length()+rng.randf_range(5.8,11.2)
		if p.playing and audible:
			var at=p.get_playback_position()
			var tail=p.stream.get_length()-at
			amp.chorus=.862*smoothstep(.0,1.2,at)*smoothstep(.0,2.7,tail)
		return
	if p.playing or p.stream_paused:
		exit_left=maxf(.0,exit_left-clampf(dt,.001,.04))
		p.volume_linear=exit_gain*smoothstep(.0,b.RELEASE_SECONDS,exit_left)
		amp.score=.0
		if exit_left<=.0:p.stop()
		return
	var play=g.state=="play" and audible and !g.booting
	var allow=play and !speak and !b.story.battle and !b.lesson_blocked() and b.song_in=="" and !b.islands.melody.playing
	var impact=current-b.recent.get("quake",-50.)<4.2 or current-b.recent.get("tsunami",-50.)<4.5
	var heavy=b.airs.x>.84 or impact
	var battle=b.hot and b.action>.78 and current-b.age_battle<3.6
	amp.drones=.087*accent(b,"drones",heavy,allow and !b.tracks.drums.playing)
	amp.drums=.128*accent(b,"drums",battle,allow and !b.tracks.drones.playing)
	if b.islands.melody.playing:amp.score*=.364
