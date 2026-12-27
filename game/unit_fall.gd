extends "res://unit_rise.gd"
# The same falling body without a rig. The solver, its rules and its clocks
# are those of ragdoll.gd. Only the drawing differs: ArmyKernel turns the
# fifteen points into joint matrices, and the crowd draws them in the row
# this soldier already had. thaw() in bodies.gd gives the real rig back.
static var soles:=PackedFloat32Array()
var crowd
var army
var seat
var pit=-1
var again=false
var lit=1.

func open(u,row,planet,house,again_now:bool)->bool:
	field=planet
	actor=u
	crowd=house
	army=planet.army
	seat=row
	pit=row.pit
	again=again_now
	node=u.node
	points.resize(NAMES.size())
	lengths.resize(PAIRS.size()/2)
	return army.fall_begin(pit,row.role,u.id,crowd.table,row.slot,crowd.clock,crowd.now(),again,points,lengths)==1

func setup(who,_planet,impulse:Vector3,spin:Vector3,submerged:bool,_arena=false)->bool:
	normal=field.up(who.p)
	anchor=field.spot(who.p)
	growth=1.
	if soles.is_empty():
		for r in BALLS:soles.append(r)
	sole=soles
	wet=submerged
	past=points.duplicate()
	before=points.duplicate()
	release(impulse,spin)
	return true

func capture_visibility():pass

func release(impulse:Vector3,spin:Vector3):
	takeoff=points[0]-field.spot(actor.p,actor.flight_height)
	age_offset=minf(.15,age_offset+age)
	pose_clock=.0
	prior_blend=.0
	army.fall_throw(pit,points,past,impulse,spin,actor.p)
	asleep=false
	age=.0
	blend=.0
	touched=0
	report=false
	timeleft=.87
	if loose_at>=.0:loose_at=.0

# Both half steps of a dry body in one call. In water the script swims.
func work(economy:bool,waterline:float,moving:bool):
	if wet or moving and (grip!=null or loose_at>=.0):
		super.work(economy,waterline,moving)
		return
	var got:int=army.fall_work(pit,points,past,before,moving,actor.p,actor.flight_height,takeoff,age,1 if economy else 2,corpse,field.revision if field.edits.is_empty() else -1)
	touched=got&255
	if touched and !report:impact=army.fall_hit(pit)
	if got&256:
		wet=true
		report=false

func show_hint():
	seat.hint=hint_gain
	crowd.mark(seat)

func landing_pose():
	if parked:return
	parked=true
	var label=Movement.IDLE_VARIANTS[posmod(actor.id+variation_seed,4)]
	var clip=crowd.banks[seat.role].clips.get(label)
	if !clip:return
	at=clip.length*(.554+.295*fposmod(actor.id*.61803399+variation_seed*.136,1.))
	rate=.847+.151*fposmod(actor.id*.41421356+variation_seed*.071,1.)
	rest=label
	army.fall_rest(pit,clip.start+at*clip.fps)

func render(alpha:float,_sight=null):
	if dropped or !is_instance_valid(node):return
	if dirty and seat.lod>=0:
		if asleep:dirty=false
		var time=maxf(.0,age-STEP*2.*(1.-alpha))
		var rise=.0 if corpse else lerpf(prior_blend,blend,alpha)
		var stand=.0
		if !(corpse or final_water or wet or blend<=.0):
			stand=1.-smoothstep(.017,.451,timeleft+STEP*2.*(1.-alpha))
			if stand>.0 and !parked:landing_pose()
		weight0=stand
		pose_clock=time
		army.fall_draw(pit,seat.slot,crowd.table,crowd.falls,before,points,alpha,time,rise,stand,age_offset,actor.p,actor.yaw,node)
		crowd.dirty=true
		crowd.stirred=true
	if corpse or final_water:visibility(maxf(.0,age-STEP*2.*(1.-alpha)))

func visibility(time:float):
	var fade=smoothstep(.86,1.53,wet_age) if final_water else .0
	if corpse:
		fade=smoothstep(lifetime-.87,lifetime-.025,time)
		if wet:fade=maxf(fade,smoothstep(1.13,1.72,wet_age))
	if fade>.001 and fade!=seat.veil:
		seat.veil=fade
		crowd.mark(seat)

func dispose():
	if dropped:return
	dropped=true
	var stands=!corpse and !final_water and actor.hp>.0 and !actor.ship and is_instance_valid(node)
	if stands:landing_pose()
	if !stands or rest=="":
		crowd.bury(seat,!corpse)
		if !is_instance_valid(node):return
		if corpse:
			node.queue_free()
			return
		if final_water:node.visible=false
	actor.air=0.
	actor.flight_height=.0
	actor.ragdoll=false
	actor.fallen=false
	if !stands:return
	actor.node.transform=Transform3D(field.frame(actor.p).rotated(field.up(actor.p),actor.yaw),field.spot(actor.p,.012))
	if rest=="":
		actor.anim.play("idle",.14)
		return
	actor.anim.stop(true)
	actor.anim.play(rest,.0,rate)
	actor.anim.seek(at,false)
	crowd.rise(seat,rest,at,rate)

func joint(d:PackedFloat32Array,k:int)->Transform3D:
	return Transform3D(Vector3(d[k],d[k+4],d[k+8]),Vector3(d[k+1],d[k+5],d[k+9]),Vector3(d[k+2],d[k+6],d[k+10]),Vector3(d[k+3],d[k+7],d[k+11]))

func snapshot():
	var d=PackedFloat32Array()
	d.resize(28*12+24+32)
	army.fall_read(pit,d)
	var pose=[]
	for i in 28:pose.append(joint(d,i*12))
	var turns=[]
	for i in LIMBS.size():
		var k=28*12+24+i*4
		turns.append(Quaternion(d[k],d[k+1],d[k+2],d[k+3]).normalized())
	var display={"base":joint(d,28*12+12),"rotations":turns,"time":minf(pose_clock,age),"rise":prior_blend,"hint":hint_gain}
	if weight0>.0:display.stand=weight0
	var row={"id":actor.id,"ref":joint(d,28*12),"pose":pose,"points":points.duplicate(),"past":past.duplicate(),"before":before.duplicate(),"wet":wet,"wet_age":wet_age,"age":age,"blend":blend,"getup":timeleft,"report":report,"takeoff":takeoff,"age_offset":age_offset,"display":display}
	if loose_at>=.0:row.loose=loose_at
	return row
