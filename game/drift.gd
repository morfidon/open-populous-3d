extends RefCounted

# A continuous source has a sustained gain, a current player and a spare
# player. The spare stays stopped except while a new take fades in.
const SHORE=preload("res://sound/drift.tres")
const SEASON=preload("res://sound/season.tres")
const BEDS={
	"sd_surf1":["current",4],"sd_lull1":["valley",4],"sd_woodland1":["leaves",3],
	"sd_alpine1":["frost",2],"sd_sleet1":["slush",2],"sd_night1":["field",2],
	"rain":["rainfloor",2],"tv_rainbed1":["drizzle",2],"tv_rainbed2":["roof",2],
	"tv_rainbed3":["drops",2],"caldera":["lava",2],
}
var rng=RandomNumberGenerator.new()
var slots={}
var handoffs=0

func register(b):
	rng.randomize()
	for bank in [SHORE,SEASON]:
		var data=bank.get_meta("clips")
		for key in data:
			var clip=AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(data[key]))
			assert(clip and clip.get_length()>7.9,"Broken atmosphere "+key)
			clip.loop=true # Driver stall protection. The take changes before the seam.
			b.bank[key]=clip
	for name in BEDS:
		var list=[]
		for j in BEDS[name][1]:list.append("sd_drift_"+BEDS[name][0]+str(j+1))
		b.pools["weather_"+name]=list

func attach(b,name,p):
	var spare=AudioStreamPlayer.new()
	b.add_child(spare)
	spare.bus=p.bus
	spare.volume_linear=.0
	p.volume_linear=.0
	slots[name]={"aux":spare,"level":.0,"lead":.0,"progress":.0,"switching":false,"length":.0,"mix":.0,"factor":1.,"count":0}

func silence(name,p):
	var slot=slots[name]
	if p.stream==null and slot.aux.stream==null and slot.level==.0 and !slot.switching:return
	for player in [p,slot.aux]:
		player.volume_linear=.0
		player.stop()
		player.stream=null
	slot.level=.0
	slot.lead=.0
	slot.progress=.0
	slot.switching=false

# The auxiliary player becomes primary on a handoff. Always resolve the
# current pair, including a handoff stopped halfway through a crossfade.
func stop_world(b):
	for name in slots:
		silence(name,b.tracks[name] if BEDS.has(name) else b.live[name].node)


func start_take(b,name,p,slot,first):
	var key=b.choice("weather_"+name if BEDS.has(name) else name)
	var stream=b.get_clip(key)
	var bed=BEDS.has(name)
	var total=stream.get_length()
	# Different travel speeds, entries, duration and a small gain difference.
	var speed=rng.randf_range(.932,1.052) if bed else rng.randf_range(.945,1.044)
	var entry=total*rng.randf_range(.0,.32 if first else .224)
	var length=(total-entry)/speed
	slot.mix=minf(length*.29,rng.randf_range(1.34,2.77) if bed else rng.randf_range(.57,1.21))
	slot.length=length-rng.randf_range(.196,.42)
	slot.lead=.0
	slot.factor=rng.randf_range(.887,1.018)
	p.stream=stream
	p.pitch_scale=speed
	p.volume_linear=.0
	p.play(entry)
	if b.mix_debug:
		slot.count+=1
		if first and b.live.has(name):
			var linked=b.live[name]
			b.stamp("start",name,key,linked.owner,linked.range,linked.side)
		else:b.stamp("bed" if first else "blend",name,key,0,entry,slot.mix)

func step(b,name,p,dt,level):
	var slot=slots[name]
	if level<.00017:
		silence(name,p)
		return p
	if p.stream==null:start_take(b,name,p,slot,true)
	slot.lead+=dt
	if !slot.switching and slot.lead>=slot.length-slot.mix:
		slot.switching=true
		slot.progress=.0
		slot.span=slot.mix
		slot.prior=slot.factor
		start_take(b,name,slot.aux,slot,false)
	if slot.switching:
		var amt=smoothstep(.0,slot.span,slot.progress)*PI*.5
		p.volume_linear=level*slot.prior*cos(amt)
		slot.aux.volume_linear=level*slot.factor*sin(amt)
		slot.progress+=dt
		if amt>=PI*.5-.0001:
			var old=p
			p=slot.aux
			slot.aux=old
			slot.switching=false
			old.stop()
			old.stream=null
			handoffs+=1
	else:p.volume_linear=level*slot.factor
	return p

func bed_step(b,name,p,dt,target,response):
	var slot=slots[name]
	if target<.00015 and slot.level<.00025:
		silence(name,p)
		return p
	slot.level=lerpf(slot.level,target,response)
	# Keep the attack envelope while a quiet source rises past the cutoff.
	if p.stream==null and slot.level<.00017:return p
	return step(b,name,p,dt,slot.level)
