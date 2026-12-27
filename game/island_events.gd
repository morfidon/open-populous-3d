extends RefCounted

# One listener-level notification lane. Camera motion can shift it by one
# speaker step, but a distant camp or a contested gate never becomes silent.
const VOICES=preload("res://sound/island.tres")
# Variation count, level, family recovery, order of importance.
const NOTICES={
	"lit":[4,.825,.48,6],"lost":[3,.822,.48,7],"threat":[3,.786,4.2,5],
	"defended":[3,.775,2.4,4],"secured":[3,.773,2.6,3],
	"scored":[4,.833,1.14,8],"conceded":[3,.815,1.14,8],
	"arrival":[6,.787,1.13,1],
	# Once for a whole company, however many small camps it walks into.
	"camp":[4,.74,14.,2],
}
const PICKS={"unit":8,"group":7,"leader":6,"boat":5,"balloon":5,"site":6,"tower":5,"scout":5,"move":9}
const EXTRA={"panel_hover":["airy",5],"panel_press":["weight",4],"panel_release":["free",4],
	"walk":["path",6],"trudge":["snow",5],"paddle":["stream",5]}
var gate_contacts={}
var pending=[]
var next={}
var active=""
var pulse=-100.
var room=-100.
var time_out=-100.
var bell
var melody

func sequence(name,count):
	var values=[]
	for i in count:values.append("sd_island_"+name+str(i+1))
	return values

func register(b):
	var data=VOICES.get_meta("clips")
	for key in data:
		var clip=AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(data[key]))
		assert(clip and clip.get_length()>.08,"Broken island cue "+key)
		b.bank[key]=clip
	for name in NOTICES:b.pools["signal_"+name]=sequence(name,NOTICES[name][0])
	for name in PICKS:b.pools["pick_"+name]=sequence(name,PICKS[name])
	for name in EXTRA:b.pools[name].append_array(sequence(EXTRA[name][0],EXTRA[name][1]))
	b.pools["click"]=sequence("contact",10)
	b.pools["celebrate"]=sequence("answers",3)
	bell=AudioStreamPlayer.new()
	melody=AudioStreamPlayer.new()
	b.add_child(bell)
	b.add_child(melody)
	var bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,&"IslandVictory")
	AudioServer.set_bus_send(bus,&"Master")
	melody.bus=&"IslandVictory"

func reset():
	gate_contacts.clear()
	pending.clear()
	next.clear()
	active=""
	pulse=-100.
	room=-100.
	time_out=-100.
	for player in [bell,melody]:
		if player:
			player.stop()
			player.stream=null

func open(b):
	return !b.muted and b.vol>.001 and b.effects>.001 and b.get_parent().state=="play"

func gate_state(b,p,was,owner,people,foes):
	if owner!=1:
		gate_contacts.erase(p)
		if was==1:notice(b,"lost",p)
		return
	if was!=1:
		gate_contacts.erase(p)
		notice(b,"lit",p)
	if foes>0:
		if !gate_contacts.has(p):
			gate_contacts[p]={"met":false,"seen":b.clock}
			notice(b,"threat",p)
		var ongoing=gate_contacts[p]
		ongoing.seen=b.clock
		if people>0:ongoing.met=true
	elif gate_contacts.has(p):
		var recent=gate_contacts[p]
		if b.clock-recent.seen>.41:
			gate_contacts.erase(p)
			if recent.met and people>0:notice(b,"defended",p)

func notice(b,kind,p,total=1):
	if !NOTICES.has(kind) or total<1 or !open(b) or b.clock<next.get(kind,-100.):return false
	# A final score or a lost gate replaces a status for that same gate.
	# Duplicate transfers in one tick only earn one welcome.
	var grade=NOTICES[kind][3]
	var slip=.13 if kind=="camp" and b.calls.playing else .0
	for i in range(pending.size()-1,-1,-1):
		var row=pending[i]
		var same=row.p==p or (row.grade<=2 and grade<=2) or (row.grade>=3 and grade>=3 and row.at==b.clock and kind!="lost" and row.kind!="lost")
		if same:
			if row.grade>=grade:return false
			pending.remove_at(i)
	if pending.size()>=2:
		if pending[-1].grade>=grade:return false
		pending.pop_back()
	var entry={"kind":kind,"grade":grade,"at":b.clock,"ready":b.clock+slip,"p":p}
	if !pending.is_empty() and pending[0].grade<grade:pending.push_front(entry)
	else:pending.append(entry)
	next[kind]=b.clock+NOTICES[kind][2]
	# Give the old note its attack, then let its tail make room.
	if bell.playing and grade>=5:time_out=minf(time_out,maxf(pulse+.242,b.clock)+.078)
	return true

func mark(b,n,key,pan):
	if !b.mix_debug:return
	if !b.takes.has(n):b.takes[n]=[]
	if b.takes[n].size()<15:b.takes[n].append(key)
	b.played[n]=1+b.played.get(n,0)
	b.stamp("play",n,key,0,1.,pan)

func start(b,row):
	var action="signal_"+row.kind
	var key=b.choice(action)
	var side=roundi(b.pan_for(b.get_parent(),row.p,1.))
	bell.stream=b.get_clip(key)
	bell.bus=b.channels[3+side]
	bell.volume_linear=.0
	bell.pitch_scale=1.
	bell.play()
	pulse=b.clock
	b.recent.notice=pulse
	active=row.kind
	time_out=pulse+bell.stream.get_length()
	room=pulse+.351
	mark(b,action,key,.214*side)

func victory(b):
	pending.clear()
	time_out=minf(time_out,b.clock+.075)
	if b.muted or b.vol<=.001 or b.effects<=.001 or melody.playing:return false
	var key=b.choice("celebrate")
	melody.stream=b.get_clip(key)
	melody.volume_linear=b.master_gate*b.vol*b.effects*.536
	melody.play()
	mark(b,"celebrate",key,.0)
	return true

func step(b,dt,g,speak):
	var playable=open(b)
	var level=b.master_gate*b.vol*b.effects if !b.muted else .0
	var engine=1.-exp(-dt*29.)
	if melody.playing:
		var scale0=(.529 if speak else .617) if g.state=="won" else .0
		melody.volume_linear=lerpf(melody.volume_linear,level*scale0,engine)
		if level*scale0<=.001 and melody.volume_linear<=.0003:melody.stop()
	if !playable:
		pending.clear()
		if time_out>b.clock+.073:time_out=b.clock+.073
	while !pending.is_empty() and b.clock-pending[0].at>.906:pending.pop_front()
	if !pending.is_empty() and bell.playing:
		time_out=minf(time_out,maxf(pulse+.469,b.clock)+.079)
	if bell.playing and b.clock>=time_out:bell.stop()
	if !bell.playing and !pending.is_empty():
		# Protect the first consonant of a same-tick spoken announcement.
		var gap=b.recent.get("voice",-100.)+.111 if b.voice.playing else .0
		if maxf(pending[0].ready,gap)<=b.clock:start(b,pending.pop_front())
	if !bell.playing:return
	var weight=.736 if b.is_teaching() else (.827 if speak else 1.)
	if speak:weight*=lerpf(.72,1.,smoothstep(.052,.154,b.clock-pulse))
	var tail=1.-smoothstep(time_out-.075,time_out,b.clock)
	var target=NOTICES[active][1]*weight*level
	if b.scene_hold:target=.0
	if !playable:target=minf(bell.volume_linear,target)
	if pulse==b.clock:bell.volume_linear=target
	else:bell.volume_linear=lerpf(bell.volume_linear,target,engine)*tail

func pick(b,kind,total,speak):
	if !PICKS.has(kind) or total<1 or b.get_parent().state!="play":return false
	if speak and kind!="leader":b.say("ready")
	if !open(b) or b.clock-b.recent.get("selection",-100.)<.118:return false
	# A sidebar press or the selection itself gives one tactile response.
	# Retire only a duplicate generated by this very same input frame.
	var panel=b.panel_outer==Engine.get_process_frames()
	if panel:
		b.panel_detail=true
		b.panel_cue=""
	for e in b.actors:
		if e.start==b.clock and (e.family=="ui" or (panel and e.family=="panel")):
			e.current=.0
			e.node.volume_linear=.0
			e.fade=true
	if !b.panel_budget("pick",6,1.73):return false
	var k=.459 if kind=="move" else (.549 if kind=="leader" else .501)
	var list=b.panel_quota.pick
	if list.size()>=2 and b.clock-list[-2]<.78:
		k*=[1.,.812,.652,.521,.401,.341][list.size()-1]
	return b.fx("pick_"+kind,k,.119)
